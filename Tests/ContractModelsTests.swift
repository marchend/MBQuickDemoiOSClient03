import XCTest
@testable import MBQuickDemoiOSClient03

/// Proves the generated contract tree is genuinely compiled and usable,
/// not committed dead weight.
///
/// `Generated/acme-mock-backend-api-v1/` is now in the app target's
/// `sources` (see `project.yml`) and the `JSONEncodable` symbol its models
/// conform to is supplied by `Sources/Contract/JSONEncodable.swift`. These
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
                phone: "+44 20 7946 0000",
                authProvider: "okta"
            ),
            accounts: [
                Account(
                    accountId: "a-1",
                    nickname: "Everyday",
                    type: "current",
                    last4: "4321",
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
