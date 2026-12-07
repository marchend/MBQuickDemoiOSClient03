import SwiftUI

/// `MBQD3-6` entry point: the app launches directly into the static Login
/// screen (docs/bootstrap.md §4.1). Routing to Landing based on
/// `SessionStore` state is still future work — this PR only wires the
/// presentational Login screen as what the app actually shows on launch,
/// replacing the bootstrap `RootView` placeholder it used to show.
@main
struct AcmeBankApp: App {
    var body: some Scene {
        WindowGroup {
            LoginView()
        }
    }
}
