import SwiftUI

/// Bootstrap root screen. Routing to Login/Landing based on `SessionStore`
/// state is future work (see docs/bootstrap.md) — for now this renders
/// both vector logos and the palette tokens as a visual smoke check that
/// the design system (Colors, AcmeLogoView, OktaLogoView) compiles and
/// draws correctly end-to-end, with no image assets involved.
struct RootView: View {
    var body: some View {
        VStack(spacing: 24) {
            AcmeLogoView(size: 96)

            Text("MBQuickDemoiOSClient03")
                .font(.title2)
                .foregroundColor(Colors.textPrimary)

            OktaLogoView(size: 48)

            Text("Scaffold only — Login/Landing are future work")
                .font(.footnote)
                .foregroundColor(Colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Colors.background)
    }
}

#Preview {
    RootView()
}
