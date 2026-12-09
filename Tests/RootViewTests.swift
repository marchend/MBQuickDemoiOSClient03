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

    /// The return-to-Login hop `LandingScreen` fires for both
    /// session-ending paths (a `401` on load, a `Log out` tap).
    func test_signOut_flipsIsSignedInBackToFalse() {
        let state = RootViewState()
        state.signIn()

        state.signOut()

        XCTAssertFalse(state.isSignedIn)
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
    /// for the same reason `destination(isSignedIn:)` was — so a
    /// regression that starts pre-filling the production Login branch
    /// fails here rather than silently passing.
    ///
    /// The factory must always fall back to `LoginViewModel`'s empty
    /// default (empty fields, disabled button, progressive validation
    /// hint) — never shipping a pre-filled credential.
    func test_makeLoginViewModel_returnsTheEmptyDefault() {
        let viewModel = RootView.makeLoginViewModel(
            bankService: StubBankService(
                signInResult: .failure(BankServiceError.transportFailure(message: "unused"))
            ),
            sessionStore: SessionStore()
        )

        XCTAssertTrue(viewModel.username.isEmpty)
        XCTAssertTrue(viewModel.password.isEmpty)
        XCTAssertFalse(viewModel.isSignInEnabled)
    }

    func test_destination_whenSignedOut_isLogin() {
        guard case .login = RootView.destination(isSignedIn: false) else {
            return XCTFail("Expected .login while signed out")
        }
    }

    /// The signed-in branch no longer carries an in-memory sample
    /// payload: Landing's content comes from a real `GET /api/home`
    /// performed by the view model `makeLandingViewModel` builds
    /// (MBQD3-9), so `Destination.landing` has nothing to hand down.
    func test_destination_whenSignedIn_isLanding() {
        guard case .landing = RootView.destination(isSignedIn: true) else {
            return XCTFail("Expected .landing once signed in")
        }
    }

    /// Pins the factory the `.landing` branch of `body` calls: the
    /// Landing screen starts on the spinner and is handed the root's own
    /// `SessionStore`, so it fetches with the token a real sign-in just
    /// wrote rather than with a store of its own.
    func test_makeLandingViewModel_startsLoading_andFetchesWithTheRootSessionToken() async {
        let service = StubBankService(
            loadHomeResult: .success(
                ApiHomeGet200Response(
                    customer: Customer(
                        customerId: "cust-1002",
                        firstName: "Bankuser",
                        lastName: "One",
                        phoneNumber: "+1-647-555-0198",
                        authProvider: "Okta"
                    ),
                    accounts: [],
                    recentTransactions: []
                )
            )
        )
        let sessionStore = SessionStore()
        sessionStore.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")

        let viewModel = RootView.makeLandingViewModel(
            bankService: service,
            sessionStore: sessionStore
        )

        guard case .loading = viewModel.state else {
            return XCTFail("Expected the Landing screen to start on the spinner, got \(viewModel.state)")
        }

        await viewModel.load()

        XCTAssertEqual(service.loadHomeCalls, ["mock-token-cust-1002"])
    }
}
