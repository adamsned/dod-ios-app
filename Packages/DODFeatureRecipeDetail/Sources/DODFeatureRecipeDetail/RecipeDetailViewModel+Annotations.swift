import DODPersistence
import Foundation

/// Per-recipe handwritten-annotation load/save seam (iPad + Apple Pencil, v2).
///
/// Keys on `listItem.id` — the WordPress post id — which is always available
/// (unlike `recipe`, which is `nil` until the detail load resolves), so an
/// annotation saved for a recipe reliably reloads on the next visit. The
/// drawing crosses as Foundation-only ``RecipeAnnotationRecord`` bytes; the
/// `PKDrawing` ⇄ `Data` conversion is the view layer's job (iOS-guarded).
extension RecipeDetailViewModel {

    /// The recipe id used to key annotation persistence.
    var annotationRecipeID: Int { listItem.id }

    /// Load this recipe's saved annotation, or `nil` if none exists.
    func loadAnnotation() async -> RecipeAnnotationRecord? {
        await dependencies.loadRecipeAnnotation(recipeID: annotationRecipeID)
    }

    /// Persist this recipe's annotation. The drawing UI never blocks on I/O, but
    /// a failed write (for example storage full) surfaces as a snackbar.
    func saveAnnotation(_ record: RecipeAnnotationRecord) async {
        let saved = await dependencies.saveRecipeAnnotation(record, recipeID: annotationRecipeID)
        if !saved {
            snackbarMessage = "Couldn't save your drawing. Free up space and try again."
        }
    }
}
