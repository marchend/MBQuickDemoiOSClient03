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

## CI

`.github/workflows/ios-build.yml` runs `xcodegen generate && xcodebuild test`
on every PR/push to `develop`.
