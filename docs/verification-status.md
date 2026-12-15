# Verification status

What has actually been *exercised*, as opposed to implemented, per the
brief's §7 ("exercised against the live Mock Backend with screenshots").

docs/bootstrap.md §7 is explicit that a screen passing unit tests against a
stubbed service has demonstrated nothing — the stub shares the author and
the assumption of the code it tests — and that where the live run has not
happened, the PR must say so and the story stays open. This file is where
that is said, per story, so a reviewer never has to infer verification
depth from an "(implemented)" marker in CLAUDE.md / AGENT.md.

## MBQD3-7 — Login behaviour (hint, error states, sign-in)

**Is `POST /api/login` live on the Mock Backend?** Yes. The §5.1 login
contract is published and serving on the Mock Backend
(MBQuickDemoMockBackend03): `200 → { token, customerId, firstName }`,
`401` for bad credentials, `400` for a missing field. This client is
pinned to that published contract — the spec itself is committed at
`contracts/acme-mock-backend-home-v1.openapi.yaml`, and the models the app
actually compiles against are generated from it under
`Generated/acme-mock-backend-home-v1/`, whose `.contractgen.json` records the
`specSha` they were generated from. Not a hypothetical or hand-written
shape.

**Was the §7 live run performed for this change?** No.

- **Evidence that exists:** stubbed-service unit tests only —
  `Tests/Features/Login/LoginViewModelTests.swift` (enablement, validation
  hint, single-flight, 401/transport copy, mid-flight-edit discard) and
  `Tests/Networking/` (request shape, status-code mapping, decode
  behaviour including a `200` missing a required field, and the
  `BankServiceFactory` misconfiguration fallback).
- **Evidence that does NOT exist:** none of the three customer-visible
  states — validation hint, `401` inline error, transport failure with the
  backend stopped — has been driven against the running Mock Backend on a
  simulator, typed on the keyboard and tapped the way a customer will, and
  no screenshot of real data over the wire is attached to the PR.

**MBQD3-24 attempt:** a dedicated sub-task (MBQD3-24) was opened to close
exactly this gap — launch the real Mock Backend, drive the Login screen on
a simulator by keyboard, and attach the three screenshots (success / 401 /
service-stopped). It could not be completed: the automated environment
that implements these sub-tasks has file read/write and unit-test
execution only — no iOS Simulator, no ability to launch or stop a Node
process, and no way to capture a screenshot of a running app. Those are
exactly the §7 steps, so none of them is reachable from that environment.
No application code changed as a result of MBQD3-24 (per its stated scope)
and this section is **not** flipped to "Yes", because no real screenshot
exists to back that claim.

**Consequence:** the story stays open on §7. Closing it needs either a
human operator driving the three steps on a simulator/device, or three
specific additions to CI. "Real simulator access" is *not* one of them —
CI has had that all along: `.github/workflows/ios-build.yml` runs on
`macos-15`, resolves (or `simctl create`s) a concrete iPhone simulator,
and runs `xcodebuild test` against it on every PR into `develop`. What is
actually missing is:

1. **UI tests.** CLAUDE.md / AGENT.md pin this slice to "XCTest unit tests
   only, no UI tests", so nothing in the suite types on the keyboard or
   taps *Sign in* the way §7 requires.
2. **A Mock Backend process in CI.** The workflow never starts
   MBQuickDemoMockBackend03, so even a UI test would have nothing to call
   — and the "service stopped" case additionally needs the ability to stop
   it mid-run.
3. **Screenshot capture and attachment** — `XCTAttachment` plus an
   artifact-upload step, because §7's evidence is the three screenshots,
   not a green check.

`MBQD3-10` ("Run the end-to-end walkthrough against the product gates")
is the plausible home for that work, but nothing in this repo records its
scope — the ID appears nowhere else in-tree — so read it as a pointer to
confirm, not as a commitment that the three items above are already
planned. Whoever picks up §7 should check MBQD3-10 actually covers them
and, if not, raise the gap.

Until that happens, the "(implemented)" markers in CLAUDE.md / AGENT.md
mean "the code path exists and is unit-tested", never "verified
end-to-end against the live backend".

## MBQD3-9 — Landing data loading (`GET /api/home`, 401, Retry, Log out)

**Is `GET /api/home` live on the Mock Backend?** The contract is published
and this client is pinned to it — `contracts/acme-mock-backend-home-v1.openapi.yaml`
is committed, and the models the app compiles against are generated from it
under `Generated/acme-mock-backend-home-v1/`, whose `.contractgen.json`
records the `specSha`. Whether the endpoint is *serving* is not something
this repo can assert the way it can for `POST /api/login` above: no request
has been made from here (no simulator, no ability to start the Mock Backend
process), so treat the endpoint as "contract published, liveness
unconfirmed from this side" until a captured run says otherwise.

**Is the feature reachable in a real build?** Yes, as of this change.
`RootView`'s signed-in branch renders `LandingScreen`, which issues one
`GET /api/home` per appearance with the token `LoginViewModel` wrote into
`SessionStore`, shows the spinner / loaded screen / `Unable to load your
accounts.` + `Retry`, and returns to Login on a 401 or a `Log out` tap.
Before this change nothing in `Sources/` constructed `LandingViewModel`,
so the app made zero `GET /api/home` calls.

**Was the §7 live run performed for this change?** No.

- **Evidence that exists:** stubbed-service unit tests only —
  `Tests/Features/Landing/LandingViewModelTests.swift` (state machine,
  single-flight, 401/transport split, mid-flight log-out) and
  `Tests/Features/Landing/LandingScreenTests.swift` (branch mapping,
  `Retry`, the return-to-Login hop).
- **Evidence that does NOT exist:** no run against the running Mock
  Backend on a simulator, and no screenshot of real account data,
  the 401 bounce, or the `Retry` state. The automated environment that
  implements these sub-tasks has file read/write and unit-test execution
  only — no simulator, no way to start or stop the Mock Backend process,
  no way to capture a screen — so none of §7's steps is reachable from
  it, exactly as recorded for MBQD3-24 above.

**What this change adds towards §7:** the one blocker that *was*
addressable from here has been removed. §7 requires the screen to be
driven "the way a customer will: launch, type on the keyboard, tap", and
an automated driver can tap but cannot type — so the Sign in button
could never be enabled and no automated run could ever reach Landing.
`Sources/App/LaunchOptions.swift` adds launch options
(`-prefillUsername` / `-prefillPassword`, or the `PREFILL_*`
environment variables) that fill in the two Login text fields and
nothing else: the tap on Sign in still performs the real
`POST /api/login`, Landing still loads from the real `GET /api/home`,
and the prefill applies to the first Login screen only, so the empty
form a `Log out` or a `401` returns to is still genuinely empty. No
credential is compiled into the app.

That hook is a test affordance, not product behaviour. It was originally
tagged for deletion by MBQD3-10 "once a captured §7 run is attached";
that run never happened (MBQD3-10 closed BLOCKED on 9 of 9 gates), and
the hook is now **kept deliberately** rather than pending removal — the
decision, and its reasoning, are recorded under "Outstanding scaffolding
after MBQD3-10" at the end of this file and in the doc comment on
`Sources/App/LaunchOptions.swift`.
It is also DEBUG-only — `LaunchOptions.fromProcess` is the single place a
process's arguments and environment are read, and a Release build yields
empty options unconditionally, so the shipping binary has no prefill
injection point even though the parser is compiled and tested everywhere.

**Delivery contract for the probe.** `LaunchOptions` observes exactly two
channels, `ProcessInfo.processInfo.arguments` and `.environment`, so the
journey's `query` must be delivered as a launch argument (the whole query
string as one argument is understood) or as `PREFILL_USERNAME` /
`PREFILL_PASSWORD`. A URL-shaped hand-off reaches nothing — the app
registers no `CFBundleURLTypes` and implements no `onOpenURL`, deliberately,
rather than add a larger affordance to the shipping binary. The journey
percent-encodes the username's `@` as `%40` so it survives either a harness
that decodes once before handing over or one that passes the string through
verbatim, and a DEBUG build logs `[LaunchOptions] prefill ignored — …`
(naming the unresolved option, never the values) when a prefill was meant
but did not take, instead of failing later with "still on the sign-in form".

`.mothership/journeys/landing-live-data.json` drives that path for a
runtime probe — launch, screenshot Login, tap Sign in, screenshot the
populated Landing screen, tap `Log out`, screenshot the empty Login
screen. Those are three of the screenshots §7 asks for, and they are
only produced where a simulator AND a running Mock Backend both exist.
Whether that has happened is not something this repo can assert: until
a captured run is attached, treat this section as "not verified".

The remaining blockers are the ones listed for MBQD3-7 above — no Mock
Backend process in CI and no screenshot capture in the test suite (the
"service stopped" failure + `Retry` shot additionally needs the service
stopped mid-run) — so this story stays open on §7.

## MBQD3-10 — End-to-end walkthrough against the product gates

**Gates 1–2 (clean-clone build; mock-backend contract via `curl`): BLOCKED.**
The per-gate detail — what was attempted, what was reviewed instead, and
exactly what has to happen to turn each gate into a real pass — is
recorded in [`docs/gate-walkthrough/gate-1-2-results.md`](gate-walkthrough/gate-1-2-results.md),
written by sub-task MBQD3-27 (PR 1). In short: the automated environment
that implements these sub-tasks has no shell/process execution, no
network calls and no iOS build toolchain, and the
`MBQuickDemoMockBackend03` checkout it can see contains no implementation
to build or `curl` against — so neither gate could be *executed*, and
neither is recorded as passed. Same rule as MBQD3-7/MBQD3-9 above: "could
not execute, here is precisely why" beats a plausible transcript nobody
produced.

Two findings were made without execution and are fixed in that PR: the
README's documented `xcodebuild test` destination (now carrying the
UDID fallback and `CODE_SIGNING_ALLOWED=NO` that CI uses), and
`mock-backend/scripts/verify-mock-backend.sh`, a portable Gate 2 script
that asserts every status the published contract pins and exits non-zero
on a mismatch. **That script has never been run** — until someone pastes
a real transcript into the gate document, its existence is not evidence.

`mock-backend/` is itself a **temporary artifact in the wrong repo**: a
recommendation doc plus a script for a *different* repository, not a
vendored copy of the Mock Backend and not built by this client. MBQD3-10
was named as the story that deletes the directory from this repo once
the content had been folded into `MBQuickDemoMockBackend03`; that
fold-in needs a follow-up ticket on that repo's side, since no task here
has write access to it, and **no such ticket exists yet** — see
"Outstanding scaffolding after MBQD3-10" at the end of this file, which
is the index of what each remaining artifact is waiting on.

**Gates 3–9 (simulator build/launch, the manual keyboard-driven
walkthrough, and mockup fidelity): BLOCKED.** The per-gate detail — what
was attempted, what was reviewed instead, and exactly what has to happen
to turn each gate into a real pass — is recorded in
[`docs/gate-walkthrough/gate-3-9-results.md`](gate-walkthrough/gate-3-9-results.md),
written by sub-task MBQD3-28 (PR 2). Same conclusion as Gates 1–2 above,
for the same underlying reason: this task's environment has no iOS
Simulator, no on-screen-keyboard-typing control, no screenshot-capture
tool, and no shell/process tool to start or stop a Mock Backend — so
none of Gates 3–9 could be *executed*, and none is recorded as passed.
Gate 5 is recorded as the plan's own named escape hatch,
**blocked-pending-human-execution**, because the plan explicitly
anticipates exactly this environment limitation for that gate. A dry,
line-by-line review of the relevant source (`LoginViewModel`,
`BankServiceError`, `Colors.swift`, `LandingSampleData.swift`, the
`ios-build.yml` CI workflow) found the implementation coded to satisfy
every gate's requirement — §5.2's figures appear verbatim in the sample
data, the palette has no stray colour, the password-only hint logic and
the no-red error copy are both present — but a static review is not
execution, and no defect was found through execution because no
execution happened. Nothing is fixed and nothing is raised as a tracked
defect in that PR, for the same reason.

## MBQD3-10 — final rollup, all nine gates

| Gate | Requirement | Verdict |
|---|---|---|
| 1 | Clean-clone build/test, README-only, both repos | **BLOCKED** — no shell/clone tool; no Mock Backend implementation to build |
| 2 | `curl` contract check, both endpoints, 200/400/401 | **BLOCKED** — no network/curl tool; no running Mock Backend |
| 3 | iOS simulator build + launch, no crash | **BLOCKED** — no iOS build/Simulator toolchain |
| 4 | Full login → Landing → logout → re-login walkthrough, §5.2 figures | **BLOCKED** — no Simulator, no running Mock Backend, no typing control, no screenshot capture |
| 5 | Password-only: disabled button + §4.1 hint | **BLOCKED-PENDING-HUMAN-EXECUTION** — no keyboard-typing UI control |
| 6 | Empty vs. filled field, side-by-side screenshot | **BLOCKED** — no typing control, no screenshot capture |
| 7 | Wrong password: inline grey message, stays on Login | **BLOCKED** — no Simulator/backend/typing/screenshot capture |
| 8 | Backend stopped: reach-the-server message | **BLOCKED** — no shell/process tool, no Mock Backend implementation reachable |
| 9 | Mockup fidelity (layout, spacing, palette) | **BLOCKED** — no screenshot capture, no rendered app to compare |

**Final verdict: BLOCKED, 9 of 9 gates**, for reasons specific to each
gate but rooted in one shared limitation — this story's own
acceptance criteria require every gate to be "executed by hand, on a
clean machine" with real screenshot/transcript evidence, and the
environment these two sub-tasks ran in has no shell, no network, no
iOS Simulator, no keyboard-typing control and no screenshot capture.
Per AC5 and this file's own standing rule (stated for MBQD3-7/MBQD3-9
above): "could not execute, here is precisely why" beats a plausible
transcript nobody produced, so none of the nine gates is recorded as
passed. No defect was found or fixed, because no execution happened to
find one. Closing this out for real needs a human operator — or a
future task in a differently-provisioned environment — to run Gates
1–9 by hand against merged `main` of both repositories and attach the
real transcripts and screenshots both evidence docs are missing.

### Outstanding scaffolding after MBQD3-10

MBQD3-10 was named as the owner of removal for two scaffolding
artifacts, and it is closing **BLOCKED** without having executed the
gates that were the precondition for either removal. The tags that
pointed at it have therefore been taken out of the tree, because a tag
naming a closed story tells the next reader nothing. This subsection
replaces them: it is the single place recording, per artifact, what was
decided and who owns what is left. Nothing here is a pass, and nothing
here was executed.

| Artifact | Original obligation | Status now | Owner |
|---|---|---|---|
| `Sources/App/LaunchOptions.swift` (+ `Tests/LaunchOptionsTests.swift`, the prefill cases in `Tests/RootViewTests.swift`) | MBQD3-10 deletes it "once a captured §7 run is attached" | **KEPT ON PURPOSE** — reclassified as a permanent test affordance | No one; the decision is final unless reopened |
| `mock-backend/` (`README.md`, `scripts/verify-mock-backend.sh`) | MBQD3-10 deletes the directory once the content is folded into `MBQuickDemoMockBackend03` | **STILL OUTSTANDING** — fold-in never happened, directory still here | **UNOWNED — a follow-up ticket on the `MBQuickDemoMockBackend03` side must be raised by whoever closes MBQD3-10** |

**On keeping `LaunchOptions`.** The condition its marker named — a
captured §7 run — was never met, so this is a *different* decision from
the one the marker described, taken deliberately rather than by default:
an automated driver can tap but cannot type, and the Sign in button
stays disabled until both fields are non-empty, so without this hook no
automated run and no runtime probe can ever get past Login — in this
story or any later one. That makes it a standing affordance rather than
a stand-in awaiting deletion. It costs the customer nothing: the hook is
DEBUG-only (`LaunchOptions.fromProcess` yields empty options
unconditionally in Release), compiles no credential in, and applies to
the first Login screen only. If a reviewer disagrees with the
reclassification, this is the line to push back on — it is recorded here
precisely so the choice is visible rather than buried in a doc comment.

**On `mock-backend/`.** This one is *not* resolved, and is recorded as
unowned rather than quietly inherited. No task in this repo has write or
PR access to `MBQuickDemoMockBackend03`, so the fold-in that precedes
deletion cannot be done from here and no ticket for it could be filed
from here either. Until that ticket exists, the directory stays, and
anyone reading `mock-backend/README.md` or
`mock-backend/scripts/verify-mock-backend.sh` is pointed back at this
table. Note also that `verify-mock-backend.sh` has never been run (Gate
2, BLOCKED), so its presence is a recommendation, not evidence.
