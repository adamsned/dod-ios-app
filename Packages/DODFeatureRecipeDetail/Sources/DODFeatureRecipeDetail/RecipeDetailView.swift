import DODDesignSystem
import DODDomain
import DODSupport
import SwiftUI

/// Recipe detail screen. Header (AC-4.1) + ingredients (AC-4.2) + instructions
/// (AC-4.3) + optional video (AC-4.4, AC-4.5) + related (AC-4.6) +
/// save (AC-4.7) + share (AC-4.8). VoiceOver labels (AC-4.10).
/// Offline-aware (AC-4.9, AC-5.4, AC-5.5).
/// Cook Now CTA presents Cook Mode (US-7).
public struct RecipeDetailView: View {

    // `internal` (not `private`) so the `RecipeDetailView+Sections.swift`
    // extension can attach these ids to the ingredients / Cook Mode + instructions
    // blocks it now owns (DUT-631).
    enum SectionAnchor: Hashable {
        case ingredients
        case instructions
    }

    /// DUT-535 — a fresh-identity wrapper for the recipe driving the
    /// ingredient-selection `.sheet(item:)`. A per-presentation `UUID` id (not
    /// the recipe's own id) so re-tapping "Add to Shopping List" for the same
    /// recipe re-presents the sheet.
    struct SheetRecipe: Identifiable {
        let id = UUID()
        let recipe: Recipe
    }

    // `internal` so the `RecipeDetailView+Blurb.swift` extension can read `viewModel`
    // (extensions in sibling files can't see `private` members).
    @State var viewModel: RecipeDetailViewModel
    @State private var isOfflineSnapshot: Bool = false
    /// Share has no toggle state (unlike Save / Download), so this counter is the
    /// `.sensoryFeedback` trigger, bumped in the ShareLink tap gesture (see
    /// `RecipeDetailView+Toolbar.swift`). `internal` so the extension bumps it.
    @State var shareTapCount: Int = 0
    // `internal` (not `private`) so the `RecipeDetailView+Sections.swift`
    // extension's relocated Cook Mode CTA tap can present the cover (DUT-631).
    @State var isCookModePresented: Bool = false
    /// DUT-984 gear checklist before Cook Mode
    @State var isGearCheckPresented: Bool = false
    /// True when the screen was entered via the StartCookModeIntent deep
    /// link (US-10). We watch the load state and flip the cover open as
    /// soon as the recipe has instructions to render. Resets to false
    /// after firing so a manual exit + re-entry behaves normally.
    /// `internal` (not `private`) so `RecipeDetailView+LoadStateChange.swift`
    /// (split out for the file-length cap, DUT-1240) can consume it.
    @State var pendingAutoCookMode: Bool
    /// DUT-47 (temperature half) — the user's recipe-step temperature unit
    /// preference, read from the same `UserDefaults` key Settings writes
    /// (`TemperatureConverter.preferenceKey`) via `@AppStorage` so a change
    /// in Settings re-renders the instructions in the same frame. The raw
    /// string is resolved to an optional `TemperatureUnit` by
    /// ``DODSupport/TemperatureConverter/resolvedUnit(fromRawValue:)``;
    /// `nil` ("Recipe default" / absent / malformed) means the converter is
    /// NOT applied and steps render exactly as the author wrote them. This
    /// is a display-time transform only — stored recipe data is untouched.
    @AppStorage(TemperatureConverter.preferenceKey)
    var temperatureUnitRaw: String = ""
    /// DUT-517 — the "Use Metric Units" preference, read via `@AppStorage` from
    /// the same key the Settings toggle writes so a change re-renders the
    /// ingredient list in the same frame. When `true`, each ALREADY-SCALED line
    /// is mapped through ``DODSupport/IngredientMetricConverter/metric(_:)`` at
    /// display time (non-convertible lines pass through); stored data untouched.
    @AppStorage(IngredientMetricConverter.preferenceKey)
    var useMetricUnits: Bool = false
    // `internal` (not `private`) so `RecipeDetailView+LoadStateChange.swift` can
    // dismiss on `.unavailable`.
    @Environment(\.dismiss) var dismiss
    /// T-804 — drives the iPad reading-column cap in `readyBody` (`.regular`
    /// bounds the content below the hero to a centered column; `.compact` leaves
    /// it byte-identical). DUT-631 — `internal` so `+Sections.swift`'s relocated
    /// `ingredientsInstructions(twoUp:)` can read it.
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    /// v2 animation refresh — gates the toolbar toggle glyphs' symbol `replace`
    /// (bookmark / download); `internal` so the `+Toolbar` extension reads it.
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    public let onSelectRelated: (RecipeListItem) -> Void
    /// DUT-534 — the "View" action on the "Added to your Shopping List"
    /// Snackbar routes here. The App composition root passes a closure that
    /// opens `dod://shopping-list` (switch to Saved + push the list); the
    /// feature package stays free of any App / deep-link import. `nil` (the
    /// default) hides the View action — used by previews / hosts that don't
    /// wire routing.
    public let openShoppingList: (() -> Void)?
    /// DUT-535 — builds the ingredient-selection sheet for the tapped recipe.
    /// The sheet type (``AddToShoppingListSheet``) lives in `DODFeatureSaved`,
    /// which this package must not import, so the App composition root injects a
    /// closure that constructs it (type-erased to `AnyView`). It's handed the
    /// recipe + a completion that reports the append result back so the view
    /// model can surface the confirming Snackbar. `nil` (previews / hosts that
    /// don't wire the list) falls back to the DUT-534 immediate add-all.
    public let addToShoppingListSheet: ((Recipe, @escaping (AddToShoppingListResult) -> Void) -> AnyView)?
    /// T-912 / DUT-551 (CL-306) — the per-recipe Heat Coach nudge's "Open Heat
    /// Coach" tap. The App root passes a closure that selects the Cooking Tools
    /// hub tab and mints a hub token; the feature package stays free of any App /
    /// tab-selection import. `nil` (default) hides the whole nudge (same seam as
    /// `openShoppingList`). DUT-584 — carries an optional ``HeatCoachSeed`` so the
    /// nudge opens the coach pre-answered from the recipe's own heat profile.
    public let openHeatCoach: ((HeatCoachSeed?) -> Void)?
    /// T-912 / DUT-551 (CL-306) + DUT-1385 — the sheets presented OVER Cook
    /// Mode's full-screen cover (Heat Coach, Ask the Recipe). Their views
    /// live in `DODFeatureFeed` (not importable here), so the App root injects
    /// type-erased builders, forwarded to `CookModeView`. A `nil` builder
    /// (previews / unwired hosts / no on-device model) hides that affordance.
    public let cookModeSheets: CookModeSheets

    /// The top safe-area inset used to size the full-bleed hero's blur band.
    /// `nil` (the single-recipe push) reads the real inset from `readyBody`'s
    /// GeometryReader, as before. ``RecipeDetailPager`` supplies it explicitly
    /// because a `.page` `TabView` zeroes its pages' own safe-area insets — so
    /// the pager reads the inset once, outside the TabView, and passes it down;
    /// the immersive header then survives the swipe wrapper unchanged.
    public let topInsetOverride: CGFloat?

    /// DUT-1240 — fired when `autoStartCookMode` actually PRESENTS Cook Mode
    /// (data loaded + auto-start consumed), not merely at construction. Lets
    /// the host disarm a "came here to cook" arm once genuinely fulfilled,
    /// rather than on the tap (too early) or the tab switch (too late).
    public let onAutoCookModeStarted: (() -> Void)?

    /// DUT-535 — the recipe whose ingredient-selection sheet is presented.
    /// Non-nil drives the `.sheet(item:)`; set when the toolbar `cart.badge.plus`
    /// is tapped, cleared on dismiss. `internal` (not `private`) so the
    /// `RecipeDetailView+Toolbar.swift` extension can present it.
    @State var recipeForShoppingListSheet: SheetRecipe?

    /// DUT-1324 — non-nil drives the PDF share sheet; set by the toolbar.
    @State var sharePDF: SharePDFItem?
    @State var legacyHandoffText: String?  // DUT-968 — drives the "Pass it down" sheet
    /// DUT-2945 — the Share menu (pick WHAT) chained into the system share sheet.
    @State var shareMenu = RecipeShareMenuState()

    /// DUT-1340 — drives the "Add to Collection" picker from the bookmark's
    /// press-and-hold menu. `internal` so the `+Toolbar` extension flips it.
    @State var showCollectionPicker = false

    public init(
        viewModel: RecipeDetailViewModel,
        onSelectRelated: @escaping (RecipeListItem) -> Void,
        autoStartCookMode: Bool = false,
        openShoppingList: (() -> Void)? = nil,
        addToShoppingListSheet: ((Recipe, @escaping (AddToShoppingListResult) -> Void) -> AnyView)? = nil,
        openHeatCoach: ((HeatCoachSeed?) -> Void)? = nil,
        cookModeSheets: CookModeSheets = CookModeSheets(),
        topInsetOverride: CGFloat? = nil,
        onAutoCookModeStarted: (() -> Void)? = nil
    ) {
        _viewModel = State(initialValue: viewModel)
        _pendingAutoCookMode = State(initialValue: autoStartCookMode)
        self.onSelectRelated = onSelectRelated
        self.openShoppingList = openShoppingList
        self.addToShoppingListSheet = addToShoppingListSheet
        self.openHeatCoach = openHeatCoach
        self.cookModeSheets = cookModeSheets
        self.topInsetOverride = topInsetOverride
        self.onAutoCookModeStarted = onAutoCookModeStarted
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            content
            snackbar
        }
        // DUT-1335 — paint the bottom safe area with the brand surface (matches CookModeView).
        .background(DODColor.surface.ignoresSafeArea())
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        // DUT-572 / CL-312 — full-bleed hero: hide the nav-bar background and force a
        // dark color scheme so the chrome renders light over the hero photo.
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        #endif
        .toolbar { toolbarItems }
        // Toolbar haptics: Save + Download success ticks; Share light tick (DUT).
        .sensoryFeedback(.success, trigger: viewModel.isSaved)
        .sensoryFeedback(.success, trigger: viewModel.isDownloaded)
        .sensoryFeedback(.impact(weight: .light), trigger: shareTapCount)
        .sensoryFeedback(.impact(weight: .light), trigger: viewModel.checkedIngredientIDs.count)
        #if os(iOS)
        .fullScreenCover(isPresented: $isCookModePresented) {
            cookModeCover
        }
        .fullScreenCover(  // DUT-985 — one-time first-cook pep talk
            isPresented: Bindable(viewModel).isPepTalkPresented,
            onDismiss: { pepTalkDidDismiss() },
            content: { pepTalkCover }
        )
        #else
        .sheet(isPresented: $isCookModePresented) {
            cookModeCover
        }
        .sheet(
            isPresented: Bindable(viewModel).isPepTalkPresented,
            onDismiss: { pepTalkDidDismiss() },
            content: { pepTalkCover }
        )
        #endif
        // DUT-1559 (see +CookModeCover); DUT-2978 — onDismiss lets Cook Mode open after the sheet closes
        .sheet(isPresented: $isGearCheckPresented, onDismiss: { pepTalkDidDismiss() }, content: { gearCheckSheet })
        // DUT-535 — the ingredient-selection sheet. Presented when the toolbar
        // `cart.badge.plus` is tapped (see `RecipeDetailView+Toolbar.swift`),
        // built by the App-injected `addToShoppingListSheet` closure (the sheet
        // type lives in `DODFeatureSaved`). On the sheet's "Add N items" the
        // completion routes the result to the view model for the Snackbar.
        .sheet(item: $recipeForShoppingListSheet) { wrapper in
            addToShoppingListSheet?(wrapper.recipe) { result in
                viewModel.showAddToShoppingListSnackbar(for: result)
            }
        }
        .recipePDFShareSheet($sharePDF)  // DUT-1324 (iOS-only; see +Toolbar)
        .recipeShareMenu($shareMenu, options: shareMenuOptions) { shareMenuDidDismiss() }  // DUT-2945
        // DUT-1340 — long-press bookmark's "Add to Collection" picker (see +Toolbar).
        .recipeCollectionPickerSheet(isPresented: $showCollectionPicker, viewModel: viewModel)
        .task {
            await viewModel.onAppear()
            isOfflineSnapshot = await viewModel.isOffline
        }
        .onChange(of: viewModel.loadState) { _, newValue in
            handleLoadStateChange(newValue)
        }
        // DUT-315 — a recipe swapped in AFTER `.ready` (no loadState transition)
        // must still re-seed the stepper to the new source yield; keyed on the
        // changed yield so it doesn't clobber the user's manual edits.
        .onChange(of: viewModel.recipe?.servings) { _, _ in
            viewModel.resyncServingsIfSourceYieldChanged()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.loadState {
        case .loadingDetail:
            loadingSkeleton
        case .unavailable:
            EmptyState(
                systemImage: "exclamationmark.triangle",
                title: "Recipe unavailable",
                message: "This recipe can't be displayed right now."
            )
        // DUT-627 — a transient network failure with no cache. Distinct from
        // `.unavailable` (which auto-pops): keep the user here with a Retry
        // button so a flaky-connection open isn't mistaken for a dead recipe.
        case .retryableError:
            RetryStateView(kind: isOfflineSnapshot ? .noConnection : .requestFailed) {
                Task { await viewModel.retryLoad() }
            }
        case .ready:
            readyBody
        // US-37 / CL-63 / AC-37.3 (T-640): article rendering branch.
        // Posts that lack parseable JSON-LD but have an extractable HTML
        // body render via `ArticleDetailView` with the carried `Recipe`
        // (kind == .article, populated `articleBodyHTML`).
        case .article(let article):
            ArticleDetailView(recipe: article, summary: summaryHeaderModel)
        }
    }

    private var readyBody: some View {
        // T-804 — GeometryReader feeds the actual canvas width so the body can
        // flip Ingredients|Instructions into a two-up band once it's wide
        // enough (landscape iPad / large split). Size classes alone can't tell
        // iPad portrait from landscape (both are `.regular`), so we read width.
        // DUT-572 / CL-312 — also reads the real top safe-area inset here (the
        // full-bleed hero ignores safe area, so it can't read its own) and
        // passes it into `RecipeDetailHero`.
        GeometryReader { geo in
            let twoUp = geo.size.width >= 1000
            // `topInsetOverride` wins when the pager supplied it (a `.page`
            // TabView zeroes this GeometryReader's own top inset); otherwise the
            // single-recipe push reads the real inset here, unchanged.
            let topInset = topInsetOverride ?? geo.safeAreaInsets.top
            ScrollViewReader { proxy in
                ScrollView {
                    // DUT-573 / CL-313 + DUT-631 — iterated editorial order:
                    // full-bleed hero → [published date · Jump to Instructions]
                    // row → editorial (cropped blurb) → info card (interactive
                    // Servings) → Heat Coach nudge → video → ingredients → Cook
                    // Mode CTA → instructions → related → ratings. DUT-631 moved
                    // the Cook Mode CTA to sit directly above Instructions so the
                    // "Jump to Instructions" link lands on the CTA.
                    VStack(alignment: .leading, spacing: DODSpacing.lg) {
                        // Hero sits OUTSIDE the reading column — full-bleed, no
                        // horizontal padding.
                        RecipeDetailHero(
                            url: viewModel.recipe?.heroImageLargeURL ?? viewModel.listItem.heroImage,
                            title: viewModel.listItem.title,
                            topInset: topInset
                        )
                        // Top block — capped to the reading column on iPad,
                        // byte-identical on iPhone.
                        VStack(alignment: .leading, spacing: DODSpacing.lg) {
                            // DUT-573 / CL-313 — publish date + Jump to
                            // Instructions link, right under the hero/name.
                            headerRow(proxy: proxy)
                            excerptText
                            RecipeInfoCard(
                                model: infoCardModel,
                                servingsBinding: Binding(
                                    get: { viewModel.userServings },
                                    set: { viewModel.setUserServings($0) }
                                ),
                                servingsRange: viewModel.userServingsRange,
                                sourceServings: viewModel.sourceServings,
                                showsServingWarning: viewModel.shouldShowServingWarning
                            )
                            heatCoachNudge
                            if let recipe = viewModel.recipe, let video = recipe.video {
                                RecipeDetailVideoSection(
                                    video: video,
                                    isOfflineSnapshot: isOfflineSnapshot,
                                    title: recipe.title
                                )
                            }
                        }
                        .readableContentColumn(horizontalSizeClass)
                        ingredientsInstructions(twoUp: twoUp)
                        // Related + ratings — back in the reading column.
                        VStack(alignment: .leading, spacing: DODSpacing.lg) {
                            RelatedRecipesStrip(
                                items: isOfflineSnapshot ? [] : viewModel.related,
                                onSelect: onSelectRelated
                            )
                            RecipeDetailRatingsSection(viewModel: viewModel)
                            // DUT-178 — private problem report, pre-scoped to this recipe.
                            ReportRecipeProblemButton(
                                recipeID: viewModel.listItem.id,
                                recipeTitle: viewModel.recipe?.title ?? viewModel.listItem.title
                            )
                        }
                        .readableContentColumn(horizontalSizeClass)
                    }
                    .padding(.bottom, DODSpacing.xl)
                }
                // DUT-572 / CL-312 — named space the stretchy hero reads `minY`
                // from to grow only its top edge on pull-down.
                .coordinateSpace(name: "recipeScroll")
                // DUT-638 — let the scroll content run to the very top of the
                // screen so the hero photo sits UNDER the toolbar (the blur strip
                // is the header). Without this the enclosing GeometryReader keeps
                // the ScrollView below the safe-area top, so the hero started
                // under the nav bar and the brown `DODColor.surface` body
                // background showed as a header band above it. The parent
                // GeometryReader still reports the real `topInset` (it's the one
                // that reads the safe area), so the hero's blur-band height + the
                // extra height it draws into the notch are unchanged.
                .ignoresSafeArea(.container, edges: .top)
            }
        }
    }

    /// DUT-573 / CL-313 — the first row of scrolling content, right under the
    /// hero (the recipe name is overlaid on the hero): the publish date on the
    /// leading edge, a subtle "Jump to Instructions" link on the trailing edge.
    /// The link scrolls to the `.instructions` anchor via the enclosing
    /// `ScrollViewReader`'s proxy. DUT-631 — that anchor now sits on the Cook
    /// Mode CTA that leads the Instructions section, so the jump lands with Cook
    /// Mode at the top of the viewport (Instructions immediately below it).
    func dateAndJumpRow(proxy: ScrollViewProxy) -> some View {
        HStack(alignment: .firstTextBaseline) {
            PublishedDateCaption(date: viewModel.listItem.updatedAt ?? viewModel.listItem.publishedAt)
            Spacer(minLength: DODSpacing.sm)
            if !(viewModel.recipe?.instructions.isEmpty ?? true) {
                Button {
                    withAnimation { proxy.scrollTo(SectionAnchor.instructions, anchor: .top) }
                } label: {
                    Text("Jump to Instructions")
                        .dodFont(DODType.caption)
                        .foregroundStyle(DODColor.accent)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Jumps to Instructions section")
            }
        }
        .padding(.horizontal, DODSpacing.md)
    }

    // DUT-804 / DUT-631 — the `ingredientsInstructions(twoUp:)` layout helper and
    // the relocated `cookModeCTA` live in `RecipeDetailView+Sections.swift`
    // (extension on `RecipeDetailView`) so this file stays under the SwiftLint
    // file-length cap.

    // DUT-572 / CL-312: the `excerptText` body (now the FULL description) + the
    // `strippingExcerptTruncationTail(from:)` pure helper live in
    // `RecipeDetailView+Blurb.swift` (extension on `RecipeDetailView`) so this
    // file stays under the SwiftLint file-length cap. The description renders
    // through the shared `ArticleBlocksView` (paragraphs, headings, lists, AND
    // inline images).

    // DUT-572 / CL-312 — the `infoCardModel` builder + its `joinedOrNil` and
    // `format(duration:)` helpers live in `RecipeDetailView+InfoCard.swift`
    // (extension on `RecipeDetailView`) so this file stays under the SwiftLint
    // file-length cap.
    //
    // `handleLoadStateChange(_:)` lives in
    // `RecipeDetailView+LoadStateChange.swift` for the same reason.
}
