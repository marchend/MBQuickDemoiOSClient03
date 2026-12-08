import XCTest
@testable import MBQuickDemoiOSClient03

/// `LoginView`'s behavioural surface (MBQD3-7): `handleSignInTap()` is the
/// named method `body` wires as the Sign in button's action — like
/// `LandingViewTests` and `RootViewTests`, this project takes no
/// view-inspection/snapshot dependency, so calling it directly exercises
/// precisely what a tap invokes. It now kicks off `viewModel.signIn()`
/// (real validation + networking), so these tests drive it through a
/// stubbed `BankServiceProtocol` and await the returned `Task` rather than
/// asserting synchronously.
@MainActor
final class LoginViewTests: XCTestCase {
    func test_handleSignInTap_withValidCredentials_invokesOnSignInExactlyOnce() async {
        let service = StubBankService(
            signInResult: .success(
                ApiLoginPost200Response(token: "tok-123", customerId: "c-1", firstName: "Ada")
            )
        )
        let viewModel = LoginViewModel(
            username: "bankuser.one@acmebank.com",
            password: "Password123",
            bankService: service,
            sessionStore: SessionStore()
        )
        var callCount = 0
        let view = LoginView(viewModel: viewModel, onSignIn: { callCount += 1 })

        await view.handleSignInTap().value

        XCTAssertEqual(callCount, 1)
    }

    /// Pins AC1: with both fields empty, tapping Sign in must not reach
    /// the service or fire navigation — the button is disabled, but this
    /// also guards against a future change accidentally wiring the tap
    /// straight to `onSignIn` again.
    func test_handleSignInTap_withEmptyFields_doesNotInvokeOnSignIn() async {
        var callCount = 0
        let view = LoginView(onSignIn: { callCount += 1 })

        await view.handleSignInTap().value

        XCTAssertEqual(callCount, 0)
    }

    /// Pins exactly what is observable and no more: with no closure
    /// supplied, `onSignIn` defaults to a no-op, so tapping Sign in on a
    /// bare `LoginView()` (as the `#Preview` and the
    /// `Tests/MBQuickDemoiOSClient03Tests.swift` smoke test construct it)
    /// returns normally instead of trapping on a missing handler.
    func test_handleSignInTap_withTheDefaultOnSignIn_returnsWithoutTrapping() async {
        let view = LoginView()
        var tapReturned = false

        await view.handleSignInTap().value
        tapReturned = true

        XCTAssertTrue(tapReturned)
    }
}
