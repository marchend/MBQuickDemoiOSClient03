import SwiftUI

/// Landing-local semantic names over `Colors`
/// (`Sources/DesignSystem/Colors.swift`), which remains the ONLY file in
/// this app allowed to contain colour literals (per CLAUDE.md). This file
/// introduces **zero** new hex values — it just gives the Landing screen's
/// components names that match its own vocabulary (`signedInCard`,
/// `valueText`, ...) instead of spreading `Colors.*` references with
/// mismatched meanings across the feature.
enum Palette {
    static let background = Colors.background
    static let surface = Colors.surface
    static let border = Colors.border
    static let signedInCard = Colors.navy
    static let valueText = Colors.textPrimary
    static let captionText = Colors.textSecondary
    /// The single non-palette exception (story AC 7): the tick in the
    /// "Authenticated via Okta" pill.
    static let tickGreen = Colors.tickGreen

    /// Every amount the Landing screen shows — account balances AND
    /// transaction deltas — renders in this ONE colour regardless of
    /// sign (story AC 7: "No amount on the screen is red or green...
    /// all amounts are `#111827`"). Routing every amount `Text` through
    /// this pure function (instead of each call site hardcoding
    /// `.foregroundColor(Colors.textPrimary)`) means the "never coloured"
    /// rule is one function to test, not N call sites to eyeball.
    static func amountTextColor(for amount: Double) -> Color {
        valueText
    }
}
