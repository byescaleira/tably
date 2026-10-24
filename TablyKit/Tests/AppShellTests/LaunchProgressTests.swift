import Testing

@testable import AppShell

@MainActor
struct LaunchProgressTests {
    @Test func completesWhenEveryStepFinishes() {
        let launch = LaunchProgress()
        #expect(launch.fraction == 0)
        launch.finish(.database)
        launch.finish(.session)
        #expect(launch.fraction == 2.0 / 3.0)
        #expect(!launch.isComplete)
        launch.finish(.library)
        #expect(launch.isComplete)
        launch.dismiss()
        #expect(launch.isDismissed)
    }
}
