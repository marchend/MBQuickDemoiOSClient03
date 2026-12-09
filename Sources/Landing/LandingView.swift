import SwiftUI

/// The Landing screen (story MBQD3-8): brand bar, a "Welcome back, <first
/// name>" greeting, the signed-in identity card, the Accounts and Recent
/// Transactions sections — all scrollable — with the log-out bar pinned
/// outside the scroll content via `.safeAreaInset(edge: .bottom)` so
/// scrolling the content above it never scrolls it away (story AC 9).
///
/// Nothing is hard-coded: every displayed value flows from `content`,
/// which `LandingScreen` now fills from a real `GET /api/home` response
/// (MBQD3-9) — live data needed no change to this view's rendering, only
/// the `Log out` action below. Portrait iPhone only — no
/// `NavigationStack`/`TabView` wrapper, no dark-mode handling, per scope.
struct LandingView: View {
    let content: LandingContent

    /// What the pinned `Log out` bar runs when tapped. `LandingScreen`
    /// supplies the real session-ending closure; it defaults to a no-op
    /// so the `#Preview` below and `LandingViewTests`'s direct
    /// `LandingView(content:)` constructions keep compiling unchanged.
    var onLogOut: () -> Void = {}

    /// The three content sections the body renders, constructed here
    /// rather than inline in `body`. That is deliberate: `body` is not
    /// observable without a snapshot/inspection dependency (which this
    /// project does not take), so these are the only place a test can
    /// see what each section is HANDED. Truncating or reordering what
    /// reaches a section means editing one of these three properties,
    /// and `LandingViewTests` asserts on them.
    var signedInCard: SignedInCardView {
        SignedInCardView(customer: content.customer)
    }

    var accountsSection: AccountsSectionView {
        AccountsSectionView(accounts: content.accounts)
    }

    var transactionsSection: TransactionsSectionView {
        TransactionsSectionView(transactions: content.transactions)
    }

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

                signedInCard
                    .padding(.top, 20)

                accountsSection

                transactionsSection
            }
        }
        .background(Palette.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            LogOutBarView(action: onLogOut)
        }
    }
}

#Preview {
    LandingView(content: LandingSampleData.sample)
}
