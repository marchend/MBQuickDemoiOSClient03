import XCTest
@testable import MBQuickDemoiOSClient03

/// `LoginViewModel` owns the Login screen's full interactive behaviour
/// (MBQD3-7): the cosmetic mask-reveal/"Keep me signed in" toggles
/// (unchanged from the static-screen story) plus the real sign-in state
/// machine — the disabled/dimmed button, the mutually-exclusive
/// validation hint vs. inline error, the single-flight spinner, and the
/// three outcomes of `POST /api/login` (success, invalid credentials,
/// transport failure).
@MainActor
final class LoginViewModelTests: XCTestCase {
    // MARK: - Initial state / toggles (unchanged behaviour)

    func test_initialState_isEmptyAndBothTogglesAreOff() {
        let viewModel = LoginViewModel()

        XCTAssertEqual(viewModel.username, "")
        XCTAssertEqual(viewModel.password, "")
        XCTAssertFalse(viewModel.isPasswordVisible)
        XCTAssertFalse(viewModel.isKeepSignedInOn)
    }

    func test_toggleShowPassword_flipsVisibilityAndBackAgain() {
        let viewModel = LoginViewModel()

        viewModel.toggleShowPassword()
        XCTAssertTrue(viewModel.isPasswordVisible)

        viewModel.toggleShowPassword()
        XCTAssertFalse(viewModel.isPasswordVisible)
    }

    func test_toggleKeepSignedIn_flipsCheckboxAndBackAgain() {
        let viewModel = LoginViewModel()

        viewModel.toggleKeepSignedIn()
        XCTAssertTrue(viewModel.isKeepSignedInOn)

        viewModel.toggleKeepSignedIn()
        XCTAssertFalse(viewModel.isKeepSignedInOn)
    }

    /// The two toggles are independent state — flipping one must never
    /// affect the other. A shared/boolean-reuse bug would fail this.
    func test_toggles_areIndependentOfEachOther() {
        let viewModel = LoginViewModel()

        viewModel.toggleShowPassword()

        XCTAssertTrue(viewModel.isPasswordVisible)
        XCTAssertFalse(viewModel.isKeepSignedInOn)
    }

    /// Entered text is plain local state — not cleared or mutated by
    /// either toggle.
    func test_togglingEitherFlag_doesNotMutateEnteredText() {
        let viewModel = LoginViewModel(username: "bankuser", password: "hunter2")

        viewModel.toggleShowPassword()
        viewModel.toggleKeepSignedIn()

        XCTAssertEqual(viewModel.username, "bankuser")
        XCTAssertEqual(viewModel.password, "hunter2")
    }

    // MARK: - isSignInEnabled / displayMessage (AC1-AC4)

    func test_bothFieldsEmpty_isDisabled_andNoHintOrError() {
        let viewModel = LoginViewModel()

        XCTAssertFalse(viewModel.isSignInEnabled)
        XCTAssertNil(viewModel.displayMessage)
    }

    func test_onlyPasswordFilled_isDisabled_andShowsHint() {
        let viewModel = LoginViewModel(password: "hunter2")

        XCTAssertFalse(viewModel.isSignInEnabled)
        XCTAssertEqual(viewModel.displayMessage, LoginViewModel.validationHint)
    }

    func test_onlyUsernameFilled_isDisabled_andShowsHint() {
        let viewModel = LoginViewModel(username: "bankuser")

        XCTAssertFalse(viewModel.isSignInEnabled)
        XCTAssertEqual(viewModel.displayMessage, LoginViewModel.validationHint)
    }

    func test_bothFieldsFilled_isEnabled_andHintDisappears() {
        let viewModel = LoginViewModel(username: "bankuser", password: "hunter2")

        XCTAssertTrue(viewModel.isSignInEnabled)
        XCTAssertNil(viewModel.displayMessage)
    }

    // MARK: - signIn() guards (AC1, AC5)

    func test_signIn_withEmptyFields_doesNotCallTheService() async {
        let service = StubBankService()
        let viewModel = LoginViewModel(bankService: service, sessionStore: SessionStore())

        await viewModel.signIn()

        XCTAssertTrue(service.signInCalls.isEmpty)
        XCTAssertFalse(viewModel.isLoading)
    }

    /// Single-flight: a call made while another is already in flight must
    /// not reach the service a second time. `GateKeptBankService` holds
    /// its first `signIn` call suspended until the test releases it, so a
    /// concurrently-started second call observes `isLoading == true` and
    /// bails out via `isSignInEnabled` before ever touching the service.
    func test_signIn_calledWhileAlreadyLoading_callsServiceExactlyOnce() async {
        let service = GateKeptBankService()
        let viewModel = LoginViewModel(
            username: "bankuser",
            password: "hunter2",
            bankService: service,
            sessionStore: SessionStore()
        )

        let firstCall = Task { await viewModel.signIn() }
        await service.waitUntilSignInStarted()
        XCTAssertTrue(viewModel.isLoading)

        // Fired while the first call is still suspended inside the stub.
        await viewModel.signIn()

        service.release()
        await firstCall.value

        XCTAssertEqual(service.signInCallCount, 1)
    }

    // MARK: - signIn() outcomes (AC6-AC8)

    func test_signIn_withValidCredentials_storesSessionAndSignalsNavigation() async {
        let sessionStore = SessionStore()
        let service = StubBankService(
            signInResult: .success(
                ApiLoginPost200Response(token: "mock-token-cust-1002", customerId: "c-1", firstName: "Ada")
            )
        )
        let viewModel = LoginViewModel(
            username: "bankuser.one@acmebank.com",
            password: "Password123",
            bankService: service,
            sessionStore: sessionStore
        )

        await viewModel.signIn()

        XCTAssertEqual(sessionStore.token, "mock-token-cust-1002")
        XCTAssertEqual(sessionStore.customerFirstName, "Ada")
        XCTAssertTrue(sessionStore.isSignedIn)
        XCTAssertTrue(viewModel.didSignIn)
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertFalse(viewModel.isLoading)
    }

    // A "200 that is missing its token" fixture used to live here. It is
    // gone on purpose: `token`/`customerId`/`firstName` are `required` in
    // `contracts/acme-bff-login-v1.openapi.yaml`, so the generated
    // `ApiLoginPost200Response` cannot express that payload at all — it
    // was an invented shape the wire never sends. The real failure is a
    // decode failure, and it is covered where it actually happens:
    // `URLSessionBankServiceDecodingTests`
    // `.test_signIn_200WithoutAToken_mapsToTransportFailure_namingTheMissingField`,
    // which also asserts the customer still sees
    // `unreachableServerMessage` via `.transportFailure`.

    func test_signIn_withInvalidCredentials_showsInlineMessage_andDoesNotNavigate() async {
        let service = StubBankService(signInResult: .failure(BankServiceError.invalidCredentials))
        let viewModel = LoginViewModel(
            username: "bankuser.one@acmebank.com",
            password: "wrong",
            bankService: service,
            sessionStore: SessionStore()
        )

        await viewModel.signIn()

        XCTAssertEqual(viewModel.displayMessage, LoginViewModel.invalidCredentialsMessage)
        XCTAssertFalse(viewModel.didSignIn)
        XCTAssertFalse(viewModel.isLoading)
    }

    /// A 400 is unreachable in normal use (the button stays disabled
    /// until both fields are filled), but `BankServiceError` has no
    /// dedicated case for it — it arrives as `.unauthorized` or, more
    /// likely, `.transportFailure`. Per the ticket, the mapping must
    /// defensively treat a bad-request-shaped failure the same as a 401.
    /// `.unauthorized` is the case this mapping defends against; it is
    /// also the real-world 401 code path for `GET /api/home`, reused here
    /// to pin that `LoginViewModel` renders the same copy as
    /// `.invalidCredentials`.
    func test_signIn_withUnauthorizedError_showsTheSameInlineMessageAsInvalidCredentials() async {
        let service = StubBankService(signInResult: .failure(BankServiceError.unauthorized))
        let viewModel = LoginViewModel(
            username: "bankuser.one@acmebank.com",
            password: "wrong",
            bankService: service,
            sessionStore: SessionStore()
        )

        await viewModel.signIn()

        XCTAssertEqual(viewModel.displayMessage, LoginViewModel.invalidCredentialsMessage)
    }

    func test_signIn_withTransportFailure_showsUnreachableServerMessage() async {
        let service = StubBankService(
            signInResult: .failure(BankServiceError.transportFailure(message: "offline"))
        )
        let viewModel = LoginViewModel(
            username: "bankuser.one@acmebank.com",
            password: "Password123",
            bankService: service,
            sessionStore: SessionStore()
        )

        await viewModel.signIn()

        XCTAssertEqual(viewModel.displayMessage, LoginViewModel.unreachableServerMessage)
        XCTAssertFalse(viewModel.didSignIn)
    }

    // MARK: - Error clearing + mutual exclusivity (AC7, hint/error invariant)

    func test_editingUsernameAfterAnError_clearsTheErrorImmediately() async {
        let service = StubBankService(signInResult: .failure(BankServiceError.invalidCredentials))
        let viewModel = LoginViewModel(
            username: "bankuser.one@acmebank.com",
            password: "wrong",
            bankService: service,
            sessionStore: SessionStore()
        )
        await viewModel.signIn()
        XCTAssertEqual(viewModel.errorMessage, LoginViewModel.invalidCredentialsMessage)

        viewModel.username = "bankuser.two@acmebank.com"

        XCTAssertNil(viewModel.errorMessage)
    }

    func test_editingPasswordAfterAnError_clearsTheErrorImmediately() async {
        let service = StubBankService(signInResult: .failure(BankServiceError.invalidCredentials))
        let viewModel = LoginViewModel(
            username: "bankuser.one@acmebank.com",
            password: "wrong",
            bankService: service,
            sessionStore: SessionStore()
        )
        await viewModel.signIn()
        XCTAssertEqual(viewModel.errorMessage, LoginViewModel.invalidCredentialsMessage)

        viewModel.password = "wrong-again"

        XCTAssertNil(viewModel.errorMessage)
    }

    // MARK: - In-flight edits (a late result must not describe edited input)

    /// The text fields stay editable while a request is in flight (only
    /// the button is disabled), so a 401 for the OLD credentials can land
    /// after the customer has already corrected them. Applying it would
    /// put "Incorrect username or password" under a password that is no
    /// longer on screen, with the button enabled at the same time.
    func test_signIn_whenAFieldIsEditedMidFlight_discardsTheLateError() async {
        let service = GateKeptBankService(signInResult: .failure(BankServiceError.invalidCredentials))
        let viewModel = LoginViewModel(
            username: "bankuser.one@acmebank.com",
            password: "wrong",
            bankService: service,
            sessionStore: SessionStore()
        )

        let call = Task { await viewModel.signIn() }
        await service.waitUntilSignInStarted()

        // The customer corrects the password while the spinner is showing.
        viewModel.password = "Password123"

        service.release()
        await call.value

        XCTAssertNil(
            viewModel.errorMessage,
            "A 401 for superseded credentials must not be shown against the new ones"
        )
        XCTAssertNil(viewModel.displayMessage)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertTrue(viewModel.isSignInEnabled, "The corrected credentials are submittable again")
    }

    /// The same guard on the success path, which is the one that actually
    /// costs something: a token minted for credentials the customer has
    /// since edited must not silently establish a session (and navigate)
    /// for input they never submitted.
    func test_signIn_whenAFieldIsEditedMidFlight_discardsTheLateSuccess() async {
        let sessionStore = SessionStore()
        let service = GateKeptBankService()
        let viewModel = LoginViewModel(
            username: "bankuser.one@acmebank.com",
            password: "Password123",
            bankService: service,
            sessionStore: sessionStore
        )

        let call = Task { await viewModel.signIn() }
        await service.waitUntilSignInStarted()

        viewModel.username = "bankuser.two@acmebank.com"

        service.release()
        await call.value

        XCTAssertFalse(sessionStore.isSignedIn, "No session for credentials that were edited mid-flight")
        XCTAssertNil(sessionStore.token)
        XCTAssertFalse(viewModel.didSignIn, "Navigation must not fire for a superseded sign-in")
        XCTAssertFalse(viewModel.isLoading)
    }

    /// The complement: when nothing is edited mid-flight, the outcome is
    /// applied exactly as before — the guard above must not swallow the
    /// ordinary case.
    func test_signIn_withNoMidFlightEdit_stillAppliesTheOutcome() async {
        let sessionStore = SessionStore()
        let service = GateKeptBankService()
        let viewModel = LoginViewModel(
            username: "bankuser.one@acmebank.com",
            password: "Password123",
            bankService: service,
            sessionStore: sessionStore
        )

        let call = Task { await viewModel.signIn() }
        await service.waitUntilSignInStarted()
        service.release()
        await call.value

        XCTAssertTrue(sessionStore.isSignedIn)
        XCTAssertEqual(sessionStore.token, "tok")
        XCTAssertTrue(viewModel.didSignIn)
    }

    /// Once an error is showing (both fields still filled), clearing one
    /// field down to empty must switch the slot over to the validation
    /// hint — the two are never both non-nil, and `displayMessage` is the
    /// single surface that proves it: after the edit, `errorMessage` is
    /// nil (cleared by the `didSet`) while `displayMessage` already shows
    /// the hint.
    func test_afterAnError_clearingOneFieldToEmpty_showsHintNotError() async {
        let service = StubBankService(signInResult: .failure(BankServiceError.invalidCredentials))
        let viewModel = LoginViewModel(
            username: "bankuser.one@acmebank.com",
            password: "wrong",
            bankService: service,
            sessionStore: SessionStore()
        )
        await viewModel.signIn()
        XCTAssertEqual(viewModel.displayMessage, LoginViewModel.invalidCredentialsMessage)

        viewModel.password = ""

        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(viewModel.displayMessage, LoginViewModel.validationHint)
    }
}

/// A `BankServiceProtocol` stub whose `signIn` call suspends until the
/// test explicitly releases it — lets a test observe `LoginViewModel`'s
/// `isLoading == true` window and fire a second, concurrent `signIn()`
/// into it, which is the only way to meaningfully exercise the
/// single-flight guard (a non-suspending stub completes before any
/// second call could race it).
///
/// Built on two `AsyncStream`s rather than raw `CheckedContinuation`s:
/// each stream's default unbounded buffering means a `yield` that
/// happens before its consumer starts iterating is not lost — so there
/// is no window in which the "started" signal could fire before
/// `waitUntilSignInStarted()` begins listening and hang the test.
private final class GateKeptBankService: BankServiceProtocol, @unchecked Sendable {
    private(set) var signInCallCount = 0

    /// What the gated call returns once released — so a test can hold a
    /// *failure* open across a mid-flight edit as well as a success.
    private let signInResult: Result<ApiLoginPost200Response, Error>

    private let startedStream: AsyncStream<Void>
    private let startedContinuation: AsyncStream<Void>.Continuation
    private let releaseStream: AsyncStream<Void>
    private let releaseContinuation: AsyncStream<Void>.Continuation

    init(
        signInResult: Result<ApiLoginPost200Response, Error> = .success(
            ApiLoginPost200Response(token: "tok", customerId: "c-1", firstName: "Ada")
        )
    ) {
        self.signInResult = signInResult

        var startedContinuation: AsyncStream<Void>.Continuation!
        startedStream = AsyncStream { startedContinuation = $0 }
        self.startedContinuation = startedContinuation

        var releaseContinuation: AsyncStream<Void>.Continuation!
        releaseStream = AsyncStream { releaseContinuation = $0 }
        self.releaseContinuation = releaseContinuation
    }

    func signIn(username: String, password: String) async throws -> ApiLoginPost200Response {
        signInCallCount += 1
        startedContinuation.yield(())

        var releaseIterator = releaseStream.makeAsyncIterator()
        _ = await releaseIterator.next()

        return try signInResult.get()
    }

    func loadHome(token: String) async throws -> ApiHomeGet200Response {
        throw BankServiceError.transportFailure(message: "not used")
    }

    /// Suspends until `signIn` has been entered (i.e. the view model has
    /// already set `isLoading = true`, since that happens synchronously,
    /// before the suspending call into this stub).
    func waitUntilSignInStarted() async {
        var iterator = startedStream.makeAsyncIterator()
        _ = await iterator.next()
    }

    func release() {
        releaseContinuation.yield(())
    }
}
