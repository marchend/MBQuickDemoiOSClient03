import SwiftUI

/// The "Accounts" section: all four accounts, in exactly the order the
/// model provides them (no client-side sorting).
struct AccountsSectionView: View {
    let accounts: [LandingAccount]

    /// The strings this section actually draws, derived once here and
    /// consumed by `body` — so a test reading `rows` observes what the
    /// screen renders (count, order and text), not merely the array the
    /// section was handed.
    var rows: [AccountRowText] {
        accounts.map(AccountRowText.init(account:))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Accounts")
                .font(.headline)
                .foregroundColor(Palette.valueText)

            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.element.id) { item in
                    AccountRowView(row: item.element)
                    if item.offset < rows.count - 1 {
                        Divider().background(Palette.border)
                    }
                }
            }
            .background(Palette.surface)
            // `.clipShape` BEFORE `.overlay`: clipping after the stroke
            // would trim the 1pt border to half its width.
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Palette.border, lineWidth: 1)
            )
        }
        .padding(.horizontal, 20)
        .padding(.top, 24)
    }
}

/// One account row's display strings, derived from the model by the pure
/// formatters (`AccountDisplay` / `CurrencyFormatting`) the row used to
/// call inline. Pulling the derivation out of the `View` is what makes
/// the rendered text assertable without a snapshot dependency.
struct AccountRowText: Identifiable, Hashable {
    let id: String
    let title: String
    let balance: String
    let caption: String
    /// The raw signed balance, kept only so the row can ask
    /// `Palette.amountTextColor(for:)` — the one function the "amounts
    /// are never coloured" rule depends on.
    let rawBalance: Double

    init(account: LandingAccount) {
        id = account.id
        title = AccountDisplay.maskedRowTitle(forRawType: account.type, last4: account.last4)
        balance = CurrencyFormatting.formatBalance(account.balance)
        caption = AccountDisplay.balanceCaption(for: account)
        rawBalance = account.balance
    }
}

/// A single account row: `<Type> · •••• <last four>` on the left, the
/// balance + its caption (available credit, else currency) on the right.
/// Every displayed string arrives pre-derived in `AccountRowText` —
/// nothing here is computed inline.
private struct AccountRowView: View {
    let row: AccountRowText

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(row.title)
                .font(.subheadline)
                .foregroundColor(Palette.valueText)

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(row.balance)
                    .font(.subheadline.bold())
                    .foregroundColor(Palette.amountTextColor(for: row.rawBalance))
                Text(row.caption)
                    .font(.caption)
                    .foregroundColor(Palette.captionText)
            }
        }
        .padding(16)
    }
}

#Preview {
    AccountsSectionView(accounts: LandingSampleData.sample.accounts)
        .background(Palette.background)
}
