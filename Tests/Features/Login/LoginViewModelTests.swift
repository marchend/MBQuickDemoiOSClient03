import XCTest
@testable import MBQuickDemoiOSClient03

/// `LoginViewModel` is purely cosmetic view-state for the static Login
/// screen (docs/bootstrap.md §4.1): it holds `username`/`password` plus
/// the mask-reveal and "Keep me signed in" toggle flags, and exposes no
/// `signIn()`/validation surface in this slice. These tests pin the
/// toggle state machine and the initial state, which is what the screen's
/// eye-icon and checkbox behaviour actually depend on.
@MainActor
final class LoginViewModelTests: XCTestCase {
    func test_initialState_isEmptyAndBothTogglesAreOff() {
        let viewModel = LoginViewModel()

        XCTAssertEqual(viewModel.username, "")
        XCTAssertEqual(viewModel.password, "")
        XCTAssertFalse(viewModel.isPasswordVisible)
        XCTAssertFalse(viewModel.isKeepSignedInOn)
    }

    func test_toggleShowPassword_flipsVisibilityAndBackAgain() {
        let viewModel = LoginViewModel()

        viewModel.toggleShowPassword()
        XCTAssertTrue(viewModel.isPasswordVisible)

        viewModel.toggleShowPassword()
        XCTAssertFalse(viewModel.isPasswordVisible)
    }

    func test_toggleKeepSignedIn_flipsCheckboxAndBackAgain() {
        let viewModel = LoginViewModel()

        viewModel.toggleKeepSignedIn()
        XCTAssertTrue(viewModel.isKeepSignedInOn)

        viewModel.toggleKeepSignedIn()
        XCTAssertFalse(viewModel.isKeepSignedInOn)
    }

    /// The two toggles are independent state — flipping one must never
    /// affect the other. A shared/boolean-reuse bug would fail this.
    func test_toggles_areIndependentOfEachOther() {
        let viewModel = LoginViewModel()

        viewModel.toggleShowPassword()

        XCTAssertTrue(viewModel.isPasswordVisible)
        XCTAssertFalse(viewModel.isKeepSignedInOn)
    }

    /// Entered text is plain local state — not cleared or mutated by
    /// either toggle.
    func test_togglingEitherFlag_doesNotMutateEnteredText() {
        let viewModel = LoginViewModel(username: "bankuser", password: "hunter2")

        viewModel.toggleShowPassword()
        viewModel.toggleKeepSignedIn()

        XCTAssertEqual(viewModel.username, "bankuser")
        XCTAssertEqual(viewModel.password, "hunter2")
    }
}
