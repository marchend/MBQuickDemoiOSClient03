import XCTest
@testable import MBQuickDemoiOSClient03

/// `LaunchOptions` is the keyboard substitute an automated driver needs
/// to get past Login (it can tap, it cannot type). Every case here
/// passes its arguments/environment explicitly — never
/// `ProcessInfo.processInfo` — so the test host's own launch arguments
/// can't flip a result.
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
}
