import SwiftUI

/// The ONLY file in this app allowed to contain colour literals. Every
/// other view/view model must reference these tokens — never a hex value,
/// never a bare `Color.white` / `Color.black` / system colour.
///
/// Palette per docs/bootstrap.md §4: navy, white and greys only, with a
/// single intentional exception (`tickGreen`) reserved for the small
/// checkmark in the Landing screen's "Authenticated via Okta" pill. Money
/// values are never coloured.
enum Colors {
    /// Primary brand navy — app bar, primary buttons, Acme logo fill.
    static let navy = Color(hex: 0x16223C)

    /// Screen background.
    static let background = Color(hex: 0xF3F4F6)

    /// Card / input surface background (equals white).
    static let surface = Color(hex: 0xFFFFFF)

    /// Primary text colour.
    static let textPrimary = Color(hex: 0x111827)

    /// Secondary / supporting text colour.
    static let textSecondary = Color(hex: 0x6B7280)

    /// Hairline border colour (input fields, dividers, card edges).
    static let border = Color(hex: 0xE5E7EB)

    /// Explicit placeholder colour. The platform default placeholder
    /// renders blue on iOS 26, which reads as a filled-in value — this
    /// token must be set explicitly everywhere a placeholder is drawn.
    static let placeholder = Color(hex: 0x8A8F98)

    /// The single intentional exception to the navy/white/grey palette: a
    /// soft green reserved ONLY for the tick in the "Authenticated via
    /// Okta" pill on the Landing screen. The brief (docs/bootstrap.md §4)
    /// specifies "a soft green" without pinning an exact value; this uses
    /// Tailwind's emerald-500, a widely used accessible success green.
    static let tickGreen = Color(hex: 0x10B981)
}

extension Color {
    /// Constructs an exact-hex, fully opaque `Color` from a 24-bit RGB
    /// value, so no colour-literal syntax needs to spread outside this
    /// file.
    init(hex: UInt32) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: 1.0)
    }
}
