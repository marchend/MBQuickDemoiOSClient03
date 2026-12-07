import SwiftUI

/// The static, presentational Login screen (docs/bootstrap.md §4.1): a
/// decorative Okta-branded browser-chrome strip, the Acme hexagon logo,
/// title/subtitle, labelled Username and masked Password fields, a "Keep
/// me signed in" checkbox, a full-width Sign in button, and a footer
/// pinned to the bottom.
///
/// Nothing here talks to Okta, validates input, or navigates — the Sign
/// in button is enabled but its tap handler is a no-op. Behaviour
/// (disabled-button hint, spinner, inline errors, real auth) lands in a
/// follow-up story.
struct LoginView: View {
    @StateObject private var viewModel = LoginViewModel()
    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case username
        case password
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                BrowserChromeBar()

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
                        keepSignedInRow
                    }

                    signInButton
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }
        }
        .background(Colors.background)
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

            TextField("", text: $viewModel.username, prompt: placeholder("Enter your username"))
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .focused($focusedField, equals: .username)
                .foregroundColor(Colors.textPrimary)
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
                        TextField("", text: $viewModel.password, prompt: placeholder("Enter your password"))
                            .accessibilityIdentifier("login.password.visible")
                    } else {
                        SecureField("", text: $viewModel.password, prompt: placeholder("Enter your password"))
                            .accessibilityIdentifier("login.password.masked")
                    }
                }
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .focused($focusedField, equals: .password)
                .foregroundColor(Colors.textPrimary)

                Button {
                    viewModel.toggleShowPassword()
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
            // No-op in this slice — real sign-in behaviour (validation,
            // network call, navigation to Landing) is a follow-up story.
        } label: {
            Text("Sign in")
                .font(.headline)
                .foregroundColor(Colors.surface)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
        }
        .background(Colors.navy)
        .cornerRadius(8)
        .accessibilityIdentifier("login.signIn")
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

    /// Explicit placeholder colour (`Colors.placeholder`, `#8A8F98`) on
    /// every placeholder `Text`. The platform default placeholder renders
    /// blue on iOS 26, which reads as a filled-in value — this app never
    /// inherits the platform default (docs/bootstrap.md §4).
    private func placeholder(_ text: String) -> Text {
        Text(text).foregroundColor(Colors.placeholder)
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
