#!/usr/bin/env bash
# verify-mock-backend.sh — Gate 2 contract verification for the Acme Bank
# Mock Backend (MBQuickDemoMockBackend03): starts the service, then curls
# both published endpoints for every response case the contract defines,
# printing full request/response transcripts AND asserting each one's
# HTTP status against the contract. The script does the comparison
# itself: every case carries its expected status, a mismatch is reported
# as `[FAIL] …` and counted, and the script exits non-zero if any case
# mismatched. "Ran it, exit 0" is therefore the evidence — no eyeball
# pass over the transcript is required to believe the result.
#
# TEMPORARY ARTIFACT, REMOVAL NOT YET OWNED — this file and
# mock-backend/README.md are temporary artifacts in the wrong repo:
# nothing in this iOS client builds, runs or tests against them, and they
# are NOT a vendored copy of the Mock Backend. MBQD3-10 ("Run the
# end-to-end walkthrough against the product gates") was named as the
# story that deletes `mock-backend/` once Gates 1–2 had been run and this
# script lived in MBQuickDemoMockBackend03's own `scripts/`. Neither
# happened: MBQD3-10 closed BLOCKED on all nine gates, and no task here
# has write access to that repo to do the fold-in. No successor ticket
# exists yet; whoever files it should name it here and in "Outstanding
# scaffolding after MBQD3-10" in docs/verification-status.md.
#
# WHERE THIS FILE LIVES: this task (MBQD3-27 / MBQD3-10 PR1) has write
# access only to the iOS client repo (MBQuickDemoiOSClient03) — there is no
# tool available to this task that opens a PR against the separate
# MBQuickDemoMockBackend03 repository. This script is written to be
# PORTABLE — copy it into that repo's own `scripts/` directory (the path
# the implementation plan names) — or run it as-is from anywhere with
# BASE_URL pointed at a running instance. It has NOT been executed in this
# environment: see docs/gate-walkthrough/gate-1-2-results.md for exactly
# why and what is still required to turn this into a real pass.
#
# Grounded against the published, authoritative contract committed in the
# client repo at contracts/acme-mock-backend-home-v1.openapi.yaml — NOT
# invented. That spec defines:
#   POST /api/login  -> 200 (token/customerId/firstName), 400 (missing
#                        username or password), 401 (wrong credentials)
#   GET  /api/home    -> 200 (customer/accounts/recentTransactions), 401
#                        (missing/malformed/unknown bearer token)
# /api/home has NO documented 400 case in the contract, so this script
# does not fabricate one for it — only 200/401 are exercised there.
#
# Usage:
#   BASE_URL=http://localhost:3000 ./verify-mock-backend.sh [--no-start]
#
#   --no-start   Skip `npm start` and assume a Mock Backend instance is
#                already running at BASE_URL (e.g. started separately, or
#                a hosted demo copy).
#
# Exit codes:
#   0  every exercised case returned the status the contract pins for it.
#   1  at least one case mismatched, or the server could not be started /
#      reached, or no token could be obtained for the authenticated call.
#   2  bad arguments.
#
# Re-runnable/idempotent: this script does not mutate any persistent state
# (the Mock Backend has no database, per docs/bootstrap.md), so running it
# repeatedly against the same instance always produces the same transcript
# shape. Unless --no-start is passed, each run starts its OWN server in its
# own process group and tears that whole group down on exit — and it
# refuses to start at all if something is already answering at BASE_URL,
# so a leftover process from an earlier run can never be mistaken for the
# server this run started.

set -uo pipefail

BASE_URL="${BASE_URL:-http://localhost:3000}"
DEMO_USERNAME="${DEMO_USERNAME:-bankuser.one@acmebank.com}"
DEMO_PASSWORD="${DEMO_PASSWORD:-Password123}"
START_SERVER=1
SERVER_PID=""
CASES=0
FAILURES=0

for arg in "$@"; do
  case "$arg" in
    --no-start) START_SERVER=0 ;;
    *) echo "Unknown argument: $arg" >&2; exit 2 ;;
  esac
done

server_responds() {
  # 0 when something at BASE_URL speaks HTTP at all (any status counts —
  # an unauthenticated /api/home legitimately answers 401).
  curl -s -o /dev/null --max-time 2 \
    "${BASE_URL}/api/home" -H 'Authorization: Bearer probe'
}

cleanup() {
  if [ -n "$SERVER_PID" ]; then
    echo
    echo "Stopping Mock Backend (process group ${SERVER_PID})…"
    # Signal the whole PROCESS GROUP, not just $SERVER_PID: that pid is
    # the `npm` wrapper, and npm does not forward SIGTERM to the node
    # child it spawns in all versions/configs — killing the wrapper alone
    # commonly leaves the child holding the port after this script exits.
    # The server is started below under `set -m`, so the job is its own
    # group leader and the group id equals $SERVER_PID.
    kill -TERM -- "-${SERVER_PID}" 2>/dev/null \
      || kill -TERM "${SERVER_PID}" 2>/dev/null \
      || true
    wait "$SERVER_PID" 2>/dev/null || true
    # Anything that ignored SIGTERM and is still holding the port would
    # poison the NEXT run (see the fail-fast check below), so make the
    # teardown claim true rather than aspirational.
    for _ in 1 2 3 4 5; do
      server_responds || break
      sleep 1
    done
    if server_responds; then
      echo "Still answering at ${BASE_URL} after SIGTERM — sending SIGKILL." >&2
      kill -KILL -- "-${SERVER_PID}" 2>/dev/null \
        || kill -KILL "${SERVER_PID}" 2>/dev/null \
        || true
    fi
  fi
}
trap cleanup EXIT

transcript() {
  # $1 = label, $2 = the status the contract pins for this case,
  # remaining = curl args. Prints a clearly delimited request/response
  # transcript block, then asserts the status and counts any mismatch.
  local label="$1"
  local expected="$2"
  shift 2
  local response_file status
  response_file="$(mktemp)"
  CASES=$((CASES + 1))
  echo "----------------------------------------------------------------"
  echo "## ${label}"
  echo "\$ curl $*"
  echo
  # -i captures response headers + body into the temp file; -s silences
  # the progress meter; -w yields the status on stdout so it can be
  # compared rather than merely printed. A connection failure yields
  # "000", which matches no expectation and is therefore a FAIL.
  status="$(curl -s -i -o "$response_file" -w '%{http_code}' "$@")"
  cat "$response_file"
  rm -f "$response_file"
  echo
  echo "[http_status=${status}] [expected=${expected}]"
  if [ "$status" = "$expected" ]; then
    echo "[PASS] ${label}"
  else
    echo "[FAIL] ${label} — expected ${expected}, got ${status}" >&2
    FAILURES=$((FAILURES + 1))
  fi
  echo
}

if [ "$START_SERVER" -eq 1 ]; then
  if [ ! -f package.json ]; then
    echo "::error:: No package.json in $(pwd) — this script expects to be" >&2
    echo "run from the Mock Backend repo root (MBQuickDemoMockBackend03)." >&2
    echo "Pass --no-start and set BASE_URL if the server is already running" >&2
    echo "elsewhere (e.g. a hosted demo copy)." >&2
    exit 1
  fi
  # Fail fast if ANYTHING already answers at BASE_URL. Otherwise the
  # readiness probe below cannot tell "the server I just started came up"
  # from "something was already listening" — including a leftover child
  # from an earlier run of this very script — and the transcripts would be
  # captured against a stale server (possibly an older build) while the
  # script reported success.
  if server_responds; then
    echo "::error:: Something is already answering at ${BASE_URL} before this" >&2
    echo "script started a server. Refusing to run: transcripts captured" >&2
    echo "against it would not be evidence about THIS checkout. Stop that" >&2
    echo "process (e.g. 'lsof -ti tcp:\${PORT:-3000} | xargs kill'), or pass" >&2
    echo "--no-start if you deliberately want to verify the running one." >&2
    exit 1
  fi

  echo "Starting Mock Backend via 'npm start'…"
  # `set -m` gives the background job its own process group (gid == $!),
  # so cleanup can tear down `npm` AND the node child it spawns. Without
  # it, both share this script's group and only the wrapper gets signalled.
  set -m
  npm start &
  SERVER_PID=$!
  set +m

  echo "Waiting for ${BASE_URL} to accept connections…"
  ready=0
  for _ in $(seq 1 30); do
    if ! kill -0 "$SERVER_PID" 2>/dev/null; then
      echo "::error:: 'npm start' exited before ${BASE_URL} came up — see its" >&2
      echo "output above (missing dependencies? port already in use?)." >&2
      exit 1
    fi
    if server_responds; then
      ready=1
      break
    fi
    sleep 1
  done
  if [ "$ready" -ne 1 ]; then
    echo "::error:: Mock Backend never came up at ${BASE_URL}" >&2
    exit 1
  fi
  echo "Mock Backend is up (started by this run, pid/pgid ${SERVER_PID})."
fi

echo "=================================================================="
echo "Gate 2 — POST /api/login"
echo "=================================================================="

transcript "POST /api/login — 200 (valid demo credentials)" 200 \
  -X POST "${BASE_URL}/api/login" \
  -H 'Content-Type: application/json' \
  -d "{\"username\":\"${DEMO_USERNAME}\",\"password\":\"${DEMO_PASSWORD}\"}"

transcript "POST /api/login — 400 (missing password)" 400 \
  -X POST "${BASE_URL}/api/login" \
  -H 'Content-Type: application/json' \
  -d "{\"username\":\"${DEMO_USERNAME}\"}"

transcript "POST /api/login — 401 (wrong password)" 401 \
  -X POST "${BASE_URL}/api/login" \
  -H 'Content-Type: application/json' \
  -d "{\"username\":\"${DEMO_USERNAME}\",\"password\":\"wrong-password\"}"

echo "=================================================================="
echo "Gate 2 — GET /api/home"
echo "=================================================================="

# Capture a real token from the 200 login above for the 200 /api/home call.
TOKEN="$(curl -s -X POST "${BASE_URL}/api/login" \
  -H 'Content-Type: application/json' \
  -d "{\"username\":\"${DEMO_USERNAME}\",\"password\":\"${DEMO_PASSWORD}\"}" \
  | sed -n 's/.*"token"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"

if [ -z "$TOKEN" ]; then
  echo "::error:: Could not extract a token from /api/login — see the 200" >&2
  echo "transcript above for the raw response. The authenticated" >&2
  echo "GET /api/home case cannot be exercised, so this run FAILS." >&2
  CASES=$((CASES + 1))
  FAILURES=$((FAILURES + 1))
else
  transcript "GET /api/home — 200 (valid bearer token)" 200 \
    "${BASE_URL}/api/home" \
    -H "Authorization: Bearer ${TOKEN}"
fi

transcript "GET /api/home — 401 (missing Authorization header)" 401 \
  "${BASE_URL}/api/home"

transcript "GET /api/home — 401 (malformed/unknown bearer token)" 401 \
  "${BASE_URL}/api/home" \
  -H 'Authorization: Bearer not-a-real-token'

echo "=================================================================="
if [ "$FAILURES" -eq 0 ]; then
  echo "Gate 2 PASS — ${CASES}/${CASES} cases returned the status pinned by"
  echo "contracts/acme-mock-backend-home-v1.openapi.yaml."
  echo "=================================================================="
  exit 0
fi
echo "Gate 2 FAIL — ${FAILURES} of ${CASES} cases did not match the status"
echo "pinned by contracts/acme-mock-backend-home-v1.openapi.yaml. Search"
echo "the transcript above for '[FAIL]' to see which, expected vs. actual."
echo "=================================================================="
exit 1
