# Recommended README addition for MBQuickDemoMockBackend03

> **SCAFFOLDING(MBQD3-10)** — everything under `mock-backend/` (this file
> and `scripts/verify-mock-backend.sh`) is a temporary artifact living in
> the wrong repo. It is a note-to-self plus a portable script *for* the
> separate `MBQuickDemoMockBackend03` service — **not** a vendored copy of
> it; nothing in this iOS client builds, runs, or tests against anything
> here. MBQD3-10 ("Run the end-to-end walkthrough against the product
> gates") owns the removal: once Gates 1–2 have actually been run and this
> content has been folded into that repo's own `README.md` / `scripts/`,
> this directory is deleted from this repo. The fold-in itself needs a
> follow-up on the `MBQuickDemoMockBackend03` side, because this task has
> no write/PR access there (see below); whoever files it should re-point
> this marker at that ticket, and if MBQD3-10's scope turns out not to
> cover the deletion, whoever confirms that inherits this marker. Tracked
> in `docs/verification-status.md` alongside the other
> `SCAFFOLDING(MBQD3-10)` artifact, `Sources/App/LaunchOptions.swift`.

**This file is NOT that repository's README.** It is a recommendation
document, committed here because this task (MBQD3-27, PR 1 of MBQD3-10)
has write/PR access only to the iOS client repo
(`MBQuickDemoiOSClient03`) — there is no tool available to this task that
clones, builds, or opens a pull request against the separate
`MBQuickDemoMockBackend03` repository. See
`docs/gate-walkthrough/gate-1-2-results.md` for the full account of why
Gates 1–2 on the mock-backend side could not be executed from here, and
what this recommendation is based on instead.

## What was actually checked

The `MBQuickDemoMockBackend03` working tree available for inspection from
this workspace contains, in full: a one-line `README.md` (`#
MBQuickDemoMockBackend03`) and a generic, stack-detecting
`.github/workflows/ci.yml`. There is no `package.json`, no source, no
test suite — i.e. **no implementation exists yet to document setup steps
for**. This is not a gap this task can close: there is nothing to run
`npm install`/`npm start` against, and no shell/process tool available to
this task in any case (see the evidence doc).

## What the real README should say once an implementation lands

Per `docs/bootstrap.md` and the published contract
(`contracts/acme-mock-backend-home-v1.openapi.yaml`, vendored into the
client repo for codegen), the Mock Backend is a Node service with no
database, serving `POST /api/login` and `GET /api/home` on `PORT`
(default `3000`, matching the client's `BASE_URL` default of
`http://localhost:3000`). Its README should therefore document, at
minimum, exactly the steps a clean-clone run needs:

1. The runtime prerequisite (Node version) and the install command
   (`npm install`).
2. The exact start command (`npm start`, per the client repo's own
   documentation and `mock-backend/scripts/verify-mock-backend.sh`) and
   which `PORT` it listens on by default, plus how to override it.
3. The test command, if the repo has one, and what CI actually runs
   (compare against its own `.github/workflows/ci.yml`, which
   auto-detects `npm test` from `package.json` — note that workflow
   explicitly treats an *absent* test script as a non-blocking pass, so
   "CI is green" does not by itself prove a test suite exists or runs).
4. The two demo credentials (`bankuser.one@acmebank.com` /
   `Password123`) the fixture customer responds to, since `POST
   /api/login` has no other way to authenticate in this slice.

This section should be deleted once a human (or a task with write access
to that repository) has verified these steps against the real repo and
folded them into its actual `README.md` — not copy-pasted from here
unverified.
