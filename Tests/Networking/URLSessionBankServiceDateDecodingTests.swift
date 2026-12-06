import XCTest
@testable import MBQuickDemoiOSClient03

/// Decodes a captured `GET /api/home` fixture (matching
/// contracts/acme-mock-backend-api-v1.openapi.yaml's example payload) and
/// asserts `postedDate: "2024-05-20"` decodes to the correct UTC date —
/// regardless of the test host's current default time zone.
///
/// docs/bootstrap.md: "postedDate is date-only yyyy-MM-dd. Parse with a
/// fixed en_US_POSIX locale and UTC time zone — not ISO-8601 with a time
/// component — and display as May 20, 2024 identically in every device
/// time zone."
final class URLSessionBankServiceDateDecodingTests: XCTestCase {
    private var originalDefaultTimeZone: TimeZone!

    override func setUp() {
        super.setUp()
        // NSTimeZone.default (not TimeZone.current, which is read-only) is
        // the host-wide default time zone DateFormatter/Calendar fall back
        // to when none is set explicitly. Overriding it per-iteration below
        // simulates running this test on a device in that time zone.
        originalDefaultTimeZone = NSTimeZone.default
        StubURLProtocol.reset()
    }

    override func tearDown() {
        NSTimeZone.default = originalDefaultTimeZone
        StubURLProtocol.reset()
        super.tearDown()
    }

    private func expectedUTCDate(year: Int, month: Int, day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    /// Every `postedDate` in the spec's `GET /api/home` example, in the
    /// order the contract returns them.
    private static let expectedPostedDayComponents = [
        (year: 2024, month: 5, day: 20),
        (year: 2024, month: 5, day: 17),
        (year: 2024, month: 5, day: 15),
        (year: 2024, month: 5, day: 14),
        (year: 2024, month: 5, day: 10)
    ]

    /// Exercises each non-UTC time zone that previously would have shifted
    /// a naive `yyyy-MM-dd` + local-timezone parse onto the wrong calendar
    /// day, across the full five-transaction contract example (see
    /// `ContractFixtures.homeJSON`) rather than a single trimmed row.
    func test_loadHome_decodesPostedDate_asTheCorrectUTCDay_regardlessOfHostTimeZone() async throws {
        for timeZoneIdentifier in ["America/Los_Angeles", "Pacific/Kiritimati", "UTC"] {
            NSTimeZone.default = try XCTUnwrap(TimeZone(identifier: timeZoneIdentifier))

            StubURLProtocol.stub = StubURLProtocol.Stub(
                statusCode: 200,
                data: ContractFixtures.homeData
            )

            let service = URLSessionBankService(
                baseURL: try XCTUnwrap(URL(string: "https://example.invalid")),
                session: StubURLProtocol.makeSession()
            )

            let home = try await service.loadHome(token: "tok-123")
            let transactions = try XCTUnwrap(
                home.recentTransactions,
                "host time zone: \(timeZoneIdentifier)"
            )

            XCTAssertEqual(
                transactions.count,
                Self.expectedPostedDayComponents.count,
                "host time zone: \(timeZoneIdentifier)"
            )

            for (transaction, expected) in zip(transactions, Self.expectedPostedDayComponents) {
                XCTAssertEqual(
                    transaction.postedDate,
                    expectedUTCDate(year: expected.year, month: expected.month, day: expected.day),
                    """
                    postedDate for \(transaction.transactionId ?? "<nil id>") decoded \
                    incorrectly under host time zone \(timeZoneIdentifier)
                    """
                )
            }
        }
    }
}
