import SwiftUI

/// Bootstrap root screen. Routing to Login/Landing based on `SessionStore`
/// state is future work (see docs/bootstrap.md) — for now this renders
/// both vector logos and the palette tokens as a visual smoke check that
/// the design system (Colors, AcmeLogoView, OktaLogoView) compiles and
/// draws correctly end-to-end, with no image assets involved.
///
/// SCAFFOLDING(MBQD3-6): this whole file is user-visible placeholder UI and
/// MBQD3-6 (the Login/Landing router story) owns deleting it. That story
/// replaces `RootView()` in `AcmeBankApp.swift` with the real router and
/// also removes `test_rootView_initializes` in
/// `Tests/MBQuickDemoiOSClient03Tests.swift` — the proof-of-life test that
/// pins this scaffold — so removing the placeholder never reads as
/// "breaking a test".
struct RootView: View {
    var body: some View {
        VStack(spacing: 24) {
            AcmeLogoView(size: 96)

            Text("MBQuickDemoiOSClient03")
                .font(.title2)
                .foregroundColor(Colors.textPrimary)

            OktaLogoView(size: 48)

            // SCAFFOLDING(MBQD3-6): placeholder caption — must never reach a
            // shipped build; it leaves with this view.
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
