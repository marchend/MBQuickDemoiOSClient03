import SwiftUI
import XCTest
@testable import MBQuickDemoiOSClient03

/// Proves both logos are drawn from vector `Shape`s (not bitmaps): the
/// underlying path geometry is recomputed, and its bounds scale linearly,
/// for two different sizes — a bitmap `Image` could never satisfy this.
final class LogoViewsTests: XCTestCase {
    private let smallSide: CGFloat = 48
    private let largeSide: CGFloat = 120

    private func assertBoundsScaleLinearly<S: Shape>(
        _ shape: S,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let smallRect = CGRect(x: 0, y: 0, width: smallSide, height: smallSide)
        let largeRect = CGRect(x: 0, y: 0, width: largeSide, height: largeSide)

        let smallBounds = shape.path(in: smallRect).boundingRect
        let largeBounds = shape.path(in: largeRect).boundingRect

        XCTAssertGreaterThan(smallBounds.width, 0, file: file, line: line)
        XCTAssertGreaterThan(smallBounds.height, 0, file: file, line: line)

        let expectedRatio = largeSide / smallSide
        XCTAssertEqual(
            largeBounds.width / smallBounds.width,
            expectedRatio,
            accuracy: 0.01,
            file: file,
            line: line
        )
        XCTAssertEqual(
            largeBounds.height / smallBounds.height,
            expectedRatio,
            accuracy: 0.01,
            file: file,
            line: line
        )
    }

    // MARK: - Measured geometry
    //
    // Bounds-scaling alone is satisfied by any shape whose path is a
    // function of `rect` — a single ellipse passes it. These tests count
    // the elements the shape actually emits, so the dot count / vertex
    // count each view promises is pinned by measurement rather than by a
    // comment.

    private struct ElementCounts {
        var moves = 0
        var lines = 0
        var curves = 0
        var closes = 0
    }

    /// Walks the emitted path, counting elements and collecting the start
    /// point of every subpath (one `.move` per subpath).
    private func inspect(_ path: Path) -> (counts: ElementCounts, subpathStarts: [CGPoint]) {
        var counts = ElementCounts()
        var starts: [CGPoint] = []
        path.forEach { element in
            switch element {
            case .move(let to):
                counts.moves += 1
                starts.append(to)
            case .line:
                counts.lines += 1
            case .quadCurve, .curve:
                counts.curves += 1
            case .closeSubpath:
                counts.closes += 1
            }
        }
        return (counts, starts)
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        ((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y)).squareRoot()
    }

    /// Centre of each subpath, derived from the bounding box of every point
    /// it emits (end points *and* control points). For the symmetric curve
    /// decomposition `Path.addEllipse` produces, that box is centred on the
    /// ellipse's centre — unlike a subpath's *start* point, which is offset
    /// by a constant vector and therefore not rotation-invariant.
    private func subpathCentres(of path: Path) -> [CGPoint] {
        var centres: [CGPoint] = []
        var current: [CGPoint] = []

        func flush() {
            guard !current.isEmpty else { return }
            let xs = current.map(\.x)
            let ys = current.map(\.y)
            if let minX = xs.min(), let maxX = xs.max(),
               let minY = ys.min(), let maxY = ys.max() {
                centres.append(CGPoint(x: (minX + maxX) / 2, y: (minY + maxY) / 2))
            }
            current = []
        }

        path.forEach { element in
            switch element {
            case .move(let to):
                flush()
                current.append(to)
            case .line(let to):
                current.append(to)
            case .quadCurve(let to, let control):
                current.append(contentsOf: [to, control])
            case .curve(let to, let control1, let control2):
                current.append(contentsOf: [to, control1, control2])
            case .closeSubpath:
                break
            }
        }
        flush()
        return centres
    }

    func test_acmeHexagonShape_boundsScaleWithSize() {
        assertBoundsScaleLinearly(AcmeHexagonShape())
    }

    func test_acmeGlyphShape_boundsScaleWithSize() {
        assertBoundsScaleLinearly(AcmeGlyphShape())
    }

    func test_oktaMarkShape_boundsScaleWithSize() {
        assertBoundsScaleLinearly(OktaMarkShape())
    }

    /// The Okta stand-in promises a ring of 8 discrete dots. Assert the
    /// measured geometry: 8 curve-drawn subpaths, their centres all on one
    /// circle, spaced 45° apart. A single ellipse (1 subpath) or a polygon
    /// ring (straight-line elements) fails this — the bounds-scaling test
    /// above would not.
    func test_oktaMarkShape_drawsEightEvenlySpacedDots() {
        let side: CGFloat = 120
        let rect = CGRect(x: 0, y: 0, width: side, height: side)
        let centre = CGPoint(x: rect.midX, y: rect.midY)
        let path = OktaMarkShape().path(in: rect)

        let (counts, _) = inspect(path)
        XCTAssertEqual(counts.moves, 8, "expected 8 discrete dot subpaths")
        XCTAssertEqual(counts.lines, 0, "dots must be curve-drawn, not polygons")
        XCTAssertGreaterThanOrEqual(counts.curves, 8, "each dot is drawn with curves")

        let dotCentres = subpathCentres(of: path)
        XCTAssertEqual(dotCentres.count, 8)
        guard let firstCentre = dotCentres.first else {
            return XCTFail("shape emitted no subpaths")
        }

        // All dots sit on one ring.
        let ringRadius = distance(firstCentre, centre)
        XCTAssertGreaterThan(ringRadius, 0, "dots must be offset from the centre")
        for dotCentre in dotCentres {
            XCTAssertEqual(distance(dotCentre, centre), ringRadius, accuracy: 0.1,
                           "dots are not all on a single ring")
        }

        // ...and are evenly spaced around it: 8 dots ⇒ 45° apart.
        let angles = dotCentres
            .map { atan2($0.y - centre.y, $0.x - centre.x) * 180 / .pi }
            .map { $0 < 0 ? $0 + 360 : $0 }
            .sorted()
        for (index, angle) in angles.enumerated() {
            let next = index == angles.count - 1 ? angles[0] + 360 : angles[index + 1]
            XCTAssertEqual(next - angle, 45, accuracy: 0.1,
                           "dot spacing is uneven at \(angle)°")
        }
    }

    /// Six vertices, one closed subpath, no curves — the shape's name is a
    /// claim about geometry, so measure it.
    func test_acmeHexagonShape_hasSixVerticesOnOneClosedRing() {
        let side: CGFloat = 120
        let rect = CGRect(x: 0, y: 0, width: side, height: side)
        let centre = CGPoint(x: rect.midX, y: rect.midY)

        let path = AcmeHexagonShape().path(in: rect)
        let (counts, _) = inspect(path)

        XCTAssertEqual(counts.moves, 1, "a hexagon is a single subpath")
        XCTAssertEqual(counts.lines, 5, "6 vertices = 1 move + 5 lines, then close")
        XCTAssertEqual(counts.curves, 0, "a hexagon has no curved edges")
        XCTAssertEqual(counts.closes, 1, "the ring must be closed")

        // Regular: every vertex sits on the circle of radius side/2.
        var vertices: [CGPoint] = []
        path.forEach { element in
            switch element {
            case .move(let to): vertices.append(to)
            case .line(let to): vertices.append(to)
            default: break
            }
        }
        XCTAssertEqual(vertices.count, 6)
        for vertex in vertices {
            XCTAssertEqual(distance(vertex, centre), side / 2, accuracy: 0.01,
                           "hexagon is not regular")
        }
    }

    /// The "A" glyph is two strokes: the open V (3 points) plus a separate
    /// crossbar, never closed — it is stroked, not filled.
    func test_acmeGlyphShape_hasTwoOpenStrokes() {
        let rect = CGRect(x: 0, y: 0, width: 120, height: 120)
        let (counts, _) = inspect(AcmeGlyphShape().path(in: rect))

        XCTAssertEqual(counts.moves, 2, "legs + crossbar are two subpaths")
        XCTAssertEqual(counts.lines, 3, "two legs and one crossbar")
        XCTAssertEqual(counts.curves, 0)
        XCTAssertEqual(counts.closes, 0, "a stroked glyph must not be closed")
    }

    // MARK: - View configuration
    //
    // SwiftUI never evaluates `body` for a bare `_ = Init()`, so those
    // assertion-free smoke tests could not fail for anything the compiler
    // would not already catch. Assert the stored configuration instead.

    func test_acmeLogoView_exposesTheRequestedSize() {
        XCTAssertEqual(AcmeLogoView(size: smallSide).size, smallSide)
        XCTAssertEqual(AcmeLogoView(size: largeSide).size, largeSide)
    }

    func test_oktaLogoView_defaultsToTheNavyPaletteToken() {
        XCTAssertEqual(OktaLogoView(size: smallSide).size, smallSide)
        XCTAssertEqual(OktaLogoView(size: smallSide).fillColor, Colors.navy)
        XCTAssertEqual(
            OktaLogoView(size: largeSide, fillColor: Colors.surface).fillColor,
            Colors.surface
        )
    }
}
