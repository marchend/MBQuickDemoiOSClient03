import SwiftUI

/// The Landing screen as the app actually renders it (MBQD3-9): the
/// stateful wrapper that binds `LandingViewModel` to the stateless
/// `LandingView`.
///
/// `LandingView` stays a pure function of a `LandingContent`; everything
/// about *obtaining* that content — the one `GET /api/home` per
/// appearance, the spinner before it lands, the `Unable to load your
/// accounts.` + `Retry` failure branch, and the two ways a session ends
/// (a `401` from the service, a `Log out` tap) — lives here.
///
/// `onSignedOut` is the hop back to Login: `RootView` passes
/// `RootViewState.signOut`, so an expired or discarded session returns
/// the customer to a fresh Login screen rather than leaving a signed-out
/// Landing on screen.
struct LandingScreen: View {
    // `@StateObject`, not `@ObservedObject`: SwiftUI owns the view model
    // across re-evaluations of this view, so an ancestor rebuild cannot
    // swap a loaded screen for a fresh one that re-fires `GET /api/home`.
    @StateObject private var viewModel: LandingViewModel

    /// Fires when the session has ended (a `401` on load, or a `Log out`
    /// tap). Defaults to a no-op so previews and direct constructions
    /// keep compiling; `RootView` supplies the real transition.
    var onSignedOut: () -> Void = {}

    @MainActor
    init(viewModel: LandingViewModel, onSignedOut: @escaping () -> Void = {}) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onSignedOut = onSignedOut
    }

    /// What `body` renders, as a plain value.
    ///
    /// Extracted for the same reason `RootView.destination(isSignedIn:)`
    /// was: `body`'s `some View` is opaque and this project takes no
    /// snapshot/inspection dependency, so without this the branch `body`
    /// actually picks would not be observable by any test.
    enum Screen {
        case loading
        case content(LandingContent)
        case failure(message: String)
        /// The session is gone; `onSignedOut` has been/will be fired and
        /// `RootView` swaps this screen out for `LoginView`.
        case signedOut
    }

    /// The pure mapping `body` switches over — a function of the view
    /// model's state alone, so the failure copy and the four branches
    /// can be pinned without constructing a `LandingScreen`.
    static func screen(for state: LandingViewModel.ViewState) -> Screen {
        switch state {
        case .loading:
            return .loading
        case .loaded(let content):
            return .content(content)
        case .failed:
            return .failure(message: LandingViewModel.unableToLoadMessage)
        case .unauthorized:
            return .signedOut
        }
    }

    var body: some View {
        Group {
            switch Self.screen(for: viewModel.state) {
            case .loading:
                loadingView
            case .content(let content):
                LandingView(content: content, onLogOut: handleLogOutTap)
            case .failure(let message):
                failureView(message: message)
            case .signedOut:
                // Nothing to draw: the root switch is replacing this
                // screen with `LoginView`.
                Color.clear
            }
        }
        // One load per appearance — `.task` fires when the view appears
        // and is cancelled when it goes away. Nothing polls and nothing
        // auto-retries; `Retry` is the only other trigger.
        .task { await load() }
    }

    /// The first-appearance load and the `Retry` re-load, including the
    /// session-ended hop. A named `async` method (rather than an inline
    /// closure in `body`) so tests can await exactly what the screen
    /// runs without a view-inspection dependency this project does not
    /// take.
    func load() async {
        await viewModel.load()
        notifyIfSignedOut()
    }

    /// The `Retry` button's action. Returns the kicked-off `Task` so a
    /// test can await its completion deterministically instead of racing
    /// a fire-and-forget async call — the same shape as
    /// `LoginView.handleSignInTap()`.
    @discardableResult
    func handleRetryTap() -> Task<Void, Never> {
        Task { await load() }
    }

    /// The `Log out` bar's action: discard the in-memory session (there
    /// is no logout endpoint — docs/bootstrap.md §10.2) and return to
    /// Login.
    func handleLogOutTap() {
        viewModel.logOut()
        onSignedOut()
    }

    /// Fires `onSignedOut` exactly when the view model has landed in its
    /// session-ended state. Called from `load()` rather than from an
    /// `.onChange` in `body`, because `body` never runs for a view a
    /// unit test constructs directly.
    private func notifyIfSignedOut() {
        if case .signedOut = Self.screen(for: viewModel.state) {
            onSignedOut()
        }
    }

    private var loadingView: some View {
        VStack {
            ProgressView()
                .accessibilityIdentifier("landing.spinner")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.background.ignoresSafeArea())
    }

    private func failureView(message: String) -> some View {
        VStack(spacing: 16) {
            Text(message)
                .font(.body)
                .foregroundColor(Palette.valueText)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("landing.error")

            Button {
                handleRetryTap()
            } label: {
                Text("Retry")
                    .font(.headline)
                    .foregroundColor(Palette.valueText)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Palette.border, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("landing.retry")
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.background.ignoresSafeArea())
    }
}

#Preview {
    LandingScreen(
        viewModel: LandingViewModel(sessionStore: SessionStore())
    )
}
