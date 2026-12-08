import XCTest
@testable import MBQuickDemoiOSClient03

/// Covers the composition step nothing used to test: which
/// `BankServiceProtocol` the app actually gets, and what happens when
/// `API_BASE_URL` is missing.
///
/// A misconfigured build previously looked exactly like the Mock Backend
/// being down — same pinned copy, no log, no assertion, no test. These
/// pin the fallback's existence and, crucially, that its diagnostic names
/// the configuration keys so whoever hits it knows where to look.
final class BankServiceFactoryTests: XCTestCase {
    /// `Bundle.main` under the test host is the app bundle, whose
    /// Info.plist carries `API_BASE_URL` from `Config/Debug.xcconfig`
    /// (`ConfigurationTests` pins that chain), so the production path
    /// must resolve the real network service.
    func test_resolve_withTheAppBundle_returnsTheRealNetworkService() {
        let service = BankServiceFactory.resolve(bundle: .main)

        XCTAssertTrue(
            service is URLSessionBankService,
            "A correctly configured build must get the real service, got \(type(of: service))"
        )
        XCTAssertFalse(service is UnconfiguredBankService)
    }

    /// The unit test bundle has a synthesised Info.plist with no
    /// `API_BASE_URL` key — a stand-in for a build whose xcconfig never
    /// set `BASE_URL`.
    ///
    /// Deliberately exercises `resolve` rather than `makeDefault`:
    /// `makeDefault` additionally trips `assertionFailure` in Debug, which
    /// is the point of that function and would abort this test run.
    func test_resolve_withABundleLackingTheBaseURL_fallsBackToTheUnconfiguredService() {
        let service = BankServiceFactory.resolve(bundle: Bundle(for: Self.self))

        XCTAssertTrue(
            service is UnconfiguredBankService,
            "A missing API_BASE_URL must degrade to the fallback, not crash, got \(type(of: service))"
        )
    }

    func test_unconfiguredService_failsSignIn_withADiagnosticNamingTheConfiguration() async {
        await assertTransportFailureNamingTheConfiguration {
            _ = try await UnconfiguredBankService().signIn(username: "u", password: "p")
        }
    }

    func test_unconfiguredService_failsLoadHome_withADiagnosticNamingTheConfiguration() async {
        await assertTransportFailureNamingTheConfiguration {
            _ = try await UnconfiguredBankService().loadHome(token: "tok")
        }
    }

    /// Asserts the call throws `.transportFailure` whose diagnostics-only
    /// message names the key and the files that set it.
    private func assertTransportFailureNamingTheConfiguration(
        _ call: () async throws -> Void,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async {
        do {
            try await call()
            XCTFail("Expected the unconfigured service to fail the call", file: file, line: line)
        } catch let error as BankServiceError {
            guard case let .transportFailure(message) = error else {
                XCTFail("Expected .transportFailure, got \(error)", file: file, line: line)
                return
            }
            XCTAssertTrue(
                message.contains("API_BASE_URL"),
                "Diagnostic should name the missing key, got: \(message)",
                file: file,
                line: line
            )
            XCTAssertTrue(
                message.contains("xcconfig"),
                "Diagnostic should point at the files that set it, got: \(message)",
                file: file,
                line: line
            )
        } catch {
            XCTFail("Expected a BankServiceError, got \(error)", file: file, line: line)
        }
    }
}
