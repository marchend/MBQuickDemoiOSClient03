# Gate 3–9 results — iOS build, manual end-to-end walkthrough

Part of MBQD3-10 ("Run the end-to-end walkthrough against the product
gates"), sub-task MBQD3-28 (PR 2). Same rule as
[`gate-1-2-results.md`](gate-1-2-results.md) (PR 1, MBQD3-27): a gate is
recorded **pass**, **fail**, or **blocked** — never fabricated, and never
marked passed on the strength of a green test suite, a CI run, or a
plausible-sounding screenshot/transcript nobody actually produced.

**Verdict: Gates 3–9 are all BLOCKED in this execution environment.**
Nothing here should be read as "the app is broken" — every dry,
non-executing review performed below found the implementation coded to
do what each gate requires. It should be read as "this automated task
could not generate the real, hands-on evidence the gate demands either
way," for reasons specific to each gate, detailed below.

## Environment constraints (apply to every gate below)

This task's toolset is file read/write, static source inspection, and a
test runner that (per this task's own stated environment facts) **SKIPS**
test execution for this repo because the native iOS toolchain
(Xcode/`xcodebuild`/the Simulator runtime) is not present in this
container — and a skip is explicitly *not* a pass. Concretely, none of
the following is available to this task:

- No iOS Simulator, so no app can be launched, typed into, tapped, or
  screenshotted.
- No shell/process-execution tool, so the Mock Backend cannot be started
  with `npm start`, nor stopped mid-run.
- No on-screen-keyboard / typing-capable UI control of any kind. The
  only app-driving affordance this repo ships is
  `Sources/App/LaunchOptions.swift`'s launch-argument prefill hook (see
  "What already exists towards this" below), which is explicitly **not**
  a general typing substitute — it fills the two Login fields together,
  or not at all (see Gate 5).
- No screenshot-capture tool. `code_view_image` can *look at* an image
  file already on disk; it cannot drive a simulator and take one.
- Per Gate 1/2 (PR 1), the `MBQuickDemoMockBackend03` checkout reachable
  from this task contains no implementation (`mock-backend/` in *this*
  repo is a temporary artifact — a recommendation doc and script for
  the other repo, not a running service; see "Outstanding scaffolding
  after MBQD3-10" in `docs/verification-status.md`), so even with a shell tool
  there is nothing live to point the app at.

Given that, every gate requiring a running app, a running backend, typed
input, or a captured screenshot is blocked on the same underlying
limitation. Each gate's entry below states its own specific blocker
rather than repeating this paragraph, and records what *could* be
checked without execution — a dry, line-by-line read of the source
against the gate's requirement — which is evidence of *intent*, not of
*execution*, and is labelled as such throughout.

## Gate 3 — iOS simulator build and launch

**Could not be executed.** No `xcodebuild`/Simulator toolchain is
reachable from this task. Recorded as **BLOCKED — no iOS build/Simulator
toolchain available to this task.**

**What was reviewed instead (does not substitute for the gate):**
`project.yml` defines a `MBQuickDemoiOSClient03` scheme whose test
target is the one `.github/workflows/ios-build.yml` and `README.md` both
invoke, and `.github/workflows/ios-build.yml` runs
`xcodegen generate && xcodebuild test` against a resolved iPhone
Simulator UDID on a `macos-15` runner on every PR/push to `develop` —
which means the project has in fact been built and the test target
launched under `xcodebuild test` by that workflow. That is real,
continuously-exercised evidence the project *builds*, but it is CI
exercising the test target under `xcodebuild test`, not a human building
for the Simulator from merged `main` and confirming the **app** (not the
test runner) launches to the Login screen without crashing, which is
what Gate 3 actually asks for. The two are related but not the same
check, so this is not marked passed on the strength of CI alone, per
this story's own AC5 wording extended to every gate below.

## Gate 4 — the end-to-end walkthrough (login → Landing → logout → re-login)

**Could not be executed.** Requires a running Simulator, a running Mock
Backend to sign in against, on-screen-keyboard typing of the demo
credentials, and screenshot capture at each milestone — none of which
this task has. Recorded as **BLOCKED — no Simulator, no running Mock
Backend, no typing-capable UI control, and no screenshot-capture tool
available to this task.**

**What already exists towards this (reviewed, not run):**
`.mothership/journeys/landing-live-data.json` (added by MBQD3-9) drives
most of this gate's shape for a separate runtime probe that *is*
tap/navigate/screenshot-capable: launch, screenshot Login, tap `Sign in`
(via the `query` launch-argument prefill, since that probe can tap but
not type), screenshot the loaded Landing screen, tap `Log out`,
screenshot the empty Login screen again. That covers launch → sign-in →
Landing → log-out → empty Login, but:

- It does not cover the walkthrough's final "sign in again" step, and
  it structurally *cannot* as written: the prefill applies to the first
  Login screen only (`RootView.loginPrefill(launchOptions:hasSignedInBefore:)`
  returns `nil` once a sign-in has happened, so the form a `Log out`
  returns to is genuinely empty), and the probe can tap but not type —
  a second `Sign in` tap would meet a disabled button. Adding that tail
  would therefore add a step no probe run could ever pass. For that
  reason the journey's `stories` list stays `MBQD3-9`/`MBQD3-26`: it is
  not claimed as evidence for MBQD3-10/MBQD3-28, because it stops one
  step short of Gate 4's shape. Closing Gate 4 needs the human run this
  document already calls for, not a widened attribution.
- Whether it has actually been *run* against a live app and a live Mock
  Backend, and whether the resulting screenshots were captured, is not
  something this task can assert or verify — `docs/verification-status.md`
  already records this for MBQD3-9 as "whether that has happened is not
  something this repo can assert: until a captured run is attached,
  treat this section as 'not verified'," and that remains true here;
  this task has no tool to invoke that probe or inspect its output.
- Even a successful run of that journey would be driven against sample
  data, not a real `GET /api/home` from a real Mock Backend process,
  unless such a process exists and is reachable at the configured
  `BASE_URL` when the probe runs — which, per Gate 2's finding, is not
  guaranteed to exist yet.

**Dry review of the §5.2 figures (does not substitute for the gate):**
`Sources/Landing/SampleData/LandingSampleData.swift` and
`Tests/LandingViewTests.swift` both carry the exact figures Gate 4's AC
pins — `$1,542.88`, `$6,120.00`, `−$243.10` (true minus sign, U+2212),
`$23,410.55` — and the five transactions in the same order the brief
lists them (`Toronto Hydro`, `Payroll - Acme Corp`, `Loblaws`,
`Tim Hortons`, `Transfer to Savings`). `LandingSampleData.swift`'s own
header states these are "captured verbatim from the `example:` block
under `GET /api/home`" in the pinned contract. This confirms the figures
the app is *coded* to show match the brief; it is not a screenshot of
those figures actually rendered on a device talking to a live service,
which is what the AC requires.

## Gate 5 — password-only: `Sign in` disabled, §4.1 hint visible

**Could not be executed, and the plan's own escape hatch applies
directly.** Per the plan: "Driven from the on-screen keyboard, not from a
test... If the executing environment has no keyboard-typing UI control,
record this gate explicitly as blocked-pending-human-execution with that
reason — do not fabricate the screenshot." This task has no
keyboard-typing UI control of any kind. Recorded as **BLOCKED-PENDING-
HUMAN-EXECUTION — no on-screen-keyboard-typing control available to this
task.**

Note also that the one app-driving affordance this repo ships,
`LaunchOptions`, is structurally incapable of producing this exact state
even where a tap/navigate probe (not this task) is available:
`LaunchOptions.init` only sets `prefilledCredentials` when **both** a
username and a password resolve to non-empty — "a half-supplied pair
would leave the Sign in button disabled anyway" per its own doc comment
— so a probe driving that hook can reach "both filled" or "both empty,"
never "password only." Reaching this gate's state requires literal,
partial keyboard input, exactly as the plan anticipates.

**Dry review (does not substitute for the gate):**
`LoginViewModel.displayMessage` returns `Self.validationHint` ("Enter
your username and password to continue.") exactly when
`username.isEmpty != password.isEmpty` — i.e. exactly one field filled —
and `isSignInEnabled` requires both fields non-empty. The code is written
to satisfy this gate; that has not been confirmed on a real keyboard and
screen.

## Gate 6 — empty vs. filled field, side-by-side screenshot

**Could not be executed.** Requires typing real text into the username
field and capturing two screenshots. No typing control and no
screenshot-capture tool are available to this task. Recorded as
**BLOCKED — no keyboard-typing UI control and no screenshot-capture tool
available to this task.**

**Dry review (does not substitute for the gate):**
`Sources/DesignSystem/Colors.swift` defines `placeholder` as the
explicit hex `#8A8F98`, distinct from `textPrimary` (`#111827`) used for
real input, and its doc comment exists specifically because "the
platform default placeholder renders blue on iOS 26, which reads as a
filled-in value" — i.e. this exact defect class is the reason the token
exists. The two colours are visibly different values in source; whether
they read as "obviously different" on an actual rendered screen is a
human visual judgement this task cannot make.

## Gate 7 — wrong password: inline grey message, stays on Login

**Could not be executed.** Requires typing a wrong password and tapping
`Sign in` against a running Mock Backend returning `401`, then
screenshotting the result. Recorded as **BLOCKED — no Simulator, no
running Mock Backend, no typing control, and no screenshot-capture tool
available to this task.**

**Dry review (does not substitute for the gate):**
`LoginViewModel.invalidCredentialsMessage` is
`"Incorrect username or password. Please try again."`, rendered via
`displayMessage` (never alongside the validation hint), and
`Colors.swift`'s whole palette contains no red — `invalidCredentials`
maps to this grey/navy inline copy per `BankServiceError.swift`'s own
doc comment ("grey or navy, never red"). The failure path keeps the view
model's `didSignIn` at `false`, so the view has no transition away from
Login on this outcome. Matches the gate's requirement on paper; not
confirmed on screen.

## Gate 8 — Mock Backend stopped: reach-the-server message, no hang/crash

**Could not be executed.** Requires starting, then stopping, a Mock
Backend process mid-walkthrough and observing the app's response — this
task has no process-execution tool, and (per Gate 1/2 in PR 1) no
implementation of the Mock Backend exists yet in the checkout reachable
from this task regardless. Recorded as **BLOCKED — no shell/process
tool, and no Mock Backend implementation reachable from this task.**

**Dry review (does not substitute for the gate):**
`BankServiceError.transportFailure` is the catch-all for "no
connectivity, DNS failure, non-2xx/401 status, a response the decoder
can't parse," and `LoginViewModel.resolveOutcome` maps every error
*other* than `.invalidCredentials`/`.unauthorized` to
`unreachableServerMessage` ("Unable to reach the server. Please try
again."), via a `catch` clause with no path back to a crash or an
indefinite spinner — `isLoading` is reset in a `defer` regardless of
outcome. This is consistent with "no hang or crash," but it has not been
observed against an actually-stopped process.

## Gate 9 — mockup fidelity (layout, spacing, palette)

**Could not be executed.** Requires a rendered screen on a device,
compared by eye against the brief's §4 mockups — a human visual
judgement call this task cannot make without a screenshot to look at
(and `code_view_image` has no rendered screenshot to look at — see the
environment constraints above). Recorded as **BLOCKED — no
screenshot-capture tool and no rendered app to compare against the
mockups.**

**Dry review (does not substitute for the gate):**
`Sources/DesignSystem/Colors.swift` is documented as "the ONLY file in
this app allowed to contain colour literals," pins exactly the §4
palette (`navy #16223C`, `background #F3F4F6`, `surface #FFFFFF`,
`textPrimary #111827`, `textSecondary #6B7280`, `border #E5E7EB`,
`placeholder #8A8F98`), and the one intentional exception
(`tickGreen`, reserved for the Landing "Authenticated via Okta" pill's
checkmark). A repo-wide search for colour literals outside that file
(the same check PR 1 ran for the README/CI discrepancy) found none in
`Sources/`. `Sources/Landing/Formatting/CurrencyFormatting.swift` uses
the true minus sign (U+2212) and never a colour for money, matching "no
stray colour, no red or green money." This confirms the palette is
*coded* to match §4; it does not confirm a rendered screen reads as
"recognisably the mockup" for layout and spacing, which needs eyes on a
real screenshot.

## Summary

| Gate | Requirement | Verdict | Blocker |
|---|---|---|---|
| 3 | Simulator build + launch, no crash | **BLOCKED** | No iOS build/Simulator toolchain |
| 4 | Full login → Landing → logout → re-login walkthrough, §5.2 figures | **BLOCKED** | No Simulator, no running Mock Backend, no typing control, no screenshot capture |
| 5 | Password-only: disabled button + §4.1 hint | **BLOCKED-PENDING-HUMAN-EXECUTION** | No keyboard-typing UI control (plan's own named escape hatch) |
| 6 | Empty vs. filled field, side-by-side screenshot | **BLOCKED** | No typing control, no screenshot capture |
| 7 | Wrong password: inline grey message, stays on Login | **BLOCKED** | No Simulator/backend/typing/screenshot capture |
| 8 | Backend stopped: reach-the-server message | **BLOCKED** | No shell/process tool, no Mock Backend implementation reachable |
| 9 | Mockup fidelity (layout, spacing, palette) | **BLOCKED** | No screenshot capture, no rendered app to compare |

No gate above is marked passed. No defect was found through execution,
because no execution happened — every dry, static review performed
found the implementation written to satisfy the gate's requirement, and
each review is labelled as non-substituting evidence throughout. Per
AC5, nothing here is being fixed in this PR, because nothing has failed;
there is nothing to raise as a tracked defect either, for the same
reason. What is missing is purely the *execution* step, not a known code
defect.

## What would need to happen to flip these to real passes

Either:
1. A human operator (or an environment with a real iOS Simulator, a
   reachable `MBQuickDemoMockBackend03` implementation to sign in
   against and to stop mid-run, on-screen-keyboard typing, and
   screenshot capture) drives Gates 3–9 by hand against merged `main` of
   both repos and attaches the real screenshots this document is
   missing, or
2. A future task in a differently-provisioned environment (one with
   Simulator access, process execution, and a typing-capable or
   keyboard-driving UI control) does the same, running
   `.mothership/journeys/landing-live-data.json` (extended to cover the
   "sign in again" tail of Gate 4) as the closest existing automated
   vehicle for the portions of Gate 4 that don't require typing a wrong
   value or a partial form.

Until then, Gates 3–9 stay **blocked** (Gate 5 explicitly
**blocked-pending-human-execution**), not passed, per this story's own
acceptance criteria — the same conclusion `gate-1-2-results.md` recorded
for Gates 1–2.
