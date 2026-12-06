# Bootstrap Plan — MBQuickDemoiOSClient03

## In scope (this PR)

**Project name:** MBQuickDemoiOSClient03 — the customer-facing iOS app for the
Acme Bank demo slice.

**Tech stack decisions (pinned by the brief):**
- Swift 5.9+, SwiftUI, iOS 16+, iPhone only, portrait only.
- MVVM: SwiftUI views + `@MainActor` `ObservableObject` view models. Services
  behind a protocol for stubbing in tests.
- `URLSession` + async/await. Zero third-party packages.
- XcodeGen-generated Xcode project (`project.yml` checked in, `.xcodeproj` not
  committed).
- XCTest unit tests only, no UI tests.

This bootstrap ships the smallest runnable shell that proves the toolchain
works: the app builds via `xcodegen generate` + `xcodebuild`, launches to a
single screen, and one XCTest passes. It does **not** implement the Login/
Landing business logic, networking, or design system described in the full
spec — those are future stories per the spec's own §7 "how a story earns
done" process (real backend, screenshots, etc.), which is explicitly beyond
what a bootstrap can satisfy anyway.

### Directory structure (this PR only)

```
project.yml
setup.sh
.gitignore
Sources/
  App/
    AcmeBankApp.swift              # @main SwiftUI entry — shows placeholder screen
    ContentView.swift              # single placeholder screen, shows project name
    Resources/
      Assets.xcassets/
        Contents.json
        AppIcon.appiconset/Contents.json
    PrivacyInfo.xcprivacy
Tests/
  MBQuickDemoiOSClient03Tests.swift  # one trivial test: ContentView initializes
README.md
CLAUDE.md
AGENT.md
docs/bootstrap.md                    # already present — kept verbatim
.github/workflows/ci.yml             # xcodegen generate && xcodebuild test
```

### Files this PR creates
- `project.yml` — XcodeGen project definition (app target + test target,
  iOS 16 deployment target, generated Info.plist, code-signing disabled for CI,
  user script sandboxing disabled).
- `Sources/App/AcmeBankApp.swift` — `@main` SwiftUI App, `WindowGroup { ContentView() }`.
- `Sources/App/ContentView.swift` — single screen showing "MBQuickDemoiOSClient03".
- `Sources/App/Resources/Assets.xcassets/...` — stub asset catalog + AppIcon set.
- `Sources/App/PrivacyInfo.xcprivacy` — stub privacy manifest (UserDefaults reason).
- `Tests/MBQuickDemoiOSClient03Tests.swift` — one trivial test instantiating `ContentView`.
- `.gitignore` — ignores `*.xcodeproj`, DerivedData, etc.
- `setup.sh` — installs XcodeGen if missing, runs `xcodegen generate`, opens Xcode.
- `README.md` — first three lines state `xcodegen generate` is required to build.
- `CLAUDE.md` / `AGENT.md` — project overview, stack, planned architecture, deferred work.
- `.github/workflows/ci.yml` — `xcodegen generate && xcodebuild test`.

### How to run locally
```
./setup.sh      # installs xcodegen if needed, generates MBQuickDemoiOSClient03.xcodeproj, opens Xcode
```
or manually: `brew install xcodegen && xcodegen generate`, then open the
`.xcodeproj` and Run.

### How to run tests
`xcodebuild test` (via the generated scheme), or Xcode's Test navigator. CI
runs `xcodegen generate && xcodebuild test` on push.

### Definition of Hello World
App launches in the simulator to a single screen reading
"MBQuickDemoiOSClient03" on a `.systemBackground`. One XCTest
(`test_contentView_initializes`) passes, proving the test target compiles and
links against the app module.

## Out of scope — deferred to future work

- Login screen + view model, Landing screen + view model (the two actual
  screens of the demo slice).
- `BankService` protocol, `URLSessionBankService`, `Models.swift`,
  `BankServiceError`, `AppConfiguration` (Info.plist-driven base URL).
- `SessionStore` (in-memory session/token state).
- Design system: `Palette.swift`, `AcmeHexagonLogo.swift`, `OktaMark.swift`
  (vector-drawn logos).
- Networking against the real Mock Backend (`POST /api/login`,
  `GET /api/home`), ATS exception for `http://localhost:3000`, OpenAPI-driven
  model generation.
- Date formatting (`postedDate` fixed-locale parsing), amount formatting
  (true minus sign, `+`/`−` prefixing), account subtitle mapping.
- Placeholder-colour fix (`#8A8F98`) and all other visual/colour acceptance
  criteria from the brief's §4 palette.
- Stubbed-service unit tests for Login/Landing view models, and the real
  "exercised against the live Mock Backend with screenshots" verification
  process described in the brief's §7.
- Everything in the brief's explicit §9 deferred list: real Okta/OIDC, JWTs,
  refresh tokens, biometric sign-in, sign-up, password reset, profile
  editing, account/transaction detail screens, transfers, payments,
  pull-to-refresh, search, notifications, pagination, dark mode, iPad/
  landscape, accessibility audit, localisation, Keychain/UserDefaults
  persistence.
