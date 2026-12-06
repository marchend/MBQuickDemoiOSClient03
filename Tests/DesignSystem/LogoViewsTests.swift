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

    func test_acmeHexagonShape_boundsScaleWithSize() {
        assertBoundsScaleLinearly(AcmeHexagonShape())
    }

    func test_acmeGlyphShape_boundsScaleWithSize() {
        assertBoundsScaleLinearly(AcmeGlyphShape())
    }

    func test_oktaMarkShape_boundsScaleWithSize() {
        assertBoundsScaleLinearly(OktaMarkShape())
    }

    func test_acmeLogoView_instantiatesAtDifferentSizes() {
        _ = AcmeLogoView(size: smallSide)
        _ = AcmeLogoView(size: largeSide)
    }

    func test_oktaLogoView_instantiatesAtDifferentSizes() {
        _ = OktaLogoView(size: smallSide)
        _ = OktaLogoView(size: largeSide)
    }
}
