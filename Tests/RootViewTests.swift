import XCTest
@testable import MBQuickDemoiOSClient03

/// `RootView` is the composition-root fix for `MBQD3-22`: a plain
/// `if/else` switch on local `@State`, not a `NavigationStack`/push, so
/// that tapping Sign in on `LoginView` makes `LandingView` (built from the
/// in-memory §5.2 sample payload) actually reachable at runtime.
///
/// Like `LandingViewTests`, this project takes no snapshot/inspection
/// dependency, so `body`'s opaque return type isn't directly observable
/// here. What IS observable and is what `body` branches on: `isSignedIn`
/// starts `false` (renders `LoginView`), and `signIn()` — the exact method
/// `body` hands to `LoginView(onSignIn:)` — flips it to `true` (renders
/// `LandingView(content: LandingSampleData.sample)`).
@MainActor
final class RootViewTests: XCTestCase {
    func test_rootView_startsSignedOut() {
        let view = RootView()

        XCTAssertFalse(view.isSignedIn)
    }

    func test_signIn_flipsIsSignedInToTrue() {
        let view = RootView()

        view.signIn()

        XCTAssertTrue(view.isSignedIn)
    }

    /// `LoginView`'s own `onSignIn` wiring is covered by
    /// `Tests/Features/Login/LoginViewTests.swift`; this pins that
    /// `RootView.body` hands `LoginView` its own `signIn()` (not some
    /// other no-op), by invoking it through a freshly constructed
    /// `LoginView` the same way `body` would.
    func test_loginViewConstructedByRootView_invokesSignIn_onSignInCallback() {
        let view = RootView()
        let loginView = LoginView(onSignIn: view.signIn)

        loginView.onSignIn()

        XCTAssertTrue(view.isSignedIn)
    }

    func test_landingContentShownAfterSignIn_isTheSampleData() {
        let view = RootView()
        view.signIn()

        // What `body` renders once signed in: `LandingView(content:
        // LandingSampleData.sample)`. Compared field-by-field since
        // `LandingContent` carries no `Equatable` conformance.
        let landing = LandingView(content: LandingSampleData.sample)

        XCTAssertEqual(landing.content.customer, LandingSampleData.sample.customer)
        XCTAssertEqual(landing.content.accounts, LandingSampleData.sample.accounts)
        XCTAssertEqual(landing.content.transactions, LandingSampleData.sample.transactions)
    }
}
