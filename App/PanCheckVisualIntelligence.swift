import AppIntents
import CoreGraphics
import CoreVideo
import DODSupport
import Foundation
import VideoToolbox

// VisualIntelligence ships in the iOS device SDK only, not the simulator SDK.
#if canImport(VisualIntelligence)
import VisualIntelligence
#endif

/// DUT-1826 — one pan-check result, surfaced to Visual Intelligence. `id` is `PanCheck.Verdict.rawValue`.
@available(iOS 26.0, *)
struct PanCheckEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Pan Check")
    static let defaultQuery = PanCheckQuery()

    let id: String

    var verdict: PanCheck.Verdict { PanCheck.Verdict(rawValue: id) ?? .unclear }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(verdict.headline)", subtitle: "\(verdict.advice)")
    }
}

@available(iOS 26.0, *)
struct PanCheckQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [PanCheckEntity] {
        identifiers.map { PanCheckEntity(id: $0) }
    }

    func suggestedEntities() async throws -> [PanCheckEntity] { [] }

    #if canImport(VisualIntelligence)
    /// Visual Intelligence calls this with the camera frame.
    func values(for input: SemanticContentDescriptor) async throws -> [PanCheckEntity] {
        // `pixelBuffer` is a CVReadOnlyPixelBuffer; borrow its CVPixelBuffer for the conversion.
        guard let image = input.pixelBuffer?.withUnsafeBuffer({ Self.cgImage(from: $0) }) else { return [] }
        let verdict = await VisionPanCheckClassifier().verdict(for: image)
        return [PanCheckEntity(id: verdict.rawValue)]
    }
    #endif

    nonisolated static func cgImage(from buffer: CVPixelBuffer) -> CGImage? {
        var image: CGImage?
        VTCreateCGImageFromCVPixelBuffer(buffer, options: nil, imageOut: &image)
        return image
    }
}

#if canImport(VisualIntelligence)
// DUT-2952: device-SDK only, so simulator CI never compiles this; keep it gated like the type.
@available(iOS 26.0, *)
extension PanCheckQuery: IntentValueQuery {}
#endif

/// DUT-1826 — opens DOD on a pan-check result chosen from Visual Intelligence.
@available(iOS 26.0, *)
struct OpenPanCheckIntent: AppIntent, OpenIntent, TargetContentProvidingIntent {

    static let title: LocalizedStringResource = "Check My Pan"
    static let description = IntentDescription(
        "Checks whether your cast-iron pan needs re-seasoning."
    )

    static let openAppWhenRun: Bool = true

    @Parameter(title: "Pan Check")
    var target: PanCheckEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Open \(\.$target)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & OpensIntent {
        DeepLinkDispatcher.shared.dispatch(.openPanCheck(verdict: target.verdict))
        return .result()
    }
}
