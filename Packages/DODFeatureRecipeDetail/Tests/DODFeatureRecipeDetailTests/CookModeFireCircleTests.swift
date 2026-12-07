import DODSupport
import Testing

@testable import DODFeatureRecipeDetail

/// DUT-1001 — Cook Mode mirrors its timers onto a joined Fire Circle and leaves the circle when Cook Mode ends.
@MainActor
@Suite("CookModeViewModel Fire Circle") struct CookModeFireCircleTests {

    private func joined(_ transport: FakeFireCircleTransport) -> FireCircleSession {
        let session = FireCircleSession(transport: transport, localPeerID: "me", cookName: "Ned")
        session.join()
        return session
    }

    @Test func timerStartAndTicksReachTheCircle() {
        let transport = FakeFireCircleTransport()
        let vm = CookModeViewModelTests.makeViewModel(stepCount: 3)
        vm.fireCircle = joined(transport)
        vm.startTimerLiveActivity(stepText: "Sear", totalSeconds: 60)
        vm.updateTimerLiveActivity(remainingSeconds: 30, stepText: "Sear", isPaused: false)
        #expect(transport.broadcasts.map(\.remainingSeconds) == [60, 30])
        #expect(transport.broadcasts.allSatisfy { $0.cookName == "Ned" && $0.stepText == "Sear" })
    }

    @Test func ticksBeforeAnyTimerStartSendNothing() {
        let transport = FakeFireCircleTransport()
        let vm = CookModeViewModelTests.makeViewModel(stepCount: 3)
        vm.fireCircle = joined(transport)
        vm.updateTimerLiveActivity(remainingSeconds: 30, stepText: "Sear", isPaused: false)
        #expect(transport.broadcasts.isEmpty)
    }

    @Test func endingCookModeLeavesTheCircle() {
        let transport = FakeFireCircleTransport()
        let vm = CookModeViewModelTests.makeViewModel(stepCount: 3)
        vm.beginCookMode()
        vm.fireCircle = joined(transport)
        vm.endCookMode()
        #expect(!transport.isRunning)
        #expect(vm.fireCircle == nil)
    }
}
