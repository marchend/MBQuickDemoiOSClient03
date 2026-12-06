import Foundation

/// Holds the signed-in session for the lifetime of the app process only.
///
/// Per docs/bootstrap.md: "The session lives in memory. It does not survive
/// relaunch." There is deliberately no Keychain or `UserDefaults` usage
/// anywhere in this type — signing out (or simply quitting the app) is the
/// only way the session goes away, and relaunching always starts signed
/// out.
@MainActor
final class SessionStore: ObservableObject {
    /// The bearer token returned by `POST /api/login`, used as the
    /// `Authorization` header for `GET /api/home`. `nil` means signed out.
    @Published private(set) var token: String?

    /// The signed-in customer's first name, used for the Landing screen's
    /// greeting. `nil` means signed out.
    @Published private(set) var customerFirstName: String?

    /// Whether a session is currently established.
    var isSignedIn: Bool {
        token != nil
    }

    init(token: String? = nil, customerFirstName: String? = nil) {
        self.token = token
        self.customerFirstName = customerFirstName
    }

    /// Establishes the in-memory session after a successful `POST
    /// /api/login`.
    func signIn(token: String, customerFirstName: String) {
        self.token = token
        self.customerFirstName = customerFirstName
    }

    /// Discards the in-memory session. There is no logout endpoint (per
    /// docs/bootstrap.md) — logging out is purely this client-side token
    /// discard.
    func signOut() {
        token = nil
        customerFirstName = nil
    }
}
