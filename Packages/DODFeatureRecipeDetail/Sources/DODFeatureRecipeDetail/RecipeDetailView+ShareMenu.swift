import DODDesignSystem
import DODDomain
import SwiftUI

// DUT-2945 — the single toolbar Share glyph + its Share menu. The menu
// (`RecipeShareMenuSheet`) picks WHAT to share; the system share sheet picks
// WHERE. Split out of `RecipeDetailView.swift` (at the SwiftLint length cap)
// and `+Toolbar.swift`.
//
// Chaining: a row tap stores the option in `shareMenu.pending` and dismisses
// the menu. The menu sheet's `onDismiss` (fired once the dismissal finishes)
// then runs the existing prepare* helper, which sets the state that presents
// the system share sheet. So the two sheets never present at the same time.

extension RecipeDetailView {

    /// The one toolbar Share glyph. Keeps the "Share recipe" label the L5
    /// smoke test (`SmokeTests.test_recipeDetailOpensAndShowsContent`) queries.
    var shareMenuButton: some View {
        Button {
            shareMenu.isPresented = true
        } label: {
            Image(systemName: "square.and.arrow.up")
                .toolbarGlyphChip(foreground: ToolbarGlyphForeground.neutral)
        }
        .disabled(viewModel.recipe == nil)
        .accessibilityLabel("Share recipe")
        .accessibilityIdentifier("dod.detail.share")
    }

    /// The Share menu rows, ordered by the user's Settings share format.
    var shareMenuOptions: [RecipeShareOption] {
        #if os(iOS)
        RecipeShareOption.options(prefersImageCard: Self.prefersImageCard())
        #else
        RecipeShareOption.options(prefersImageCard: false)
        #endif
    }

    /// The Share menu's `onDismiss`: runs the picked option (if any). Done or
    /// a swipe-down leaves `pending` nil, so nothing else presents.
    func shareMenuDidDismiss() {
        guard let option = shareMenu.pending else { return }
        shareMenu.pending = nil
        #if os(iOS)
        Task { await share(option) }
        #endif
    }

    #if os(iOS)
    /// Routes a picked option to the existing share pipelines.
    func share(_ option: RecipeShareOption) async {
        switch option {
        case .recipePDF: await prepareRecipePDFShare()
        case .photoCard: await preparePhotoCardShare()
        case .tentCard: prepareTentCardShare()
        case .passItDown: prepareLegacyHandoffShare(logs: [])
        case .link: await prepareLinkShare()
        }
    }

    /// DUT-1634 photo card: the branded PNG, shown through the same share
    /// sheet as the PDF (the link rides along for previews, withheld from
    /// Print). Falls back to the PDF if rendering or writing fails.
    func preparePhotoCardShare() async {
        guard let recipe = viewModel.recipe else { return }
        let heroImage = await Self.loadShareImage(recipe.heroImageLargeURL ?? recipe.heroImage)
        guard let fileURL = Self.imageCardShareURL(recipe: recipe, heroImage: heroImage) else {
            await prepareRecipePDFShare()
            return
        }
        shareTapCount += 1
        await viewModel.didShare()
        sharePDF = SharePDFItem(pdfURL: fileURL, linkURL: recipe.canonicalURL)
    }

    /// The recipe's web address, on its own.
    func prepareLinkShare() async {
        guard viewModel.recipe != nil else { return }
        shareTapCount += 1
        await viewModel.didShare()
        shareMenu.link = SharedLinkItem(url: viewModel.canonicalURL)
    }
    #endif
}

extension View {
    /// DUT-2945 — presents the Share menu and, after it, the system share sheet
    /// for the "Link" option. iOS-only; a no-op on the macOS `swift test` slice
    /// (whose toolbar keeps a plain `ShareLink`). The PDF / photo card / tent
    /// card and "Pass it down" sheets stay on their existing helpers.
    @ViewBuilder
    func recipeShareMenu(
        _ state: Binding<RecipeShareMenuState>,
        options: [RecipeShareOption],
        onDismiss: @escaping () -> Void
    ) -> some View {
        #if os(iOS)
        sheet(isPresented: state.isPresented, onDismiss: onDismiss) {
            RecipeShareMenuSheet(options: options) { state.wrappedValue.pending = $0 }
        }
        .sheet(item: state.link) { ShareSheet(items: [$0.url]) }
        #else
        self
        #endif
    }
}
