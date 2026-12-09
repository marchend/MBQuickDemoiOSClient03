# MBQuickDemoiOSClient03

Customer-facing iOS app for Acme Bank's demo slice: a customer signs in and
lands on a screen showing their accounts and recent activity, talking to a
real HTTP mock backend (`MBQuickDemoMockBackend03`). Two screens only —
Login and Landing — carrying Okta branding but not actually integrating
Okta in this slice. Full brief: `docs/bootstrap.md`.

## Tech stack

- Swift 5.9+, SwiftUI, iOS 16+, iPhone, portrait only.
- MVVM: SwiftUI views + `@MainActor` `ObservableObject` view models; services
  behind a protocol for stubbing in tests.
- `URLSession` + async/await. **No third-party packages.**
- XcodeGen-generated project (`project.yml` checked in; `.xcodeproj` is
  NEVER committed — `xcodegen generate` materialises it).
- XCTest unit tests only, no UI tests.

## Run locally

`./setup.sh` (installs XcodeGen if missing, runs `xcodegen generate`, opens
Xcode) — or manually `brew install xcodegen && xcodegen generate`, then open
`MBQuickDemoiOSClient03.xcodeproj`.

## Run tests

Xcode Cmd+U, or:
```
xcodebuild test -project MBQuickDemoiOSClient03.xcodeproj \
  -scheme MBQuickDemoiOSClient03 \
  -destination 'platform=iOS Simulator,name=iPhone 15'
```
CI (`.github/workflows/ios-build.yml`) runs the same on every PR/push to
`develop`.

## Directory structure

```
project.yml                  # XcodeGen project definition of record
Config/
  Debug.xcconfig             # BASE_URL per configuration (implemented)
  Release.xcconfig           # BASE_URL per configuration (implemented)
Sources/App/
  AcmeBankApp.swift           # @main — WindowGroup { RootView() } (implemented)
  RootView.swift               # Login/Landing switch on a @StateObject
                               # RootViewState flag, flipped by a real
                               # POST /api/login success (implemented)
  Info.plist                  # API_BASE_URL ($(BASE_URL)), ATS exception,
                               # portrait-only orientation (implemented)
  PrivacyInfo.xcprivacy       # privacy manifest stub (implemented)
  Resources/Assets.xcassets/  # stub asset catalog + AppIcon set (implemented)
Sources/DesignSystem/
  Colors.swift                 # the only file with colour literals (implemented)
  AcmeLogoView.swift            # vector hexagon + "A" glyph (implemented)
  OktaLogoView.swift            # vector Okta mark, a stylised stand-in,
                               # not the brand asset (implemented)
Sources/Landing/                # the Landing screen (static layout + §5.2
                               # sample data; data-loading is a future PR)
  Palette.swift                 # Landing-local semantic aliases over
                               # Colors.swift — no new colour literals
  Models/LandingModels.swift     # LandingCustomer/Account/Transaction/Content
                               # — non-Decodable display model, distinct from
                               # the Codable Generated/ contract types
  SampleData/LandingSampleData.swift # §5.2 fixture, captured verbatim from
                               # contracts/acme-bff-login-v1.openapi.yaml
  Formatting/                   # CurrencyFormatting, LandingDateFormatting,
                               # AccountDisplay, InitialsFormatting — pure,
                               # unit-tested functions, no view logic
  LandingView.swift              # top-level screen (implemented)
  Components/                   # BrandBarView, SignedInCardView,
                               # AccountsSectionView, TransactionsSectionView,
                               # LogOutBarView (implemented)
Sources/Contract/
  JSONEncodable.swift         # hand-written stand-in for the ONE generator
                              # infrastructure symbol the models-only
                              # contract tree needs; delete when codegen is
                              # re-run with Infrastructure (implemented)
Generated/acme-bff-login-v1/
  .../OpenAPIs/Models/        # openapi-generator output, NEVER hand-edited;
                              # THE compiled tree (project.yml) — published
                              # contract, required fields (implemented)
Generated/acme-mock-backend-api-v1/
  .../OpenAPIs/Models/        # SUPERSEDED, compiled by nothing; never list it
                              # again (duplicate types) — retire: MBQD3-23
Sources/Networking/
  BankServiceProtocol.swift   # signIn / loadHome seam, typed against the
                              # generated contract models (implemented)
  BankServiceError.swift      # unauthorized | invalidCredentials |
                              # transportFailure (implemented)
  URLSessionBankService.swift # URLSession + async/await; reads
                              # API_BASE_URL; fixed-locale/UTC postedDate
                              # decoding (implemented)
Sources/Session/
  SessionStore.swift          # @MainActor in-memory token + first name,
                              # no Keychain/UserDefaults (implemented)
Sources/Features/Login/
  LoginView.swift              # static Login screen per bootstrap.md §4.1
                               # (implemented)
  LoginViewModel.swift         # username/password + mask-reveal/
                               # keep-signed-in toggles, isSignInEnabled,
                               # the hint-vs-error displayMessage, and a
                               # single-flight signIn() (implemented)
  Components/BrowserChromeBar.swift  # decorative, non-interactive
                                      # Okta-branded chrome strip (implemented)
Tests/
  ConfigurationTests.swift           # BASE_URL -> API_BASE_URL chain (implemented)
  ContractModelsTests.swift          # generated types compile + round-trip
                                     # (implemented)
  DesignSystem/                      # Colors + logo geometry tests (implemented)
  Networking/                        # StubBankService, StubURLProtocol,
                                      # date-decoding + error-mapping tests
                                      # (implemented)
  Session/                           # SessionStore tests (implemented)
  LandingFormattingTests.swift        # currency/date/account/initials
                                      # formatting tests (implemented)
  LandingViewTests.swift              # derived section/row-text + colour
                                      # assertions
                                      # (implemented)
  Features/Login/                    # LoginViewModel + onSignIn-tap tests
                                      # (implemented)
  RootViewTests.swift                 # RootViewState + destination(_:)
                                      # switch tests (implemented)
```

## Planned architecture (from docs/bootstrap.md)

- **App root** — `RootView` switches between `LoginView` and `LandingView`
  on a `@StateObject`-owned `RootViewState` flag (not `@State`): signed out
  shows `LoginView`, a real `POST /api/login` success flips to `LandingView`
  built from the in-memory `LandingSampleData` sample (implemented). Landing
  still renders that static sample regardless of which customer signed in —
  `GET /api/home` wiring is still future work (`SCAFFOLDING(MBQD3-9)`).
- **Design system** — `Colors.swift` is the only place colour literals
  live (navy/white/grey palette, one soft-green exception for a tick icon);
  `AcmeLogoView` / `OktaLogoView` are vector `Shape`s drawn in code, no
  image assets (implemented).
- **Configuration** — `BASE_URL` is defined per build configuration in
  `Config/*.xcconfig` and exposed via `Info.plist`'s `API_BASE_URL` key, with
  an ATS exception for local plaintext HTTP (implemented). `BankServiceProtocol`
  + `URLSessionBankService` call `POST /api/login` (wired to Login's Sign in
  button) and `GET /api/home` (not yet called by a screen) against the Mock
  Backend.
- **Session** — `SessionStore`, an in-memory `@MainActor` observable holding
  token + first name; does not survive relaunch, no Keychain/UserDefaults
  persistence. `LoginViewModel` writes to it on a successful sign-in
  (implemented).
- **Features** — `LoginView`/`LoginViewModel` (implemented: disabled/dimmed
  button until both fields are filled, validation hint, spinner, inline
  grey/navy error states, real `POST /api/login`, navigates to `LandingView`
  on success) and `LandingView` (static layout driven by the in-memory §5.2
  sample, implemented and reachable from the app root). Loading real data
  into `LandingView` (`GET /api/home`, session wiring, `Log out` behaviour)
  is still deferred — future PR.
- **Formatting helpers** — fixed-locale `yyyy-MM-dd` date parsing is
  implemented both in `URLSessionBankService`'s decoder and in
  `Sources/Landing/Formatting/LandingDateFormatting.swift`; true minus
  sign for negative amounts (`CurrencyFormatting`) and account subtitle
  mapping (`AccountDisplay`) are implemented there too.
- **Contract** — the Mock Backend publishes `openapi.yaml`; generate types
  against it rather than hand-writing. The generated models under
  `Generated/acme-bff-login-v1/` are committed AND compiled into the
  app target (implemented) — never hand-edit them, and never add a
  hand-written DTO that duplicates a contract payload. `BankServiceProtocol`
  and `URLSessionBankService` consume them directly (implemented).

## Deferred work

- `RootView` routes on `RootViewState.isSignedIn` (flipped by
  `LoginViewModel.didSignIn`), not `SessionStore`; `LandingView` renders the
  static §5.2 sample whoever signs in — `SCAFFOLDING(MBQD3-9)` in source.
- `RootView.makeLoginViewModel` pre-fills Login with the demo customer for the
  one-tap probe — Debug-only (`#if DEBUG`: no pre-fill, no password literal in
  Release), `SCAFFOLDING(UNTRACKED)`: removing ticket unconfirmed, `MBQD3-23`
  above is the codegen retirement.
- Loading real data into `LandingView` — `GET /api/home`, loading spinner,
  401/retry paths, `Log out`: first `BankServiceProtocol`/`SessionStore` calls.
- The brief's §7 live run for Login: `POST /api/login` IS live on the Mock
  Backend, but evidence is stubbed unit tests only — docs/verification-status.md.
- Everything in the brief's §9 deferred list: real Okta/OIDC, JWTs, refresh tokens,
  biometric sign-in, sign-up, password reset, profile editing, account/transaction
  detail, transfers, payments, pull-to-refresh, search, notifications, pagination,
  dark mode, iPad/landscape, accessibility audit, localisation, persistence.

## Git Workflow

> **Default PR target branch: `develop`.** Every feature/refactor/docs PR
> opens against `develop`. PRs are only opened against `qa`, `uat`, or
> `main` for explicit promotion PRs.

**Branch model (`develop` → `qa` → `uat` → `main`):**

| Branch  | Role                                 | Receives PRs from              | Promotes to |
|---------|--------------------------------------|---------------------------------|-------------|
| develop | Default integration branch           | feature branches                | qa          |
| qa      | First quality gate                   | develop (promotion PR)          | uat         |
| uat     | Pre-prod acceptance                  | qa (promotion PR)               | main        |
| main    | Production / release tags            | uat (promotion PR)              | tagged only |

All feature PRs MUST target `develop`. Never open a feature PR against
`qa`, `uat`, or `main`. Promotions happen via dedicated promotion PRs.
