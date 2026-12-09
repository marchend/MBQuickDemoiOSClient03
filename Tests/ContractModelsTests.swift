import XCTest
@testable import MBQuickDemoiOSClient03

/// Proves the generated contract tree is genuinely compiled and usable,
/// not committed dead weight.
///
/// `Generated/acme-mock-backend-home-v1/` — the tree generated from the
/// published `contracts/acme-mock-backend-home-v1.openapi.yaml` — is the one in the app
/// target's `sources` (see `project.yml`), and the `JSONEncodable` symbol
/// its models conform to is supplied by
/// `Sources/Contract/JSONEncodable.swift`. These
/// tests reference the generated types directly, so if the tree ever stops
/// compiling — or is dropped from the target again — this file fails to
/// build instead of the suite staying green over unused files. That matters
/// because the moment the contract types don't build, the cheapest path for
/// the networking PR becomes a hand-written shadow DTO.
final class ContractModelsTests: XCTestCase {
    private func sampleHomeResponse() -> ApiHomeGet200Response {
        ApiHomeGet200Response(
            customer: Customer(
                customerId: "c-1",
                firstName: "Ada",
                lastName: "Lovelace",
                phoneNumber: "+44 20 7946 0000",
                authProvider: "okta"
            ),
            accounts: [
                Account(
                    accountId: "a-1",
                    name: "Everyday",
                    type: .chequing,
                    maskedNumber: "4321",
                    balance: 1234.56,
                    currency: "GBP",
                    availableCredit: nil
                )
            ],
            recentTransactions: [
                Transaction(
                    transactionId: "t-1",
                    description: "Coffee",
                    amount: -3.5,
                    postedDate: Date(timeIntervalSince1970: 1_700_000_000)
                )
            ]
        )
    }

    func test_generatedHomeResponse_roundTripsThroughCodable() throws {
        let original = sampleHomeResponse()

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(ApiHomeGet200Response.self, from: data)

        XCTAssertEqual(decoded, original)
    }

    func test_generatedLoginTypes_decodeTheContractPayloadShape() throws {
        let payload = Data(
            """
            {"token": "tok-123", "customerId": "c-1", "firstName": "Ada"}
            """.utf8
        )

        let decoded = try JSONDecoder().decode(ApiLoginPost200Response.self, from: payload)

        XCTAssertEqual(decoded.token, "tok-123")
        XCTAssertEqual(decoded.customerId, "c-1")
        XCTAssertEqual(decoded.firstName, "Ada")
    }

    /// `token`/`customerId`/`firstName` are `required` in
    /// `contracts/acme-bff-login-v1.openapi.yaml`, so the generated model
    /// declares them non-optional and a 200 without a token fails HERE,
    /// at the decode boundary — it can never reach `LoginViewModel` as a
    /// `nil` to be guarded against. If the compiled tree ever regresses to
    /// the all-optional shape, this test stops compiling or stops
    /// throwing, which is exactly the signal we want.
    func test_generatedLoginResponse_rejectsA200WithoutAToken() {
        let payload = Data(#"{"customerId": "c-1", "firstName": "Ada"}"#.utf8)

        XCTAssertThrowsError(
            try JSONDecoder().decode(ApiLoginPost200Response.self, from: payload)
        ) { error in
            guard
                let decodingError = error as? DecodingError,
                case let .keyNotFound(key, _) = decodingError
            else {
                XCTFail("Expected DecodingError.keyNotFound, got \(error)")
                return
            }
            XCTAssertEqual(key.stringValue, "token")
        }
    }

    /// `Account.type` is an enum in the published contract, not a free
    /// string — an unknown value is contract drift and must not decode.
    func test_generatedAccountType_isAClosedEnum() throws {
        let payload = Data(
            """
            {"accountId": "a-1", "name": "Everyday", "type": "CHEQUING", \
            "maskedNumber": "4321", "balance": 1234.56, "currency": "CAD"}
            """.utf8
        )

        let decoded = try JSONDecoder().decode(Account.self, from: payload)
        XCTAssertEqual(decoded.type, .chequing)

        let drifted = Data(
            """
            {"accountId": "a-1", "name": "Everyday", "type": "CHEQUING_PLUS", \
            "maskedNumber": "4321", "balance": 1234.56, "currency": "CAD"}
            """.utf8
        )

        XCTAssertThrowsError(try JSONDecoder().decode(Account.self, from: drifted))
    }

    /// The generated models declare `: Codable, JSONEncodable, Hashable`.
    /// This exercises the `JSONEncodable` half — the conformance that had no
    /// definition in the repo before `Sources/Contract/JSONEncodable.swift`.
    func test_generatedModels_satisfyTheJSONEncodableInfrastructure() throws {
        let request = ApiLoginPostRequest(username: "ada", password: "secret")

        let json = try XCTUnwrap(request.encodeToJSON() as? [String: Any])

        XCTAssertEqual(json["username"] as? String, "ada")
        XCTAssertEqual(json["password"] as? String, "secret")
    }

    func test_generatedErrorModel_decodesTheContractErrorShape() throws {
        let payload = Data(#"{"error": "invalid_credentials"}"#.utf8)

        let decoded = try JSONDecoder().decode(ModelError.self, from: payload)

        XCTAssertEqual(decoded.error, "invalid_credentials")
    }
}
