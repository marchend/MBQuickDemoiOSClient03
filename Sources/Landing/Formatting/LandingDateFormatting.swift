import Foundation

/// Parses the wire's date-only `yyyy-MM-dd` value and formats it for
/// display (`May 20, 2024`). Both the parse and the format are pinned to
/// `en_US_POSIX` + a fixed UTC time zone — NEVER the device's current
/// locale/time zone, and NEVER `.iso8601` or a time-bearing format — so
/// the same wire value renders identically no matter what time zone the
/// device is set to (story AC 6: verified at simulated UTC+13 and UTC−8).
///
/// Why both steps need the fixed time zone, not just the parse: a
/// date-only wire value parses to midnight UTC on that calendar day.
/// Formatting that instant with ANY time zone other than UTC can shift
/// which calendar day is displayed (midnight UTC + 13h is already the
/// next day) — exactly the defect this formatter exists to rule out.
enum LandingDateFormatting {
    private static let wireFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let displayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "MMMM d, yyyy"
        return formatter
    }()

    /// Parses `wireDate` (e.g. `"2024-05-20"`) and formats it as
    /// `May 20, 2024`. Falls back to the raw wire string (rather than
    /// crashing) if it is somehow not well-formed — a display-layer
    /// formatter should degrade visibly, not take the screen down.
    static func formatDisplayDate(fromWireDate wireDate: String) -> String {
        guard let date = wireFormatter.date(from: wireDate) else {
            return wireDate
        }
        return displayFormatter.string(from: date)
    }
}
