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
Sources/App/
  AcmeBankApp.swift           # @main — WindowGroup { ContentView() } (implemented)
  ContentView.swift           # placeholder Hello-World screen (implemented)
  PrivacyInfo.xcprivacy       # privacy manifest stub (implemented)
  Resources/Assets.xcassets/  # stub asset catalog + AppIcon set (implemented)
Tests/
  MBQuickDemoiOSClient03Tests.swift  # smoke test (implemented)
```

Planned (not yet present):
```
Sources/DesignSystem/  Palette.swift, AcmeHexagonLogo.swift, OktaMark.swift
Sources/Networking/    BankService.swift, URLSessionBankService.swift,
                       Models.swift, BankServiceError.swift, AppConfiguration.swift
Sources/Session/       SessionStore.swift
Sources/Features/      Login/, Landing/ (views + view models)
Tests/                 StubBankService.swift + view-model tests
```

## Planned architecture (from docs/bootstrap.md)

- **App root** — routes to Login or Landing based on `SessionStore` state
  (deferred — future PR; currently shows a static placeholder).
- **Design system** — `Palette.swift` is the only place colour literals
  live (navy/white/grey palette, one soft-green exception for a tick icon);
  `AcmeHexagonLogo` / `OktaMark` are vector `Shape`s drawn in code, no image
  assets (deferred — future PR).
- **Networking** — `BankService` protocol + `URLSessionBankService`
  implementation calling `POST /api/login` and `GET /api/home` against the
  Mock Backend; base URL from Info.plist via `AppConfiguration`, never a
  literal (deferred — future PR).
- **Session** — `SessionStore`, an in-memory `@MainActor` observable holding
  token + first name; does not survive relaunch, no Keychain/UserDefaults
  persistence (deferred — future PR).
- **Features** — `LoginView`/`LoginViewModel` and
  `LandingView`/`LandingViewModel` (deferred — future PR).
- **Formatting helpers** — fixed-locale `yyyy-MM-dd` date parsing, true
  minus sign for negative amounts, account subtitle mapping (deferred —
  future PR).
- **Contract** — the Mock Backend publishes `openapi.yaml`; generate types
  against it rather than hand-writing (deferred — future PR).

## Deferred work

- Login screen + view model, Landing screen + view model.
- `BankService`/`URLSessionBankService`/`Models`/`BankServiceError`/
  `AppConfiguration`.
- `SessionStore` (in-memory session).
- Design system: `Palette`, `AcmeHexagonLogo`, `OktaMark`.
- Real Mock Backend integration (`/api/login`, `/api/home`), ATS exception
  for `http://localhost:3000`.
- Date/amount formatting helpers, account subtitle mapping.
- Placeholder-colour (`#8A8F98`) and other visual acceptance criteria.
- Stubbed-service view-model tests; the brief's §7 "exercised against the
  live Mock Backend with screenshots" verification process.
- Everything in the brief's §9 explicit deferred list: real Okta/OIDC, JWTs,
  refresh tokens, biometric sign-in, sign-up, password reset, profile
  editing, account/transaction detail, transfers, payments, pull-to-refresh,
  search, notifications, pagination, dark mode, iPad/landscape, accessibility
  audit, localisation, Keychain/UserDefaults persistence.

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
