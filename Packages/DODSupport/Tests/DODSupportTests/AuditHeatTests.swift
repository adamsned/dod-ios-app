import Testing

@testable import DODSupport

@Suite struct AuditHeatTests {
    @Test func saucepanIsNotASauce() {
        #expect(RecipeHeatProfile.inferTask(title: "Cobbler", instructions: ["Melt butter in a saucepan"]) == .bake)
        #expect(RecipeHeatProfile.inferTask(title: "Ribs", instructions: ["Add sauces and keep simmering"]) == .simmer)
    }

    @Test func cupsAreNotCelsius() {
        #expect(TemperatureConverter.fahrenheitValues(in: "Add 2 c. broth and 1 c milk").isEmpty)
        #expect(TemperatureConverter.fahrenheitValues(in: "Bake at 180 c") == [355])
    }
}
