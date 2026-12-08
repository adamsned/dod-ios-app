# Localization

UI chrome (labels, buttons, headings and accessibility text) is localized with String Catalogs.
English is the development language and Spanish (`es`) is the first second language.

## 1. Catalogs

Each package owns its strings in `Sources/<Pkg>/Resources/Localizable.xcstrings`.
These packages have a catalog today:

- `Packages/DODFeatureFeed`
- `Packages/DODFeatureRecipeDetail`

When you add the first catalog to another package, also update its `Package.swift`:
set `defaultLocalization: "en"` and add `resources: [.process("Resources")]` to the library target.

## 2. Writing strings in code

Views must name the package bundle:

    Text("Related Recipes", bundle: .module)

Strings that are not views use `String(localized:bundle:)`:

    String(localized: "Related Recipes", bundle: .module)

Without `bundle: .module` the lookup goes to the app bundle and the package translation is not found.

## 3. Adding a language

Open each catalog in Xcode, click the + button, pick the language and translate every entry.
No Swift code changes are needed.

## 4. Pseudolocalization

Edit the scheme (Run, then Options), set App Language (the application language) to
Accented Pseudolanguage, run the app and check every screen for truncated or clipped text.
Any text that stays unaccented is not coming from a catalog.

## 5. What stays in English

Recipe article bodies stay English, since they come from WordPress.

## 6. Before opening a PR

Run the lint test in the package you changed:

    cd Packages/<Pkg> && swift test --filter UnlocalizedTextLintTests

The test currently lives in `DODFeatureFeed`. It fails on a `Text("...")` literal without `bundle:`
in the files listed in its `converted` array, so add each file there once its strings are converted.
