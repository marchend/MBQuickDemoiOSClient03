import Foundation

/// Options an automated driver — or an engineer on the command line —
/// can hand the app at launch.
///
/// There is exactly one: pre-filling the Login form's two text fields.
/// An automated driver can see and tap the screen but cannot type on the
/// simulator's keyboard, and the Sign in button stays disabled until both
/// fields are non-empty, so without this hook no automated run can ever
/// get past Login — which is why the Landing screen (this app's whole
/// point) has never been captured running.
///
/// What this hook does NOT do matters as much as what it does: it fills
/// in two text fields and stops there. The tap on Sign in still performs
/// the real `POST /api/login`, the Landing screen still loads from the
/// real `GET /api/home`, a 401 still bounces back to Login, and a
/// stopped service still shows `Unable to load your accounts.` Nothing
/// here stubs a service, fabricates a session or skips a failure path —
/// it substitutes for the keyboard, nothing else.
///
/// No credential is compiled in: both values arrive with the launch
/// options, and when either is missing the app launches with the empty
/// Login form it always had.
///
/// Accepted forms (the driver's exact hand-off shape is not pinned, so
/// all the usual ones are understood):
///
/// ```
/// -prefillUsername name@acmebank.com -prefillPassword secret
/// --prefillUsername=name@acmebank.com --prefillPassword=secret
/// prefillUsername=name@acmebank.com&prefillPassword=secret
/// PREFILL_USERNAME / PREFILL_PASSWORD in the environment
/// ```
///
/// A `-`/`--` flag is always exactly ONE option, so everything after its
/// first `=` is the value: `--prefillPassword=a&b` is the password
/// `a&b`. Only an unflagged argument is read as a query string and split
/// on `&`.
///
/// **Delivery contract.** The only channels this type can observe are
/// `ProcessInfo.processInfo.arguments` and `.environment`, so a driver
/// MUST hand its options over as launch arguments or environment
/// variables (`xcrun simctl launch booted <bundle id> …`). A URL-shaped
/// hand-off reaches nothing: the app registers no `CFBundleURLTypes` in
/// `Sources/App/Info.plist` and implements no `onOpenURL`, deliberately
/// — a custom URL scheme would add a second, larger affordance to the
/// shipping binary, which is the opposite of what this hook is being
/// kept to. See README.md, "Driving the app without typing".
///
/// This file, `Tests/LaunchOptionsTests.swift` and the prefill cases in
/// `Tests/RootViewTests.swift` are a test-driver affordance, not product
/// behaviour — and a permanent one, not a temporary stand-in awaiting
/// deletion: an automated driver can tap but cannot type, so without this
/// hook no automated run, and no runtime probe driving
/// `.mothership/journeys/landing-live-data.json`, can ever get past
/// Login, in this story or any later one. It is kept in the tree for
/// exactly that reason, documented here in detail so a future reader
/// never mistakes it for product behaviour.
///
/// **This is a reclassification, and it is recorded as one.** The marker
/// that used to sit here named MBQD3-10 as the story that deletes the
/// hook "once a captured §7 run is attached". No such run exists —
/// MBQD3-10 closed BLOCKED on 9 of 9 gates
/// (`docs/gate-walkthrough/gate-3-9-results.md`) — so the condition the
/// marker named was never met, and keeping the hook is a deliberate
/// decision taken in place of it rather than the deletion it described.
/// That decision, and the owner of every other artifact the old marker
/// was cited from, is written up under "Outstanding scaffolding after
/// MBQD3-10" in `docs/verification-status.md`. That section, not a tag
/// in this file, is now the single place recording what is kept on
/// purpose and what still needs an owner.
///
/// The hook is reachable in DEBUG builds only:
/// `fromProcess` is the single place a process's launch arguments are
/// ever read, and it yields empty options in a Release build, so the
/// customer's binary has no prefill injection point at all. The parser
/// itself stays compiled and unit-tested in every configuration — it is
/// the *application* of a prefill that is gated, not the parsing.
struct LaunchOptions: Equatable {
    /// Launch-option key carrying the username to pre-fill.
    static let usernameKey = "prefillUsername"
    /// Launch-option key carrying the password to pre-fill.
    static let passwordKey = "prefillPassword"
    /// Environment fallback for `usernameKey`.
    static let usernameEnvironmentKey = "PREFILL_USERNAME"
    /// Environment fallback for `passwordKey`.
    static let passwordEnvironmentKey = "PREFILL_PASSWORD"

    /// A username/password pair to type into the Login form on the
    /// driver's behalf.
    struct Credentials: Equatable {
        let username: String
        let password: String
    }

    /// `nil` — the normal case, including every build a customer runs —
    /// means the Login form starts empty. Non-`nil` only when BOTH a
    /// username and a password were supplied: a half-supplied pair would
    /// leave the Sign in button disabled anyway.
    let prefilledCredentials: Credentials?

    /// What the running process was launched with — and the one gate
    /// that keeps this affordance out of the build a customer runs.
    ///
    /// DEBUG: the real launch arguments and environment, so the §7
    /// runtime probe (and an engineer on the command line) still works.
    /// RELEASE: empty, unconditionally — no argument and no environment
    /// variable can pre-fill the Login form of a shipped banking app,
    /// because nothing in that binary ever reads them.
    ///
    /// This is the ONLY place `ProcessInfo` is touched; `init` takes
    /// both inputs explicitly so the parser below stays pure and
    /// testable in every configuration.
    static var fromProcess: LaunchOptions {
        #if DEBUG
        return LaunchOptions(
            arguments: ProcessInfo.processInfo.arguments,
            environment: ProcessInfo.processInfo.environment
        )
        #else
        return LaunchOptions(arguments: [], environment: [:])
        #endif
    }

    init(arguments: [String], environment: [String: String]) {
        let parsed = Self.values(in: arguments)
        let username = parsed[Self.usernameKey] ?? environment[Self.usernameEnvironmentKey]
        let password = parsed[Self.passwordKey] ?? environment[Self.passwordEnvironmentKey]

        if let username = username,
           let password = password,
           !username.isEmpty,
           !password.isEmpty {
            prefilledCredentials = Credentials(username: username, password: password)
        } else {
            prefilledCredentials = nil
        }

        #if DEBUG
        // Diagnostics over silence: a launch that meant to pre-fill and
        // did not otherwise lands on an unattended run as "the Sign in
        // button is still disabled and nobody knows why".
        if prefilledCredentials == nil,
           let diagnostic = Self.unappliedPrefillDiagnostic(arguments: arguments, environment: environment) {
            print("[LaunchOptions] prefill ignored — \(diagnostic)")
        }
        #endif
    }

    // MARK: - Parsing

    /// Every `key -> value` the arguments carry, in any of the accepted
    /// forms. Unknown keys are kept and simply never read.
    private static func values(in arguments: [String]) -> [String: String] {
        var values: [String: String] = [:]
        var index = 0

        while index < arguments.count {
            let argument = arguments[index]
            index += 1

            let isFlag = argument.hasPrefix("-")
            let token = name(ofFlag: argument)

            if token.contains("=") {
                if isFlag {
                    // `-key=value` / `--key=value` is exactly one
                    // option, so everything after the first `=` is the
                    // value, `&` included. Splitting flags on `&` too
                    // silently truncated `--prefillPassword=a&b` to the
                    // password `a` and dropped a stray `b` pair.
                    if let (key, value) = pair(in: token) {
                        values[key] = value
                    }
                } else {
                    // An unflagged argument is a whole `a=1&b=2` query
                    // string (with or without a leading `?`) — the
                    // shape a driver's `query` hook produces.
                    for (key, value) in pairs(inQuery: token) {
                        values[key] = value
                    }
                }
                continue
            }

            // `-key value`: only for an argument that actually was a
            // flag, and only when the next argument is a value rather
            // than the following flag.
            guard isFlag, index < arguments.count else { continue }
            let next = arguments[index]
            guard !next.hasPrefix("-") else { continue }
            values[token] = next
            index += 1
        }

        return values
    }

    /// Strips any leading `-`/`--` (and a leading `?` on a query string)
    /// so the caller can compare what is left against a key. Returns the
    /// argument unchanged when there was nothing to strip, which is how
    /// `values(in:)` tells a flag from a positional argument.
    private static func name(ofFlag argument: String) -> String {
        var token = argument
        while token.hasPrefix("-") {
            token.removeFirst()
        }
        if token.hasPrefix("?") {
            token.removeFirst()
        }
        return token
    }

    /// Splits `a=1&b=2` into its pairs. Only ever applied to an
    /// unflagged, query-shaped argument — never to a `-`/`--` flag,
    /// whose value may legitimately contain `&`.
    private static func pairs(inQuery query: String) -> [(String, String)] {
        query.split(separator: "&").compactMap { pair(in: String($0)) }
    }

    /// One `key=value`, percent-decoding the value so a username written
    /// `name%40acmebank.com` in a URL-shaped option arrives as
    /// `name@acmebank.com`. `nil` for an empty key or value — neither
    /// can enable the Sign in button.
    private static func pair(in token: String) -> (String, String)? {
        let parts = token.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
        guard parts.count == 2 else { return nil }

        let key = String(parts[0])
        let rawValue = String(parts[1])
        let value = rawValue.removingPercentEncoding ?? rawValue
        guard !key.isEmpty, !value.isEmpty else { return nil }

        return (key, value)
    }

    // MARK: - Diagnostics

    /// One log-safe line saying why a launch that clearly MEANT to
    /// pre-fill the Login form did not, or `nil` when nothing in the
    /// arguments or the environment mentions prefilling at all — the
    /// customer case, and every unrelated Xcode/XCTest argument.
    ///
    /// Same diagnostics-over-silence pattern as
    /// `URLSessionBankService.decode`'s contract-drift line, and it
    /// costs the customer build nothing: the only caller is inside
    /// `#if DEBUG`.
    ///
    /// Names keys and never values — the two values this app's options
    /// carry are a username and a password.
    static func unappliedPrefillDiagnostic(
        arguments: [String],
        environment: [String: String]
    ) -> String? {
        let mentionsPrefill = arguments.contains { $0.lowercased().contains("prefill") }
            || environment.keys.contains { $0.hasPrefix("PREFILL_") }
        guard mentionsPrefill else { return nil }

        let parsed = values(in: arguments)
        let resolvedUsername = parsed[usernameKey] ?? environment[usernameEnvironmentKey] ?? ""
        let resolvedPassword = parsed[passwordKey] ?? environment[passwordEnvironmentKey] ?? ""

        let missing = [
            resolvedUsername.isEmpty ? "\(usernameKey) (or \(usernameEnvironmentKey))" : nil,
            resolvedPassword.isEmpty ? "\(passwordKey) (or \(passwordEnvironmentKey))" : nil
        ].compactMap { $0 }
        guard !missing.isEmpty else { return nil }

        return """
            a launch option mentioned prefilling but the Login form was left empty, so Sign in \
            stays disabled — no non-empty value resolved for \(missing.joined(separator: " and ")). \
            Accepted shapes: `-\(usernameKey) <value>`, `--\(usernameKey)=<value>`, one unflagged \
            `\(usernameKey)=<value>&\(passwordKey)=<value>` argument, or \
            \(usernameEnvironmentKey)/\(passwordEnvironmentKey) in the environment. Launch options \
            reach the app only as arguments or environment variables — a URL is not a channel this \
            app observes. Values are never logged.
            """
    }
}
