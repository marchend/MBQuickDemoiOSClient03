import XCTest
@testable import MBQuickDemoiOSClient03

/// `RootView` is the composition-root fix for `MBQD3-22`: a plain switch
/// on an in-memory `RootViewState` flag (not `@State`, not a
/// `NavigationStack` push), so that tapping Sign in on `LoginView` makes
/// `LandingView` — built from the in-memory §5.2 sample payload —
/// actually reachable at runtime.
///
/// This project takes no snapshot/inspection dependency, so `body`'s
/// opaque return type isn't directly observable. What IS observable is
/// asserted here: `RootViewState.signIn()` flips the flag, and
/// `RootView.destination(isSignedIn:)` — the pure function `body`
/// switches over — returns `.login` / `.landing(sample)` for each value of
/// that flag. `RootView` itself is never constructed: its `@StateObject`
/// storage is only meaningful inside a live SwiftUI view graph.
@MainActor
final class RootViewTests: XCTestCase {
    func test_rootViewState_startsSignedOut() {
        let state = RootViewState()

        XCTAssertFalse(state.isSignedIn)
    }

    func test_signIn_flipsIsSignedInToTrue() {
        let state = RootViewState()

        state.signIn()

        XCTAssertTrue(state.isSignedIn)
    }

    /// `body` hands `LoginView(onSignIn:)` the root state's own
    /// `signIn` — invoking the Sign in action through a `LoginView` built
    /// the same way (with a stubbed service behind the view model) pins
    /// that a real, successful sign-in reaches that state and not some
    /// other no-op.
    func test_loginViewSignInTap_signsTheRootStateIn() async {
        let state = RootViewState()
        let service = StubBankService(
            signInResult: .success(
                ApiLoginPost200Response(token: "mock-token-cust-1002", customerId: "c-1", firstName: "Ada")
            )
        )
        let viewModel = LoginViewModel(
            username: "bankuser.one@acmebank.com",
            password: "Password123",
            bankService: service,
            sessionStore: SessionStore()
        )
        let loginView = LoginView(viewModel: viewModel, onSignIn: state.signIn)

        await loginView.handleSignInTap().value

        XCTAssertTrue(state.isSignedIn)
    }

    /// Pins `RootView.makeLoginViewModel(bankService:sessionStore:)` —
    /// the factory the `.login` branch of `body` actually calls, extracted
    /// for the same reason `destination(isSignedIn:)` was — so removing
    /// the pre-fill from the production path fails here rather than
    /// silently passing.
    ///
    /// Debug: the one-tap probe reaches Landing with a single tap on Sign
    /// in, which only fires a request if the button is already enabled on
    /// launch, so the returned view model must carry the Mock Backend's
    /// one hard-coded demo customer
    /// (`contracts/acme-mock-backend-api-v1.openapi.yaml`'s request
    /// example) and report `isSignInEnabled`.
    ///
    /// Release: that pre-fill is scaffolding, not shipped behaviour — the
    /// factory must fall back to `LoginViewModel`'s empty default so no
    /// password literal reaches a Release binary.
    ///
    /// This assertion is paired with `RootView`'s
    /// `SCAFFOLDING(UNTRACKED)` block, NOT with product behaviour:
    /// whoever removes the demo credentials deletes the Debug half of
    /// this test in the same change. (The removing ticket is unconfirmed
    /// — `MBQD3-23` is already assigned to retiring the superseded
    /// `Generated/acme-mock-backend-api-v1/` tree; see the source tag.)
    func test_makeLoginViewModel_matchesTheConfigurationsPreFillPolicy() {
        let viewModel = RootView.makeLoginViewModel(
            bankService: StubBankService(
                signInResult: .failure(BankServiceError.transportFailure(message: "unused"))
            ),
            sessionStore: SessionStore()
        )

        #if DEBUG
        XCTAssertEqual(viewModel.username, "bankuser.one@acmebank.com")
        XCTAssertEqual(viewModel.password, "Password123")
        XCTAssertTrue(viewModel.isSignInEnabled)
        #else
        XCTAssertTrue(viewModel.username.isEmpty)
        XCTAssertTrue(viewModel.password.isEmpty)
        XCTAssertFalse(viewModel.isSignInEnabled)
        #endif
    }

    func test_destination_whenSignedOut_isLogin() {
        guard case .login = RootView.destination(isSignedIn: false) else {
            return XCTFail("Expected .login while signed out")
        }
    }

    func test_destination_whenSignedIn_isLandingBuiltFromTheSampleData() {
        guard case .landing(let content) = RootView.destination(isSignedIn: true) else {
            return XCTFail("Expected .landing once signed in")
        }

        // Compared field-by-field since `LandingContent` carries no
        // `Equatable` conformance.
        XCTAssertEqual(content.customer, LandingSampleData.sample.customer)
        XCTAssertEqual(content.accounts, LandingSampleData.sample.accounts)
        XCTAssertEqual(content.transactions, LandingSampleData.sample.transactions)
    }
}
