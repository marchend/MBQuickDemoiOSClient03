import SwiftUI

/// The Login screen (docs/bootstrap.md §4.1, behaviour per the MBQD3-7
/// brief): a decorative Okta-branded browser-chrome strip pinned to the
/// top (the page scrolls *under* it, it does not scroll away), the Acme
/// logo, title/subtitle, labelled Username and masked Password fields, a
/// "Keep me signed in" checkbox, a full-width Sign in button, and a
/// footer pinned to the bottom.
///
/// The Sign in button stays disabled and visibly dimmed until both
/// fields are filled in, shows a spinner while `POST /api/login` is in
/// flight, and renders `viewModel.displayMessage` under the password
/// field — the validation hint or the current inline error, never both.
/// `onSignIn` fires once `viewModel.didSignIn` flips true (a real,
/// successful sign-in), not on every tap.
struct LoginView: View {
    @StateObject private var viewModel: LoginViewModel
    @FocusState private var focusedField: Field?

    /// Fires once sign-in has actually succeeded. Defaults to a no-op so
    /// the `#Preview` below and any direct `LoginView()` construction
    /// (e.g. `Tests/MBQuickDemoiOSClient03Tests.swift`) keep compiling
    /// unchanged. `RootView` is the only caller that supplies a real
    /// closure (flips to the Landing screen).
    var onSignIn: () -> Void = {}

    // `viewModel` defaults to `nil` rather than directly to
    // `LoginViewModel()`: default-argument expressions are resolved at
    // the call site in a nonisolated context regardless of the
    // initializer's own isolation, so a `@MainActor`-isolated default
    // value is rejected there even though this whole initializer is
    // `@MainActor`. The actual construction happens inside the init
    // body instead, which genuinely runs on the main actor.
    @MainActor
    init(viewModel: LoginViewModel? = nil, onSignIn: @escaping () -> Void = {}) {
        _viewModel = StateObject(wrappedValue: viewModel ?? LoginViewModel())
        self.onSignIn = onSignIn
    }

    private enum Field: Hashable {
        case username
        case password
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                AcmeLogoView(size: 72)
                    .padding(.top, 32)

                VStack(spacing: 4) {
                    Text("Acme Bank")
                        .font(.title2.bold())
                        .foregroundColor(Colors.textPrimary)
                        .accessibilityIdentifier("login.title")

                    Text("Sign in to your account")
                        .font(.subheadline)
                        .foregroundColor(Colors.textSecondary)
                        .accessibilityIdentifier("login.subtitle")
                }

                VStack(alignment: .leading, spacing: 16) {
                    usernameField
                    passwordField
                    displayMessageView
                    keepSignedInRow
                }

                signInButton
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 32)
        }
        .background(Colors.background)
        // The chrome strip is *static*: the page scrolls under it, it does
        // not scroll away with the content. Pinned the same way as the
        // footer below — inside the ScrollView's content it would vanish
        // the moment the keyboard pushed the form up, and the
        // browser-page illusion would break.
        .safeAreaInset(edge: .top) {
            BrowserChromeBar()
        }
        .safeAreaInset(edge: .bottom) {
            footer
        }
        .preferredColorScheme(.light)
    }

    // MARK: - Fields

    private var usernameField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Username")
                .font(.footnote.bold())
                .foregroundColor(Colors.textPrimary)

            TextField("", text: $viewModel.username)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .focused($focusedField, equals: .username)
                .foregroundColor(Colors.textPrimary)
                .accessibilityLabel("Username")
                .overlay(alignment: .leading) {
                    placeholder("name@acmebank.com", isVisible: viewModel.username.isEmpty)
                }
                .padding(12)
                .background(Colors.surface)
                .overlay(fieldBorder)
                .accessibilityIdentifier("login.username")
        }
    }

    private var passwordField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Password")
                .font(.footnote.bold())
                .foregroundColor(Colors.textPrimary)

            HStack(spacing: 8) {
                Group {
                    if viewModel.isPasswordVisible {
                        TextField("", text: $viewModel.password)
                            .accessibilityIdentifier("login.password.visible")
                    } else {
                        SecureField("", text: $viewModel.password)
                            .accessibilityIdentifier("login.password.masked")
                    }
                }
                // The two branches are different view types, so toggling
                // the mask replaces the field rather than updating it.
                // `.id` makes that identity change explicit instead of
                // implicit; `togglePasswordVisibility()` puts the focus
                // back afterwards so the keyboard does not drop.
                .id(viewModel.isPasswordVisible)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .focused($focusedField, equals: .password)
                .foregroundColor(Colors.textPrimary)
                .accessibilityLabel("Password")
                .overlay(alignment: .leading) {
                    placeholder("Enter your password", isVisible: viewModel.password.isEmpty)
                }

                Button {
                    togglePasswordVisibility()
                } label: {
                    Image(systemName: viewModel.isPasswordVisible ? "eye.slash.fill" : "eye.fill")
                        .foregroundColor(Colors.textSecondary)
                }
                .accessibilityIdentifier("login.togglePasswordVisibility")
                .accessibilityLabel(viewModel.isPasswordVisible ? "Hide password" : "Show password")
            }
            .padding(12)
            .background(Colors.surface)
            .overlay(fieldBorder)
        }
    }

    /// The single message slot under the password field: the validation
    /// hint when exactly one field is filled in, the current inline
    /// error otherwise — never both (`viewModel.displayMessage` is the
    /// only source of truth for which one, if either, is showing).
    /// Rendered in `textSecondary`, the app's non-destructive grey — this
    /// palette has no red (see `Colors`), so a wrong-password message
    /// reads as informational, not alarming.
    @ViewBuilder
    private var displayMessageView: some View {
        if let message = viewModel.displayMessage {
            Text(message)
                .font(.footnote)
                .foregroundColor(Colors.textSecondary)
                .accessibilityIdentifier("login.message")
        }
    }

    private var keepSignedInRow: some View {
        Button {
            viewModel.toggleKeepSignedIn()
        } label: {
            HStack(spacing: 8) {
                CheckboxView(isChecked: viewModel.isKeepSignedInOn)
                Text("Keep me signed in")
                    .font(.footnote)
                    .foregroundColor(Colors.textPrimary)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("login.keepSignedIn")
        .accessibilityValue(viewModel.isKeepSignedInOn ? "Checked" : "Unchecked")
    }

    private var signInButton: some View {
        Button {
            handleSignInTap()
        } label: {
            HStack(spacing: 8) {
                if viewModel.isLoading {
                    ProgressView()
                        .tint(Colors.surface)
                        .accessibilityIdentifier("login.signIn.spinner")
                }
                Text("Sign in")
                    .font(.headline)
                    .foregroundColor(Colors.surface)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
        }
        .background(Colors.navy)
        // A single source of truth (`isSignInEnabled`) drives both the
        // real `disabled` guard and the dimmed appearance, so the two
        // can never drift out of sync with each other.
        .opacity(viewModel.isSignInEnabled ? 1 : 0.5)
        .cornerRadius(8)
        .disabled(!viewModel.isSignInEnabled)
        .accessibilityIdentifier("login.signIn")
    }

    /// The Sign in button's action, pulled out to a named method (rather
    /// than an inline closure) so `LoginViewTests` can invoke exactly what
    /// the button invokes without a view-inspection dependency this
    /// project does not take. Returns the kicked-off `Task` so tests can
    /// `await` its completion deterministically instead of racing a
    /// fire-and-forget async call.
    ///
    /// `onSignIn` is invoked directly here, right after a successful
    /// `signIn()`, rather than through a `.onChange(of: viewModel.didSignIn)`
    /// in `body`: `body` is never evaluated unless this view is actually
    /// installed into a live SwiftUI view graph, so a unit test that
    /// constructs `LoginView` and calls `handleSignInTap()` directly (as
    /// `LoginViewTests` and `RootViewTests` do) would never observe the
    /// `onChange` firing. Calling it here means `onSignIn` fires exactly
    /// once per successful sign-in regardless of whether `body` ever runs.
    @discardableResult
    func handleSignInTap() -> Task<Void, Never> {
        Task {
            await viewModel.signIn()
            if viewModel.didSignIn {
                onSignIn()
            }
        }
    }

    private var footer: some View {
        Text("Secured by okta")
            .font(.caption)
            .foregroundColor(Colors.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Colors.background)
            .accessibilityIdentifier("login.footer")
    }

    private var fieldBorder: some View {
        RoundedRectangle(cornerRadius: 8)
            .stroke(Colors.border, lineWidth: 1)
    }

    /// Placeholder text drawn as an overlay `Text` rather than through
    /// `TextField(prompt:)`.
    ///
    /// `prompt:` renders in the field's *placeholder* style, and a
    /// `foregroundColor` carried on the prompt `Text` is dropped on
    /// several iOS versions — the system substitutes its own placeholder
    /// colour. That failure is silent: the source would still say
    /// `Colors.placeholder` while the screen rendered the platform blue
    /// that reads as a filled-in value, which is exactly the defect
    /// docs/bootstrap.md §4 rule 1 exists to stop, and nothing in the
    /// unit suite renders a view to catch it. An overlay `Text` is
    /// ordinary text: `#8A8F98` is set by us and cannot be substituted.
    ///
    /// Hidden once the field has content, never hit-tested (taps fall
    /// through to the field), and hidden from VoiceOver — each field
    /// carries its own `accessibilityLabel`, which `prompt:` used to
    /// supply.
    private func placeholder(_ text: String, isVisible: Bool) -> some View {
        Text(text)
            .font(.body)
            .foregroundColor(Colors.placeholder)
            .opacity(isVisible ? 1 : 0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// Flips the password mask and, when the password field was focused,
    /// re-asserts that focus.
    ///
    /// `TextField` and `SecureField` are different view types, so the
    /// mask toggle tears the focused field down and builds a new one.
    /// Without restoring focus the keyboard dismisses mid-typing and the
    /// customer has to tap back into the field to carry on. The text
    /// itself lives on the view model and is unaffected either way. The
    /// hop through `Task` defers the focus write until after SwiftUI has
    /// installed the replacement field — assigning it in the same turn
    /// targets the field that is on its way out.
    private func togglePasswordVisibility() {
        let wasFocused = focusedField == .password
        viewModel.toggleShowPassword()
        guard wasFocused else { return }

        Task { @MainActor in
            focusedField = .password
        }
    }
}

/// Square checkbox indicator for "Keep me signed in" — visually and
/// programmatically distinct checked/unchecked states.
private struct CheckboxView: View {
    let isChecked: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(isChecked ? Colors.navy : Colors.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Colors.border, lineWidth: 1)
            )
            .frame(width: 20, height: 20)
            .overlay(
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Colors.surface)
                    .opacity(isChecked ? 1 : 0)
            )
    }
}

#Preview {
    LoginView()
}
