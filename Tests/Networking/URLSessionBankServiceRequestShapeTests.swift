import XCTest
@testable import MBQuickDemoiOSClient03

/// Pins the *shape* of what `URLSessionBankService` puts on the wire —
/// method, path, headers, body — by reading `StubURLProtocol`'s recorded
/// traffic, and exercises the 200 branch of `signIn`, which was previously
/// only covered by decoding a payload with a bare `JSONDecoder` in
/// `ContractModelsTests`.
///
/// These are the regressions that otherwise ship green: drop the `Bearer `
/// prefix or rename the `Authorization` header and the Mock Backend answers
/// 401, which `validate` faithfully maps to `.unauthorized` and the Landing
/// screen faithfully renders as "your session expired" — a bounce back to
/// Login with a green suite behind it.
final class URLSessionBankServiceRequestShapeTests: XCTestCase {
    override func setUp() {
        super.setUp()
        StubURLProtocol.reset()
    }

    override func tearDown() {
        StubURLProtocol.reset()
        super.tearDown()
    }

    private func makeService(baseURLString: String = "https://example.invalid") throws -> URLSessionBankService {
        URLSessionBankService(
            baseURL: try XCTUnwrap(URL(string: baseURLString)),
            session: StubURLProtocol.makeSession()
        )
    }

    private func lastRecordedRequest() throws -> URLRequest {
        try XCTUnwrap(StubURLProtocol.recordedRequests.last, "No request reached StubURLProtocol")
    }

    /// Resolves the outer "was a request recorded" optional separately from
    /// the inner "did it carry a body" one, so a missing request can never
    /// masquerade as an empty body.
    private func lastRecordedBody() throws -> Data? {
        try XCTUnwrap(StubURLProtocol.recordedBodies.last, "No request reached StubURLProtocol")
    }

    // MARK: - GET /api/home

    func test_loadHome_sendsGETToApiHome_withTheTokenAsABearerCredential() async throws {
        StubURLProtocol.stub = StubURLProtocol.Stub(statusCode: 200, data: ContractFixtures.homeData)
        let service = try makeService()

        _ = try await service.loadHome(token: "mock-token-cust-1002")

        let request = try lastRecordedRequest()
        XCTAssertEqual(StubURLProtocol.recordedRequests.count, 1)
        XCTAssertEqual(request.httpMethod, "GET")
        XCTAssertEqual(request.url?.path, "/api/home")
        XCTAssertEqual(
            request.value(forHTTPHeaderField: "Authorization"),
            "Bearer mock-token-cust-1002",
            "The contract's bearerAuth scheme requires exactly 'Bearer <token>'"
        )
        XCTAssertNil(try lastRecordedBody(), "GET /api/home must not carry a request body")
    }

    // MARK: - POST /api/login

    func test_signIn_sendsPOSTToApiLogin_withJSONCredentialsBody() async throws {
        StubURLProtocol.stub = StubURLProtocol.Stub(statusCode: 200, data: ContractFixtures.loginData)
        let service = try makeService()

        _ = try await service.signIn(username: "bankuser.one@acmebank.com", password: "Password123")

        let request = try lastRecordedRequest()
        XCTAssertEqual(StubURLProtocol.recordedRequests.count, 1)
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.url?.path, "/api/login")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
        XCTAssertNil(
            request.value(forHTTPHeaderField: "Authorization"),
            "Login is the unauthenticated call — it must not send a credential header"
        )

        // Read from recordedBodies, not request.httpBody: URLSession hands
        // URLProtocol the payload on httpBodyStream, so an assertion against
        // httpBody would silently pass on nil.
        let body = try XCTUnwrap(try lastRecordedBody(), "POST /api/login must carry a JSON body")
        let decodedBody = try JSONDecoder().decode(ApiLoginPostRequest.self, from: body)
        XCTAssertEqual(decodedBody.username, "bankuser.one@acmebank.com")
        XCTAssertEqual(decodedBody.password, "Password123")
    }

    /// The 200 branch of `signIn` end-to-end through the service — status
    /// validation and decoding included — against the contract's own
    /// `POST /api/login` example.
    func test_signIn_returnsTheDecodedContractPayload_onHTTP200() async throws {
        StubURLProtocol.stub = StubURLProtocol.Stub(statusCode: 200, data: ContractFixtures.loginData)
        let service = try makeService()

        let response = try await service.signIn(
            username: "bankuser.one@acmebank.com",
            password: "Password123"
        )

        XCTAssertEqual(response.token, "mock-token-cust-1002")
        XCTAssertEqual(response.customerId, "cust-1002")
        XCTAssertEqual(response.firstName, "Bankuser")
    }

    // MARK: - Base URL handling

    /// `baseURL.appendingPathComponent` is where a trailing slash on
    /// `BASE_URL` (`Config/*.xcconfig` -> Info.plist) could quietly become
    /// `//api/login` and 404. `ConfigurationTests` can't catch it because it
    /// never builds a request.
    func test_requestPath_isStable_whetherOrNotTheBaseURLHasATrailingSlash() async throws {
        for baseURLString in ["https://example.invalid", "https://example.invalid/"] {
            StubURLProtocol.reset()
            StubURLProtocol.stub = StubURLProtocol.Stub(statusCode: 200, data: ContractFixtures.loginData)
            let service = try makeService(baseURLString: baseURLString)

            _ = try await service.signIn(username: "bankuser.one@acmebank.com", password: "Password123")

            XCTAssertEqual(
                try lastRecordedRequest().url?.path,
                "/api/login",
                "base URL under test: \(baseURLString)"
            )
        }
    }
}
