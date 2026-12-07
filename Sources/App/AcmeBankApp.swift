import SwiftUI

/// The real app will root to Login or Landing based on session state (see
/// docs/bootstrap.md) — that session-based routing is future work (the
/// data-loading / integration checkpoint stories). For THIS slice, the
/// Landing screen (story MBQD3-8) is the screen presented on launch,
/// built from the in-memory §5.2 sample payload (`LandingSampleData`)
/// rather than a live network call.
@main
struct AcmeBankApp: App {
    var body: some Scene {
        WindowGroup {
            // SCAFFOLDING(LANDING-DATA-LOADING): the §5.2 sample payload
            // stands in for `GET /api/home` — fixture data is the shipping
            // launch screen until the data-loading story drives
            // `LandingView` from `BankServiceProtocol` + `SessionStore`.
            // That story deletes this argument AND
            // `Sources/Landing/SampleData/LandingSampleData.swift` (whose
            // only non-preview, non-test caller is this line). Key is the
            // work item, not a Jira id: the data-loading story is not
            // filed yet — swap in its id here when it is.
            LandingView(content: LandingSampleData.sample)
        }
    }
}
