import SwiftUI
import UIKit
import XCTest
@testable import MBQuickDemoiOSClient03

/// Asserts each of the 8 design tokens resolves to the exact hex value
/// specified by docs/bootstrap.md §4 (navy, white, greys, placeholder and
/// the tick-green exception).
final class ColorsTests: XCTestCase {
    private func assertHex(
        _ color: Color,
        _ expectedHex: UInt32,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let uiColor = UIColor(color)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        XCTAssertTrue(
            uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha),
            "Color is not representable as RGB",
            file: file,
            line: line
        )

        let expectedRed = Double((expectedHex >> 16) & 0xFF) / 255.0
        let expectedGreen = Double((expectedHex >> 8) & 0xFF) / 255.0
        let expectedBlue = Double(expectedHex & 0xFF) / 255.0

        // sRGB float32 round-trip tolerance — comfortably tighter than a
        // single 8-bit colour step (1/255 ≈ 0.0039).
        let accuracy = 0.004
        XCTAssertEqual(Double(red), expectedRed, accuracy: accuracy, file: file, line: line)
        XCTAssertEqual(Double(green), expectedGreen, accuracy: accuracy, file: file, line: line)
        XCTAssertEqual(Double(blue), expectedBlue, accuracy: accuracy, file: file, line: line)
        XCTAssertEqual(Double(alpha), 1.0, accuracy: accuracy, file: file, line: line)
    }

    func test_navy() {
        assertHex(Colors.navy, 0x16223C)
    }

    func test_background() {
        assertHex(Colors.background, 0xF3F4F6)
    }

    func test_surface() {
        assertHex(Colors.surface, 0xFFFFFF)
    }

    func test_textPrimary() {
        assertHex(Colors.textPrimary, 0x111827)
    }

    func test_textSecondary() {
        assertHex(Colors.textSecondary, 0x6B7280)
    }

    func test_border() {
        assertHex(Colors.border, 0xE5E7EB)
    }

    func test_placeholder() {
        assertHex(Colors.placeholder, 0x8A8F98)
    }

    func test_tickGreen() {
        assertHex(Colors.tickGreen, 0x10B981)
    }
}
