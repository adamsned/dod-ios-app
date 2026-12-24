import Foundation
import Testing
import os

@testable import DODAnalytics

/// The production initializer, end to end: credentials from an Info.plist, a POST through a stubbed URLSession.
@Suite struct GA4ProductionPostTests {

    final class Stub: URLProtocol, @unchecked Sendable {
        static let seen = OSAllocatedUnfairLock<[URL]>(initialState: [])
        override static func canInit(with request: URLRequest) -> Bool { true }
        override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }
        override func startLoading() {
            if let url = request.url { Self.seen.withLock { $0.append(url) } }
            client?.urlProtocol(self, didReceive: URLResponse(), cacheStoragePolicy: .notAllowed)
            client?.urlProtocolDidFinishLoading(self)
        }
        override func stopLoading() {}
    }

    @Test func credentialsFromInfoPlistPostToGoogleAnalytics() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ga4-\(UUID().uuidString).bundle")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let plist = ["GA4MeasurementID": "G-PLIST", "GA4APISecret": "s"]
        try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            .write(to: folder.appendingPathComponent("Info.plist"))
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [Stub.self]
        let defaults = try #require(UserDefaults(suiteName: "ga4-\(UUID().uuidString)"))

        let transport = GA4Transport(
            defaults: defaults,
            bundle: try #require(Bundle(url: folder)),
            session: URLSession(configuration: configuration)
        )
        transport.send(.recipeView(recipeID: 7))

        for _ in 0..<200 where Stub.seen.withLock({ $0.isEmpty }) { try await Task.sleep(for: .milliseconds(20)) }
        let url = try #require(Stub.seen.withLock { $0.first })
        #expect(url.host == "www.google-analytics.com")
        #expect(url.query?.contains("measurement_id=G-PLIST") == true)
    }

    @Test func thePseudonymIsNotEmptyAndIsAHash() {
        let id = GA4Transport.pseudonymousClientID()
        #expect(id.count == 64 && id.allSatisfy(\.isHexDigit))
    }
}
