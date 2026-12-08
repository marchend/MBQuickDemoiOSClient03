import Foundation

/// Builds the app-wide `BankServiceProtocol`.
///
/// Composition of the networking seam belongs next to the seam itself
/// (`BankServiceProtocol`, `URLSessionBankService`, `BankServiceError`),
/// not inside a feature view model: `RootView` needs the production
/// service to hand to whichever screen asks for it, and a Login-owned
/// factory made the Login feature the owner of app-level wiring every
/// other feature would have to reach into.
enum BankServiceFactory {
    /// Production entry point: the real network service, configured from
    /// Info.plist's `API_BASE_URL` (fed by `Config/*.xcconfig`).
    ///
    /// A missing or unparseable `API_BASE_URL` is a build-configuration
    /// defect, never a runtime condition the customer can cause, so it is
    /// made loud for whoever broke it while still being survivable:
    ///
    /// - Debug builds trap via `assertionFailure`, naming the key and the
    ///   files that set it. Without this, a misconfigured scheme is
    ///   indistinguishable from the Mock Backend being down — both render
    ///   the same pinned "Unable to reach the server" copy.
    /// - Release builds return `UnconfiguredBankService`, which fails
    ///   every call with the same pinned copy rather than crashing the app
    ///   at launch (or crashing a `#Preview`, where `assertionFailure` is
    ///   the desired behaviour anyway).
    static func makeDefault(bundle: Bundle = .main) -> BankServiceProtocol {
        let service = resolve(bundle: bundle)
        if service is UnconfiguredBankService {
            assertionFailure(UnconfiguredBankService.diagnostic)
        }
        return service
    }

    /// The resolution step without the debug trap, so a test can exercise
    /// the misconfigured-bundle fallback (which is the whole point of the
    /// type) without `makeDefault`'s `assertionFailure` aborting the test
    /// run.
    static func resolve(bundle: Bundle = .main) -> BankServiceProtocol {
        do {
            return try URLSessionBankService(bundle: bundle)
        } catch {
            #if DEBUG
            print("[BankServiceFactory] configuration defect — \(UnconfiguredBankService.diagnostic)")
            #endif
            return UnconfiguredBankService()
        }
    }
}

/// Fallback `BankServiceProtocol` used only when `API_BASE_URL` cannot be
/// read — every call fails with a diagnostics-only transport message
/// instead of the app having no service at all.
///
/// `BankServiceError.transportFailure`'s `message` is diagnostics-only:
/// `LoginViewModel` renders the pinned `unreachableServerMessage` for
/// every transport failure and never shows this string to a customer,
/// which is why it may name internal files.
struct UnconfiguredBankService: BankServiceProtocol {
    static let diagnostic = """
        API_BASE_URL is missing or invalid in the app's Info.plist, so no \
        network call can be made. Check BASE_URL in Config/Debug.xcconfig / \
        Config/Release.xcconfig and INFOPLIST_FILE in project.yml.
        """

    func signIn(username: String, password: String) async throws -> ApiLoginPost200Response {
        throw BankServiceError.transportFailure(message: Self.diagnostic)
    }

    func loadHome(token: String) async throws -> ApiHomeGet200Response {
        throw BankServiceError.transportFailure(message: Self.diagnostic)
    }
}
