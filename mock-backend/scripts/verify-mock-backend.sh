#!/usr/bin/env bash
# verify-mock-backend.sh — Gate 2 contract verification for the Acme Bank
# Mock Backend (MBQuickDemoMockBackend03): starts the service, then curls
# both published endpoints for every response case the contract defines,
# printing full request/response transcripts.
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
# Re-runnable/idempotent: this script does not mutate any persistent state
# (the Mock Backend has no database, per docs/bootstrap.md), so running it
# repeatedly against the same instance always produces the same transcript
# shape; each run starts its own server process (unless --no-start) and
# stops it again on exit.

set -uo pipefail

BASE_URL="${BASE_URL:-http://localhost:3000}"
DEMO_USERNAME="${DEMO_USERNAME:-bankuser.one@acmebank.com}"
DEMO_PASSWORD="${DEMO_PASSWORD:-Password123}"
START_SERVER=1
SERVER_PID=""

for arg in "$@"; do
  case "$arg" in
    --no-start) START_SERVER=0 ;;
    *) echo "Unknown argument: $arg" >&2; exit 2 ;;
  esac
done

cleanup() {
  if [ -n "$SERVER_PID" ]; then
    echo
    echo "Stopping Mock Backend (pid $SERVER_PID)…"
    kill "$SERVER_PID" 2>/dev/null || true
    wait "$SERVER_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT

transcript() {
  # $1 = label, remaining = curl args. Prints a clearly delimited
  # request/response transcript block to stdout.
  local label="$1"
  shift
  echo "----------------------------------------------------------------"
  echo "## ${label}"
  echo "\$ curl $*"
  echo
  # -i prints response headers + body; -s silences the progress meter;
  # -w appends a trailing HTTP status line so the transcript is
  # unambiguous even if the body is empty.
  curl -s -i "$@" -w '\n[http_status=%{http_code}]\n'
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
  echo "Starting Mock Backend via 'npm start'…"
  npm start &
  SERVER_PID=$!

  echo "Waiting for ${BASE_URL} to accept connections…"
  ready=0
  for _ in $(seq 1 30); do
    if curl -s -o /dev/null "${BASE_URL}/api/home" -H 'Authorization: Bearer probe'; then
      ready=1
      break
    fi
    sleep 1
  done
  if [ "$ready" -ne 1 ]; then
    echo "::error:: Mock Backend never came up at ${BASE_URL}" >&2
    exit 1
  fi
  echo "Mock Backend is up."
fi

echo "=================================================================="
echo "Gate 2 — POST /api/login"
echo "=================================================================="

transcript "POST /api/login — 200 (valid demo credentials)" \
  -X POST "${BASE_URL}/api/login" \
  -H 'Content-Type: application/json' \
  -d "{\"username\":\"${DEMO_USERNAME}\",\"password\":\"${DEMO_PASSWORD}\"}"

transcript "POST /api/login — 400 (missing password)" \
  -X POST "${BASE_URL}/api/login" \
  -H 'Content-Type: application/json' \
  -d "{\"username\":\"${DEMO_USERNAME}\"}"

transcript "POST /api/login — 401 (wrong password)" \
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
  echo "transcript above for the raw response." >&2
else
  transcript "GET /api/home — 200 (valid bearer token)" \
    "${BASE_URL}/api/home" \
    -H "Authorization: Bearer ${TOKEN}"
fi

transcript "GET /api/home — 401 (missing Authorization header)" \
  "${BASE_URL}/api/home"

transcript "GET /api/home — 401 (malformed/unknown bearer token)" \
  "${BASE_URL}/api/home" \
  -H 'Authorization: Bearer not-a-real-token'

echo "=================================================================="
echo "Gate 2 transcripts complete. Compare each [http_status=…] line and"
echo "response body above against contracts/acme-mock-backend-home-v1.openapi.yaml."
echo "=================================================================="
