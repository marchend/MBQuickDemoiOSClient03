import SwiftUI

/// The bottom-pinned log-out bar. Visual only in this story — no action
/// is wired (what `Log out` does is explicitly out of scope; see the next
/// data-loading story).
struct LogOutBarView: View {
    var body: some View {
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
}

#Preview {
    LogOutBarView()
}
