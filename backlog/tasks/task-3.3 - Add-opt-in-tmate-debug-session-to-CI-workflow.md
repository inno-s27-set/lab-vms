---
id: TASK-3.3
title: Add opt-in tmate debug session to CI workflow
status: In Progress
assignee: []
created_date: '2026-12-11 12:26'
updated_date: '2026-12-11 12:29'
labels:
  - ci
milestone: m-1
dependencies: []
references:
  - .github/workflows/ci.yml
  - 'https://github.com/mxschmitt/action-tmate'
parent_task_id: TASK-3
ordinal: 29000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
When a hosted CI job fails, maintainers currently only get step logs and uploaded diagnostic artifacts (TASK-3.1 editor-probe case showed whole failure classes stay invisible). Add mxschmitt/action-tmate as the last step of both the source and build jobs so a manually dispatched run can open an interactive tmate session on the runner even after a failed step. The upstream hosted tmate servers (ssh.tmate.io) were shut down in July 2025, so the action default endpoint does not connect today; the server host/port/fingerprints therefore come from repository variables (TMATE_SERVER_HOST, TMATE_SERVER_PORT, TMATE_SERVER_RSA_FINGERPRINT, TMATE_SERVER_ED25519_FINGERPRINT), empty meaning the upstream default. A configured server must be reachable from the GitHub-hosted runner and from the maintainer (public IP/hostname, a tunnel endpoint, or a tailnet address the runner has joined); a browser-hosted Unkernel guest on GitHub Pages cannot relay because Pages serves static files and the browser guest has no inbound connections except tailnet peers (pithings/unkernel Known limits).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 workflow_dispatch exposes a boolean debug_tmate input defaulting to false, and pull_request/release runs never start the tmate step
- [x] #2 The tmate step is the last step of both the source and build jobs, pinned by full commit SHA with version comment like the other actions, runs even when an earlier step failed (always()), and is bounded by a step timeout
- [x] #3 Server host, port and RSA/Ed25519 fingerprints are wired from TMATE_SERVER_* repository variables; unset variables reproduce the upstream default behaviour (empty inputs are skipped by the action)
- [ ] #4 A live session is proven by a pushed workflow_dispatch run with debug_tmate=true against a configured reachable server; until then this criterion stays unchecked and the notes say so explicitly
- [x] #5 YAML parses, actionlint passes if available, nix fmt reports no changes, and python3 tests/check_docs.py passes
- [x] #6 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Add debug_tmate boolean input (default false) to workflow_dispatch in .github/workflows/ci.yml. 2. Add pinned mxschmitt/action-tmate@35b54afac29c97fb54faba5b513f8fbd1882f113 (v3.24) as the last step of source and build, gated on always() && workflow_dispatch && inputs.debug_tmate, timeout-minutes 30, server inputs from TMATE_SERVER_* vars. 3. Document manual debug runs in testing.md (Qualify the GitHub Actions runners). 4. Validate: YAML parse, actionlint if available, nix fmt, check_docs.py. 5. Record dated notes (incl. rejected Pages/Unkernel-browser relay and dead hosted default; live session NOT run), commit locally, no push.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-11 Moscow: opt-in tmate debug session added to .github/workflows/ci.yml (TASK-3.3). Decisions: (1) Both jobs get the step last, not only build - the build matrix needs the source job, so a build-only step could never help inspect the source failures that block everything downstream; each matrix leg opens its own session (up to five sessions per manual run). (2) Gating is `always() && github.event_name == 'workflow_dispatch' && inputs.debug_tmate`, so it runs after a failed step, only on manual dispatch, and never on pull_request or release runs; `inputs.debug_tmate` is a boolean dispatch input defaulting to false. (3) Step timeout 30 minutes bounds an idle session; the existing job timeouts (15 min source, 150 min build) still cap it further. (4) Pinned by full SHA `35b54afac29c97fb54faba5b513f8fbd1882f113 # v3.24`, resolved with git ls-remote (v3.24 is the newest v3.x tag), matching the workflow's existing pin style. (5) Server host/port/RSA+Ed25519 fingerprints come from TMATE_SERVER_* repository variables; at the pinned SHA the action skips empty server inputs (verified in its lib/index.js), so unset variables reproduce the upstream default. (6) No limit-access-to-actor override: the action default auto restricts the session to the dispatching actor's GitHub public SSH keys when present and warns instead when absent; forcing true would hard-fail sessions for keyless actors. Workflow permissions stay contents:read. Alternatives rejected: default ssh.tmate.io only (upstream shut the hosted servers in July 2025, tracked in tmate-io/tmate#336, so it cannot connect today); hosting the relay in a browser Unkernel guest on GitHub Pages (Pages is static files only, each browser boots its own isolated guest, and upstream Unkernel known limits state no inbound network connections except tailnet peers and the host vsock bridge - the runner cannot use a browser's bridge); a Node Unkernel guest on a maintainer host as relay via --forward (the forward terminates in that host process, so exposing it needs a public IP/port-forward on that host anyway, plus machine uptime - running tmate-ssh-server directly there is strictly simpler); a runner-local server with a dynamic TCP tunnel such as bore (dynamic port and per-run host keys need extra plumbing and a third-party relay in the path; deferred); joining a tailnet from the runner now (needs an auth-key secret, ACLs, and a join step - deferred until a server exists; the vars already accept a MagicDNS name or 100.x address once such a step exists). The maintainer will provide a tmate server later; no workflow edit is needed then, only the four repository variables. Validation on this tree 2026-12-11: Ruby YAML parse plus structural assertions pass (boolean input default false; Setup tmate session is the last step of both jobs with the pinned SHA, always()+workflow_dispatch+input condition, 30 minute timeout, and exactly the four TMATE_SERVER_* vars); actionlint 1.7.12 from the pinned nixpkgs shell reports only the two pre-existing SC2016 infos in the untouched build script (line 135 on HEAD, line 157 after the added lines) and no new findings; nix fmt changed testing.md's new table on the first pass and reports 0 changed on the second; python3 tests/check_docs.py passes. testing.md gained a Debug a manual run with tmate subsection under Qualify the GitHub Actions runners. NOT run: no hosted run (push needs new authorization) and no live tmate session (no server configured yet), so AC #4 stays unchecked and this task stays In Progress until a pushed dispatch run with debug_tmate=true connects to the configured server.
<!-- SECTION:NOTES:END -->
