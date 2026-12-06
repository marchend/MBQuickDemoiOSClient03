import SwiftUI

/// A regular, pointy-top hexagon inscribed in the given rect. The
/// background shape of the Acme logo.
struct AcmeHexagonShape: Shape {
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2

        var path = Path()
        for i in 0..<6 {
            let angle = Angle.degrees(Double(i) * 60 - 90)
            let point = CGPoint(
                x: center.x + radius * CGFloat(cos(angle.radians)),
                y: center.y + radius * CGFloat(sin(angle.radians))
            )
            if i == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }
}

/// A vector-drawn capital "A" glyph — two diagonal strokes meeting at an
/// apex, plus a horizontal crossbar — scaled to fill the given rect. Meant
/// to be stroked, not filled.
struct AcmeGlyphShape: Shape {
    func path(in rect: CGRect) -> Path {
        let apex = CGPoint(x: rect.midX, y: rect.minY)
        let bottomLeft = CGPoint(x: rect.minX, y: rect.maxY)
        let bottomRight = CGPoint(x: rect.maxX, y: rect.maxY)

        let crossbarFraction: CGFloat = 0.62
        let crossbarY = rect.minY + rect.height * crossbarFraction
        let crossbarLeft = CGPoint(
            x: bottomLeft.x + (apex.x - bottomLeft.x) * crossbarFraction,
            y: crossbarY
        )
        let crossbarRight = CGPoint(
            x: bottomRight.x + (apex.x - bottomRight.x) * crossbarFraction,
            y: crossbarY
        )

        var path = Path()
        path.move(to: bottomLeft)
        path.addLine(to: apex)
        path.addLine(to: bottomRight)
        path.move(to: crossbarLeft)
        path.addLine(to: crossbarRight)
        return path
    }
}

/// Acme Bank's vector logo: a navy hexagon with a white "A" glyph. Fully
/// code-drawn — no `Image`, no asset catalog entry — so it renders crisply
/// at any `size` the caller requests, with no blurring at any scale.
struct AcmeLogoView: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            AcmeHexagonShape()
                .fill(Colors.navy)
            AcmeGlyphShape()
                .stroke(
                    Colors.surface,
                    style: StrokeStyle(lineWidth: max(1, size * 0.07), lineCap: .round, lineJoin: .round)
                )
                .padding(size * 0.26)
        }
        .frame(width: size, height: size)
    }
}

#Preview {
    VStack(spacing: 24) {
        AcmeLogoView(size: 48)
        AcmeLogoView(size: 120)
    }
    .padding()
    .background(Colors.background)
}
