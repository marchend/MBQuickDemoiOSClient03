import Foundation

/// The service seam between view models and the network. Typed directly
/// against the contract-generated models under
/// `Generated/acme-mock-backend-home-v1/` — the tree `project.yml`
/// compiles, and the one generated from the published spec
/// (`contracts/acme-mock-backend-home-v1.openapi.yaml`) — no parallel
/// hand-rolled DTOs.
///
/// Behind a protocol so Login/Landing view model tests can inject
/// `StubBankService` instead of exercising real `URLSession` traffic.
protocol BankServiceProtocol {
    /// `POST /api/login`. Throws `BankServiceError.invalidCredentials` on a
    /// 401, `.transportFailure` on any other failure to obtain a decoded
    /// response.
    func signIn(username: String, password: String) async throws -> ApiLoginPost200Response

    /// `GET /api/home`, authenticated with `token` as a Bearer credential.
    /// Throws `BankServiceError.unauthorized` on a 401, `.transportFailure`
    /// on any other failure to obtain a decoded response.
    func loadHome(token: String) async throws -> ApiHomeGet200Response
}
