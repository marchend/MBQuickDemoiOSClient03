import XCTest
@testable import MBQuickDemoiOSClient03

/// `SessionStore` is `@MainActor`, observable, and in-memory only — per
/// docs/bootstrap.md: "The session lives in memory. It does not survive
/// relaunch", with Keychain and `UserDefaults` persistence explicitly
/// deferred in §9.
///
/// That invariant is asserted by
/// `test_freshStore_afterAnotherStoreSignedIn_startsSignedOut` below, not
/// claimed in prose: "I read the whole file and saw no persistence" is a
/// reviewer's observation with a shelf life of exactly one PR, whereas a
/// store that reads a saved token back in `init` fails that test.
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

    /// Replaces `test_signOut_isSynchronousAndRequiresNoService`, which
    /// restated `test_signOut_clearsTokenAndFirstName` with one fewer
    /// assertion and could not fail for the reason its name gave:
    /// `signOut` being non-`async` is enforced by the compiler at every
    /// call site, and `SessionStore` holds no service reference, so a
    /// `StubBankService` call log has nothing to disprove here.
    ///
    /// What genuinely can regress is persistence (docs/bootstrap.md: the
    /// session "does not survive relaunch"), so that is what this pins: a
    /// store constructed after another one signed in must come up signed
    /// out. Writing the token to `UserDefaults`/Keychain and reading it
    /// back in `init` — the "just remember the username" change — fails
    /// here.
    func test_freshStore_afterAnotherStoreSignedIn_startsSignedOut() {
        var previousLaunch: SessionStore? = SessionStore()
        previousLaunch?.signIn(token: "mock-token-cust-1002", customerFirstName: "Bankuser")
        XCTAssertEqual(previousLaunch?.isSignedIn, true)
        previousLaunch = nil

        let relaunched = SessionStore()

        XCTAssertNil(relaunched.token, "A token reaching a fresh store means persistence crept in")
        XCTAssertNil(relaunched.customerFirstName)
        XCTAssertFalse(relaunched.isSignedIn)
    }
}
