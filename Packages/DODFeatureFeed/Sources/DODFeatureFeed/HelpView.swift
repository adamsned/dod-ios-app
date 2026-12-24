import DODDesignSystem
import SwiftUI

/// Settings ▸ Help (DUT-3316). Every line describes current behavior: change it with the feature.
struct HelpView: View {

    struct Topic: Identifiable {
        let title: String
        let lines: [String]
        var id: String { title }
    }

    static let topics: [Topic] = [
        Topic(
            title: "Cook Mode and Timers",
            lines: [
                "Open a recipe and tap Cook Mode to cook one step at a time. Swipe to move between steps, or play the voice to hear them.",
                "Steps with a cook time offer a timer. Timers keep running while you read other steps.",
                "To be alerted when you have left the app, turn notifications on in Settings.",
                "Auto-Advance When Timer Ends, in Settings, moves to the next step for you. Tap Undo right away to stay.",
            ]
        ),
        Topic(
            title: "Coals",
            lines: [
                "In Cooking Tools, open Heat Coach and choose your oven size and cooking style. It shows how many coals go on the lid and underneath.",
                "Add the weather, wind, and elevation to adjust the count and see when to replenish.",
                "Treat the number as a starting point, and trust what you see and smell.",
            ]
        ),
        Topic(
            title: "Shopping List",
            lines: [
                "Find it in Cooking Tools. Add a recipe's ingredients from the recipe, build a list from saved recipes, or type an item.",
                "Clear Checked and Clear List ask first. Cleared items cannot be undone.",
                "You can check items off in the Shopping List widget, and ask Siri to add an item or read your list.",
            ]
        ),
        Topic(
            title: "Cooking Journal",
            lines: [
                "When you finish in Cook Mode, tap Add to Cooking Journal. Read and edit your cooks in Cooking Tools.",
                "To delete one, touch and hold it, or open it and tap Delete This Cook. You are asked first.",
                "Clear History deletes every cook and photo, after asking.",
            ]
        ),
        Topic(
            title: "Collections",
            lines: [
                "On the Saved tab, tap New Collection. Touch and hold a recipe's save button to add it to a collection.",
                "Touch and hold a collection to rename or delete it. Deleting a collection keeps your saved recipes.",
            ]
        ),
        Topic(
            title: "Sign Out and Delete Profile",
            lines: [
                "Both are in your profile. Each removes your name and email, your Cooking Journal and its photos, recent searches, and your blocked and hidden comments.",
                "Saved recipes, collections, and your shopping list stay on this device.",
                "Delete Profile also ends the app's sign-in access to your account.",
                "Neither removes comments or ratings you already posted.",
            ]
        ),
    ]

    var body: some View {
        List {
            ForEach(Self.topics) { topic in
                Section {
                    ForEach(topic.lines, id: \.self) { line in
                        Text(line)
                            .dodFont(DODType.body)
                            .foregroundStyle(DODColor.label)
                    }
                } header: {
                    Text(topic.title)
                        .dodFont(DODType.heading)
                        .foregroundStyle(DODColor.label)
                        .textCase(nil)
                }
                .listRowBackground(DODColor.surfaceElevated)
            }
        }
        .scrollContentBackground(.hidden)
        .background(DODColor.surface)
        .navigationTitle("Help")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .accessibilityIdentifier("settings-help")
    }
}
