import SwiftUI

/// Backs `RootView`'s Login/Landing switch with a plain `ObservableObject`
/// rather than a `@State` flag.
///
/// `@State`'s `wrappedValue` setter only persists through SwiftUI's
/// view-graph "location" binding, which is never installed for a view
/// constructed directly outside a render pass — a write made there is
/// silently discarded. A class's `@Published` property has no such
/// requirement, so the signed-in transition is a value `RootViewTests` can
/// drive and observe directly (`RootViewState().signIn()`) without pulling
/// in a snapshot/inspection dependency this project does not take.
final class RootViewState: ObservableObject {
    @Published var isSignedIn = false

    /// `true` once a sign-in has succeeded at least once this launch.
    ///
    /// Gates the launch-option Login prefill (`LaunchOptions`) to the
    /// FIRST Login screen only, so the Login a customer is returned to
    /// by a `401` or a `Log out` tap is genuinely empty — the state this
    /// app's behaviour brief requires — even on a build an automated
    /// driver launched with credentials. Not `@Published`: it only ever
    /// changes alongside `isSignedIn`, which is.
    private(set) var hasSignedInBefore = false

    func signIn() {
        hasSignedInBefore = true
        isSignedIn = true
    }

    /// The return-to-Login transition. `LandingScreen` calls this via
    /// `onSignedOut` for both session-ending paths — a `401` from
    /// `GET /api/home` and an explicit `Log out` tap — so the customer
    /// lands back on a fresh `LoginView` (empty fields: the `.login`
    /// branch builds a new `LoginViewModel` from
    /// `makeLoginViewModel(bankService:sessionStore:prefill:)`, and
    /// `loginPrefill(launchOptions:hasSignedInBefore:)` returns `nil`
    /// once a sign-in has happened, so not even a driver-launched build
    /// re-fills the form).
    func signOut() {
        isSignedIn = false
    }
}

/// The minimal root switch that makes the Landing screen reachable at
/// runtime (MBQD3-22): `LoginView` while signed out, `LandingScreen`
/// once `onSignIn` fires from a real, successful `POST /api/login`
/// (MBQD3-7) — which then loads the signed-in customer's own data with a
/// real `GET /api/home` (MBQD3-9) and routes back here on a `401` or a
/// `Log out` tap.
/// The flag lives in a `RootViewState` owned by `@StateObject` — there is
/// no `@State` here.
///
/// Deliberately a plain switch on local state, not a `NavigationStack`
/// push — both screens are documented as having no navigation stack of
/// their own, and this keeps it that way. Real Okta/OIDC auth, JWTs and
/// refresh tokens remain explicitly out of scope (docs/bootstrap.md §9) —
/// this app signs in against the Mock Backend only.
struct RootView: View {
    // `@StateObject`, not `@ObservedObject`: SwiftUI owns and retains the
    // object across re-evaluations of this view. `@ObservedObject` stores
    // only the reference it is handed and gives SwiftUI no storage slot,
    // so every ancestor rebuild (scene body re-evaluation, a `WindowGroup`
    // content rebuild) would re-run the default argument and replace a
    // signed-in `RootViewState` with a fresh `isSignedIn == false` one,
    // bouncing the user back to `LoginView` with no user action — the one
    // state transition this screen ships.
    @StateObject private var state: RootViewState

    /// The in-memory session `LoginViewModel` writes `token`/`firstName`
    /// into on a real `POST /api/login` success (MBQD3-7). Owned here,
    /// not by `LoginViewModel`'s default initializer, so the same store
    /// survives if the Login screen is ever rebuilt mid-session.
    @StateObject private var sessionStore: SessionStore

    /// The real networking seam `LoginViewModel` calls `POST /api/login`
    /// through. Injectable so tests/previews never need a live Mock
    /// Backend process.
    private let bankService: BankServiceProtocol

    /// What the process was launched with. Empty for every build a
    /// customer runs — literally: the default is
    /// `LaunchOptions.fromProcess`, which reads the process's arguments
    /// and environment in a DEBUG build ONLY and yields empty options
    /// in Release, so the shipping binary has no credential injection
    /// point. In DEBUG an automated driver (which can tap but cannot
    /// type) uses it to start the first Login screen pre-filled so it
    /// can reach Landing through a real `POST /api/login` — see
    /// `LaunchOptions`, which carries the SCAFFOLDING(MBQD3-10) removal
    /// marker for the whole hook.
    private let launchOptions: LaunchOptions

    /// Injectable so a caller can supply a pre-built state (previews, and
    /// tests) while the view keeps `@StateObject` ownership semantics.
    /// Tests pin the transition on `RootViewState` and
    /// `destination(isSignedIn:)` instead of reaching through the view,
    /// so nothing reads `@StateObject` storage outside a live view graph.
    // `sessionStore`/`bankService` default to `nil` rather than directly
    // to `SessionStore()`/`BankServiceFactory.makeDefault()`:
    // default-argument expressions are type-checked and evaluated in a
    // nonisolated context regardless of the initializer's own isolation
    // (the default is resolved at the call site, before entering the
    // init body), so a `@MainActor`-isolated default value there is
    // rejected even though the whole initializer is `@MainActor`. The
    // actual construction happens inside the init body instead, which
    // genuinely runs on the main actor.
    @MainActor
    init(
        state: RootViewState = RootViewState(),
        sessionStore: SessionStore? = nil,
        bankService: BankServiceProtocol? = nil,
        launchOptions: LaunchOptions = .fromProcess
    ) {
        _state = StateObject(wrappedValue: state)
        _sessionStore = StateObject(wrappedValue: sessionStore ?? SessionStore())
        self.bankService = bankService ?? BankServiceFactory.makeDefault()
        self.launchOptions = launchOptions
    }

    /// The screen `body` renders, as a plain value.
    ///
    /// `body`'s `some View` is opaque and this project takes no
    /// snapshot/inspection dependency, so without this the branch `body`
    /// actually picks would not be observable by any test.
    enum Destination {
        case login
        /// Carries no payload: the Landing screen's content now comes
        /// from a real `GET /api/home` performed by `LandingViewModel`
        /// (MBQD3-9), not from an in-memory sample handed down here.
        case landing
    }

    /// The pure mapping `body` switches over. `static` and a function of
    /// the flag alone, so `RootViewTests` can assert both branches without
    /// constructing a `RootView`.
    static func destination(isSignedIn: Bool) -> Destination {
        isSignedIn ? .landing : .login
    }

    /// The `LoginViewModel` the `.login` branch of `body` renders, as a
    /// plain value.
    ///
    /// Extracted for the same reason `destination(isSignedIn:)` was:
    /// `body`'s `some View` is opaque and this project takes no
    /// snapshot/inspection dependency, so without a factory `body`
    /// actually calls, no test could pin what the production Login branch
    /// is handed. Returns `LoginViewModel`'s empty default (empty fields,
    /// disabled button, progressive validation hint) unless `prefill`
    /// carries launch-option credentials — which only an automated
    /// driver's launch supplies, and only for the first Login screen
    /// (see `loginPrefill(launchOptions:hasSignedInBefore:)`).
    @MainActor
    static func makeLoginViewModel(
        bankService: BankServiceProtocol,
        sessionStore: SessionStore,
        prefill: LaunchOptions.Credentials? = nil
    ) -> LoginViewModel {
        LoginViewModel(
            username: prefill?.username ?? "",
            password: prefill?.password ?? "",
            bankService: bankService,
            sessionStore: sessionStore
        )
    }

    /// The credentials, if any, the Login screen `body` is about to
    /// present should start pre-filled with.
    ///
    /// Launch options fill in the first Login screen only. Every Login
    /// screen after that — the one a `401` from `GET /api/home` or a
    /// `Log out` tap returns the customer to — starts empty, with no
    /// error or hint showing, exactly as it does on a build nobody
    /// handed launch options to. A pure function of its two inputs so
    /// that rule is pinned by a test rather than by `body`, which is
    /// opaque.
    static func loginPrefill(
        launchOptions: LaunchOptions,
        hasSignedInBefore: Bool
    ) -> LaunchOptions.Credentials? {
        hasSignedInBefore ? nil : launchOptions.prefilledCredentials
    }

    /// The `LandingViewModel` the `.landing` branch of `body` renders
    /// through `LandingScreen`, as a plain value.
    ///
    /// Extracted for the same reason `makeLoginViewModel` was: `body` is
    /// opaque, so this factory is the only place a test can pin what the
    /// production Landing branch is handed — the app's real
    /// `BankServiceProtocol` and the root-owned `SessionStore`, i.e. the
    /// token a real `POST /api/login` just wrote.
    @MainActor
    static func makeLandingViewModel(
        bankService: BankServiceProtocol,
        sessionStore: SessionStore
    ) -> LandingViewModel {
        LandingViewModel(
            bankService: bankService,
            sessionStore: sessionStore
        )
    }

    var body: some View {
        switch Self.destination(isSignedIn: state.isSignedIn) {
        case .login:
            LoginView(
                viewModel: Self.makeLoginViewModel(
                    bankService: bankService,
                    sessionStore: sessionStore,
                    prefill: Self.loginPrefill(
                        launchOptions: launchOptions,
                        hasSignedInBefore: state.hasSignedInBefore
                    )
                ),
                onSignIn: state.signIn
            )
        case .landing:
            // Real data: `LandingScreen` issues one `GET /api/home`
            // authenticated with the token `LoginViewModel` wrote into
            // `sessionStore`, and hands `state.signOut` back so a `401`
            // or a `Log out` tap returns to Login.
            LandingScreen(
                viewModel: Self.makeLandingViewModel(
                    bankService: bankService,
                    sessionStore: sessionStore
                ),
                onSignedOut: state.signOut
            )
        }
    }
}

#Preview {
    RootView()
}
