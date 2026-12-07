import Foundation

/// Pure account-display mapping: the API's raw `type` strings to their
/// presentation label, the `<Type> · •••• <last four>` row title, and the
/// credit-vs-currency balance caption.
enum AccountDisplay {
    /// The one wire `type` whose caption swaps from a currency code to
    /// available credit.
    private static let creditAccountType = "CREDIT"

    /// Maps the API's raw `type` (`CHEQUING` / `SAVINGS` / `CREDIT` /
    /// `INVESTMENT`) to its display label (`Chequing` / `Savings` /
    /// `Credit Card` / `Investment`).
    static func typeLabel(forRawType rawType: String) -> String {
        switch rawType {
        case "CHEQUING": return "Chequing"
        case "SAVINGS": return "Savings"
        case creditAccountType: return "Credit Card"
        case "INVESTMENT": return "Investment"
        default: return rawType.capitalized
        }
    }

    /// `<Type> · •••• <last four>`, e.g. `Credit Card · •••• 4490`.
    static func maskedRowTitle(forRawType rawType: String, last4: String) -> String {
        "\(typeLabel(forRawType: rawType)) \u{00B7} \u{2022}\u{2022}\u{2022}\u{2022} \(last4)"
    }

    /// The caption shown under the balance: a credit account shows its
    /// available credit (`$4,756.90 available`) instead of a currency
    /// code; every other account shows its currency code (story AC 3).
    /// Falls back to an empty string only if the model is missing the
    /// field it needs for its own type — never crashes on absent optional
    /// wire data.
    static func balanceCaption(for account: LandingAccount) -> String {
        if account.type == creditAccountType, let availableCredit = account.availableCredit {
            return "\(CurrencyFormatting.formatBalance(availableCredit)) available"
        }
        return account.currency ?? ""
    }
}
