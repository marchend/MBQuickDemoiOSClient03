import XCTest
@testable import MBQuickDemoiOSClient03

/// `LandingScreen` is the binding MBQD3-9 was missing: the wrapper that
/// drives `LandingView` from `LandingViewModel`'s state machine and
/// routes a dead session back to Login.
///
/// This project takes no snapshot/inspection dependency, so `body` is
/// not observable here. What IS asserted is everything `body` is a thin
/// switch over: the pure `screen(for:)` mapping it renders, and the
/// named actions it wires to `.task`, the `Retry` button and the
/// `Log out` bar.
@MainActor
final class LandingScreenTests: XCTestCase {
    // MARK: - State -> rendered branch

    func test_screen_whileLoading_isTheSpinnerBranch() {
        guard case .loading = LandingScreen.screen(for: .loading) else {
            return XCTFail("expected the spinner branch while loading")
        }
    }

    func test_screen_whenLoaded_handsTheContentStraightToLandingView() {
        let content = LandingSampleData.sample

        guard case .content(let rendered) = LandingScreen.screen(for: .loaded(content)) else {
            return XCTFail("expected the content branch once loaded")
        }

        // Compared field-by-field since `LandingContent` carries no
        // `Equatable` conformance.
        XCTAssertEqual(rendered.customer, content.customer)
        XCTAssertEqual(rendered.accounts, content.accounts)
        XCTAssertEqual(rendered.transactions, content.transactions)
    }

    /// The failure branch renders the view model's pinned copy, not a
    /// second string invented by the view.
    func test_screen_whenFailed_isTheRetryBranch_withThePinnedCopy() {
        guard case .failure(let message) = LandingScreen.screen(for: .failed) else {
            return XCTFail("expected the failure branch")
        }

        XCTAssertEqual(message, LandingViewModel.unableToLoadMessage)
        XCTAssertEqual(message, "Unable to load your accounts.")
    }

    func test_screen_whenUnauthorized_isTheSignedOutBranch() {
        guard case .signedOut = LandingScreen.screen(for: .unauthorized) else {
            return XCTFail("expected the signed-out branch")
        }
    }

    // MARK: - load() (what `.task` runs on first appearance)

    func test_load_onSuccess_leavesTheScreenOnContent_andDoesNotReturnToLogin() async {
        let service = StubBankService(loadHomeResult: .success(Self.homeResponse))
        let sessionStore = SessionStore()
        sessionStore.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")
        let viewModel = LandingViewModel(bankService: service, sessionStore: sessionStore)
        var signedOutCount = 0
        let screen = LandingScreen(viewModel: viewModel) { signedOutCount += 1 }

        await screen.load()

        XCTAssertEqual(service.loadHomeCalls, ["mock-token-cust-1002"])
        XCTAssertEqual(signedOutCount, 0, "a successful load must not bounce the customer to Login")
        guard case .content = LandingScreen.screen(for: viewModel.state) else {
            return XCTFail("expected the content branch, got \(viewModel.state)")
        }
    }

    /// AC: a `401` returns to Login with the session discarded.
    func test_load_on401_clearsTheSession_andReturnsToLogin() async {
        let service = StubBankService(loadHomeResult: .failure(BankServiceError.unauthorized))
        let sessionStore = SessionStore()
        sessionStore.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")
        let viewModel = LandingViewModel(bankService: service, sessionStore: sessionStore)
        var signedOutCount = 0
        let screen = LandingScreen(viewModel: viewModel) { signedOutCount += 1 }

        await screen.load()

        XCTAssertEqual(signedOutCount, 1, "a 401 must route back to Login")
        XCTAssertNil(sessionStore.token)
    }

    /// AC: any other failure stays on Landing with `Retry` — it must not
    /// sign the customer out.
    func test_load_onTransportFailure_staysOnTheRetryBranch() async {
        let service = StubBankService(
            loadHomeResult: .failure(BankServiceError.transportFailure(message: "offline"))
        )
        let sessionStore = SessionStore()
        sessionStore.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")
        let viewModel = LandingViewModel(bankService: service, sessionStore: sessionStore)
        var signedOutCount = 0
        let screen = LandingScreen(viewModel: viewModel) { signedOutCount += 1 }

        await screen.load()

        XCTAssertEqual(signedOutCount, 0, "a transport failure is not a session problem")
        guard case .failure = LandingScreen.screen(for: viewModel.state) else {
            return XCTFail("expected the failure branch, got \(viewModel.state)")
        }
    }

    // MARK: - Retry button

    func test_handleRetryTap_refetches_andCanRecover() async {
        let service = StubBankService(
            loadHomeResult: .failure(BankServiceError.transportFailure(message: "offline"))
        )
        let sessionStore = SessionStore()
        sessionStore.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")
        let viewModel = LandingViewModel(bankService: service, sessionStore: sessionStore)
        let screen = LandingScreen(viewModel: viewModel)

        await screen.load()
        service.loadHomeResult = .success(Self.homeResponse)

        await screen.handleRetryTap().value

        XCTAssertEqual(service.loadHomeCalls.count, 2, "Retry must re-issue GET /api/home exactly once more")
        guard case .content = LandingScreen.screen(for: viewModel.state) else {
            return XCTFail("expected the content branch after a successful retry, got \(viewModel.state)")
        }
    }

    // MARK: - Log out bar

    /// AC: `Log out` discards the in-memory session and returns to
    /// Login.
    func test_handleLogOutTap_clearsTheSession_andReturnsToLogin() {
        let sessionStore = SessionStore()
        sessionStore.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")
        let viewModel = LandingViewModel(bankService: StubBankService(), sessionStore: sessionStore)
        var signedOutCount = 0
        let screen = LandingScreen(viewModel: viewModel) { signedOutCount += 1 }

        screen.handleLogOutTap()

        XCTAssertNil(sessionStore.token)
        XCTAssertFalse(sessionStore.isSignedIn)
        XCTAssertEqual(signedOutCount, 1)
    }

    /// The bar `LandingView` pins to the bottom runs the closure it is
    /// handed — without this, `handleLogOutTap` could be correct and
    /// still unreachable from the screen.
    func test_landingViewLogOutBar_runsTheActionItWasHanded() {
        var tapped = 0
        let view = LandingView(content: LandingSampleData.sample) { tapped += 1 }

        view.onLogOut()

        XCTAssertEqual(tapped, 1)
    }

    private static let homeResponse = ApiHomeGet200Response(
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
}
