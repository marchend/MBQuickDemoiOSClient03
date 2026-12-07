import SwiftUI

/// The real app will root to Login or Landing based on session state (see
/// docs/bootstrap.md) — that session-based routing is future work (the
/// data-loading / integration checkpoint stories). For THIS slice, the
/// Landing screen (story MBQD3-8) is the screen presented on launch,
/// built from the in-memory §5.2 sample payload (`LandingSampleData`)
/// rather than a live network call — fetching real data is the next
/// story.
@main
struct AcmeBankApp: App {
    var body: some Scene {
        WindowGroup {
            LandingView(content: LandingSampleData.sample)
        }
    }
}
