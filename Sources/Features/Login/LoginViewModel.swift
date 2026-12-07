import Foundation

/// Minimal, cosmetic view-state for the static Login screen
/// (docs/bootstrap.md §4.1). This slice holds only the local UI state
/// needed to make the password mask-reveal and the "Keep me signed in"
/// checkbox interactive — there is no `signIn()` action, no validation,
/// and no networking here. Real sign-in behaviour (disabled-button hint,
/// spinner, inline errors, calling `BankServiceProtocol`) is explicitly
/// deferred to a follow-up story.
@MainActor
final class LoginViewModel: ObservableObject {
    @Published var username: String
    @Published var password: String
    @Published private(set) var isPasswordVisible: Bool
    @Published private(set) var isKeepSignedInOn: Bool

    init(
        username: String = "",
        password: String = "",
        isPasswordVisible: Bool = false,
        isKeepSignedInOn: Bool = false
    ) {
        self.username = username
        self.password = password
        self.isPasswordVisible = isPasswordVisible
        self.isKeepSignedInOn = isKeepSignedInOn
    }

    /// Toggles whether the password field renders as plain text or masked.
    func toggleShowPassword() {
        isPasswordVisible.toggle()
    }

    /// Toggles the "Keep me signed in" checkbox. Purely cosmetic in this
    /// slice — the session never persists across relaunch regardless of
    /// this value (docs/bootstrap.md: "'Keep me signed in' is cosmetic for
    /// this slice (confirmed with the client)").
    func toggleKeepSignedIn() {
        isKeepSignedInOn.toggle()
    }
}
