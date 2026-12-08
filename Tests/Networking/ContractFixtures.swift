import Foundation

/// Payloads copied verbatim from the `example:` blocks in
/// contracts/acme-bff-login-v1.openapi.yaml — captured, never
/// invented. One home for them means a test proves something about the
/// contract this app is actually pinned to, and a spec change has exactly
/// one place to land.
enum ContractFixtures {
    /// `GET /api/home` 200 — the **full** example: four accounts and five
    /// transactions, in the order the spec returns them (docs/bootstrap.md:
    /// "rendered in the order returned").
    ///
    /// Carries the per-account optionality the Landing screen has to
    /// survive, which a trimmed one-account fixture hides: `acct-13`
    /// (CREDIT) has `availableCredit` and **no `currency` key at all**,
    /// while the other three have `currency` and no `availableCredit`.
    static let homeJSON = """
    {
      "customer": {
        "customerId": "cust-1002",
        "firstName": "Bankuser",
        "lastName": "One",
        "phoneNumber": "+1-647-555-0198",
        "authProvider": "Okta"
      },
      "accounts": [
        {
          "accountId": "acct-11",
          "name": "Everyday Chequing",
          "type": "CHEQUING",
          "maskedNumber": "3310",
          "balance": 1542.88,
          "currency": "CAD"
        },
        {
          "accountId": "acct-12",
          "name": "Rainy Day Savings",
          "type": "SAVINGS",
          "maskedNumber": "7765",
          "balance": 6120.00,
          "currency": "CAD"
        },
        {
          "accountId": "acct-13",
          "name": "Cashback Mastercard",
          "type": "CREDIT",
          "maskedNumber": "4490",
          "balance": -243.10,
          "availableCredit": 4756.90
        },
        {
          "accountId": "acct-14",
          "name": "TFSA Investment",
          "type": "INVESTMENT",
          "maskedNumber": "8821",
          "balance": 23410.55,
          "currency": "CAD"
        }
      ],
      "recentTransactions": [
        {
          "transactionId": "txn-105",
          "description": "Toronto Hydro",
          "amount": -148.22,
          "postedDate": "2024-05-20"
        },
        {
          "transactionId": "txn-104",
          "description": "Payroll - Acme Corp",
          "amount": 2750.00,
          "postedDate": "2024-05-17"
        },
        {
          "transactionId": "txn-103",
          "description": "Loblaws",
          "amount": -86.43,
          "postedDate": "2024-05-15"
        },
        {
          "transactionId": "txn-102",
          "description": "Tim Hortons",
          "amount": -4.75,
          "postedDate": "2024-05-14"
        },
        {
          "transactionId": "txn-101",
          "description": "Transfer to Savings",
          "amount": -500.00,
          "postedDate": "2024-05-10"
        }
      ]
    }
    """

    /// `POST /api/login` 200.
    static let loginJSON = """
    {
      "token": "mock-token-cust-1002",
      "customerId": "cust-1002",
      "firstName": "Bankuser"
    }
    """

    /// `POST /api/login` 401 / `GET /api/home` 401 error body.
    static let unauthorizedJSON = """
    {
      "error": "Incorrect username or password."
    }
    """

    static var homeData: Data { Data(homeJSON.utf8) }
    static var loginData: Data { Data(loginJSON.utf8) }
    static var unauthorizedData: Data { Data(unauthorizedJSON.utf8) }
}
