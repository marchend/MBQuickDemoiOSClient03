import SwiftUI

/// The bottom-pinned log-out bar. `action` is what tapping `Log out`
/// runs — `LandingScreen` hands it the session-ending path (discard the
/// in-memory session, return to Login). It defaults to a no-op so the
/// `#Preview` below and `LandingView`'s own default keep compiling
/// unchanged.
struct LogOutBarView: View {
    var action: () -> Void = {}

    var body: some View {
        Button(action: action) {
            Text("Log out")
                .font(.headline)
                .foregroundColor(Palette.valueText)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Palette.surface)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(Palette.border)
                        .frame(height: 1)
                }
        }
        // `.plain` so the bar keeps the exact look it had as a `Text`:
        // no tint recolouring of the label, no system button chrome.
        .buttonStyle(.plain)
        .accessibilityIdentifier("landing.logOut")
    }
}

#Preview {
    LogOutBarView()
}
