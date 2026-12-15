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
  -destination 'platform=iOS Simulator,name=iPhone 15' \
  CODE_SIGNING_ALLOWED=NO
```

(`CODE_SIGNING_ALLOWED=NO` is what `.github/workflows/ios-build.yml`
passes — a simulator build needs no signing identity, and without it a
machine with no provisioning profile fails at the signing step.)

If that `-destination` fails with "Unable to find a device matching the
provided destination specifier" (the exact device name pinned to a Xcode
release isn't always pre-created on every machine — `.github/workflows/
ios-build.yml` resolves a concrete simulator UDID at runtime for this same
reason instead of trusting a hardcoded name), list what's actually
available and target it by UDID instead:

```
xcrun simctl list devices available
xcodebuild test \
  -project MBQuickDemoiOSClient03.xcodeproj \
  -scheme MBQuickDemoiOSClient03 \
  -destination 'platform=iOS Simulator,id=<UDID from the list above>' \
  CODE_SIGNING_ALLOWED=NO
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

## Driving the app without typing (DEBUG builds only)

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

`--prefillUsername=…`, a single unflagged
`prefillUsername=…&prefillPassword=…` query-style argument, and the
`PREFILL_USERNAME` / `PREFILL_PASSWORD` environment variables work too (see
`Sources/App/LaunchOptions.swift`). A `-`/`--` flag is one option, so an `&`
inside its value belongs to the value; only the unflagged query form is
split on `&`. No credential is compiled into the app: with neither option
supplied — every build a customer runs — the Login form starts empty, and it
is also empty again after a `Log out` or a `401`, because the prefill
applies to the first Login screen only.

**Debug-only.** `LaunchOptions.fromProcess` is the one place the process's
arguments and environment are read, and it is `#if DEBUG`: a Release build
yields empty options unconditionally, so a customer's binary has no prefill
injection point. The hook is a **kept test affordance, not product
behaviour**: an automated driver can tap but cannot type, so no automated
run reaches Landing without it. It was originally tagged for deletion
"once the brief's §7 captured run exists"; that run never happened
(MBQD3-10 closed BLOCKED on all nine gates), and the hook is now kept
deliberately — see `Sources/App/LaunchOptions.swift` and "Outstanding
scaffolding after MBQD3-10" in `docs/verification-status.md`.

**Delivery contract (what a probe harness must do).** `LaunchOptions` can
observe exactly two channels: `ProcessInfo.processInfo.arguments` and
`ProcessInfo.processInfo.environment`. The `query` field in
`.mothership/journeys/landing-live-data.json` must therefore be handed over
as a **launch argument** (the `simctl launch` shape above — the whole query
string as one argument is understood) or as the two environment variables.
A URL-shaped hand-off reaches nothing: the app registers no
`CFBundleURLTypes` in `Sources/App/Info.plist` and implements no
`onOpenURL`, and that is deliberate — a custom URL scheme would add a
second, larger affordance to the shipping binary. Values in the query form
are percent-decoded once, which is why the journey writes the username's
`@` as `%40`: that survives both a harness that decodes before handing over
and one that passes the string through verbatim. When a prefill is meant
but does not take, a DEBUG build logs
`[LaunchOptions] prefill ignored — …` naming the option that failed to
resolve (never the values) rather than leaving the run to fail later with
"still on the sign-in form".

## CI

`.github/workflows/ios-build.yml` runs `xcodegen generate && xcodebuild test`
on every PR/push to `develop`.
