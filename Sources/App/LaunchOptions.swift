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

    init(
        arguments: [String] = ProcessInfo.processInfo.arguments,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) {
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

            let token = name(ofFlag: argument)

            // `key=value`, `--key=value`, or a whole `a=1&b=2` query
            // string (with or without a leading `?`).
            if token.contains("=") {
                for (key, value) in pairs(inQuery: token) {
                    values[key] = value
                }
                continue
            }

            // `-key value`: only for an argument that actually looked
            // like a flag, and only when the next argument is a value
            // rather than the following flag.
            guard token != argument, index < arguments.count else { continue }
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

    /// Splits `a=1&b=2` into its pairs, percent-decoding each value so a
    /// username written `name%40acmebank.com` in a URL-shaped option
    /// arrives as `name@acmebank.com`. Pairs with an empty key or value
    /// are dropped — they cannot enable the Sign in button.
    private static func pairs(inQuery query: String) -> [(String, String)] {
        query.split(separator: "&").compactMap { pair -> (String, String)? in
            let parts = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            guard parts.count == 2 else { return nil }

            let key = String(parts[0])
            let rawValue = String(parts[1])
            let value = rawValue.removingPercentEncoding ?? rawValue
            guard !key.isEmpty, !value.isEmpty else { return nil }

            return (key, value)
        }
    }
}
