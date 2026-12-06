import Foundation

/// An in-process `URLProtocol` stub so `URLSessionBankService` tests never
/// reach the real network (CI has no Mock Backend to talk to). Configure
/// `stub`/`requestError` before creating the `URLSession`, and reset them
/// in `tearDown()` so one test's configuration never leaks into the next.
final class StubURLProtocol: URLProtocol {
    struct Stub {
        let statusCode: Int
        let data: Data
    }

    static var stub: Stub?
    static var requestError: Error?
    /// Every request this protocol handled, for call-shape assertions
    /// (method, path, headers). Read by
    /// `URLSessionBankServiceRequestShapeTests`.
    private(set) static var recordedRequests: [URLRequest] = []

    /// The body of every handled request, index-aligned with
    /// `recordedRequests`, resolved at handling time.
    ///
    /// Assert on this, never on `recordedRequests.last?.httpBody`:
    /// `URLSession` hands `URLProtocol` the request with `httpBody == nil`
    /// and the payload on `httpBodyStream`, so an `XCTAssertNil`-shaped
    /// body assertion against `httpBody` passes without proving anything.
    /// `nil` here means the request genuinely carried no body.
    private(set) static var recordedBodies: [Data?] = []

    static func reset() {
        stub = nil
        requestError = nil
        recordedRequests = []
        recordedBodies = []
    }

    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        StubURLProtocol.recordedRequests.append(request)
        StubURLProtocol.recordedBodies.append(StubURLProtocol.resolvedBody(of: request))

        if let error = StubURLProtocol.requestError {
            client?.urlProtocol(self, didFailWithError: error)
            return
        }

        guard let stub = StubURLProtocol.stub, let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.unknown))
            return
        }

        let response = HTTPURLResponse(
            url: url,
            statusCode: stub.statusCode,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "application/json"]
        )!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: stub.data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    /// Returns the request's body from whichever place `URLSession` left
    /// it — `httpBody` when the request was handed over verbatim,
    /// `httpBodyStream` (the usual case) when it was re-packaged.
    private static func resolvedBody(of request: URLRequest) -> Data? {
        if let body = request.httpBody {
            return body
        }
        guard let stream = request.httpBodyStream else {
            return nil
        }

        stream.open()
        defer { stream.close() }

        let bufferSize = 1024
        var buffer = [UInt8](repeating: 0, count: bufferSize)
        var body = Data()
        while stream.hasBytesAvailable {
            let bytesRead = stream.read(&buffer, maxLength: bufferSize)
            guard bytesRead > 0 else { break }
            body.append(buffer, count: bytesRead)
        }
        return body.isEmpty ? nil : body
    }
}
