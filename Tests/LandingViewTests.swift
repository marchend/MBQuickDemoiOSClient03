import SwiftUI
import UIKit
import XCTest
@testable import MBQuickDemoiOSClient03

/// View-composition tests for the Landing screen (story MBQD3-8).
///
/// This project takes no UI-testing/snapshot-testing dependency (no
/// third-party packages at all, per docs/bootstrap.md), so these tests
/// verify composition at the level that's actually available without one:
/// constructing each view with the §5.2 sample content and reading back
/// its stored, non-private properties — proving the full account/
/// transaction arrays reach each section (row counts) and that every
/// amount routes through the one colour function the "never coloured"
/// rule depends on.
final class LandingViewTests: XCTestCase {
    // MARK: - Row counts (story AC 9: all four accounts, five transactions)

    func test_landingView_wiresTheFullSampleContentThrough() {
        let view = LandingView(content: LandingSampleData.sample)

        XCTAssertEqual(view.content.accounts.count, 4)
        XCTAssertEqual(view.content.transactions.count, 5)
    }

    func test_accountsSectionView_rendersAllFourAccountsInServiceOrder() {
        let view = AccountsSectionView(accounts: LandingSampleData.sample.accounts)

        XCTAssertEqual(view.accounts.count, 4)
        XCTAssertEqual(view.accounts.map(\.id), ["acct-11", "acct-12", "acct-13", "acct-14"])
    }

    func test_transactionsSectionView_rendersAllFiveTransactionsInServiceOrder() {
        let view = TransactionsSectionView(transactions: LandingSampleData.sample.transactions)

        XCTAssertEqual(view.transactions.count, 5)
        XCTAssertEqual(
            view.transactions.map(\.id),
            ["txn-105", "txn-104", "txn-103", "txn-102", "txn-101"]
        )
    }

    func test_signedInCardView_carriesTheSampleCustomer_notAHardCodedOne() {
        let view = SignedInCardView(customer: LandingSampleData.sample.customer)

        XCTAssertEqual(view.customer, LandingSampleData.sample.customer)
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
