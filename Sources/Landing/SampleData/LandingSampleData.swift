import Foundation

/// The brief's §5.2 fixture, captured verbatim from the `example:` block
/// under `GET /api/home` in `contracts/acme-mock-backend-api-v1.openapi.yaml`
/// — the SAME payload `Tests/Networking/ContractFixtures.swift` decodes
/// against, so the Landing screen and the networking layer stay pinned to
/// one source of truth. Figures must not drift (brief §3): this is what
/// the story's acceptance criteria assert against.
///
/// Preserves the service's own order for both arrays — no sorting.
///
/// **Currency is `CAD`, deliberately — do not "fix" it to `USD`.** The
/// ticket's §4.2 mockup shows `USD` for non-credit accounts, but the
/// contract (`GET /api/home`'s example: `CAD` on `acct-11`/`acct-12`/
/// `acct-14`, no `currency` key at all on the CREDIT `acct-13`) is the
/// enforced artifact, and §3 says these figures must not drift from it.
/// `Tests/Networking/ContractFixtures.swift` decodes the same `CAD`
/// payload, so changing it here alone would split the two. Flagged to
/// the mockup's owner (MBQD3-20); if they rule for `USD`, the contract
/// example and the fixture change first and this follows.
enum LandingSampleData {
    /// Parses a `yyyy-MM-dd` literal lifted from the contract example
    /// into the `Date` the model now carries. These are compile-time
    /// constants copied from the §5.2 fixture, so a parse failure means
    /// the fixture itself was mistyped — fail loudly here rather than
    /// quietly render a wrong (or raw) day on screen.
    private static func postedDate(_ wireDate: String) -> Date {
        guard let date = LandingDateFormatting.date(fromWireDate: wireDate) else {
            preconditionFailure("§5.2 fixture carries a malformed wire date: \(wireDate)")
        }
        return date
    }

    static let sample = LandingContent(
        customer: LandingCustomer(
            customerId: "cust-1002",
            firstName: "Bankuser",
            lastName: "One",
            phone: "+1-647-555-0198",
            authProvider: "Okta"
        ),
        accounts: [
            LandingAccount(
                id: "acct-11",
                nickname: "Everyday Chequing",
                type: "CHEQUING",
                last4: "3310",
                balance: 1542.88,
                currency: "CAD",
                availableCredit: nil
            ),
            LandingAccount(
                id: "acct-12",
                nickname: "Rainy Day Savings",
                type: "SAVINGS",
                last4: "7765",
                balance: 6120.00,
                currency: "CAD",
                availableCredit: nil
            ),
            LandingAccount(
                id: "acct-13",
                nickname: "Cashback Mastercard",
                type: "CREDIT",
                last4: "4490",
                balance: -243.10,
                currency: nil,
                availableCredit: 4756.90
            ),
            LandingAccount(
                id: "acct-14",
                nickname: "TFSA Investment",
                type: "INVESTMENT",
                last4: "8821",
                balance: 23410.55,
                currency: "CAD",
                availableCredit: nil
            )
        ],
        transactions: [
            LandingTransaction(
                id: "txn-105",
                description: "Toronto Hydro",
                amount: -148.22,
                postedDate: LandingSampleData.postedDate("2024-05-20")
            ),
            LandingTransaction(
                id: "txn-104",
                description: "Payroll - Acme Corp",
                amount: 2750.00,
                postedDate: LandingSampleData.postedDate("2024-05-17")
            ),
            LandingTransaction(
                id: "txn-103",
                description: "Loblaws",
                amount: -86.43,
                postedDate: LandingSampleData.postedDate("2024-05-15")
            ),
            LandingTransaction(
                id: "txn-102",
                description: "Tim Hortons",
                amount: -4.75,
                postedDate: LandingSampleData.postedDate("2024-05-14")
            ),
            LandingTransaction(
                id: "txn-101",
                description: "Transfer to Savings",
                amount: -500.00,
                postedDate: LandingSampleData.postedDate("2024-05-10")
            )
        ]
    )
}
