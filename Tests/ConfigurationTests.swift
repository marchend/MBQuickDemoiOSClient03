import XCTest
@testable import MBQuickDemoiOSClient03

/// Pins the `BASE_URL` → `$(BASE_URL)` → `API_BASE_URL` chain, which is
/// this bootstrap's one shipped deliverable with no runtime caller yet.
///
/// The test bundle is app-hosted (`TEST_HOST` / `BUNDLE_LOADER` in
/// `project.yml`), so `Bundle.main` here is the built app bundle — these
/// assertions read the plist that actually shipped, after Xcode's
/// `ProcessInfoPlistFile` substitution. Without them the two silent
/// failure modes (xcconfig not applied to the configuration → the literal
/// string `$(BASE_URL)` ships; the `:/$()/` escaping regressing → the
/// value truncates at the first `//` to `http:`) stay green until a
/// `URL(string:)` returns nil at runtime in the networking PR.
///
/// These deliberately assert the *contract* (expanded, absolute, HTTP(S),
/// non-empty host) rather than the literal `localhost:3000` default:
/// `Config/Debug.xcconfig` documents overriding `BASE_URL` to point at a
/// hosted backend, and a legitimate override must not turn the suite red.
final class ConfigurationTests: XCTestCase {
    private func apiBaseURLString(
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws -> String {
        try XCTUnwrap(
            Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String,
            "Info.plist has no API_BASE_URL string — check INFOPLIST_FILE / "
                + "GENERATE_INFOPLIST_FILE in project.yml.",
            file: file,
            line: line
        )
    }

    func test_apiBaseURL_isExpandedByTheBuild() throws {
        let raw = try apiBaseURLString()

        XCTAssertFalse(raw.isEmpty, "API_BASE_URL is empty — BASE_URL is not set by any xcconfig.")
        XCTAssertFalse(
            raw.contains("$("),
            "BASE_URL did not expand: \(raw). The xcconfig is not applied to this configuration."
        )
    }

    func test_apiBaseURL_keepsSchemeSeparatorThroughXcconfigEscaping() throws {
        let raw = try apiBaseURLString()

        XCTAssertTrue(
            raw.contains("://"),
            "API_BASE_URL is \(raw) — the scheme separator was lost. In xcconfig a bare "
                + "`//` starts a comment, so `://` must be written `:/$()/` "
                + "(see Config/Debug.xcconfig)."
        )
    }

    func test_apiBaseURL_resolvesToAValidAbsoluteURL() throws {
        let raw = try apiBaseURLString()

        let url = try XCTUnwrap(URL(string: raw), "API_BASE_URL is not a parseable URL: \(raw)")
        let scheme = try XCTUnwrap(url.scheme, "API_BASE_URL has no scheme: \(raw)")
        XCTAssertTrue(
            ["http", "https"].contains(scheme),
            "API_BASE_URL scheme is \(scheme), expected http or https: \(raw)"
        )

        let host = try XCTUnwrap(url.host, "API_BASE_URL has no host: \(raw)")
        XCTAssertFalse(host.isEmpty, "API_BASE_URL has an empty host: \(raw)")
    }
}
