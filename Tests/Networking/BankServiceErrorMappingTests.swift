import XCTest
@testable import MBQuickDemoiOSClient03

/// `URLProtocol`-stubbed tests (no real network) asserting
/// `URLSessionBankService` maps HTTP/transport outcomes to
/// `BankServiceError` per docs/bootstrap.md's endpoint contract:
/// - `POST /api/login` 401 -> `.invalidCredentials`
/// - any other authenticated call (e.g. `GET /api/home`) 401 -> `.unauthorized`
/// - unreachable host / any non-HTTP failure -> `.transportFailure`
final class BankServiceErrorMappingTests: XCTestCase {
    override func setUp() {
        super.setUp()
        StubURLProtocol.reset()
    }

    override func tearDown() {
        StubURLProtocol.reset()
        super.tearDown()
    }

    private func makeService() throws -> URLSessionBankService {
        URLSessionBankService(
            baseURL: try XCTUnwrap(URL(string: "https://example.invalid")),
            session: StubURLProtocol.makeSession()
        )
    }

    func test_signIn_mapsLoginHTTP401_toInvalidCredentials() async throws {
        StubURLProtocol.stub = StubURLProtocol.Stub(
            statusCode: 401,
            data: Data(#"{"error": "Incorrect username or password."}"#.utf8)
        )
        let service = try makeService()

        do {
            _ = try await service.signIn(username: "bankuser.one@acmebank.com", password: "wrong")
            XCTFail("Expected signIn to throw")
        } catch let error as BankServiceError {
            XCTAssertEqual(error, .invalidCredentials)
        }
    }

    func test_loadHome_mapsHTTP401_toUnauthorized() async throws {
        StubURLProtocol.stub = StubURLProtocol.Stub(
            statusCode: 401,
            data: Data(#"{"error": "Unauthorized"}"#.utf8)
        )
        let service = try makeService()

        do {
            _ = try await service.loadHome(token: "stale-token")
            XCTFail("Expected loadHome to throw")
        } catch let error as BankServiceError {
            XCTAssertEqual(error, .unauthorized)
        }
    }

    func test_loadHome_mapsUnreachableHost_toTransportFailure() async throws {
        StubURLProtocol.requestError = URLError(.cannotFindHost)
        let service = try makeService()

        do {
            _ = try await service.loadHome(token: "tok-123")
            XCTFail("Expected loadHome to throw")
        } catch let error as BankServiceError {
            guard case .transportFailure = error else {
                return XCTFail("Expected .transportFailure, got \(error)")
            }
        }
    }

    func test_signIn_mapsUnreachableHost_toTransportFailure() async throws {
        StubURLProtocol.requestError = URLError(.notConnectedToInternet)
        let service = try makeService()

        do {
            _ = try await service.signIn(username: "bankuser.one@acmebank.com", password: "Password123")
            XCTFail("Expected signIn to throw")
        } catch let error as BankServiceError {
            guard case .transportFailure = error else {
                return XCTFail("Expected .transportFailure, got \(error)")
            }
        }
    }
}
