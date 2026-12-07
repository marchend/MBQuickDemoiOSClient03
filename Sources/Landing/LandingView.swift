import SwiftUI

/// The Landing screen (story MBQD3-8): brand bar, a "Welcome back, <first
/// name>" greeting, the signed-in identity card, the Accounts and Recent
/// Transactions sections — all scrollable — with the log-out bar pinned
/// outside the scroll content via `.safeAreaInset(edge: .bottom)` so
/// scrolling the content above it never scrolls it away (story AC 9).
///
/// Nothing is hard-coded: every displayed value flows from `content`, so
/// the follow-up data-loading story (`GET /api/home`) swaps in live data
/// with zero changes to this view. Portrait iPhone only — no
/// `NavigationStack`/`TabView` wrapper, no dark-mode handling, per scope.
struct LandingView: View {
    let content: LandingContent

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                BrandBarView()

                VStack(alignment: .leading, spacing: 4) {
                    Text("Welcome back,")
                        .font(.title3)
                        .foregroundColor(Palette.captionText)
                    Text(content.customer.firstName)
                        .font(.largeTitle.bold())
                        .foregroundColor(Palette.valueText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 20)

                SignedInCardView(customer: content.customer)
                    .padding(.top, 20)

                AccountsSectionView(accounts: content.accounts)

                TransactionsSectionView(transactions: content.transactions)
            }
        }
        .background(Palette.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            LogOutBarView()
        }
    }
}

#Preview {
    LandingView(content: LandingSampleData.sample)
}
