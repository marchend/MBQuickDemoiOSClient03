# MBQuickDemoiOSClient03

Run `xcodegen generate` after cloning — this repo does not commit the
`.xcodeproj`. Fastest path: `./setup.sh` (installs XcodeGen if missing,
generates the project, opens it in Xcode).

Manual fallback: `brew install xcodegen && xcodegen generate`, then open
`MBQuickDemoiOSClient03.xcodeproj`.

## What this is

The customer-facing iOS app for Acme Bank's demo slice: a customer signs in
and lands on a screen showing accounts and recent activity, talking to a real
HTTP mock backend (no real Okta/OIDC in this slice). See
[`docs/bootstrap.md`](docs/bootstrap.md) for the full brief.

This PR ships only the runnable shell — see `bootstrap_plan.md` and
`CLAUDE.md` for what's implemented vs. deferred.

## Stack

Swift 5.9+, SwiftUI, iOS 16+, iPhone/portrait only. MVVM. `URLSession` +
async/await, no third-party packages. XcodeGen-generated project. XCTest
unit tests only.

## Run locally

```
./setup.sh
```

Then build & run `MBQuickDemoiOSClient03` on an iPhone simulator from Xcode.

## Run tests

In Xcode: Cmd+U, or from the command line:

```
xcodebuild test \
  -project MBQuickDemoiOSClient03.xcodeproj \
  -scheme MBQuickDemoiOSClient03 \
  -destination 'platform=iOS Simulator,name=iPhone 15'
```

## Configuration

The app's API host is never hardcoded. It is defined as `BASE_URL` per build
configuration in `Config/Debug.xcconfig` / `Config/Release.xcconfig`,
exposed to the app via the `API_BASE_URL` key in `Sources/App/Info.plist`
(`$(BASE_URL)`, expanded by Xcode at build time), and read at runtime via
`Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL")`.

Both xcconfigs default to `http://localhost:3000` (the local Mock Backend).
To point a configuration at a different host — e.g. a hosted demo
environment for Release — edit `BASE_URL` in the matching xcconfig file and
re-run `xcodegen generate`. Note that a bare `//` starts a comment in
xcconfig syntax, so write `://` as `:/$()/` (the empty `$()` macro expands
to nothing), e.g. `BASE_URL = https:/$()/demo.acmebank.example.com`.

## Driving the app without typing

An automated driver (and the runtime probe that captures the screenshots in
`.mothership/journeys/`) can tap the screen but cannot type on the
simulator's keyboard, and the Sign in button stays disabled until both
fields are filled — so without a hook nothing automated can get past Login.
Two launch options fill in the Login form, and nothing else: the tap on
Sign in still performs the real `POST /api/login`, and Landing still loads
from the real `GET /api/home`.

```
xcrun simctl launch booted com.acmebank.mbquickdemoiosclient03 \
  -prefillUsername bankuser.one@acmebank.com -prefillPassword Password123
```

`--prefillUsername=…`, a `prefillUsername=…&prefillPassword=…` query-style
argument, and the `PREFILL_USERNAME` / `PREFILL_PASSWORD` environment
variables work too (see `Sources/App/LaunchOptions.swift`). No credential is
compiled into the app: with neither option supplied — every build a customer
runs — the Login form starts empty, and it is also empty again after a
`Log out` or a `401`, because the prefill applies to the first Login screen
only.

## CI

`.github/workflows/ios-build.yml` runs `xcodegen generate && xcodebuild test`
on every PR/push to `develop`.
