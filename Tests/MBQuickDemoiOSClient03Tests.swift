import XCTest
@testable import MBQuickDemoiOSClient03

final class MBQuickDemoiOSClient03Tests: XCTestCase {
    /// Bootstrap proof-of-life: test target compiles + links against the
    /// app module. Real behavior tests (Login/Landing view models, stubbed
    /// BankService) belong in feature stories.
    ///
    /// SCAFFOLDING(MBQD3-6): pins the placeholder `RootView` only. It is
    /// deleted by the same story that deletes `Sources/App/RootView.swift`,
    /// so it never becomes the reason the scaffold "can't" be removed.
    func test_rootView_initializes() {
        _ = RootView()
    }
}
