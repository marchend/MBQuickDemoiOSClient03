import XCTest
@testable import MBQuickDemoiOSClient03

/// `LoginView`'s only behavioural surface added by `MBQD3-22`:
/// `onSignIn` fires exactly once per Sign in tap. Like `LandingViewTests`
/// and `RootViewTests`, this project takes no view-inspection/snapshot
/// dependency, so the tap itself isn't driven through the real button —
/// `handleSignInTap()` is the named method `body` wires as that button's
/// action, so calling it directly exercises precisely what a tap invokes.
@MainActor
final class LoginViewTests: XCTestCase {
    func test_handleSignInTap_invokesOnSignIn_exactlyOnce() {
        var callCount = 0
        let view = LoginView(onSignIn: { callCount += 1 })

        view.handleSignInTap()

        XCTAssertEqual(callCount, 1)
    }

    func test_onSignIn_defaultsToANoOp_soPlainLoginViewStillCompiles() {
        // No closure supplied — must not crash, mirroring the `#Preview`
        // and the `Tests/MBQuickDemoiOSClient03Tests.swift` smoke test.
        let view = LoginView()

        view.handleSignInTap()
    }
}
