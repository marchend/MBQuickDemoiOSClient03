import SwiftUI

/// A simplified vector rendering of the Okta mark: a ring of evenly spaced
/// dots inscribed in the given rect. Drawn as a single compound `Path` (no
/// `Image`, no asset catalog entry) so it scales without blurring.
struct OktaMarkShape: Shape {
    /// Matches the real Okta logomark's dot count.
    private let dotCount = 8

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let ringRadius = min(rect.width, rect.height) / 2
        let dotDiameter = ringRadius * 0.46
        let dotRadius = dotDiameter / 2
        let placementRadius = ringRadius - dotRadius

        var path = Path()
        for i in 0..<dotCount {
            let angle = Angle.degrees(Double(i) * (360.0 / Double(dotCount)) - 90)
            let dotCenter = CGPoint(
                x: center.x + placementRadius * CGFloat(cos(angle.radians)),
                y: center.y + placementRadius * CGFloat(sin(angle.radians))
            )
            let dotRect = CGRect(
                x: dotCenter.x - dotRadius,
                y: dotCenter.y - dotRadius,
                width: dotDiameter,
                height: dotDiameter
            )
            path.addEllipse(in: dotRect)
        }
        return path
    }
}

/// Okta's vector mark, rendered monochrome per this app's strict
/// navy/white/grey palette (docs/bootstrap.md §4) — this slice carries
/// Okta branding without integrating Okta, so no separate brand-blue
/// colour literal is introduced. Fully code-drawn, sized by the caller.
struct OktaLogoView: View {
    let size: CGFloat
    var fillColor: Color = Colors.navy

    var body: some View {
        OktaMarkShape()
            .fill(fillColor)
            .frame(width: size, height: size)
    }
}

#Preview {
    VStack(spacing: 24) {
        OktaLogoView(size: 32)
        OktaLogoView(size: 96)
    }
    .padding()
    .background(Colors.background)
}
