# Dutch Oven Daddy iOS App

Native iPhone and iPad app for [dutchovendaddy.com](https://www.dutchovendaddy.com): recipes and articles from the site, plus tools for cooking them in a Dutch oven. Minimum iOS 17. Current marketing version: 2.0 (`MARKETING_VERSION` in `project.yml`).

## What the app does

Three tabs (a sidebar on iPad):

- **Recipes**: the site's recipes and articles, search, Surprise Me, comments and star ratings.
- **Saved**: saved recipes and collections, offline download, cooking profile.
- **Tools**: Shopping List, Your First Cookout, Heat Coach, Cook Mode, Cooking Journal, Ask Dutch Oven Daddy, What Can I Cook Tonight?, and a link to BuzzyWaxx.

Also: home and lock screen widgets (Latest, Saved Recipes, Cooking Tip, Cook Streak, Shopping List, Pinned Collection), Control Center controls (iOS 18), Live Activities, Siri Shortcuts, Spotlight, `dod://` deep links and universal links, new recipe and article notifications, optional Sign in with Apple or Google, and Export My Data in Settings.

The on-device AI features (for example Ask Dutch Oven Daddy and the comment digest) use Apple's Foundation Models and need iOS 26 or later on a device that supports Apple Intelligence.

### Recently added

- Search in the Cooking Journal by dish or note.
- Clear Checked on the Shopping List.
- Cook Streak widget.
- Tips and gotchas digest above a recipe's comments (on-device AI).
- On-device semantic fallback when a natural-language search finds nothing.
- Spanish for part of the interface (see [`docs/localization.md`](docs/localization.md)).

## Data and where it lives

| Data | Where |
|------|-------|
| Cached recipes, lists, images, comments, ratings; Cooking Journal | SwiftData, local store |
| Saved recipes, collections | SwiftData, a separate store. Mirrored to the user's private CloudKit database (`iCloud.com.dutchovendaddy.DODApp`) only if the user turns on iCloud Sync (off by default) |
| Cook photos, recipe annotations, profile photo | Files on the device |
| Shopping List, widget snapshots | App Group `group.com.dutchovendaddy.DODApp` |
| Guest comment identity, sign-in session, profile | Keychain |
| Settings and preferences | `UserDefaults` |

What leaves the device:

- Recipe and article requests, comments and ratings (name and email included) go to dutchovendaddy.com.
- Anonymous usage events go to TelemetryDeck, and recipe and article opens go to Google Analytics 4. Both follow the "Share Anonymous Usage Data" setting, which is on by default. GA4 sends nothing unless its keys are set at build time.
- The APNs device token and notification choices go to the push Worker ([`backend/new-recipe-push`](backend/new-recipe-push/README.md)).
- Sign in with Apple or Google talks to those providers; account deletion calls [`backend/siwa-revoke`](backend/siwa-revoke/README.md).

The schema and migration rules are in [`Packages/DODPersistence/MIGRATION.md`](Packages/DODPersistence/MIGRATION.md).

## Build

```bash
brew install xcodegen swiftlint swift-format
git clone <repo> DODApp && cd DODApp
xcodegen generate          # DODApp.xcodeproj is generated; never edit it by hand
open DODApp.xcodeproj
```

Scheme **DODApp**, any iOS 17 or later simulator. Building with Xcode 26 or later is required (iOS 26 SDK).

Device builds and archives need `App/DODApp.local.xcconfig` (gitignored) with `DEVELOPMENT_TEAM`. The same file can hold the optional keys listed in [`App/DODApp.xcconfig`](App/DODApp.xcconfig); with them blank, the matching feature does nothing.

## Test

```bash
bin/lint.sh                                        # SwiftLint, strict
bin/format.sh                                      # swift-format
(cd Packages/DODDomain && swift test)              # one package
xcodebuild -project DODApp.xcodeproj -scheme DODApp \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

Test targets: package unit tests, `DODDesignSystem` snapshot tests (simulator only), `DODAppUnitTests`, `DODAppUITests` (smoke), `DODAppE2ETests` (journeys, in `UITests/E2E/`), and `Packages/DODIntegrationTests` (live site; runs only with `DOD_RUN_LIVE_TESTS=1`).

GitHub Actions workflows are in the repo but currently disabled. `main` still requires a `CI required` status, which the maintainer's own test machine posts. See [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Release

Only the maintainer can ship: it needs the Apple signing team, an App Store Connect API key and the build-time keys. See [`Marketing/CICD.md`](Marketing/CICD.md). `main` is the 2.0 line; `release/v1` is for 1.x fixes.

## Project layout

```
App/            entry point, composition root, App Intents
Widget/         widgets and Control Center controls
LiveActivity/   Live Activity extension
Shared/         intents compiled into app and extensions
Packages/       Swift packages: Domain, Support, DesignSystem, Analytics, Networking,
                Persistence, CookActivity, Intelligence, Feature{Feed,Categories,Search,
                RecipeDetail,Saved,Profile}, IntegrationTests
AppTests/ UITests/
backend/        two Cloudflare Workers (push, Sign in with Apple revoke)
specs/          constitution, spec, plan, tasks, clarifications
Marketing/      App Store, TestFlight and release docs
```

## Known limits

- Recipes and articles come from the website, so their text is English.
- Spanish covers only the strings in the `DODFeatureFeed` and `DODFeatureRecipeDetail` catalogs.
- Only saved recipes and collections sync through iCloud. The journal, Shopping List and profile stay on the device.
- Inline videos do not play offline.
- Heat Coach's weather auto-fill uses WeatherKit, but `App/DODApp.entitlements` has no WeatherKit entitlement, so expect it not to work in signed builds.

## Specs

Built spec-first: [`specs/constitution.md`](specs/constitution.md), then [`spec.md`](specs/dod-ios-app/spec.md), [`plan.md`](specs/dod-ios-app/plan.md), [`tasks.md`](specs/dod-ios-app/tasks.md) and [`clarifications.md`](specs/dod-ios-app/clarifications.md).
