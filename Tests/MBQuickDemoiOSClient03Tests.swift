import XCTest
@testable import MBQuickDemoiOSClient03

final class MBQuickDemoiOSClient03Tests: XCTestCase {
    /// Bootstrap proof-of-life: test target compiles + links against the
    /// app module. Real behavior tests (Login/Landing view models, stubbed
    /// BankService) belong in feature stories.
    ///
    /// The placeholder `RootView()` this used to pin was removed by
    /// MBQD3-6, which replaced it with the real `LoginView()` as the
    /// app's launch screen — see `LoginViewModelTests` for the Login
    /// screen's own tests. MBQD3-22 reintroduced a `RootView`, this time
    /// as the real Login/Landing switch — see `RootViewTests`.
    @MainActor
    func test_loginView_initializes() {
        _ = LoginView()
    }
}
