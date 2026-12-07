import SwiftUI

/// The "Accounts" section: all four accounts, in exactly the order the
/// model provides them (no client-side sorting).
struct AccountsSectionView: View {
    let accounts: [LandingAccount]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Accounts")
                .font(.headline)
                .foregroundColor(Palette.valueText)

            VStack(spacing: 0) {
                ForEach(Array(accounts.enumerated()), id: \.element.id) { item in
                    AccountRowView(account: item.element)
                    if item.offset < accounts.count - 1 {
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
    }
}

/// A single account row: `<Type> · •••• <last four>` on the left, the
/// balance + its caption (available credit, else currency) on the right.
/// Every displayed string flows through `AccountDisplay`/`CurrencyFormatting`
/// — nothing here is computed inline.
private struct AccountRowView: View {
    let account: LandingAccount

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(AccountDisplay.maskedRowTitle(forRawType: account.type, last4: account.last4))
                .font(.subheadline)
                .foregroundColor(Palette.valueText)

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(CurrencyFormatting.formatBalance(account.balance))
                    .font(.subheadline.bold())
                    .foregroundColor(Palette.amountTextColor(for: account.balance))
                Text(AccountDisplay.balanceCaption(for: account))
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
