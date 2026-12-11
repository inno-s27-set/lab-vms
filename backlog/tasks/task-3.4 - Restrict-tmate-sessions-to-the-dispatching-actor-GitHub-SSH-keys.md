---
id: TASK-3.4
title: Restrict tmate sessions to the dispatching actor GitHub SSH keys
status: In Progress
assignee:
  - '@lead'
created_date: '2026-12-11 13:34'
updated_date: '2026-12-11 13:36'
labels:
  - ci
milestone: m-1
dependencies: []
references:
  - testing.md#debug-a-manual-run-with-tmate
  - >-
    https://github.com/inno-s27-set/lab-vms/actions/runs/48790820156/job/150003117668
parent_task_id: TASK-3
type: docs
ordinal: 32000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Run 48790820156 repeated the warning "No public SSH keys found for deemp; continuing without them even if it is less secure". That key is not the tmate server host key: the pinned action (limit-access-to-actor auto) fetches every public SSH key registered on the dispatching actor GitHub profile and restricts the session to the matching private keys, and with none registered the session is unrestricted to anyone who copies the connection string from the log. Document the actor-key versus server host-key distinction and the fix in testing.md, link it from the README maintainer table, and restate the remaining risk left in TASK-3.3 final summary. The maintainer must choose or create a suitable personal keypair and register only the public half on the GitHub account; no private key is recorded anywhere.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 testing.md tmate section distinguishes the dispatching actor GitHub public SSH keys (session authorization) from the tmate server RSA/Ed25519 host keys (server identity, TMATE_SERVER_* variables), states the auto behaviour (all profile keys authorized; none registered means unrestricted with the warning), and links GitHub SSH-key documentation
- [x] #2 testing.md gives maintainer steps to register a suitable public key on the dispatching GitHub account and verify it (gh api users/<actor>/keys returns at least one), warns that only the public half goes to GitHub and the private half stays on the joining machine, and keeps the treat-the-log-as-sensitive warning until then
- [x] #3 README maintainer table links directly to the testing.md tmate section so the procedure is findable outside the CI runbook
- [ ] #4 A later manual dispatch with debug_tmate=true proves a restricted session (no No public SSH keys warning; server log records access restricted); this stays unchecked until the maintainer registers a key and triggers that run
- [x] #5 nix fmt reports no changes and python3 tests/check_docs.py passes
- [x] #6 Dated implementation notes explain decisions and tradeoffs and record what was not run (key registration and restricted-session proof) instead of inferring success
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Verify the warning source in run 48790820156 job 150003117668 logs and in pinned mxschmitt/action-tmate v3.24 lib (limit-access-to-actor auto, listPublicKeysForUser(actor), authorized_keys). 2. Expand testing.md Debug a manual run with tmate: actor key vs server host key vs session token, auto behaviour, registration and verification steps, cautions. 3. Link the section from README maintainer table. 4. Validate with nix fmt and python3 tests/check_docs.py. 5. Record dated notes (key registration and restricted live session NOT done; AC #4 stays unchecked), commit locally, no push.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-11 Moscow: documented the tmate SSH-key warning and created this follow-up from the remaining risk in TASK-3.3 final summary. Evidence for the distinction: run 48790820156 job 150003117668 (Setup tmate session, 13:20:35Z onward) repeats "No public SSH keys found for deemp; continuing without them even if it is less secure (please consider adding an SSH key, see https://docs.github.com/en/authentication/connecting-to-github-with-ssh/adding-a-new-ssh-key-to-your-github-account)"; the same step resolved TMATE_SERVER_HOST/PORT and both RSA/Ed25519 fingerprints and the maintainer joined, so the server host keys were already working. The pinned action at 35b54afac29c97fb54faba5b513f8fbd1882f113 (v3.24) was inspected directly: limit-access-to-actor defaults to auto, listPublicKeysForUser(actor) calls GET /users/{username}/keys, every returned key is written to the runner authorized_keys and passed to tmate with -a, and zero keys under auto only warns and continues unrestricted (under true it would hard-fail, the rejected option already weighed in TASK-3.3). Authenticated check today: gh api users/deemp/keys returns length 0, and gh variable list shows the four TMATE_SERVER_* variables with the recorded host, port 2200, and fingerprints. Decisions: (1) extend the existing testing.md Debug a manual run with tmate section with a Restrict who can join subsection and a three-row credential table (actor keypair = session authorization, server RSA/Ed25519 host keys = server identity via TMATE_SERVER_* fingerprints, connection string = session name/bearer when unrestricted) instead of a new standalone doc, which would split one maintainer procedure away from the CI qualification runbook and duplicate the server details; (2) link that anchor from the README maintainer table so it is findable without opening testing.md cold; (3) recommend a dedicated personal keypair whose public half is registered on the dispatching account, because all profile keys are authorized equally and a registered key also authenticates to GitHub as that actor over SSH, so service/autochecker/server-admin keys should not be reused for it, while an existing suitable personal .pub may be registered instead of generating a new pair; (4) leave the workflow on auto for now, since forcing true today would fail every manual debug dispatch by the keyless account until the key is registered. NOT run: no key was added to the deemp GitHub account (choosing or creating that credential is the maintainer action; several unrelated local service keys exist and none was picked, and registration is an external account change), and no restricted debug_tmate dispatch proof was run, so AC #4 stays unchecked and this task stays In Progress. Validation on this tree: python3 tests/check_docs.py passes; nix fmt changed README.md and testing.md on its first pass and reports 0 changed on reruns (the first attempt hit the sandbox read-only home cache, so reruns used XDG_CACHE_HOME under .scratch/). No session token from the terminated 2026-12-11 run is recorded here.
<!-- SECTION:NOTES:END -->
