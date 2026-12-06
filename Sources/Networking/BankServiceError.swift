import Foundation

/// Typed errors the networking seam maps every failure into, so view models
/// never branch on raw HTTP status codes or `URLError` cases.
///
/// Per docs/bootstrap.md's endpoint contract:
/// - `POST /api/login` returning 401 means the submitted credentials were
///   wrong -> `.invalidCredentials` ("Incorrect username or password.").
/// - `GET /api/home` (or any other authenticated call) returning 401 means
///   the session token is missing/expired/unknown -> `.unauthorized` (the
///   caller should return the customer to Login).
/// - Anything else that prevents a response reaching the caller (no
///   connectivity, DNS failure, non-2xx/401 status, a response the decoder
///   can't parse) -> `.transportFailure` ("Unable to reach the server.").
enum BankServiceError: Error, Equatable {
    case unauthorized
    case invalidCredentials
    case transportFailure(message: String)
}
