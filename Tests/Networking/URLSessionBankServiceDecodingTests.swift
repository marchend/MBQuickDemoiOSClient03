import XCTest
@testable import MBQuickDemoiOSClient03

/// Two things this covers that a trimmed fixture could not:
///
/// 1. The **full** `GET /api/home` contract example decodes — four
///    accounts and five transactions, including the per-account optionality
///    (`availableCredit` present only on the CREDIT account, `currency`
///    absent from exactly that one) the Landing screen has to survive.
/// 2. A payload that no longer matches
///    `Generated/acme-mock-backend-home-v1/` — contract drift — still maps to
///    `.transportFailure`, but with the offending field preserved in the
///    diagnostics-only `message` instead of collapsed into "Unable to parse
///    the server's response."
///
/// Since the published contract marks the login and home fields
/// `required`, "a 200 that is missing a field" is one of those drift
/// cases: it is caught here, by name, rather than by an optional-unwrap
/// guard in a view model.
final class URLSessionBankServiceDecodingTests: XCTestCase {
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

    /// Runs `loadHome` against `data` and returns the `message` of the
    /// `.transportFailure` it is expected to throw.
    private func transportFailureMessageFromLoadHome(
        stubbing data: Data,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async throws -> String {
        StubURLProtocol.stub = StubURLProtocol.Stub(statusCode: 200, data: data)
        let service = try makeService()

        do {
            _ = try await service.loadHome(token: "mock-token-cust-1002")
            XCTFail("Expected loadHome to throw on a drifted payload", file: file, line: line)
            return ""
        } catch let error as BankServiceError {
            guard case let .transportFailure(message) = error else {
                XCTFail("Expected .transportFailure, got \(error)", file: file, line: line)
                return ""
            }
            return message
        }
    }

    // MARK: - The full contract example

    func test_loadHome_decodesTheFullContractExample_withPerAccountOptionality() async throws {
        StubURLProtocol.stub = StubURLProtocol.Stub(statusCode: 200, data: ContractFixtures.homeData)
        let service = try makeService()

        let home = try await service.loadHome(token: "mock-token-cust-1002")

        XCTAssertEqual(home.customer.customerId, "cust-1002")
        XCTAssertEqual(home.customer.firstName, "Bankuser")
        XCTAssertEqual(home.customer.phoneNumber, "+1-647-555-0198")
        XCTAssertEqual(home.customer.authProvider, "Okta")

        let accounts = home.accounts
        XCTAssertEqual(accounts.map(\.accountId), ["acct-11", "acct-12", "acct-13", "acct-14"])
        XCTAssertEqual(accounts.map(\.type), [.chequing, .savings, .credit, .investment])
        XCTAssertEqual(accounts.map(\.maskedNumber), ["3310", "7765", "4490", "8821"])

        // The CREDIT account is the shape that bites: it carries
        // availableCredit and omits currency entirely.
        let credit = try XCTUnwrap(accounts.first { $0.type == .credit })
        XCTAssertEqual(credit.availableCredit, 4756.90)
        XCTAssertNil(credit.currency, "acct-13 omits currency in the contract example")
        XCTAssertEqual(credit.balance, -243.10)

        // Every other account is the mirror image: currency, no credit line.
        for account in accounts where account.type != .credit {
            XCTAssertEqual(account.currency, "CAD", "account \(account.accountId)")
            XCTAssertNil(account.availableCredit, "account \(account.accountId)")
        }

        let transactions = home.recentTransactions
        XCTAssertEqual(
            transactions.map(\.transactionId),
            ["txn-105", "txn-104", "txn-103", "txn-102", "txn-101"],
            "docs/bootstrap.md: transactions are rendered in the order returned"
        )
    }

    // MARK: - Contract drift diagnostics

    /// The exact drift the date strategy exists to catch: the backend
    /// starts sending `postedDate` as full ISO-8601.
    func test_loadHome_driftedDateFormat_namesTheFieldInTheDiagnosticMessage() async throws {
        let drifted = ContractFixtures.homeJSON.replacingOccurrences(
            of: #""postedDate": "2024-05-20""#,
            with: #""postedDate": "2024-05-20T00:00:00Z""#
        )
        XCTAssertNotEqual(drifted, ContractFixtures.homeJSON, "The drift substitution must actually apply")

        let message = try await transportFailureMessageFromLoadHome(stubbing: Data(drifted.utf8))

        XCTAssertTrue(
            message.contains("recentTransactions[0].postedDate"),
            "Diagnostic should name the offending coding path, got: \(message)"
        )
        XCTAssertTrue(
            message.contains("ApiHomeGet200Response"),
            "Diagnostic should name the contract type being decoded, got: \(message)"
        )
    }

    /// A field whose JSON type changes under the app — here `balance`
    /// arriving as a string.
    func test_loadHome_driftedFieldType_namesTheFieldAndTheExpectedTypeInTheDiagnosticMessage() async throws {
        let drifted = ContractFixtures.homeJSON.replacingOccurrences(
            of: #""balance": 1542.88"#,
            with: #""balance": "1542.88""#
        )
        XCTAssertNotEqual(drifted, ContractFixtures.homeJSON, "The drift substitution must actually apply")

        let message = try await transportFailureMessageFromLoadHome(stubbing: Data(drifted.utf8))

        XCTAssertTrue(
            message.contains("accounts[0].balance"),
            "Diagnostic should name the offending coding path, got: \(message)"
        )
        XCTAssertTrue(
            message.contains("typeMismatch"),
            "Diagnostic should name the DecodingError kind, got: \(message)"
        )
    }

    /// A body that isn't JSON at all (a proxy error page, say) still maps to
    /// `.transportFailure` — the enum stays three-case per
    /// docs/bootstrap.md — and still says what went wrong.
    func test_loadHome_nonJSONBody_stillMapsToTransportFailure_withADiagnostic() async throws {
        let message = try await transportFailureMessageFromLoadHome(
            stubbing: Data("<html><body>502 Bad Gateway</body></html>".utf8)
        )

        XCTAssertTrue(
            message.contains("ApiHomeGet200Response"),
            "Diagnostic should name the contract type being decoded, got: \(message)"
        )
        XCTAssertFalse(message.isEmpty)
    }

    // MARK: - POST /api/login required fields

    /// The case `LoginViewModel` used to guard with `guard let token`.
    /// `token` is `required` in `contracts/acme-bff-login-v1.openapi.yaml`,
    /// so a 200 without one is contract drift and fails HERE: the customer
    /// still sees the pinned `unreachableServerMessage` (every
    /// `.transportFailure` renders it), while the engineer gets the
    /// missing field's name in the DEBUG log instead of a silent
    /// optional-unwrap in a view model.
    func test_signIn_200WithoutAToken_mapsToTransportFailure_namingTheMissingField() async throws {
        let missingToken = ContractFixtures.loginJSON.replacingOccurrences(
            of: #""token": "mock-token-cust-1002","#,
            with: ""
        )
        XCTAssertNotEqual(
            missingToken,
            ContractFixtures.loginJSON,
            "The drift substitution must actually apply"
        )

        StubURLProtocol.stub = StubURLProtocol.Stub(statusCode: 200, data: Data(missingToken.utf8))
        let service = try makeService()

        do {
            _ = try await service.signIn(
                username: "bankuser.one@acmebank.com",
                password: "Password123"
            )
            XCTFail("Expected signIn to throw when the 200 response carries no token")
        } catch let error as BankServiceError {
            guard case let .transportFailure(message) = error else {
                XCTFail("Expected .transportFailure, got \(error)")
                return
            }
            XCTAssertTrue(
                message.contains("token"),
                "Diagnostic should name the missing field, got: \(message)"
            )
            XCTAssertTrue(
                message.contains("keyNotFound"),
                "Diagnostic should name the DecodingError kind, got: \(message)"
            )
        }
    }
}
