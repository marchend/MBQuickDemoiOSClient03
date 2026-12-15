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

    /// `hasSignedInBefore` is what stops a launch-option prefill from
    /// being re-applied to the Login screen a `Log out` or a `401`
    /// returns to, so it must survive the sign-out.
    func test_hasSignedInBefore_isFalseUntilASignIn_andStaysTrueAfterSignOut() {
        let state = RootViewState()
        XCTAssertFalse(state.hasSignedInBefore)

        state.signIn()
        XCTAssertTrue(state.hasSignedInBefore)

        state.signOut()
        XCTAssertTrue(state.hasSignedInBefore)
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

    /// Pins `RootView.makeLoginViewModel(bankService:sessionStore:prefill:)`
    /// — the factory the `.login` branch of `body` actually calls,
    /// extracted for the same reason `destination(isSignedIn:)` was — so
    /// a regression that starts pre-filling the production Login branch
    /// from anything other than an explicit launch option fails here
    /// rather than silently passing.
    ///
    /// With no prefill — every build a customer runs — the factory must
    /// fall back to `LoginViewModel`'s empty default (empty fields,
    /// disabled button, progressive validation hint): no credential is
    /// ever compiled in.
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

    // MARK: - Launch-option prefill (a kept test affordance)

    /// The three cases below assert the *presence* of the launch-option
    /// hook, so they go with it — and the hook is now kept deliberately
    /// rather than pending removal: see the doc comment on
    /// `Sources/App/LaunchOptions.swift` and "Outstanding scaffolding
    /// after MBQD3-10" in `docs/verification-status.md`. The two that
    /// outlive it regardless are
    /// `test_makeLoginViewModel_returnsTheEmptyDefault` and
    /// `test_loginPrefill_afterASignIn_isNil_soTheReturnToLoginIsEmpty`,
    /// which pin the empty Login form the brief actually requires.

    /// The keyboard substitute: handed launch-option credentials, the
    /// production Login branch comes up with both fields filled and the
    /// Sign in button enabled, so a driver that can only tap can reach
    /// the real `POST /api/login`. The credentials come from the launch
    /// options, never from source.
    func test_makeLoginViewModel_withLaunchPrefill_fillsBothFields_andEnablesSignIn() {
        let viewModel = RootView.makeLoginViewModel(
            bankService: StubBankService(
                signInResult: .failure(BankServiceError.transportFailure(message: "unused"))
            ),
            sessionStore: SessionStore(),
            prefill: LaunchOptions.Credentials(
                username: "bankuser.one@acmebank.com",
                password: "Password123"
            )
        )

        XCTAssertEqual(viewModel.username, "bankuser.one@acmebank.com")
        XCTAssertEqual(viewModel.password, "Password123")
        XCTAssertTrue(viewModel.isSignInEnabled)
        XCTAssertNil(viewModel.displayMessage, "a fully prefilled form shows neither the hint nor an error")
    }

    func test_loginPrefill_onTheFirstLoginScreen_isTheLaunchOptionCredentials() {
        let launchOptions = LaunchOptions(
            arguments: ["/path/to/app", "-prefillUsername", "bankuser.one@acmebank.com", "-prefillPassword", "Password123"],
            environment: [:]
        )

        XCTAssertEqual(
            RootView.loginPrefill(launchOptions: launchOptions, hasSignedInBefore: false),
            LaunchOptions.Credentials(username: "bankuser.one@acmebank.com", password: "Password123")
        )
    }

    /// AC: `Log out` (and a `401`) returns the customer to Login with
    /// both fields empty. The launch-option prefill fills the FIRST
    /// Login screen only, so even a driver-launched build shows the
    /// genuinely empty form after a session ends.
    func test_loginPrefill_afterASignIn_isNil_soTheReturnToLoginIsEmpty() {
        let launchOptions = LaunchOptions(
            arguments: ["/path/to/app", "-prefillUsername", "bankuser.one@acmebank.com", "-prefillPassword", "Password123"],
            environment: [:]
        )

        XCTAssertNil(RootView.loginPrefill(launchOptions: launchOptions, hasSignedInBefore: true))
    }

    /// Without launch options there is nothing to prefill with, before
    /// or after a sign-in.
    func test_loginPrefill_withoutLaunchOptions_isAlwaysNil() {
        let launchOptions = LaunchOptions(arguments: ["/path/to/app"], environment: [:])

        XCTAssertNil(RootView.loginPrefill(launchOptions: launchOptions, hasSignedInBefore: false))
        XCTAssertNil(RootView.loginPrefill(launchOptions: launchOptions, hasSignedInBefore: true))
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
