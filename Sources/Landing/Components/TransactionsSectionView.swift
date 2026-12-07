import SwiftUI

/// The "Recent Transactions" section: the five most recent transactions,
/// in exactly the order the model provides them (no client-side sorting).
struct TransactionsSectionView: View {
    let transactions: [LandingTransaction]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Transactions")
                .font(.headline)
                .foregroundColor(Palette.valueText)

            VStack(spacing: 0) {
                ForEach(Array(transactions.enumerated()), id: \.element.id) { item in
                    TransactionRowView(transaction: item.element)
                    if item.offset < transactions.count - 1 {
                        Divider().background(Palette.border)
                    }
                }
            }
            .background(Palette.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Palette.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .padding(.bottom, 24)
    }
}

/// A single transaction row: description + formatted date on the left,
/// the signed amount on the right — explicit `+`/`−`, never coloured.
private struct TransactionRowView: View {
    let transaction: LandingTransaction

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(transaction.description)
                    .font(.subheadline)
                    .foregroundColor(Palette.valueText)
                Text(LandingDateFormatting.formatDisplayDate(fromWireDate: transaction.postedDate))
                    .font(.caption)
                    .foregroundColor(Palette.captionText)
            }

            Spacer()

            Text(CurrencyFormatting.formatTransactionAmount(transaction.amount))
                .font(.subheadline.bold())
                .foregroundColor(Palette.amountTextColor(for: transaction.amount))
        }
        .padding(16)
    }
}

#Preview {
    TransactionsSectionView(transactions: LandingSampleData.sample.transactions)
        .background(Palette.background)
}
