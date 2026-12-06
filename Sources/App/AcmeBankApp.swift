import SwiftUI

/// Bootstrap entry point. The real app will root to Login or Landing based
/// on session state (see docs/bootstrap.md) — that routing is future work.
/// For now this shows `RootView`, a placeholder screen that exercises the
/// design system (palette + vector logos), which is all this PR needs to
/// prove the toolchain and design system work end-to-end.
@main
struct AcmeBankApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
