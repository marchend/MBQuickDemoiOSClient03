import SwiftUI

/// `MBQD3-22` entry point: the app launches into `RootView`, a minimal
/// static switch between the Login and Landing screens (no networking, no
/// real auth — see `RootView` for the full rationale). This is the fix for
/// the composition-root defect `MBQD3-22` exists to close: `LandingView`
/// (built in `MBQD3-8`) was fully implemented and tested but unreachable
/// because this file pinned `LoginView()` directly with no way to ever
/// present it.
@main
struct AcmeBankApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
