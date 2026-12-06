import Foundation

/// Typed errors the networking seam maps every failure into, so view models
/// never branch on raw HTTP status codes or `URLError` cases.
///
/// Per docs/bootstrap.md's endpoint contract:
/// - `POST /api/login` returning 401 means the submitted credentials were
///   wrong -> `.invalidCredentials`.
/// - `GET /api/home` (or any other authenticated call) returning 401 means
///   the session token is missing/expired/unknown -> `.unauthorized` (the
///   caller should return the customer to Login).
/// - Anything else that prevents a decoded response reaching the caller (no
///   connectivity, DNS failure, non-2xx/401 status, a response the decoder
///   can't parse) -> `.transportFailure`.
///
/// **Who owns the customer-facing copy:** the view model, not this type.
/// The pinned strings live in docs/bootstrap.md and are rendered by the
/// screen that caught the error:
/// - `.invalidCredentials` -> "Incorrect username or password. Please try
///   again." (inline on Login, grey or navy, never red).
/// - `.unauthorized` -> no copy; return the customer to Login.
/// - `.transportFailure` -> "Unable to reach the server. Please try again."
///   on Login, "Unable to load your accounts." with a `Retry` button on
///   Landing.
///
/// Nothing in the networking seam ever constructs those sentences, so a
/// view model must *not* render `transportFailure`'s associated value.
enum BankServiceError: Error, Equatable {
    case unauthorized
    case invalidCredentials

    /// A failure that stopped a decoded response reaching the caller.
    ///
    /// `message` is **diagnostics-only — never show it to the customer.**
    /// It carries whatever actually broke: `URLError.localizedDescription`,
    /// `"Unexpected HTTP status 404."`, or, for contract drift, the
    /// `DecodingError` kind plus the exact coding path of the offending
    /// field (see `URLSessionBankService.decode(_:from:)`). That is
    /// deliberately Foundation/debug text, not the copy the brief pins, and
    /// it is unstable across OS versions and locales — log it, breakpoint
    /// on it, assert loosely against it in tests, but render the fixed
    /// strings above instead.
    ///
    /// Deliberate gap, documented so the next author doesn't file it as a
    /// bug: the contract's `POST /api/login` 400 ("Username and password
    /// are required.") has no dedicated case. Empty submissions are
    /// prevented client-side by Login's field validation — the Sign In
    /// button stays disabled until both fields are non-empty — so a 400 is
    /// unreachable in normal use. If one does arrive it lands here as
    /// `"Unexpected HTTP status 400."` and the customer sees the generic
    /// transport copy. Give it its own case only if the server grows a
    /// validation rule the client cannot pre-check.
    case transportFailure(message: String)
}
