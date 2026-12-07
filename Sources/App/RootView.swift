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
/// runtime (MBQD3-22): `LoginView` while signed out, `LandingView` (built
/// from the in-memory §5.2 sample payload) once `onSignIn` fires from the
/// Sign in button. The flag lives in a `RootViewState` owned by
/// `@StateObject` — there is no `@State` here.
///
/// Deliberately a plain switch on local state, not a `NavigationStack`
/// push — both screens are documented as having no navigation stack of
/// their own, and this keeps it that way. No networking, no real
/// Okta/OIDC auth, no `SessionStore` wiring: those are explicitly out of
/// scope here and land in a follow-up data-loading story (MBQD3-9).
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

    /// Injectable so a caller can supply a pre-built state (previews, and
    /// the session-driven routing that replaces this flag later) while the
    /// view keeps `@StateObject` ownership semantics. Tests pin the
    /// transition on `RootViewState` and `destination(isSignedIn:)`
    /// instead of reaching through the view, so nothing reads
    /// `@StateObject` storage outside a live view graph.
    init(state: RootViewState = RootViewState()) {
        _state = StateObject(wrappedValue: state)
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

    var body: some View {
        switch Self.destination(isSignedIn: state.isSignedIn) {
        case .login:
            // SCAFFOLDING(MBQD3-9): credential-free interim gate — any tap
            // on Sign in, with empty username/password, presents sample
            // customer identity, account numbers and balances, in Release
            // as well as Debug. Replace this local flag with
            // SessionStore-driven routing; no real auth until then.
            LoginView(onSignIn: state.signIn)
        case .landing(let content):
            LandingView(content: content)
        }
    }
}

#Preview {
    RootView()
}
