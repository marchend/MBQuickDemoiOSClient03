import XCTest
@testable import MBQuickDemoiOSClient03

/// `LaunchOptions` is the keyboard substitute an automated driver needs
/// to get past Login (it can tap, it cannot type). Every case here
/// passes its arguments/environment explicitly — `init` takes both
/// inputs with no defaults, and `LaunchOptions.fromProcess` (the only
/// `ProcessInfo` reader, DEBUG-only) is deliberately never exercised
/// here, so the test host's own launch arguments can't flip a result.
///
/// **Kept, not pending deletion.** This file goes when `LaunchOptions`
/// does, and `LaunchOptions` is now a permanent test affordance rather
/// than scaffolding awaiting a captured §7 run — see the doc comment on
/// `Sources/App/LaunchOptions.swift` and "Outstanding scaffolding after
/// MBQD3-10" in `docs/verification-status.md`. The one
/// case worth keeping unconditionally is
/// `test_withNoOptions_thereIsNoPrefill`, which asserts the absence of a
/// prefill rather than its presence — re-point it at whatever replaces
/// the hook instead of deleting it.
final class LaunchOptionsTests: XCTestCase {
    // MARK: - The customer's build

    /// The case that ships: nothing supplied, so the Login form starts
    /// empty and the Sign in button starts disabled, exactly as before
    /// this hook existed.
    func test_withNoOptions_thereIsNoPrefill() {
        let options = LaunchOptions(arguments: ["/path/to/MBQuickDemoiOSClient03"], environment: [:])

        XCTAssertNil(options.prefilledCredentials)
    }

    /// Unrelated launch arguments (Xcode and XCTest both add their own)
    /// must not be mistaken for credentials.
    func test_unrelatedArguments_areIgnored() {
        let options = LaunchOptions(
            arguments: ["/path/to/app", "-NSTreatUnknownArgumentsAsOpen", "NO", "-AppleLanguages", "(en)"],
            environment: ["OS_ACTIVITY_DT_MODE": "YES"]
        )

        XCTAssertNil(options.prefilledCredentials)
    }

    // MARK: - Accepted forms

    func test_dashFlagAndValuePairs_arePrefilled() {
        let options = LaunchOptions(
            arguments: [
                "/path/to/app",
                "-prefillUsername", "bankuser.one@acmebank.com",
                "-prefillPassword", "Password123"
            ],
            environment: [:]
        )

        XCTAssertEqual(
            options.prefilledCredentials,
            LaunchOptions.Credentials(username: "bankuser.one@acmebank.com", password: "Password123")
        )
    }

    func test_doubleDashKeyEqualsValue_isPrefilled() {
        let options = LaunchOptions(
            arguments: [
                "/path/to/app",
                "--prefillUsername=bankuser.one@acmebank.com",
                "--prefillPassword=Password123"
            ],
            environment: [:]
        )

        XCTAssertEqual(
            options.prefilledCredentials,
            LaunchOptions.Credentials(username: "bankuser.one@acmebank.com", password: "Password123")
        )
    }

    /// A whole query string handed over as one argument — the shape an
    /// automated driver's `query` hook produces — including a
    /// percent-encoded `@`.
    func test_queryStringArgument_isSplitAndPercentDecoded() {
        let options = LaunchOptions(
            arguments: [
                "/path/to/app",
                "?prefillUsername=bankuser.one%40acmebank.com&prefillPassword=Password123"
            ],
            environment: [:]
        )

        XCTAssertEqual(
            options.prefilledCredentials,
            LaunchOptions.Credentials(username: "bankuser.one@acmebank.com", password: "Password123")
        )
    }

    func test_environmentVariables_areTheFallback() {
        let options = LaunchOptions(
            arguments: ["/path/to/app"],
            environment: [
                "PREFILL_USERNAME": "bankuser.one@acmebank.com",
                "PREFILL_PASSWORD": "Password123"
            ]
        )

        XCTAssertEqual(
            options.prefilledCredentials,
            LaunchOptions.Credentials(username: "bankuser.one@acmebank.com", password: "Password123")
        )
    }

    func test_arguments_winOverTheEnvironment() {
        let options = LaunchOptions(
            arguments: ["/path/to/app", "-prefillUsername", "argument@acmebank.com", "-prefillPassword", "fromArgument"],
            environment: ["PREFILL_USERNAME": "environment@acmebank.com", "PREFILL_PASSWORD": "fromEnvironment"]
        )

        XCTAssertEqual(
            options.prefilledCredentials,
            LaunchOptions.Credentials(username: "argument@acmebank.com", password: "fromArgument")
        )
    }

    // MARK: - Half-supplied pairs

    /// One field without the other would leave the Sign in button
    /// disabled, so it is treated as no prefill at all rather than as a
    /// half-filled form.
    func test_usernameWithoutPassword_isNoPrefill() {
        let options = LaunchOptions(
            arguments: ["/path/to/app", "-prefillUsername", "bankuser.one@acmebank.com"],
            environment: [:]
        )

        XCTAssertNil(options.prefilledCredentials)
    }

    func test_passwordWithoutUsername_isNoPrefill() {
        let options = LaunchOptions(
            arguments: ["/path/to/app", "--prefillPassword=Password123"],
            environment: [:]
        )

        XCTAssertNil(options.prefilledCredentials)
    }

    /// A flag immediately followed by another flag has no value: the
    /// following flag must not be swallowed as one.
    func test_flagFollowedByAnotherFlag_hasNoValue() {
        let options = LaunchOptions(
            arguments: ["/path/to/app", "-prefillUsername", "-prefillPassword", "Password123"],
            environment: [:]
        )

        XCTAssertNil(options.prefilledCredentials)
    }

    func test_emptyValues_areNoPrefill() {
        let options = LaunchOptions(
            arguments: ["/path/to/app", "--prefillUsername=", "--prefillPassword="],
            environment: ["PREFILL_USERNAME": "", "PREFILL_PASSWORD": ""]
        )

        XCTAssertNil(options.prefilledCredentials)
    }

    // MARK: - A flag is one option, not a query string

    /// A `-`/`--` flag carries exactly one value, so an `&` inside it is
    /// part of the password rather than a pair separator. Splitting
    /// every `=`-bearing token on `&` silently truncated
    /// `--prefillPassword=a&b` to `a` and dropped the rest.
    func test_flagValueContainingAmpersand_isKeptWhole() {
        let options = LaunchOptions(
            arguments: [
                "/path/to/app",
                "--prefillUsername=bankuser.one@acmebank.com",
                "--prefillPassword=pass&word&123"
            ],
            environment: [:]
        )

        XCTAssertEqual(
            options.prefilledCredentials,
            LaunchOptions.Credentials(username: "bankuser.one@acmebank.com", password: "pass&word&123")
        )
    }

    /// The same value supplied the other accepted way: an unflagged
    /// query string still splits on `&`, so the two shapes stay
    /// distinguishable rather than one swallowing the other.
    func test_unflaggedQueryString_stillSplitsOnAmpersand() {
        let options = LaunchOptions(
            arguments: ["/path/to/app", "prefillUsername=one%40acmebank.com&prefillPassword=Password123"],
            environment: [:]
        )

        XCTAssertEqual(
            options.prefilledCredentials,
            LaunchOptions.Credentials(username: "one@acmebank.com", password: "Password123")
        )
    }

    // MARK: - Diagnostics instead of silence

    /// The customer's build, and any unrelated Xcode/XCTest argument:
    /// nobody meant to prefill, so there is nothing to report.
    func test_unappliedPrefillDiagnostic_whenNothingMentionsPrefill_isNil() {
        XCTAssertNil(
            LaunchOptions.unappliedPrefillDiagnostic(
                arguments: ["/path/to/app", "-NSTreatUnknownArgumentsAsOpen", "NO"],
                environment: ["OS_ACTIVITY_DT_MODE": "YES"]
            )
        )
    }

    /// A successful prefill is not a failure to report.
    func test_unappliedPrefillDiagnostic_whenThePrefillApplied_isNil() {
        XCTAssertNil(
            LaunchOptions.unappliedPrefillDiagnostic(
                arguments: ["/path/to/app", "-prefillUsername", "bankuser.one@acmebank.com", "-prefillPassword", "Password123"],
                environment: [:]
            )
        )
    }

    /// Half-supplied: the driver gets told which option did not resolve
    /// instead of an empty form and a failed journey with no clue.
    func test_unappliedPrefillDiagnostic_whenHalfSupplied_namesTheMissingOption() throws {
        let diagnostic = try XCTUnwrap(
            LaunchOptions.unappliedPrefillDiagnostic(
                arguments: ["/path/to/app", "-prefillUsername", "bankuser.one@acmebank.com"],
                environment: [:]
            )
        )

        XCTAssertTrue(diagnostic.contains("prefillPassword"), diagnostic)
        XCTAssertTrue(diagnostic.contains("PREFILL_PASSWORD"), diagnostic)
        XCTAssertFalse(diagnostic.contains("prefillUsername ("), "the option that DID resolve is not reported missing")
    }

    /// A flag immediately followed by another flag resolves to nothing;
    /// that is exactly the mistyped-hand-off case the log line exists
    /// for — and it must never echo the credentials it was handed.
    func test_unappliedPrefillDiagnostic_neverLogsTheSuppliedValues() throws {
        let diagnostic = try XCTUnwrap(
            LaunchOptions.unappliedPrefillDiagnostic(
                arguments: ["/path/to/app", "-prefillUsername", "-prefillPassword", "Password123"],
                environment: ["PREFILL_PASSWORD": "AlsoSecret"]
            )
        )

        XCTAssertFalse(diagnostic.contains("Password123"), diagnostic)
        XCTAssertFalse(diagnostic.contains("AlsoSecret"), diagnostic)
        XCTAssertTrue(diagnostic.contains("prefillUsername"), diagnostic)
    }
}
