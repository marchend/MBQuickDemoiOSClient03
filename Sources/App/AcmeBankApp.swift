import SwiftUI

/// `MBQD3-6` entry point: the app launches directly into the static Login
/// screen (docs/bootstrap.md §4.1). `MBQD3-8` adds the Landing screen
/// (built from the in-memory §5.2 sample payload, `LandingSampleData`) but
/// does not change what the app shows on launch. Routing between Login and
/// Landing based on `SessionStore` state is still future work — this PR
/// only wires the presentational Login screen as what the app actually
/// shows on launch, replacing the bootstrap `RootView` placeholder it used
/// to show.
@main
struct AcmeBankApp: App {
    var body: some Scene {
        WindowGroup {
            LoginView()
        }
    }
}
