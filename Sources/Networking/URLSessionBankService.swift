import Foundation

/// The concrete, real-network implementation of `BankServiceProtocol`.
/// `URLSession` + async/await only — no third-party networking library.
final class URLSessionBankService: BankServiceProtocol {
    /// Thrown by the Info.plist-driven convenience initializer when
    /// `API_BASE_URL` is missing or not a valid URL. Distinct from
    /// `BankServiceError` because this is a build/configuration defect, not
    /// a runtime request outcome.
    enum ConfigurationError: Error, Equatable {
        case missingOrInvalidBaseURL
    }

    private let baseURL: URL
    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    /// Primary initializer — the base URL is supplied explicitly so this
    /// type (and its tests) never need to read `Bundle.main` directly.
    init(baseURL: URL, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.session = session
        self.decoder = Self.makeDecoder()
        self.encoder = JSONEncoder()
    }

    /// Convenience initializer for production call sites: reads
    /// `API_BASE_URL` from the given bundle's Info.plist (populated at
    /// build time from `Config/*.xcconfig`'s `BASE_URL` — never a literal
    /// in source). Throws rather than crashing if the key is absent or
    /// unparseable, so a configuration defect surfaces as a catchable error
    /// instead of taking the whole app down at launch.
    convenience init(bundle: Bundle = .main, session: URLSession = .shared) throws {
        guard
            let raw = bundle.object(forInfoDictionaryKey: "API_BASE_URL") as? String,
            let url = URL(string: raw)
        else {
            throw ConfigurationError.missingOrInvalidBaseURL
        }
        self.init(baseURL: url, session: session)
    }

    func signIn(username: String, password: String) async throws -> ApiLoginPost200Response {
        var request = URLRequest(url: baseURL.appendingPathComponent("api/login"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(ApiLoginPostRequest(username: username, password: password))

        let (data, httpResponse) = try await perform(request)
        try Self.validate(httpResponse, unauthorizedMapsTo: .invalidCredentials)
        return try decode(ApiLoginPost200Response.self, from: data)
    }

    func loadHome(token: String) async throws -> ApiHomeGet200Response {
        var request = URLRequest(url: baseURL.appendingPathComponent("api/home"))
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, httpResponse) = try await perform(request)
        try Self.validate(httpResponse, unauthorizedMapsTo: .unauthorized)
        return try decode(ApiHomeGet200Response.self, from: data)
    }

    // MARK: - Private

    private func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw BankServiceError.transportFailure(message: error.localizedDescription)
        }
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BankServiceError.transportFailure(message: "Received a non-HTTP response.")
        }
        return (data, httpResponse)
    }

    private static func validate(
        _ httpResponse: HTTPURLResponse,
        unauthorizedMapsTo unauthorizedError: BankServiceError
    ) throws {
        let statusCode = httpResponse.statusCode
        guard (200..<300).contains(statusCode) else {
            if statusCode == 401 {
                throw unauthorizedError
            }
            throw BankServiceError.transportFailure(message: "Unexpected HTTP status \(statusCode).")
        }
    }

    /// A decode failure here is the highest-signal event this app can see:
    /// it means the Mock Backend's payload no longer matches
    /// `Generated/acme-mock-backend-home-v1/`, i.e. contract drift — a required
    /// field absent or gone `null`, a renamed key, or `postedDate` to full
    /// ISO-8601. `BankServiceError` stays the three-case enum
    /// docs/bootstrap.md pins, so rather than discard the `DecodingError`
    /// context (which names the exact field), it is rendered into
    /// `transportFailure`'s diagnostics-only `message` and logged in DEBUG.
    /// The customer still sees the pinned transport copy; the engineer gets
    /// the field name.
    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try decoder.decode(type, from: data)
        } catch let decodingError as DecodingError {
            let diagnostic = Self.diagnostic(for: decodingError, decoding: type)
            #if DEBUG
            print("[URLSessionBankService] contract drift — \(diagnostic)")
            #endif
            throw BankServiceError.transportFailure(message: diagnostic)
        } catch {
            throw BankServiceError.transportFailure(
                message: "Unable to parse the server's response: \(error.localizedDescription)"
            )
        }
    }

    /// Renders a `DecodingError` as one log-safe line naming the failure
    /// kind, the exact coding path, and Foundation's debug description —
    /// e.g. `ApiHomeGet200Response decode failed: dataCorrupted at
    /// recentTransactions[0].postedDate — Date string does not match format
    /// expected by formatter.`
    private static func diagnostic<T>(for error: DecodingError, decoding type: T.Type) -> String {
        let kind: String
        let context: DecodingError.Context
        switch error {
        case let .keyNotFound(key, errorContext):
            kind = "keyNotFound(\(key.stringValue))"
            context = errorContext
        case let .typeMismatch(expectedType, errorContext):
            kind = "typeMismatch(expected \(expectedType))"
            context = errorContext
        case let .valueNotFound(expectedType, errorContext):
            kind = "valueNotFound(expected \(expectedType))"
            context = errorContext
        case let .dataCorrupted(errorContext):
            kind = "dataCorrupted"
            context = errorContext
        @unknown default:
            return "\(type) decode failed: \(error)"
        }

        let path = Self.description(ofCodingPath: context.codingPath, appending: error)
        return "\(type) decode failed: \(kind) at \(path) — \(context.debugDescription)"
    }

    /// `keyNotFound` is the one case whose missing key is *not* already in
    /// `context.codingPath`, so it is appended to keep the path pointing at
    /// the offending field rather than its parent container.
    private static func description(ofCodingPath codingPath: [CodingKey], appending error: DecodingError) -> String {
        var keys = codingPath
        if case let .keyNotFound(missingKey, _) = error {
            keys.append(missingKey)
        }
        guard !keys.isEmpty else { return "<root>" }

        return keys.reduce(into: "") { description, key in
            if let index = key.intValue {
                description += "[\(index)]"
            } else {
                description += description.isEmpty ? key.stringValue : ".\(key.stringValue)"
            }
        }
    }

    /// `postedDate` is date-only `yyyy-MM-dd` (docs/bootstrap.md: "Date
    /// decoding"). Parsed with a fixed `en_US_POSIX` locale and UTC time
    /// zone — never `.iso8601` or `.deferredToDate` — so the same fixture
    /// decodes to the same `Date` regardless of the device/test host's
    /// current time zone or locale.
    private static func makeDecoder() -> JSONDecoder {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .formatted(formatter)
        return decoder
    }
}
