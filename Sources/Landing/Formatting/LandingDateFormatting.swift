import Foundation

/// Formats a posted date for display (`May 20, 2024`). Both the parse
/// and the format are pinned to `en_US_POSIX` + a fixed UTC time zone —
/// NEVER the device's current locale/time zone, and NEVER `.iso8601` or
/// a time-bearing format — so the same value renders identically no
/// matter what time zone the device is set to (story AC 6: verified at
/// simulated UTC+13 and UTC−8).
///
/// Why both steps need the fixed time zone, not just the parse: a
/// date-only wire value parses to midnight UTC on that calendar day.
/// Formatting that instant with ANY time zone other than UTC can shift
/// which calendar day is displayed (midnight UTC + 13h is already the
/// next day) — exactly the defect this formatter exists to rule out.
///
/// `formatDisplayDate(_ date:)` is the primitive, because `Date` is what
/// the model and the decoder already hold: `Generated/…/Models/Transaction`
/// declares `postedDate: Date?` and `URLSessionBankService.makeDecoder()`
/// already parses `yyyy-MM-dd` with an `en_US_POSIX`/UTC formatter. When
/// the data-loading story maps `ApiHomeGet200Response` → `LandingContent`
/// it hands that `Date` straight to the primitive — no `Date` → `String`
/// → `Date` round-trip through a second formatter, which is exactly where
/// a day-shift bug would get reintroduced. `date(fromWireDate:)` and
/// `formatDisplayDate(fromWireDate:)` exist for callers that genuinely
/// start from a raw wire string (the §5.2 fixture, contract tests).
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

    /// THE primitive: formats an already-parsed posted date as
    /// `May 20, 2024`, with the calendar day decided once, here, by
    /// `displayFormatter`'s UTC pinning.
    static func formatDisplayDate(_ date: Date) -> String {
        displayFormatter.string(from: date)
    }

    /// Parses a date-only `yyyy-MM-dd` wire value (e.g. `"2024-05-20"`)
    /// to midnight UTC on that calendar day. `nil` when the value is not
    /// well-formed — callers decide whether that is a fixture bug
    /// (fail loudly) or untrusted wire data (degrade visibly).
    static func date(fromWireDate wireDate: String) -> Date? {
        wireFormatter.date(from: wireDate)
    }

    /// Thin wrapper over the `Date` primitive for callers holding a raw
    /// wire string. Falls back to that string (rather than crashing) if
    /// it is somehow not well-formed — a display-layer formatter should
    /// degrade visibly, not take the screen down.
    static func formatDisplayDate(fromWireDate wireDate: String) -> String {
        guard let parsed = date(fromWireDate: wireDate) else {
            return wireDate
        }
        return formatDisplayDate(parsed)
    }
}
