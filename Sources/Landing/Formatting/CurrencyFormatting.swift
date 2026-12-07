import Foundation

/// Pure currency formatting. No colour logic lives here — see
/// `Palette.amountTextColor(for:)` for the "money is never coloured" rule
/// (story AC 7); this file is only responsible for the characters.
enum CurrencyFormatting {
    /// The TRUE minus sign (U+2212). Negative amounts must use this, never
    /// the ASCII hyphen-minus (U+002D) — story AC 4, asserted by a unit
    /// test over the formatter, not by eye.
    static let minusSign = "\u{2212}"

    private static let magnitudeFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        formatter.usesGroupingSeparator = true
        formatter.groupingSeparator = ","
        formatter.decimalSeparator = "."
        return formatter
    }()

    private static func magnitudeString(for amount: Double) -> String {
        magnitudeFormatter.string(from: NSNumber(value: abs(amount)))
            ?? String(format: "%.2f", abs(amount))
    }

    /// Formats a balance: `$1,542.88` when non-negative, `−$243.10`
    /// (true minus) when negative. No explicit `+` on a positive balance.
    static func formatBalance(_ amount: Double) -> String {
        let magnitude = magnitudeString(for: amount)
        return amount < 0 ? "\(minusSign)$\(magnitude)" : "$\(magnitude)"
    }

    /// Formats a transaction amount with an EXPLICIT sign either way:
    /// `+$2,750.00` / `−$148.22` (true minus) — story AC 5.
    static func formatTransactionAmount(_ amount: Double) -> String {
        let magnitude = magnitudeString(for: amount)
        return amount < 0 ? "\(minusSign)$\(magnitude)" : "+$\(magnitude)"
    }
}
