import XCTest
@testable import MBQuickDemoiOSClient03

/// Formatting-correctness tests for the Landing screen (story MBQD3-8).
/// Every assertion here is pinned to a figure from the §5.2 fixture in
/// `contracts/acme-mock-backend-api-v1.openapi.yaml` (the same payload
/// `Tests/Networking/ContractFixtures.swift` decodes against, and what
/// `LandingSampleData` renders) — these figures must not drift.
final class LandingFormattingTests: XCTestCase {
    private let trueMinus = "\u{2212}"
    private let hyphenMinus = "\u{002D}"

    // MARK: - CurrencyFormatting: balances (story AC 2)

    func test_formatBalance_matchesTheFourSectionFiveTwoAccountFigures() {
        XCTAssertEqual(CurrencyFormatting.formatBalance(1542.88), "$1,542.88")
        XCTAssertEqual(CurrencyFormatting.formatBalance(6120.00), "$6,120.00")
        XCTAssertEqual(CurrencyFormatting.formatBalance(-243.10), "\u{2212}$243.10")
        XCTAssertEqual(CurrencyFormatting.formatBalance(23410.55), "$23,410.55")
    }

    // MARK: - CurrencyFormatting: true minus sign, never a hyphen (story AC 4)

    func test_formatBalance_negativeAmount_usesTrueMinusSign_neverHyphen() {
        let formatted = CurrencyFormatting.formatBalance(-243.10)

        XCTAssertTrue(formatted.unicodeScalars.contains(Unicode.Scalar(0x2212)!), "Expected U+2212 in \(formatted)")
        XCTAssertFalse(formatted.unicodeScalars.contains(Unicode.Scalar(0x2D)!), "Must not contain the ASCII hyphen-minus U+002D, got \(formatted)")
    }

    func test_formatTransactionAmount_negativeAmount_usesTrueMinusSign_neverHyphen() {
        let formatted = CurrencyFormatting.formatTransactionAmount(-148.22)

        XCTAssertTrue(formatted.unicodeScalars.contains(Unicode.Scalar(0x2212)!), "Expected U+2212 in \(formatted)")
        XCTAssertFalse(formatted.unicodeScalars.contains(Unicode.Scalar(0x2D)!), "Must not contain the ASCII hyphen-minus U+002D, got \(formatted)")
    }

    func test_formatBalance_positiveAmount_containsNoMinusSignAtAll() {
        let formatted = CurrencyFormatting.formatBalance(1542.88)

        XCTAssertFalse(formatted.contains(trueMinus))
        XCTAssertFalse(formatted.contains(hyphenMinus))
    }

    // MARK: - CurrencyFormatting: explicit transaction sign (story AC 5)

    func test_formatTransactionAmount_torontoHydro_isExplicitMinus() {
        XCTAssertEqual(CurrencyFormatting.formatTransactionAmount(-148.22), "\u{2212}$148.22")
    }

    func test_formatTransactionAmount_payrollAcmeCorp_isExplicitPlus() {
        // "Payroll - Acme Corp" -> +$2,750.00 (story AC 5).
        XCTAssertEqual(CurrencyFormatting.formatTransactionAmount(2750.00), "+$2,750.00")
    }

    func test_formatTransactionAmount_everyFiveTwoTransactionFigure() {
        XCTAssertEqual(CurrencyFormatting.formatTransactionAmount(-148.22), "\u{2212}$148.22")
        XCTAssertEqual(CurrencyFormatting.formatTransactionAmount(2750.00), "+$2,750.00")
        XCTAssertEqual(CurrencyFormatting.formatTransactionAmount(-86.43), "\u{2212}$86.43")
        XCTAssertEqual(CurrencyFormatting.formatTransactionAmount(-4.75), "\u{2212}$4.75")
        XCTAssertEqual(CurrencyFormatting.formatTransactionAmount(-500.00), "\u{2212}$500.00")
    }

    // MARK: - LandingDateFormatting (story AC 6)

    func test_formatDisplayDate_torontoHydroDate_rendersMayTwentyTwentyTwentyFour() {
        XCTAssertEqual(LandingDateFormatting.formatDisplayDate(fromWireDate: "2024-05-20"), "May 20, 2024")
    }

    /// Simulates the device default time zone being UTC+13 and confirms
    /// the formatter still renders `May 20, 2024` — never shifted a day
    /// forward by a device time zone ahead of UTC.
    func test_formatDisplayDate_isUnaffectedByDeviceTimeZone_atUTCPlus13() {
        let original = NSTimeZone.default
        defer { NSTimeZone.default = original }
        NSTimeZone.default = TimeZone(secondsFromGMT: 13 * 3600)!

        XCTAssertEqual(LandingDateFormatting.formatDisplayDate(fromWireDate: "2024-05-20"), "May 20, 2024")
    }

    /// Simulates the device default time zone being UTC−8 and confirms the
    /// same, unchanged output — never shifted a day backward either.
    func test_formatDisplayDate_isUnaffectedByDeviceTimeZone_atUTCMinus8() {
        let original = NSTimeZone.default
        defer { NSTimeZone.default = original }
        NSTimeZone.default = TimeZone(secondsFromGMT: -8 * 3600)!

        XCTAssertEqual(LandingDateFormatting.formatDisplayDate(fromWireDate: "2024-05-20"), "May 20, 2024")
    }

    // MARK: - LandingDateFormatting: the `Date` primitive (the seam the
    // data-loading story's mapper calls, holding a decoded `Date`)

    func test_formatDisplayDate_fromADate_rendersTheSameDayAsTheWireString() {
        let posted = LandingDateFormatting.date(fromWireDate: "2024-05-20")

        XCTAssertNotNil(posted)
        XCTAssertEqual(LandingDateFormatting.formatDisplayDate(posted!), "May 20, 2024")
    }

    /// The `Date` overload must be time-zone-proof on its own — the
    /// mapper calls it directly, so its day cannot depend on the wire
    /// wrapper having been used.
    func test_formatDisplayDate_fromADate_isUnaffectedByDeviceTimeZone() {
        let original = NSTimeZone.default
        defer { NSTimeZone.default = original }
        // Midnight UTC on 2024-05-20, as `URLSessionBankService`'s
        // decoder produces it from the same wire value.
        let posted = Date(timeIntervalSince1970: 1_716_163_200)

        NSTimeZone.default = TimeZone(secondsFromGMT: 13 * 3600)!
        XCTAssertEqual(LandingDateFormatting.formatDisplayDate(posted), "May 20, 2024")

        NSTimeZone.default = TimeZone(secondsFromGMT: -8 * 3600)!
        XCTAssertEqual(LandingDateFormatting.formatDisplayDate(posted), "May 20, 2024")
    }

    func test_dateFromWireDate_returnsNilForAMalformedValue_soCallersChooseHowToDegrade() {
        XCTAssertNil(LandingDateFormatting.date(fromWireDate: "20 May 2024"))
        XCTAssertEqual(LandingDateFormatting.formatDisplayDate(fromWireDate: "20 May 2024"), "20 May 2024")
    }

    /// Round-trip-free path: the model carries a `Date`, and rendering it
    /// yields the §5.2 figure.
    func test_sampleTransactionDates_renderTheSectionFiveTwoDays() {
        XCTAssertEqual(
            LandingSampleData.sample.transactions.map { LandingDateFormatting.formatDisplayDate($0.postedDate) },
            ["May 20, 2024", "May 17, 2024", "May 15, 2024", "May 14, 2024", "May 10, 2024"]
        )
    }

    // MARK: - AccountDisplay (story AC 3)

    func test_typeLabel_mapsEveryRawWireType() {
        XCTAssertEqual(AccountDisplay.typeLabel(forRawType: "CHEQUING"), "Chequing")
        XCTAssertEqual(AccountDisplay.typeLabel(forRawType: "SAVINGS"), "Savings")
        XCTAssertEqual(AccountDisplay.typeLabel(forRawType: "CREDIT"), "Credit Card")
        XCTAssertEqual(AccountDisplay.typeLabel(forRawType: "INVESTMENT"), "Investment")
    }

    func test_maskedRowTitle_cashbackMastercard_matchesTheMockup() {
        XCTAssertEqual(
            AccountDisplay.maskedRowTitle(forRawType: "CREDIT", last4: "4490"),
            "Credit Card \u{00B7} \u{2022}\u{2022}\u{2022}\u{2022} 4490"
        )
    }

    func test_balanceCaption_creditAccount_showsAvailableCreditInsteadOfCurrency() {
        let cashbackMastercard = LandingSampleData.sample.accounts.first { $0.type == "CREDIT" }!

        XCTAssertEqual(AccountDisplay.balanceCaption(for: cashbackMastercard), "$4,756.90 available")
    }

    /// The other three accounts show their currency code. The §5.2
    /// fixture's currency is `CAD` (captured verbatim from
    /// `contracts/acme-mock-backend-api-v1.openapi.yaml` — see also
    /// `Tests/Networking/ContractFixtures.swift`), so that is what this
    /// asserts: the caption reflects whatever the model carries, never a
    /// hard-coded currency string.
    func test_balanceCaption_nonCreditAccounts_showTheirOwnCurrencyCode() {
        let nonCreditAccounts = LandingSampleData.sample.accounts.filter { $0.type != "CREDIT" }

        XCTAssertEqual(nonCreditAccounts.count, 3)
        for account in nonCreditAccounts {
            XCTAssertEqual(AccountDisplay.balanceCaption(for: account), account.currency)
        }
    }

    // MARK: - InitialsFormatting (story AC 8)

    func test_initials_derivedFromSampleCustomer_isBO() {
        let customer = LandingSampleData.sample.customer

        XCTAssertEqual(
            InitialsFormatting.initials(firstName: customer.firstName, lastName: customer.lastName),
            "BO"
        )
    }

    func test_initials_isNeverHardCoded_derivesFromWhicheverNamesAreGiven() {
        XCTAssertEqual(InitialsFormatting.initials(firstName: "Zara", lastName: "Quinn"), "ZQ")
    }

    // MARK: - Palette: money is never coloured (story AC 7)

    func test_amountTextColor_isTheSameForPositiveAndNegativeAmounts() {
        XCTAssertEqual(Palette.amountTextColor(for: 2750.00), Palette.valueText)
        XCTAssertEqual(Palette.amountTextColor(for: -148.22), Palette.valueText)
        XCTAssertEqual(Palette.amountTextColor(for: 0), Palette.valueText)
    }

    // MARK: - §5.2 sample fixture shape

    func test_sampleData_preservesServiceOrder_fourAccountsFiveTransactions() {
        let content = LandingSampleData.sample

        XCTAssertEqual(content.accounts.map(\.id), ["acct-11", "acct-12", "acct-13", "acct-14"])
        XCTAssertEqual(
            content.transactions.map(\.id),
            ["txn-105", "txn-104", "txn-103", "txn-102", "txn-101"]
        )
    }
}
