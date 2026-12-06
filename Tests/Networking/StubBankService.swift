import Foundation
@testable import MBQuickDemoiOSClient03

/// A `BankServiceProtocol` stub for Login/Landing view model tests (future
/// stories) and for this PR's own `SessionStore`/service-seam coverage.
///
/// Configure the `Result` each call should return; every invocation is
/// recorded so a test can assert the call happened with the expected
/// arguments.
final class StubBankService: BankServiceProtocol {
    var signInResult: Result<ApiLoginPost200Response, Error>
    var loadHomeResult: Result<ApiHomeGet200Response, Error>

    private(set) var signInCalls: [(username: String, password: String)] = []
    private(set) var loadHomeCalls: [String] = []

    init(
        signInResult: Result<ApiLoginPost200Response, Error> = .failure(BankServiceError.transportFailure(message: "StubBankService not configured")),
        loadHomeResult: Result<ApiHomeGet200Response, Error> = .failure(BankServiceError.transportFailure(message: "StubBankService not configured"))
    ) {
        self.signInResult = signInResult
        self.loadHomeResult = loadHomeResult
    }

    func signIn(username: String, password: String) async throws -> ApiLoginPost200Response {
        signInCalls.append((username, password))
        return try signInResult.get()
    }

    func loadHome(token: String) async throws -> ApiHomeGet200Response {
        loadHomeCalls.append(token)
        return try loadHomeResult.get()
    }
}
