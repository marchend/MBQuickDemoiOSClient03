import SwiftUI

/// Decorative, non-interactive browser-chrome strip evoking an
/// Okta-hosted sign-in page: a padlock, a grey URL, and the Okta mark +
/// wordmark (docs/bootstrap.md §4.1). The Okta branding here is cosmetic
/// only — nothing in this slice talks to Okta.
///
/// Stateless and `Image`/`Text` only: no buttons, no gestures, and
/// `.allowsHitTesting(false)` keeps it out of the hit-test tree entirely,
/// so it can never be mistaken for an interactive nav bar.
struct BrowserChromeBar: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "lock.fill")
                .font(.caption)
                .foregroundColor(Colors.textSecondary)

            Text("acmebank.okta.com")
                .font(.caption)
                .foregroundColor(Colors.textSecondary)
                .lineLimit(1)

            Spacer(minLength: 8)

            OktaLogoView(size: 14, fillColor: Colors.textSecondary)

            Text("okta")
                .font(.caption.bold())
                .foregroundColor(Colors.textSecondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Colors.surface)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Colors.border)
                .frame(height: 1)
        }
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("acmebank.okta.com, secured by Okta")
    }
}

#Preview {
    BrowserChromeBar()
}
