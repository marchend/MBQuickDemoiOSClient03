import SwiftUI

/// The white brand bar: the Acme hexagon logo + "Acme Bank". Static, no
/// hard-coded account data — nothing in this view is user data.
struct BrandBarView: View {
    var body: some View {
        HStack(spacing: 12) {
            AcmeLogoView(size: 32)
            Text("Acme Bank")
                .font(.headline)
                .foregroundColor(Palette.valueText)
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Palette.surface)
    }
}

#Preview {
    BrandBarView()
}
