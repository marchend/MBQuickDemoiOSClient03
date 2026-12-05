import XCTest
@testable import MBQuickDemoiOSClient03

final class MBQuickDemoiOSClient03Tests: XCTestCase {
    /// Bootstrap proof-of-life: test target compiles + links against the
    /// app module. Real behavior tests (Login/Landing view models, stubbed
    /// BankService) belong in feature stories.
    func test_contentView_initializes() {
        _ = ContentView()
    }
}
