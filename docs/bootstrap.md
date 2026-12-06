# Bootstrap — MBQuickDemoiOSClient03

## What this repo is

The customer-facing iOS app for Acme Bank's demonstrable slice: a customer signs in and lands on a screen showing their accounts and recent activity. It must be a **real app talking to a real HTTP service** — the steering committee has seen enough Figma.

Exactly **two screens**: Login and Landing. The screens carry Okta branding because that is what the end state will look like, but **nothing in this slice talks to Okta** — the app signs in against the Mock Backend we control.

This repo consumes. It serves nothing.

## Stack decisions (pinned by the brief, §6 — constraints, not suggestions)

- **Swift 5.9+, SwiftUI, iOS 16+, iPhone, portrait only.**
- **MVVM**: a view, and a view model as an observable object on the `@MainActor`. Services go behind a **protocol** so they can be stubbed in tests.
- **`URLSession` with async/await. No third-party packages at all** — no Okta SDK, no networking library, no Keychain wrapper.
- **The Xcode project is generated from a checked-in XcodeGen `project.yml`.** The `.xcodeproj` is **not committed** and `project.pbxproj` is never hand-edited. A fresh clone must come up with `xcodegen generate`, and the **README must say so in its first three lines**.
- **XCTest unit tests only.** No UI tests in this slice.
- **The session lives in memory.** It does not survive relaunch. "Keep me signed in" is cosmetic for this slice (confirmed with the client).
- **No image assets.** Both logos — the Acme hexagon and the Okta mark — are drawn in code as vector shapes. None are supplied and none are wanted.

## What the first runnable shell should include

```
project.yml                  # XcodeGen — the project definition of record
.gitignore                   # ignores *.xcodeproj
Sources/
  App/AcmeBankApp.swift      # root: Login or Landing based on session
  DesignSystem/
    Palette.swift            # the ONLY place colour literals live
    AcmeHexagonLogo.swift    # vector Shape, caller-sized
    OktaMark.swift           # vector Shape, caller-sized
  Networking/
    BankService.swift        # protocol: signIn, loadHome
    URLSessionBankService.swift
    Models.swift             # Decodable, camelCase, matching the contract
    BankServiceError.swift   # unauthorized | invalidCredentials | unreachable
    AppConfiguration.swift   # base URL read from Info.plist — never a literal
  Session/SessionStore.swift # @MainActor observable, in-memory token + firstName
  Features/
    Login/LoginView.swift, LoginViewModel.swift
    Landing/LandingView.swift, LandingViewModel.swift
Tests/
  StubBankService.swift + view-model tests
README.md
.github/workflows/ci.yml     # xcodegen generate && xcodebuild test
```

**Palette** (§4 — navy, white and greys only, one exception): `navy #16223C`, `background #F3F4F6`, `surface #FFFFFF`, `textPrimary #111827`, `textSecondary #6B7280`, `border #E5E7EB`, plus `placeholder #8A8F98` and a soft green used **only** for the tick in the Landing screen's "Authenticated via Okta" pill. **Money is never coloured** — a negative balance and a positive one are the same near-black.

**Two rules the shell must encode from the start, because they are the defect class the brief exists to stop:**
1. The username placeholder is **explicitly coloured `#8A8F98`**. The platform default renders *blue* on iOS 26, which reads as a filled-in value. Set the colour; don't inherit it.
2. **No acceptance criterion is satisfied by "use the platform default."** If a colour, size or spacing matters, it is written in the brief as a value and the implementation sets it.

**Configuration:** base URL comes from an Info.plist key fed by `project.yml`, overridable per build configuration — never a literal in the source, because the committee session points at a hosted copy. Demo value `http://localhost:3000`, which needs an ATS exception in the generated Info.plist or the simulator will refuse the request.

**Date decoding:** `postedDate` is date-only `yyyy-MM-dd`. Parse with a fixed `en_US_POSIX` locale and UTC time zone — **not** ISO-8601 with a time component — and display as `May 20, 2024` identically in every device time zone.

**Formatting helpers worth having in the shell:** a true minus sign (U+2212, never a hyphen) for negative amounts, an explicit `+`/`−` on transaction amounts, and the `<Type> · •••• <last four>` account subtitle mapping `CHEQUING`/`SAVINGS`/`CREDIT`/`INVESTMENT` to `Chequing`/`Savings`/`Credit Card`/`Investment`.

## Endpoints this app consumes (contract pinned in brief §5, served by MBQuickDemoMockBackend03)

- **`POST /api/login`** — body `{ username, password }`. `200` → `{ token, customerId, firstName }`; `401` → show `Incorrect username or password. Please try again.` inline in grey or navy, **not red**; transport failure → `Unable to reach the server. Please try again.`
- **`GET /api/home`** — header `Authorization: Bearer <token>`. One call returns everything the Landing screen shows. `200` → `{ customer, accounts[4], recentTransactions[5] }`, rendered in the order returned; `401` → return the customer to Login; any other failure → `Unable to load your accounts.` with a `Retry` button.

The service publishes `openapi.yaml` at its repo root covering both endpoints — generate against it rather than hand-writing the types. There is **no logout endpoint**: logging out is a client-side token discard.

## How a story earns done here (§7)

A screen that passes its unit tests against a stubbed service has demonstrated nothing — the stub shares the author and the assumption of the code it tests. Every story touching the service boundary must be exercised against the **real Mock Backend process** on `PORT`, with a screenshot of real data over the wire attached to the PR, **both** failure paths demonstrated with the service stopped, and the screen driven the way a customer will: launch, type on the keyboard, tap. If the endpoint is not live yet, build against the pinned contract, say so in the PR, and leave the story open.

## Deferred / explicitly not built (§9)

Real Okta or OIDC, JWTs, refresh tokens, biometric sign-in. Sign-up, password reset, profile editing, a second customer. Account detail and transaction detail screens, transfers, payments, pull-to-refresh, search, notifications, pagination. Dark mode, iPad or landscape layouts, accessibility audit, localisation. No tab bar and no navigation stack on either screen. No Keychain or `UserDefaults` session persistence.