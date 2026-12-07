import SwiftUI

/// The minimal root switch that makes the Landing screen reachable at
/// runtime (MBQD3-22). Owns a single `@State` flag: `LoginView` while
/// signed out, `LandingView` (built from the in-memory §5.2 sample
/// payload) once `onSignIn` fires from the Sign in button.
///
/// Deliberately a plain `if/else` on local state, not a
/// `NavigationStack`/push — both screens are documented as having no
/// navigation stack of their own, and this keeps it that way. No
/// networking, no real Okta/OIDC auth, no `SessionStore` wiring: those
/// are explicitly out of scope here and land in a follow-up
/// data-loading story (MBQD3-9).
/// Backs `RootView`'s Login/Landing switch with a plain `ObservableObject`
/// instead of `@State` directly, because `@State`'s `wrappedValue` setter
/// only persists through SwiftUI's view-graph "location" binding, which is
/// never installed when a view is constructed directly (as `RootViewTests`
/// does via `RootView()`): a `@State` write outside of a rendered
/// hierarchy is silently discarded, so the value reads back unchanged.
/// A class's `@Published` property has no such requirement \u2014 mutating it
/// always persists, whether or not the owning view is part of a live
/// SwiftUI render graph.
final class RootViewState: ObservableObject {
    @Published var isSignedIn = false

    func signIn() {
        isSignedIn = true
    }
}

struct RootView: View {
    // Not `private`: `RootViewTests` (`@testable import`) reads this
    // directly to pin the state transition, mirroring how `LandingView`
    // exposes its section properties for testing rather than relying on a
    // snapshot/inspection dependency this project does not take.
    //
    // `@ObservedObject`, not `@StateObject`: `@StateObject` lazily
    // installs its object onto the view graph on first *render*, and
    // until that installation happens it fabricates a brand-new instance
    // on every access (logged by SwiftUI as "Accessing StateObject's
    // object without being installed on a View") \u2014 exactly the wrong
    // behaviour for a view constructed directly in a test, since
    // `signIn()` and the `isSignedIn` read would each hit a different
    // instance. `@ObservedObject` has no such indirection: it simply
    // stores the reference it's given, so the same `RootViewState`
    // instance backs every access regardless of whether `RootView` is
    // ever rendered by SwiftUI.
    @ObservedObject var state = RootViewState()

    var isSignedIn: Bool { state.isSignedIn }

    var body: some View {
        if state.isSignedIn {
            LandingView(content: LandingSampleData.sample)
        } else {
            LoginView(onSignIn: signIn)
        }
    }

    /// The closure handed to `LoginView(onSignIn:)`. A named method
    /// (rather than an inline closure) so `RootViewTests` can invoke
    /// exactly what the Sign in button invokes, instead of reaching into
    /// `body`'s opaque return type.
    func signIn() {
        state.signIn()
    }
}

#Preview {
    RootView()
}
