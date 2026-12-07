import SwiftUI
import UIKit
import XCTest
@testable import MBQuickDemoiOSClient03

/// View-composition tests for the Landing screen (story MBQD3-8).
///
/// This project takes no UI-testing/snapshot-testing dependency (no
/// third-party packages at all, per docs/bootstrap.md), so `body` itself
/// is not observable here. What these tests assert instead is the
/// DERIVED input of each part of the screen: the section values
/// `LandingView.body` constructs (`accountsSection` /
/// `transactionsSection` / `signedInCard`) and the per-row strings those
/// sections render (`AccountRowText` / `TransactionRowText`). That is a
/// real constraint — truncating or reordering what reaches a section
/// means editing one of those properties, and these tests go red — and
/// it is deliberately NOT a claim that the pixels are right.
///
/// Known limit: nothing here can prove `body` draws the rows it derived
/// (e.g. a `ForEach` replaced with a hard-coded subset inside the
/// section's `body`). That gap needs a snapshot/inspection dependency.
final class LandingViewTests: XCTestCase {
    // MARK: - What each section is handed (story AC 9: all four accounts,
    // five transactions — asserted on the section the body renders, not
    // on the content array the view stores)

    func test_landingView_handsEveryAccountToTheAccountsSection_inServiceOrder() {
        let view = LandingView(content: LandingSampleData.sample)

        XCTAssertEqual(
            view.accountsSection.rows.map(\.id),
            ["acct-11", "acct-12", "acct-13", "acct-14"]
        )
    }

    func test_landingView_handsEveryTransactionToTheTransactionsSection_inServiceOrder() {
        let view = LandingView(content: LandingSampleData.sample)

        XCTAssertEqual(
            view.transactionsSection.rows.map(\.id),
            ["txn-105", "txn-104", "txn-103", "txn-102", "txn-101"]
        )
    }

    // MARK: - The strings each row actually renders

    func test_accountsSection_derivesEveryRowTitleAndBalance_fromTheModel() {
        let rows = AccountsSectionView(accounts: LandingSampleData.sample.accounts).rows

        XCTAssertEqual(
            rows.map(\.title),
            [
                "Chequing \u{00B7} \u{2022}\u{2022}\u{2022}\u{2022} 3310",
                "Savings \u{00B7} \u{2022}\u{2022}\u{2022}\u{2022} 7765",
                "Credit Card \u{00B7} \u{2022}\u{2022}\u{2022}\u{2022} 4490",
                "Investment \u{00B7} \u{2022}\u{2022}\u{2022}\u{2022} 8821"
            ]
        )
        XCTAssertEqual(
            rows.map(\.balance),
            ["$1,542.88", "$6,120.00", "\u{2212}$243.10", "$23,410.55"]
        )
        XCTAssertEqual(rows.map(\.caption), ["CAD", "CAD", "$4,756.90 available", "CAD"])
    }

    func test_transactionsSection_derivesEveryRowDescriptionDateAndAmount_fromTheModel() {
        let rows = TransactionsSectionView(transactions: LandingSampleData.sample.transactions).rows

        XCTAssertEqual(
            rows.map(\.description),
            ["Toronto Hydro", "Payroll - Acme Corp", "Loblaws", "Tim Hortons", "Transfer to Savings"]
        )
        XCTAssertEqual(
            rows.map(\.postedDate),
            ["May 20, 2024", "May 17, 2024", "May 15, 2024", "May 14, 2024", "May 10, 2024"]
        )
        XCTAssertEqual(
            rows.map(\.amount),
            [
                "\u{2212}$148.22",
                "+$2,750.00",
                "\u{2212}$86.43",
                "\u{2212}$4.75",
                "\u{2212}$500.00"
            ]
        )
    }

    func test_signedInCardView_derivesItsCopyFromTheCustomer_notAHardCodedOne() {
        let card = LandingView(content: LandingSampleData.sample).signedInCard

        XCTAssertEqual(card.initials, "BO")
        XCTAssertEqual(card.fullName, "Bankuser One")
        XCTAssertEqual(card.authenticationPillText, "Authenticated via Okta \u{00B7} Customer cust-1002")

        // Same view, a different customer: every string must move with it.
        let other = SignedInCardView(
            customer: LandingCustomer(
                customerId: "cust-9999",
                firstName: "Zara",
                lastName: "Quinn",
                phone: "+1-416-555-0100",
                authProvider: "Okta"
            )
        )
        XCTAssertEqual(other.initials, "ZQ")
        XCTAssertEqual(other.fullName, "Zara Quinn")
        XCTAssertEqual(other.authenticationPillText, "Authenticated via Okta \u{00B7} Customer cust-9999")
    }

    // MARK: - Colour-only usage on amounts (story AC 7)

    /// Every account balance in the sample — positive and negative alike
    /// — must resolve to the one palette value, never a sign-dependent
    /// red/green. This is the function `AccountRowView` actually calls,
    /// so proving it here proves what the row renders.
    func test_everyAccountBalance_resolvesToTheSinglePaletteAmountColor() {
        for account in LandingSampleData.sample.accounts {
            XCTAssertEqual(Palette.amountTextColor(for: account.balance), Palette.valueText)
        }
    }

    /// Same, for every transaction amount (mixed signs: a positive payroll
    /// deposit alongside four negative debits).
    func test_everyTransactionAmount_resolvesToTheSinglePaletteAmountColor() {
        for transaction in LandingSampleData.sample.transactions {
            XCTAssertEqual(Palette.amountTextColor(for: transaction.amount), Palette.valueText)
        }
    }

    /// The palette's amount colour must be exactly `#111827` — not merely
    /// "some colour consistently applied" but specifically the value the
    /// brief pins (docs/bootstrap.md §4 / story AC 7).
    func test_paletteAmountColor_isExactlyTextPrimaryHex() {
        let uiColor = UIColor(Palette.amountTextColor(for: -1))
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        XCTAssertTrue(uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha))

        let accuracy = 0.004
        XCTAssertEqual(Double(red), Double(0x11) / 255.0, accuracy: accuracy)
        XCTAssertEqual(Double(green), Double(0x18) / 255.0, accuracy: accuracy)
        XCTAssertEqual(Double(blue), Double(0x27) / 255.0, accuracy: accuracy)
    }
}
