import XCTest
@testable import MBQuickDemoiOSClient03

/// `SessionStore` is `@MainActor`, observable, and in-memory only — per
/// docs/bootstrap.md: "The session lives in memory. It does not survive
/// relaunch", and there is no Keychain/UserDefaults persistence anywhere in
/// this type (verified by reading the whole file, not just by these
/// assertions — a persistence call could exist without changing this
/// observable state).
@MainActor
final class SessionStoreTests: XCTestCase {
    func test_initialState_isSignedOut() {
        let store = SessionStore()

        XCTAssertNil(store.token)
        XCTAssertNil(store.customerFirstName)
        XCTAssertFalse(store.isSignedIn)
    }

    func test_signIn_setsTokenAndFirstName() {
        let store = SessionStore()

        store.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")

        XCTAssertEqual(store.token, "mock-token-cust-1002")
        XCTAssertEqual(store.customerFirstName, "Bankuser")
        XCTAssertTrue(store.isSignedIn)
    }

    func test_signOut_clearsTokenAndFirstName() {
        let store = SessionStore()
        store.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")

        store.signOut()

        XCTAssertNil(store.token)
        XCTAssertNil(store.customerFirstName)
        XCTAssertFalse(store.isSignedIn)
    }

    /// There is no logout endpoint (docs/bootstrap.md: "logging out is a
    /// client-side token discard") — `signOut` must be synchronous and
    /// local-only, never attempting a network call.
    func test_signOut_isSynchronousAndRequiresNoService() {
        let store = SessionStore(token: "mock-token-cust-1002", customerFirstName: "Bankuser")

        store.signOut()

        XCTAssertFalse(store.isSignedIn)
    }
}
