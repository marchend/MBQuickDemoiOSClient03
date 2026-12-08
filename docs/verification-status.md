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
pinned to that published contract
(`contracts/acme-bff-login-v1.openapi.yaml`, compiled from
`Generated/acme-bff-login-v1/`), not to a hypothetical or hand-written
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

**Consequence:** the story stays open on §7. The "(implemented)" markers in
CLAUDE.md / AGENT.md mean "the code path exists and is unit-tested", never
"verified end-to-end against the live backend".
