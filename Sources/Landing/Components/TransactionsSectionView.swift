import SwiftUI

/// The "Recent Transactions" section: the five most recent transactions,
/// in exactly the order the model provides them (no client-side sorting).
struct TransactionsSectionView: View {
    let transactions: [LandingTransaction]

    /// The strings this section actually draws, derived once here and
    /// consumed by `body` — so a test reading `rows` observes what the
    /// screen renders (count, order and text), not merely the array the
    /// section was handed.
    var rows: [TransactionRowText] {
        transactions.map(TransactionRowText.init(transaction:))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Transactions")
                .font(.headline)
                .foregroundColor(Palette.valueText)

            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.element.id) { item in
                    TransactionRowView(row: item.element)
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
        .padding(.bottom, 24)
    }
}

/// One transaction row's display strings, derived from the model by the
/// pure formatters (`LandingDateFormatting` / `CurrencyFormatting`) the
/// row used to call inline. Pulling the derivation out of the `View` is
/// what makes the rendered text assertable without a snapshot dependency.
struct TransactionRowText: Identifiable, Hashable {
    let id: String
    let description: String
    let postedDate: String
    let amount: String
    /// The raw signed amount, kept only so the row can ask
    /// `Palette.amountTextColor(for:)` — the one function the "amounts
    /// are never coloured" rule depends on.
    let rawAmount: Double

    init(transaction: LandingTransaction) {
        id = transaction.id
        description = transaction.description
        postedDate = LandingDateFormatting.formatDisplayDate(transaction.postedDate)
        amount = CurrencyFormatting.formatTransactionAmount(transaction.amount)
        rawAmount = transaction.amount
    }
}

/// A single transaction row: description + formatted date on the left,
/// the signed amount on the right — explicit `+`/`−`, never coloured.
private struct TransactionRowView: View {
    let row: TransactionRowText

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(row.description)
                    .font(.subheadline)
                    .foregroundColor(Palette.valueText)
                Text(row.postedDate)
                    .font(.caption)
                    .foregroundColor(Palette.captionText)
            }

            Spacer()

            Text(row.amount)
                .font(.subheadline.bold())
                .foregroundColor(Palette.amountTextColor(for: row.rawAmount))
        }
        .padding(16)
    }
}

#Preview {
    TransactionsSectionView(transactions: LandingSampleData.sample.transactions)
        .background(Palette.background)
}
