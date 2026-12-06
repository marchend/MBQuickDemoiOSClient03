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
    /// (method, path, headers).
    private(set) static var recordedRequests: [URLRequest] = []

    static func reset() {
        stub = nil
        requestError = nil
        recordedRequests = []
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
}
