# Gate 1–2 results — clean-clone build verification and mock-backend contract gates

Part of MBQD3-10 ("Run the end-to-end walkthrough against the product
gates"), sub-task MBQD3-27 (PR 1). Per `docs/bootstrap.md` §7 and this
story's AC5, a gate is recorded **pass**, **fail**, or **blocked** —
never fabricated, and never marked passed on the strength of a green
test suite or a plausible-sounding transcript that was never actually
produced by running anything.

**Verdict: both gates are BLOCKED in this execution environment**, for
reasons specific to each gate, detailed below. Nothing here should be
read as "the mock backend doesn't work" or "the iOS app doesn't build" —
only as "this automated task could not generate real evidence either
way." That is the same conclusion `docs/verification-status.md` already
recorded for MBQD3-7 and MBQD3-9 on an overlapping set of blockers; this
document is scoped to Gates 1–2 specifically and adds the two findings
that *could* be made without execution (see "What was reviewed" below).

## Environment constraints (apply to both gates)

This task's toolset is file read/write plus a test runner that reports
(per this task's own stated environment facts) that it **SKIPS test
execution for this repo** because the native iOS toolchain (Xcode /
`xcodebuild`) is not present in this container, and a skip is explicitly
*not* a pass. There is no generic shell/process-execution tool available
to this task, so none of the following can be performed from here:
- `git clone` of either repository into an ephemeral path.
- `xcodebuild build` / `xcodebuild test` for the iOS app.
- `npm install` / `npm start` for the Mock Backend.
- `curl` against a running server, or any other network call.

Additionally, this task's write/PR access is scoped to the iOS client
repository (`MBQuickDemoiOSClient03`) only. It has no tool that opens a
branch or PR against the separate `MBQuickDemoMockBackend03` repository.

## Gate 1 — clean-clone build verification

### iOS app (`MBQuickDemoiOSClient03`)

**Could not be executed.** No `xcodebuild`/`xcodegen` toolchain is
reachable from this task, and `code_run_tests` for this repo reports a
skip, not a real pass — see "Environment constraints" above. Recorded as
**BLOCKED — no iOS build toolchain available to this task.**

**What was reviewed instead (a dry read-through, not a run — does not
substitute for the gate):** `README.md`'s documented clone-to-green path
(`./setup.sh` → `xcodegen generate` → open in Xcode → `xcodebuild test`)
was checked line-by-line against the files it describes:
- `setup.sh` — matches the README's "fastest path" description exactly
  (installs XcodeGen if missing, runs `xcodegen generate`, opens Xcode).
- `project.yml` — scheme name (`MBQuickDemoiOSClient03`), test target
  name, and bundle identifier all match what the README's manual
  `xcodebuild test` command references.
- `Config/Debug.xcconfig` / `Config/Release.xcconfig` — both default
  `BASE_URL` to `http://localhost:3000`, matching the README's
  "Configuration" section.
- `.github/workflows/ios-build.yml` — runs the same `xcodebuild test`
  invocation as the README, **except** it resolves a concrete simulator
  UDID at runtime instead of trusting a hardcoded device name, with an
  explicit comment explaining why: a hardcoded `name=iPhone 15` was
  observed to fail nondeterministically depending on which simulators a
  given Xcode install has pre-created. The README's documented command
  used exactly that hardcoded name with no fallback — **this was a real
  undocumented step**, now fixed in this PR (see the `README.md` diff):
  a fallback that lists available simulators via `xcrun simctl list
  devices available` and targets one by UDID.

No other discrepancy was found between the README and the files it
describes.

### Mock Backend (`MBQuickDemoMockBackend03`)

**Could not be executed, and could not yet be meaningfully documented.**
The working tree available for inspection from this workspace contains,
in full: a one-line `README.md` (`# MBQuickDemoMockBackend03`) and a
generic stack-detecting `.github/workflows/ci.yml` — no `package.json`,
no source, no test suite. There is no implementation to clone-build-test
against yet, independent of this task's lack of a shell/exec tool or its
lack of write access to that repository. Recorded as **BLOCKED — no
implementation exists yet in the checkout available to this task, and
this task has no write/PR access to that repository regardless.**

See `mock-backend/README.md` in this PR for a recommendation document
(explicitly labelled as such, not a claim of having edited the real
repo) capturing what its README should say once an implementation lands.

## Gate 2 — mock-backend contract verification (`curl`, 200/400/401)

**Could not be executed.** This requires a running Mock Backend process
to `curl` against; per Gate 1 above, no implementation of that service
exists in the checkout available to this task, and this task has no
shell/`curl`/network-execution tool regardless of whether the service
existed. Recorded as **BLOCKED — no running (or runnable) Mock Backend
instance reachable from this task, and no network-execution tool
available to this task.**

**What was produced instead (grounded, not fabricated):**
`mock-backend/scripts/verify-mock-backend.sh` is a complete, idempotent
script that starts the service (`npm start`) and `curl`s the exact
request/response shapes the **published, authoritative contract**
(`contracts/acme-mock-backend-home-v1.openapi.yaml`) defines:

| Call | Case | Expected status | Expected body shape |
|---|---|---|---|
| `POST /api/login` | valid demo credentials | `200` | `{token, customerId, firstName}` |
| `POST /api/login` | missing `password` | `400` | `{error: "Username and password are required."}` |
| `POST /api/login` | wrong password | `401` | `{error: "Incorrect username or password."}` |
| `GET /api/home` | valid bearer token | `200` | `{customer, accounts[], recentTransactions[]}` |
| `GET /api/home` | missing `Authorization` header | `401` | `{error: "Unauthorized"}` |
| `GET /api/home` | malformed/unknown bearer token | `401` | `{error: "Unauthorized"}` |

Note `GET /api/home` has **no documented `400` case** in the contract —
the script does not fabricate one to force a round number of cases; it
exercises exactly the cases the spec defines. No transcript exists in
this document because no run happened to produce one — attaching an
invented transcript here would be exactly the fabrication this story's
AC5 and overview explicitly warn against.

## What would need to happen to flip this to a real pass

Either:
1. A human operator (or an environment with a real shell, a reachable
   `MBQuickDemoMockBackend03` implementation, and iOS build tooling)
   runs the clean-clone steps and `verify-mock-backend.sh` above and
   pastes the real transcripts/logs into this document, or
2. A future task in a differently-provisioned environment (one with
   process/network execution and cross-repo write access) does the
   same.

Until then, Gates 1 and 2 stay **blocked**, not passed, per this story's
own acceptance criteria.
