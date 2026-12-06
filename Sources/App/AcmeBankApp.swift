import SwiftUI

/// Bootstrap entry point. The real app will root to Login or Landing based
/// on session state (see docs/bootstrap.md) — that routing is future work.
/// For now this shows a single placeholder screen, which is all the
/// bootstrap needs to prove the toolchain works end-to-end.
@main
struct AcmeBankApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
