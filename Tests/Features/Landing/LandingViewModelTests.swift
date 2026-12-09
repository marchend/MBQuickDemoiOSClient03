import XCTest
@testable import MBQuickDemoiOSClient03

/// `LandingViewModel` owns the Landing screen's data-loading and
/// session-exit behaviour (MBQD3-9): the four-state machine driving what
/// the screen renders, the single-flight `load()`/`retry()` call, and the
/// two session-exit paths (`401` and `Log out`).
@MainActor
final class LandingViewModelTests: XCTestCase {
    // MARK: - Initial state

    /// The screen shows a spinner from first appearance, before `load()`
    /// has ever been called.
    func test_initialState_isLoading() {
        let viewModel = LandingViewModel(bankService: StubBankService(), sessionStore: SessionStore())

        guard case .loading = viewModel.state else {
            return XCTFail("expected .loading, got \(viewModel.state)")
        }
    }

    // MARK: - load() with no session token

    /// A `load()` with nothing to call the service with (already signed
    /// out) goes straight to `.unauthorized` without touching the
    /// service \u2014 there is no token to clear in this case.
    func test_load_withNoSessionToken_setsUnauthorized_andDoesNotCallTheService() async {
        let service = StubBankService()
        let sessionStore = SessionStore()
        let viewModel = LandingViewModel(bankService: service, sessionStore: sessionStore)

        await viewModel.load()

        guard case .unauthorized = viewModel.state else {
            return XCTFail("expected .unauthorized, got \(viewModel.state)")
        }
        XCTAssertTrue(service.loadHomeCalls.isEmpty)
    }

    // MARK: - load() success (AC: loaded passthrough + service order)

    /// A successful `200` passes the decoded values through unmodified
    /// and in the exact order the service returned them \u2014 no
    /// client-side sort, no field renaming beyond the documented
    /// wire-name -> display-name mapping.
    func test_load_onSuccess_setsLoadedState_withValuesPassedThroughInServiceOrder() async {
        let response = ApiHomeGet200Response(
            customer: Customer(
                customerId: "cust-1002",
                firstName: "Bankuser",
                lastName: "One",
                phoneNumber: "+1-647-555-0198",
                authProvider: "Okta"
            ),
            accounts: [
                Account(
                    accountId: "acct-11",
                    name: "Everyday Chequing",
                    type: .chequing,
                    maskedNumber: "3310",
                    balance: 1542.88,
                    currency: "CAD"
                ),
                Account(
                    accountId: "acct-13",
                    name: "Cashback Mastercard",
                    type: .credit,
                    maskedNumber: "4490",
                    balance: -243.10,
                    availableCredit: 4756.90
                )
            ],
            recentTransactions: [
                Transaction(transactionId: "txn-105", description: "Toronto Hydro", amount: -148.22, postedDate: Date(timeIntervalSince1970: 0)),
                Transaction(transactionId: "txn-104", description: "Payroll - Acme Corp", amount: 2750.00, postedDate: Date(timeIntervalSince1970: 86_400))
            ]
        )
        let service = StubBankService(loadHomeResult: .success(response))
        let sessionStore = SessionStore()
        sessionStore.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")
        let viewModel = LandingViewModel(bankService: service, sessionStore: sessionStore)

        await viewModel.load()

        guard case let .loaded(content) = viewModel.state else {
            return XCTFail("expected .loaded, got \(viewModel.state)")
        }
        XCTAssertEqual(content.customer.customerId, "cust-1002")
        XCTAssertEqual(content.customer.firstName, "Bankuser")
        XCTAssertEqual(content.customer.phone, "+1-647-555-0198")

        XCTAssertEqual(content.accounts.map(\.id), ["acct-11", "acct-13"])
        XCTAssertEqual(content.accounts.map(\.nickname), ["Everyday Chequing", "Cashback Mastercard"])
        XCTAssertEqual(content.accounts.map(\.type), ["CHEQUING", "CREDIT"])
        XCTAssertEqual(content.accounts.map(\.last4), ["3310", "4490"])
        XCTAssertEqual(content.accounts.map(\.balance), [1542.88, -243.10])
        XCTAssertEqual(content.accounts[0].currency, "CAD")
        XCTAssertNil(content.accounts[0].availableCredit)
        XCTAssertNil(content.accounts[1].currency)
        XCTAssertEqual(content.accounts[1].availableCredit, 4756.90)

        XCTAssertEqual(content.transactions.map(\.id), ["txn-105", "txn-104"])
        XCTAssertEqual(content.transactions.map(\.description), ["Toronto Hydro", "Payroll - Acme Corp"])
        XCTAssertEqual(content.transactions.map(\.amount), [-148.22, 2750.00])

        XCTAssertEqual(service.loadHomeCalls, ["mock-token-cust-1002"], "the stored token must be used as the bearer credential")
    }

    // MARK: - load() 401 (AC: unauthorized clears the session)

    func test_load_on401_setsUnauthorizedState_andClearsTheSession() async {
        let service = StubBankService(loadHomeResult: .failure(BankServiceError.unauthorized))
        let sessionStore = SessionStore()
        sessionStore.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")
        let viewModel = LandingViewModel(bankService: service, sessionStore: sessionStore)

        await viewModel.load()

        guard case .unauthorized = viewModel.state else {
            return XCTFail("expected .unauthorized, got \(viewModel.state)")
        }
        XCTAssertNil(sessionStore.token, "a 401 must clear the session token")
        XCTAssertFalse(sessionStore.isSignedIn)
    }

    // MARK: - load() other failure (AC: failed state)

    func test_load_onTransportFailure_setsFailedState_andDoesNotClearTheSession() async {
        let service = StubBankService(
            loadHomeResult: .failure(BankServiceError.transportFailure(message: "offline"))
        )
        let sessionStore = SessionStore()
        sessionStore.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")
        let viewModel = LandingViewModel(bankService: service, sessionStore: sessionStore)

        await viewModel.load()

        guard case .failed = viewModel.state else {
            return XCTFail("expected .failed, got \(viewModel.state)")
        }
        XCTAssertEqual(sessionStore.token, "mock-token-cust-1002", "a transport failure is not a session problem")
    }

    // MARK: - retry()

    /// `retry()` re-invokes `load()` exactly once more \u2014 the service is
    /// called a second time, and a failure can be recovered from once the
    /// service starts succeeding.
    func test_retry_reinvokesLoadExactlyOnceMore_andCanRecoverFromAFailure() async {
        let service = StubBankService(
            loadHomeResult: .failure(BankServiceError.transportFailure(message: "offline"))
        )
        let sessionStore = SessionStore()
        sessionStore.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")
        let viewModel = LandingViewModel(bankService: service, sessionStore: sessionStore)

        await viewModel.load()
        guard case .failed = viewModel.state else {
            return XCTFail("expected .failed after the first load, got \(viewModel.state)")
        }
        XCTAssertEqual(service.loadHomeCalls.count, 1)

        service.loadHomeResult = .success(
            ApiHomeGet200Response(
                customer: Customer(customerId: "cust-1002", firstName: "Bankuser", lastName: "One", phoneNumber: "+1-647-555-0198", authProvider: "Okta"),
                accounts: [],
                recentTransactions: []
            )
        )
        await viewModel.retry()

        guard case .loaded = viewModel.state else {
            return XCTFail("expected .loaded after retry, got \(viewModel.state)")
        }
        XCTAssertEqual(service.loadHomeCalls.count, 2, "retry() must call the service exactly once more")
    }

    // MARK: - Single-flight guard

    /// A `load()` fired while one is already in flight must not reach the
    /// service a second time. `GateKeptHomeService` holds its first
    /// `loadHome` call suspended until the test releases it.
    func test_concurrentLoadCalls_callTheServiceExactlyOnce() async {
        let service = GateKeptHomeService()
        let sessionStore = SessionStore()
        sessionStore.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")
        let viewModel = LandingViewModel(bankService: service, sessionStore: sessionStore)

        let firstCall = Task { await viewModel.load() }
        await service.waitUntilLoadHomeStarted()

        // Fired while the first call is still suspended inside the stub.
        await viewModel.load()

        service.release()
        await firstCall.value

        XCTAssertEqual(service.loadHomeCallCount, 1)
    }

    // MARK: - Mid-flight session exit

    /// A `Log out` tapped during the spinner wins: the `200` that lands
    /// afterwards belongs to a discarded session, so it must not
    /// overwrite `.unauthorized` with a populated screen.
    func test_logOutDuringAnInFlightLoad_isNotOverwrittenByTheLateSuccess() async {
        let service = GateKeptHomeService()
        let sessionStore = SessionStore()
        sessionStore.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")
        let viewModel = LandingViewModel(bankService: service, sessionStore: sessionStore)

        let firstCall = Task { await viewModel.load() }
        await service.waitUntilLoadHomeStarted()

        // Tapped while the request is still suspended inside the stub.
        viewModel.logOut()

        service.release()
        await firstCall.value

        guard case .unauthorized = viewModel.state else {
            return XCTFail("expected the signed-out state to survive the late response, got \(viewModel.state)")
        }
        XCTAssertNil(sessionStore.token)
    }

    /// Same clobber on the error path: a failure arriving after the
    /// session ended must not replace `.unauthorized` with `.failed`
    /// (which renders a `Retry` button for a session that is gone).
    func test_logOutDuringAnInFlightLoad_isNotOverwrittenByTheLateFailure() async {
        let service = GateKeptHomeService(
            errorToThrow: BankServiceError.transportFailure(message: "offline")
        )
        let sessionStore = SessionStore()
        sessionStore.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")
        let viewModel = LandingViewModel(bankService: service, sessionStore: sessionStore)

        let firstCall = Task { await viewModel.load() }
        await service.waitUntilLoadHomeStarted()

        viewModel.logOut()

        service.release()
        await firstCall.value

        guard case .unauthorized = viewModel.state else {
            return XCTFail("expected the signed-out state to survive the late failure, got \(viewModel.state)")
        }
        XCTAssertNil(sessionStore.token)
    }

    // MARK: - logOut()

    func test_logOut_clearsTheSessionToken_andSetsATerminalState() {
        let sessionStore = SessionStore()
        sessionStore.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")
        let viewModel = LandingViewModel(bankService: StubBankService(), sessionStore: sessionStore)

        viewModel.logOut()

        XCTAssertNil(sessionStore.token)
        XCTAssertFalse(sessionStore.isSignedIn)
        guard case .unauthorized = viewModel.state else {
            return XCTFail("expected a terminal (.unauthorized) state, got \(viewModel.state)")
        }
    }
}

/// A `BankServiceProtocol` stub whose `loadHome` call suspends until the
/// test explicitly releases it \u2014 lets a test observe the view model's
/// single-flight window and fire a second, concurrent `load()` into it.
/// Mirrors `LoginViewModelTests`'s `GateKeptBankService`.
private final class GateKeptHomeService: BankServiceProtocol, @unchecked Sendable {
    private(set) var loadHomeCallCount = 0

    /// When set, `loadHome` throws this once released instead of
    /// returning a payload \\u2014 lets a test hold the *error* path
    /// suspended too.
    private let errorToThrow: Error?

    private let startedStream: AsyncStream<Void>
    private let startedContinuation: AsyncStream<Void>.Continuation
    private let releaseStream: AsyncStream<Void>
    private let releaseContinuation: AsyncStream<Void>.Continuation

    init(errorToThrow: Error? = nil) {
        self.errorToThrow = errorToThrow

        var startedContinuation: AsyncStream<Void>.Continuation!
        startedStream = AsyncStream { startedContinuation = $0 }
        self.startedContinuation = startedContinuation

        var releaseContinuation: AsyncStream<Void>.Continuation!
        releaseStream = AsyncStream { releaseContinuation = $0 }
        self.releaseContinuation = releaseContinuation
    }

    func signIn(username: String, password: String) async throws -> ApiLoginPost200Response {
        throw BankServiceError.transportFailure(message: "not used")
    }

    func loadHome(token: String) async throws -> ApiHomeGet200Response {
        loadHomeCallCount += 1
        startedContinuation.yield(())

        var releaseIterator = releaseStream.makeAsyncIterator()
        _ = await releaseIterator.next()

        if let errorToThrow {
            throw errorToThrow
        }

        return ApiHomeGet200Response(
            customer: Customer(customerId: "cust-1002", firstName: "Bankuser", lastName: "One", phoneNumber: "+1-647-555-0198", authProvider: "Okta"),
            accounts: [],
            recentTransactions: []
        )
    }

    /// Suspends until `loadHome` has been entered.
    func waitUntilLoadHomeStarted() async {
        var iterator = startedStream.makeAsyncIterator()
        _ = await iterator.next()
    }

    func release() {
        releaseContinuation.yield(())
    }
}
