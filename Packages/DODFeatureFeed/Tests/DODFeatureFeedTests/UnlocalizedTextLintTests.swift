import Foundation
import Testing

@Suite struct UnlocalizedTextLintTests {
    /// 1-based numbers of the lines holding a `Text("...")` literal without `bundle:`.
    private func offendingLines(in source: String) throws -> [Int] {
        let regex = try NSRegularExpression(pattern: #"Text\("[^"]*"\)"#)
        return source.components(separatedBy: "\n").enumerated().compactMap { index, line -> Int? in
            let range = NSRange(line.startIndex..., in: line)
            guard regex.firstMatch(in: line, range: range) != nil, !line.contains("bundle:") else { return nil }
            return index + 1
        }
    }

    @Test func flagsPlainTextLiteral() throws {
        let source = "VStack {\n    Text(\"Hello\")\n}"
        #expect(try offendingLines(in: source) == [2])
    }

    @Test func ignoresBundledTextLiteral() throws {
        let source = #"Text("Hello", bundle: .module)"#
        #expect(try offendingLines(in: source).isEmpty)
    }

    /// Reads a file from this package's `Sources/DODFeatureFeed` directory.
    private func sourceText(named name: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Sources/DODFeatureFeed")
        return try String(contentsOf: root.appendingPathComponent(name), encoding: .utf8)
    }

    @Test func noUnbundledTextLiteralsInConvertedFiles() throws {
        // Add each file here once its literals are converted.
        let converted = ["SettingsView.swift"]
        var offenders: [String] = []
        for name in converted {
            let lines = try offendingLines(in: sourceText(named: name))
            offenders += lines.map { "\(name):\($0)" }
        }
        #expect(offenders.isEmpty, "Unbundled Text literals: \(offenders)")
    }

    @Test func missingSourceFileThrows() {
        #expect(throws: (any Error).self) {
            try sourceText(named: "NoSuchFile.swift")
        }
    }

    @Test func emptySourceHasNoOffenders() throws {
        #expect(try offendingLines(in: "").isEmpty)
    }

    @Test func findsLiteralOnVeryLongLine() throws {
        let source = "Text(\"" + String(repeating: "a", count: 10_000) + "\")"
        #expect(try offendingLines(in: source) == [1])
    }
}
