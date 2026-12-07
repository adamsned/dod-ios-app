import DODSupport
import Testing

@testable import DODFeatureRecipeDetail

/// DUT-2946 — the merged Cook Mode coach card + Rescue sheet copy/logic.
@Suite("Cook Mode coach tip + rescue sheet (DUT-2946)")
struct CookModeCoachTipTests {

    private static func hasDash(_ text: String) -> Bool {
        text.contains("\u{2014}") || text.contains("\u{2013}")
    }

    private static let heatNote = TrainingWheels.note(forStepText: "Arrange the coals.", isFirstCookEver: true)
    private static let donenessNote = TrainingWheels.note(forStepText: "Bake until golden.", isFirstCookEver: true)

    @Test func nilWhenNoNudgeAndNoNote() {
        #expect(CookModeCoachTip.make(nudge: nil, trainingWheels: nil) == nil)
        #expect(CookModeCoachTip.make(nudge: "", trainingWheels: nil) == nil)
    }

    @Test func nudgeAloneIsTheHeadline() {
        let tip = CookModeCoachTip.make(nudge: "You've got this.", trainingWheels: nil)
        #expect(tip == CookModeCoachTip(headline: "You've got this.", detail: nil))
    }

    @Test func trainingWheelsNoteWinsOverNudge() throws {
        let note = try #require(Self.heatNote)
        let tip = CookModeCoachTip.make(nudge: "You've got this.", trainingWheels: note)
        #expect(tip?.headline == note.reassurance)
        #expect(tip?.detail == note.checkpoint)
    }

    @Test func trainingWheelsCopyHasNoDashes() throws {
        for note in [try #require(Self.heatNote), try #require(Self.donenessNote)] {
            #expect(!Self.hasDash(note.reassurance), "dash in: \(note.reassurance)")
            #expect(!Self.hasDash(note.checkpoint), "dash in: \(note.checkpoint)")
        }
    }

    @Test func rescueSheetCopyIsShortAndDashFree() {
        #expect(CookModeRescueSheet.navigationTitle == "Cast-Iron Rescue")
        #expect(!Self.hasDash(CookModeRescueSheet.navigationTitle))
        #expect(!Self.hasDash(CookModeRescueSheet.footerText))
    }

    @Test func rescueAccordionTogglesOneProblemAtATime() {
        #expect(CookModeRescueSheet.toggled(nil, tapping: .sticking) == .sticking)
        #expect(CookModeRescueSheet.toggled(.sticking, tapping: .sticking) == nil)
        #expect(CookModeRescueSheet.toggled(.sticking, tapping: .flareUp) == .flareUp)
    }
}
