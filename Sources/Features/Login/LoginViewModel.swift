import Foundation

/// `LoginViewModel` owns all interactive state for the Login screen
/// (docs/bootstrap.md §4.1 and the MBQD3-7 behaviour brief): the entered
/// credentials, the mask-reveal and "Keep me signed in" toggles (cosmetic,
/// unchanged from the static-screen story), and now the real sign-in state
/// machine — whether the button may be tapped, the single message shown
/// under the password field, the in-flight spinner, and the navigation
/// trigger once `POST /api/login` succeeds.
@MainActor
final class LoginViewModel: ObservableObject {
    /// Shown under the password field whenever exactly one of the two
    /// fields has been filled in — never alongside `errorMessage`.
    static let validationHint = "Enter your username and password to continue."

    /// Both a 401 (wrong credentials) and a 400 (missing fields — normally
    /// unreachable because the Sign in button stays disabled until both
    /// fields are non-empty, but mapped defensively anyway) render this
    /// same inline copy. Grey/navy only — see `Colors`, this app has no
    /// red in its palette.
    static let invalidCredentialsMessage = "Incorrect username or password. Please try again."

    /// Any failure that stops a decoded response reaching the app: no
    /// connectivity, DNS failure, an unexpected status code, a response
    /// the decoder can't parse, or a success response missing the fields
    /// a real sign-in must carry.
    static let unreachableServerMessage = "Unable to reach the server. Please try again."

    @Published var username: String {
        didSet { errorMessage = nil }
    }

    @Published var password: String {
        didSet { errorMessage = nil }
    }

    @Published private(set) var isPasswordVisible: Bool
    @Published private(set) var isKeepSignedInOn: Bool

    /// `true` for the duration of an in-flight `signIn()` call. Drives the
    /// button's spinner and — via `isSignInEnabled` — the single-flight
    /// guard that makes a repeated tap during the call a no-op.
    @Published private(set) var isLoading = false

    /// The most recent sign-in failure's inline copy. Cleared the instant
    /// either field changes (see the `didSet`s above), independent of any
    /// other state transition.
    @Published private(set) var errorMessage: String?

    /// Flips to `true` exactly once sign-in has succeeded and the session
    /// has been stored. The view observes this to trigger navigation to
    /// Landing; it never resets itself back to `false` because a
    /// successful `LoginViewModel` is not reused afterwards.
    @Published private(set) var didSignIn = false

    private let bankService: BankServiceProtocol
    private let sessionStore: SessionStore

    /// The exact pair a `signIn()` call was made for. Captured before the
    /// request and compared against the live fields after it, so a result
    /// can be matched to the input that produced it.
    private struct Credentials: Equatable {
        let username: String
        let password: String
    }

    /// What a completed `POST /api/login` round-trip decided, before any
    /// of it is applied to published state — so the "are these still the
    /// credentials on screen?" check happens in exactly one place rather
    /// than once per `catch`.
    private enum SignInOutcome {
        case signedIn(token: String, firstName: String)
        case failed(message: String)
    }

    // `bankService`/`sessionStore` default to `nil` rather than directly
    // to `BankServiceFactory.makeDefault()`/`SessionStore()`:
    // default-argument expressions are resolved at the call site in a
    // nonisolated context regardless of the initializer's own
    // isolation, so a `@MainActor`-isolated default value is rejected
    // there even though this whole class (and so this init) is
    // `@MainActor`. The actual construction happens inside the init
    // body instead, which genuinely runs on the main actor.
    // (`SessionStore` is the `@MainActor` type that forces this;
    // `BankServiceFactory.makeDefault()` is nonisolated and keeps the
    // same shape only so both dependencies read alike.)
    init(
        username: String = "",
        password: String = "",
        isPasswordVisible: Bool = false,
        isKeepSignedInOn: Bool = false,
        bankService: BankServiceProtocol? = nil,
        sessionStore: SessionStore? = nil
    ) {
        self.username = username
        self.password = password
        self.isPasswordVisible = isPasswordVisible
        self.isKeepSignedInOn = isKeepSignedInOn
        self.bankService = bankService ?? BankServiceFactory.makeDefault()
        self.sessionStore = sessionStore ?? SessionStore()
    }

    /// Drives both the button's `disabled` state and its dimmed
    /// appearance — a single source of truth so the two can never drift
    /// out of sync, and the same guard `signIn()` uses for single-flight.
    var isSignInEnabled: Bool {
        !username.isEmpty && !password.isEmpty && !isLoading
    }

    /// The one message the screen may show under the password field: the
    /// validation hint when exactly one field is filled in, the current
    /// error otherwise. Never both — this computed property is the only
    /// thing the view renders, so there is no second surface where a
    /// stale hint and a stale error could show at once.
    var displayMessage: String? {
        guard username.isEmpty == password.isEmpty else {
            return Self.validationHint
        }
        return errorMessage
    }

    /// Toggles whether the password field renders as plain text or masked.
    func toggleShowPassword() {
        isPasswordVisible.toggle()
    }

    /// Toggles the "Keep me signed in" checkbox. Purely cosmetic — the
    /// session never persists across relaunch regardless of this value
    /// (docs/bootstrap.md: "'Keep me signed in' is cosmetic for this
    /// slice (confirmed with the client)").
    func toggleKeepSignedIn() {
        isKeepSignedInOn.toggle()
    }

    /// `POST /api/login`, single-flight. Bails immediately if the button
    /// would currently be disabled — either a field is empty, or a call is
    /// already in flight — so a rapid double-tap fires exactly one
    /// request.
    ///
    /// The username/password are sent exactly as typed: no client-side
    /// trim or case-fold. The service performs that normalisation per
    /// §5.1 — duplicating it here would risk the client and server
    /// disagreeing about what counts as a match.
    func signIn() async {
        guard isSignInEnabled else { return }

        // The credentials this particular call is about. The text fields
        // stay editable while a request is in flight (only the button is
        // disabled), so the customer can correct either one before the
        // response lands. Captured here and re-checked once it does.
        let submitted = Credentials(username: username, password: password)

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let outcome = await resolveOutcome(for: submitted)

        // A result that arrived after the customer edited either field
        // describes input that is no longer on screen: applying it would
        // show "Incorrect username or password" under a password they
        // have already changed, or — worse, on the success path — sign
        // them in with a token minted for credentials they have since
        // edited. Dropping it leaves the fields clean and the button
        // enabled, so the next tap submits what is actually typed.
        guard submitted == Credentials(username: username, password: password) else { return }

        switch outcome {
        case let .signedIn(token, firstName):
            sessionStore.signIn(token: token, customerFirstName: firstName)
            didSignIn = true
        case let .failed(message):
            errorMessage = message
        }
    }

    /// Runs the request and classifies it, touching no published state —
    /// everything it decides is applied by `signIn()` above, and only if
    /// the credentials still match.
    ///
    /// There is deliberately no "200 but the token is missing" branch
    /// here. `token`/`customerId`/`firstName` are `required` in
    /// `contracts/acme-bff-login-v1.openapi.yaml`, so the generated
    /// `ApiLoginPost200Response` declares them non-optional and their
    /// absence can no longer reach this layer as a `nil`: it fails at the
    /// decode boundary in `URLSessionBankService`, where `DecodingError
    /// .keyNotFound` becomes `.transportFailure` carrying the field name
    /// in its diagnostics-only message (logged in DEBUG). That path ends
    /// in the same `unreachableServerMessage` below, so the customer-facing
    /// behaviour is unchanged — but the engineer gets the offending field
    /// instead of a view-model guard built on a shape the wire cannot send.
    private func resolveOutcome(for credentials: Credentials) async -> SignInOutcome {
        do {
            let response = try await bankService.signIn(
                username: credentials.username,
                password: credentials.password
            )
            return .signedIn(token: response.token, firstName: response.firstName)
        } catch BankServiceError.invalidCredentials, BankServiceError.unauthorized {
            return .failed(message: Self.invalidCredentialsMessage)
        } catch {
            // Covers `BankServiceError.transportFailure` (including the
            // documented-unreachable 400 case and any decode failure) and
            // any other error type — the pinned copy makes no distinction
            // beyond "not a credentials problem".
            return .failed(message: Self.unreachableServerMessage)
        }
    }
}
