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

    func signIn() {
        isSignedIn = true
    }
}

/// The minimal root switch that makes the Landing screen reachable at
/// runtime (MBQD3-22): `LoginView` while signed out, `LandingView` once
/// `onSignIn` fires from a real, successful `POST /api/login` (MBQD3-7).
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
        bankService: BankServiceProtocol? = nil
    ) {
        _state = StateObject(wrappedValue: state)
        _sessionStore = StateObject(wrappedValue: sessionStore ?? SessionStore())
        self.bankService = bankService ?? BankServiceFactory.makeDefault()
    }

    /// The screen `body` renders, as a plain value.
    ///
    /// `body`'s `some View` is opaque and this project takes no
    /// snapshot/inspection dependency, so without this the branch `body`
    /// actually picks would not be observable by any test.
    enum Destination {
        case login
        case landing(LandingContent)
    }

    /// The pure mapping `body` switches over. `static` and a function of
    /// the flag alone, so `RootViewTests` can assert both branches without
    /// constructing a `RootView`.
    static func destination(isSignedIn: Bool) -> Destination {
        isSignedIn ? .landing(LandingSampleData.sample) : .login
    }

    #if DEBUG
    // SCAFFOLDING(UNTRACKED): Debug-only pre-filled demo credentials —
    // remove this block, `makeLoginViewModel`'s `#if DEBUG` branch and the
    // Debug half of `RootViewTests.test_makeLoginViewModel_…` together.
    //
    /// The Mock Backend (`MBQuickDemoMockBackend03`) serves exactly one
    /// hard-coded demo customer, whose credentials are published as the
    /// request example in `contracts/acme-mock-backend-api-v1.openapi.yaml`.
    /// Pre-filling them here — at the composition root, not inside
    /// `LoginViewModel`'s own default initializer — enables the Sign in
    /// button immediately on launch, so a single tap fires a real
    /// `POST /api/login` against the live Mock Backend and reliably reaches
    /// Landing. That is a one-tap probe convenience, not shipped product
    /// behaviour, so it is confined to Debug: Release builds contain
    /// neither the pre-fill nor the password literal, and every other
    /// caller — including `LoginViewTests` — keeps `LoginViewModel()`'s
    /// bare default (empty fields, disabled button, progressive
    /// validation hint).
    ///
    /// The removing ticket is deliberately left as `UNTRACKED` rather than
    /// guessed: AGENT.md and `project.yml` already assign `MBQD3-23` — the
    /// ID this hunk originally cited — to retiring the superseded
    /// `Generated/acme-mock-backend-api-v1/` tree, so writing it here
    /// would cement a wrong ID (flagged in review on PR #8). Swap in the
    /// real ID once it is confirmed; AGENT.md's "Deferred work" section
    /// tracks this entry by the tag above.
    static let demoUsername = "bankuser.one@acmebank.com"
    static let demoPassword = "Password123"
    #endif

    /// The `LoginViewModel` the `.login` branch of `body` renders, as a
    /// plain value.
    ///
    /// Extracted for the same reason `destination(isSignedIn:)` was:
    /// `body`'s `some View` is opaque and this project takes no
    /// snapshot/inspection dependency, so without a factory `body`
    /// actually calls, no test could pin what the production Login branch
    /// is handed. Debug returns the pre-filled demo credentials above (the
    /// one-tap probe); Release returns `LoginViewModel`'s empty default.
    @MainActor
    static func makeLoginViewModel(
        bankService: BankServiceProtocol,
        sessionStore: SessionStore
    ) -> LoginViewModel {
        #if DEBUG
        return LoginViewModel(
            username: demoUsername,
            password: demoPassword,
            bankService: bankService,
            sessionStore: sessionStore
        )
        #else
        return LoginViewModel(
            bankService: bankService,
            sessionStore: sessionStore
        )
        #endif
    }

    var body: some View {
        switch Self.destination(isSignedIn: state.isSignedIn) {
        case .login:
            LoginView(
                viewModel: Self.makeLoginViewModel(
                    bankService: bankService,
                    sessionStore: sessionStore
                ),
                onSignIn: state.signIn
            )
        case .landing(let content):
            // SCAFFOLDING(MBQD3-9): Landing still renders the in-memory
            // §5.2 sample payload regardless of which real customer just
            // signed in — `sessionStore.token`/`customerFirstName` are
            // populated by `LoginViewModel` but nothing reads them yet.
            // MBQD3-9 replaces this with a real `GET /api/home` load
            // keyed off `sessionStore`.
            LandingView(content: content)
        }
    }
}

#Preview {
    RootView()
}
