// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DODFeatureRecipeDetail",
    defaultLocalization: "en",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "DODFeatureRecipeDetail", targets: ["DODFeatureRecipeDetail"])
    ],
    dependencies: [
        .package(path: "../DODDomain"),
        .package(path: "../DODSupport"),
        .package(path: "../DODDesignSystem"),
        .package(path: "../DODAnalytics"),
        .package(path: "../DODNetworking"),
        .package(path: "../DODPersistence"),
        // US-54 / T-932 — the shared on-device AI seam (protocol + value types
        // + FakeIntelligenceService). This package depends ONLY on the
        // DODIntelligence protocol, NEVER on FoundationModels (the Live impl is
        // a leaf module the App injects), mirroring DODFeatureSaved.
        .package(path: "../DODIntelligence"),
        // DUT-295 — the Cook Mode Live Activity payload + view layouts live in
        // this SDK-free leaf module (shared with the appex, which must NOT pull
        // this whole feature → GoogleSignIn).
        .package(path: "../DODCookActivity"),
        // US-44 / T-741 / CL-138 — Phase c gate references `ProfileStoring`
        // (for the dependency seam) + `UserProfile` (for the view-model
        // property) + presents `ProfileEditView` as a modal sheet over the
        // recipe. Phases a + b shipped those types under
        // `DODFeatureProfile`; recipe-detail consumes them here.
        .package(path: "../DODFeatureProfile"),
        // Test-only — visual regression for the Cook Mode Live Activity
        // surfaces (US-11). See constitution §3 (approved dep) + §6 L4.
        .package(url: "https://github.com/pointfreeco/swift-snapshot-testing", from: "1.17.0"),
    ],
    targets: [
        .target(
            name: "DODFeatureRecipeDetail",
            dependencies: [
                "DODDomain",
                "DODSupport",
                "DODDesignSystem",
                "DODAnalytics",
                "DODNetworking",
                "DODPersistence",
                "DODIntelligence",
                "DODCookActivity",
                "DODFeatureProfile",
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "DODFeatureRecipeDetailTests",
            dependencies: [
                "DODFeatureRecipeDetail",
                "DODAnalytics",
                "DODCookActivity",
                // DUT-1322 — the toolbar glyph contrast tests assert against the
                // real `DODColor` tokens, so the test target needs their module.
                "DODDesignSystem",
                // US-54 / T-932 — the test injects `FakeIntelligenceService`.
                "DODIntelligence",
                .product(name: "SnapshotTesting", package: "swift-snapshot-testing"),
            ],
            resources: [.process("__Snapshots__")]
        ),
    ]
)
