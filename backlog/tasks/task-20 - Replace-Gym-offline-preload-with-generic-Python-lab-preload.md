---
id: TASK-20
title: Replace Gym offline preload with generic Python lab preload
status: Done
assignee: []
created_date: '2026-12-21T08:57:59Z'
updated_date: '2026-12-21T12:11:21Z'
labels:
  - nix
  - docker
  - ci
milestone: m-1
dependencies: []
references:
  - fixtures/lab-observability/compose.yaml
  - vms/preload/default.nix
  - tools/preload/checkout/compose.yaml
  - tests/preload-spike.py
modified_files:
  - vms/preload/default.nix
  - vms/preload/service.nix
  - vms/preload/qemu.nix
  - vms/preload/load.sh
  - vms/preload/manifest.py
  - vms/flake.nix
  - vms/hyperv/system-image-preload.nix
  - vms/hyperv/make-vhdx.nix
  - vms/hyperv/README.md
  - vms/department.md
  - vms/README.md
  - vms/qemu/README.md
  - tests/preload-spike.py
  - tests/qemu-smoke.py
  - tools/preload/deploy.sh
  - tools/preload/checkout/compose.yaml
  - tools/preload/checkout/main.py
  - tools/preload/checkout/Dockerfile
  - tools/preload/checkout/Caddyfile
  - tools/preload/checkout/check_event.py
  - tools/preload/checkout/.dockerignore
  - .github/workflows/ci.yml
  - testing.md
type: feature
ordinal: 39000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The course migrated from Debugging Gym to lecture-polls, a generic Python project (Python functions, SQL storage, HTTP interface). The lab-vms offline preload is still Gym-shaped: vms/gym bundles Gym-specific stand-in images (gym-api, gym-frontend/esbuild, gym-verify, pgAdmin) and tools/gym is a fake Gym checkout, so it proves Gym assumptions rather than that a generic course Python project dependencies and services will be there when needed. Replace it with a generic Python lab preload: pinned postgres, Caddy, OpenObserve, pgAdmin (for SQL inspection) and Python 3.13 slim images plus a Nix-built Python app base with the course web dependencies, loaded and verified by a renamed user service, exercised offline by a generic project checkout (record to PostgreSQL, event to OpenObserve) instead of the Gym checkout. Supersedes the Gym naming in TASK-19 and TASK-9.1.1.3 CI wiring; historical Gym tasks TASK-17/TASK-18 stay as dated evidence.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 No living source, CI, test or doc reference to gym, Gym, Debugging Gym, gym-bundle, qemu-image-gym or hyperv-image-gym remains outside dated Backlog history
- [x] #2 packages.x86_64-linux.lab-bundle contains only generic pinned images (postgres, Caddy, OpenObserve, pgAdmin for SQL inspection, Python 3.13 slim) and a Nix-built lab-app base, each with a manifest image ID verified on load
- [x] #3 qemu-image-preload and hyperv-image-preload guests load the bundle into rootless Docker on first login, skip unchanged images on reboot, and the plain qemu-image and hyperv-image closures contain no preload bundle
- [x] #4 The offline generic project checkout builds with network none and pull never, serves a changed source on redeploy, retains its PostgreSQL row, and its record.created event is found in OpenObserve
- [x] #5 CI Test VM images builds qemu-x86_64-preload and hyperv-preload-x86_64 with the preload check steps renamed consistently, and the workflow YAML parses
- [x] #6 Living docs (testing.md, vms/README.md, vms/department.md, vms/hyperv/README.md, vms/qemu docs) name the preload variant and its image inventory once, with no stale Gym statements
- [x] #7 nix fmt, flake check --no-build --all-systems for vms, lychee offline, fixture unit tests and compose config validation pass, and checks not run are recorded explicitly
- [x] #8 Dated implementation notes explain decisions and tradeoffs including rejected alternatives, and every acceptance criterion is checked only with recorded validation evidence
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Rename vms/gym to vms/preload (lab-bundle, lab-images service), drop pgAdmin/esbuild/verify stand-ins, add pinned Python 3.13 slim pull and a lab-python Nix base with fastapi, uvicorn, psycopg and httpx; keep zstd level 10 and manifest ID prediction unchanged.
2. Rename flake packages qemu-image-gym/hyperv-image-gym/gym-bundle to qemu-image-preload/hyperv-image-preload/lab-bundle and vms/hyperv/system-image-gym.nix to system-image-preload.nix (baseName hyperv-preload-x86_64); plain images unchanged.
3. Replace tools/gym/checkout with a generic Python project stack (Caddy, FastAPI app on lab-python, PostgreSQL, OpenObserve) adapted from fixtures/lab-observability, and rewrite tests/gym-spike.py as tests/preload-spike.py that also asserts the OpenObserve record.created event; rename deploy script accordingly.
4. Rename CI matrix entries, steps and artifacts to preload names; update living docs in testing.md, vms/README.md, vms/department.md, vms/hyperv/README.md and any qemu docs that mention gym.
5. Validate: nix fmt, flake check --no-build --all-systems, lychee offline, ci.yml YAML parse, fixture unit tests and compose config, lab-bundle build with manifest check, and a bundled preload spike run on a fresh qemu-image-preload clone locally; record sizes/times and any check not run.
6. Append supersession notes to TASK-19 and TASK-9.1.1.3, then commit locally on the feature branch without pushing.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-21 handoff notes — work is implemented but UNCOMMITTED on branch feat/generic-python-preload in lab-vms (renames staged via git mv, content edits unstaged on top; review with git status and git add -A before committing). Another session should continue from here; do not restart the investigation.

What landed. (1) vms/gym renamed to vms/preload: lab-bundle derivation with six pinned linux/amd64 images — postgres:17.6, caddy:2.10.2, openobserve:v1.2.0, pgadmin4:9.10 (kept per maintainer: needed for SQL inspection), python:3.13.9-slim-bookworm (digest b685a4fa... taken from fixtures/lab-observability/app/Dockerfile; Nix hash sha256-NLYgVbLoeJ//orSC4Hpe63PYiqrXD/Op/9yfqI8lL1g= obtained from the fixed-output mismatch error), plus Nix-built lab-app:1 (python313 with fastapi/uvicorn/psycopg/httpx from pinned nixpkgs: fastapi 0.141.1, uvicorn 0.51.0, psycopg 3.3.6, httpx 0.28.1). Gym stand-ins dropped: esbuild frontend, verify image, Gym checkout. zstd level 10 and manifest.py ID prediction unchanged. (2) User service renamed gym-images to lab-images. (3) Flake packages renamed: lab-bundle, qemu-image-preload, hyperv-image-preload; vms/hyperv/system-image-gym.nix renamed to system-image-preload.nix with baseName hyperv-preload-x86_64. New vms/preload/qemu.nix sets image.baseName to qemu-x86_64-preload via mkForce — fixes a latent bug in the old qemu-image-gym wiring, which never set baseName, so its file would have been qemu-x86_64.qcow2 while CI expects file = artifact name qemu-x86_64-gym.qcow2 (TASK-19 AC#1 was still unchecked and the hosted run was never dispatched, so CI would have failed on the missing file). (4) tools/gym replaced by tools/preload: generic checkout adapted from fixtures/lab-observability (Caddy, FastAPI app FROM lab-app:1 recording to PostgreSQL and delivering record.created to OpenObserve, pgAdmin on 8081), deploy.sh checks dependency imports, /api revision, pgAdmin ping, OpenObserve health and event search via check_event.py (stdlib only), retains first PostgreSQL row across redeploy. (5) tests/gym-spike.py renamed to tests/preload-spike.py with exact expected tag set, lab-images unit, guest dir project. (6) CI matrix entries, steps and artifacts renamed to qemu-x86_64-preload and hyperv-preload-x86_64. (7) Living docs updated: testing.md (new Measure offline lab image loading section with six-image inventory), vms/README.md (both tables, plus previously missing qemu preload rows), vms/department.md, vms/hyperv/README.md. No gym reference remains outside backlog history (grep excluding backlog/.scratch/.local/.venv/__pycache__ is clean).

Decisions and alternatives rejected. Generic names (preload/lab-*) over keeping gym names as aliases: the course migrated to lecture-polls, so Gym naming in living source misleads; pre-release repo, no external consumers of package names. pgAdmin retained over dropping it: maintainer confirmed it is needed; it is generic SQL inspection, not Gym-specific. Nix-built lab-app base retained over only pulling python slim: a pulled base alone cannot build offline because uv sync needs PyPI; the Nix base (pinned nixpkgs versions, documented as course-standard stack) makes network-none builds work, while uv-locked project builds online still use the pulled python slim. Tradeoff recorded: lab-app dependency versions differ from the fixture uv.lock (fastapi 0.115.6); the fixture lock remains authoritative online. x86_64-only preload retained: ARM64 guests use the online pull path already proven by the observability integration check; extending the bundle to aarch64 is follow-up work. Closure proof by config eval over derivation walking: walking derivations with nix derivation show per derivation timed out at 600s (thousands of subprocesses, killed); instead eval showed plain qemu user services without lab-images and preload qemu config with lab-images and baseName qemu-x86_64-preload.

Validation evidence (this host: 8 threads, 31 GiB RAM, /dev/kvm accessible to host user). nix fmt at lab-vms root: formatted 18 files, 5 changed, clean after. Flake check pass: nix flake check --no-build --all-systems path:./vms evaluates lab-bundle, qemu-image-preload, hyperv-image-preload. ci.yml YAML parses (ruby YAML): artifacts are qemu-x86_64, qemu-x86_64-preload, hyperv-x86_64, hyperv-preload-x86_64, qemu-aarch64, unkernel-aarch64. bash -n on deploy.sh and load.sh pass; py_compile on preload-spike.py, main.py, check_event.py pass. lychee offline: 136 successful, 0 errors. Fixture compose config and preload checkout compose config both validate with docker compose config --quiet. Fixture unit tests pass via nix develop path:./fixtures/lab-observability (uv lock --check + 4 unittest tests OK). Lab-bundle build: six .tar.zst archives totalling 547613080 bytes (app 84940095, caddy 19871366, openobserve 142478571, pgadmin 138506847, postgres 127094521, python 34721680); manifest tags exactly docker.io/dpage/pgadmin4:9.10, docker.io/library/caddy:2.10.2, docker.io/library/postgres:17.6, docker.io/library/python:3.13.9-slim-bookworm, lab-app:1, public.ecr.aws/zinclabs/openobserve:v1.2.0. qemu-image-preload build: 9m18s wall, output qemu-x86_64-preload.qcow2, 2297692160 bytes, retained at .scratch/preload/preloaded; slow because first build of the variant in this store and the Nix sandbox builder VM falls back to TCG (see KVM note below). Bundled spike partial pass (trial .scratch/preload-96hv9zs4, log .scratch/preload/spike.log): Initial images: 0, Verified loaded for all six archives with manifest-matching IDs, images ready 169.8s, initial Used 9428324352 bytes, Avail 10185809920, Docker root 4093157376, overlay allocated 4257857536. First deployment then FAILED in deploy.sh at docker compose build --pull never with: no such service: never (build --pull is boolean in Compose; never is parsed as a service name). Fix: use plain docker compose build (build.network none and FROM lab-app:1 already give the offline guarantee). After fixing, rerun: python3 -Bu tests/preload-spike.py .scratch/preload/preloaded/qemu-x86_64-preload.qcow2 /tmp/opencode/lab-bundle-test --bundled (lab-bundle-test symlink may be stale; rebuild path:./vms#lab-bundle to be safe). Use a fresh trial; the failed trial disk is disposable.

KVM permission note. Host user is in group kvm with ACL rw on /dev/kvm, so guest QEMU/KVM works directly. Nix sandbox builders nixbld1..32 are NOT in kvm group, so make-disk-image builder VM falls back to TCG (the 9m18s build). Maintainer chose to run the grant themselves: for u in $(getent passwd | grep ^nixbld | cut -d: -f1); do sudo usermod -aG kvm "$u"; done (agent sudo is password-required and non-interactive). Confirm with getent group kvm before rebuilding images; expect a large build-time reduction. No daemon restart is expected to be needed.

Not run, explicitly. Hyperv-image-preload full build and converted spike (flake eval only). Hosted Test VM images workflow (needs push/dispatch authorization; AC#5 covers YAML wiring proven locally). Desktop VS Code editor check on the preload variant (CI generic steps will cover it on the qemu-x86_64-preload entry once dispatched). ARM64 preload (out of scope, online pull path). Reboot-skip phase of the spike (blocked by the deploy.sh failure above). Plain qemu-image and hyperv-image full builds with new flake (eval and dry-run closure only; plain images gain no lab-images service per eval).

Next steps for the continuing session. 1) Fix deploy.sh build line, rerun nix fmt if needed. 2) Check KVM grant state; rebuild lab-bundle if in doubt. 3) Rerun bundled preload spike to completion (both deployments, OpenObserve event, reboot skip). 4) Optionally build hyperv-image-preload and run the converted spike. 5) Append final dated notes with spike numbers, check ACs only with evidence, then read task-finalization guide. 6) Commit locally on feat/generic-python-preload with conventional subject feat(lab): ... and detailed body plus Harness/Model trailers; do not push. Parent course repo lab-vms submodule pointer is untouched by this work; bump it only with maintainer direction.

2026-12-21 continuation — KVM grant done by maintainer (all nixbld1..32 added to group kvm); three further implementation bugs found and fixed with host reproductions; Hyper-V variant built and spike-proven; AC2/AC9 reconciled.

KVM. getent group kvm now lists nixbld1..32 (id nixbld1: groups nixbld,kvm). The earlier TCG fallback was the sandbox builders lacking /dev/kvm access; system-features already advertised kvm. hyperv-image-preload then built under the daemon (previously eval-only).

Bug 1 (build --pull): tools/preload/deploy.sh used `docker compose build --pull never`; build --pull is boolean, so Compose parsed `never` as a service name and the first deployment failed (earlier guest trial and host repro). Fixed to plain `docker compose build`; the offline guarantee comes from build.network: none plus FROM lab-app:1, and `up --pull never` (valid there) is unchanged.

Bug 2 (pgAdmin email): the generated .env reused the OpenObserve address student@lab.invalid as PGADMIN_DEFAULT_EMAIL; pgAdmin 9.10 rejects reserved special-use domains and restart-looped (host logs: does not appear to be a valid email address; the part after the @-sign is a special-use or reserved name), wedging the deploy ping loop before any record was created. Fixed by generating student@example.org for the shared variable; validated standalone against the pinned pgadmin image and in both full host deployments. The .invalid identities elsewhere (git smoke commits, compose-config validation only) never reach pgAdmin and are unchanged.

Bug 3 (exec stdin): both `docker compose exec -T` lines consumed the script stdin. The spike feeds deploy.sh via bash -s over SSH, so everything after the dependency-import exec silently never ran (host repro: exit 0, no record created, log ends at the import line; a minimal stdin repro confirmed compose exec slurps the pipe). Fixed with </dev/null on both exec lines (app import check and postgres row check). Rejected alternative: rewriting the spike to materialise deploy.sh in the guest — fixing the script keeps it robust under both invocation styles for a two-token change.

Other fixes: removed a stray TODO comment in vms/preload/default.nix (lab-bundle output path unchanged, verified by rebuild to the same store path); added the missing preload-variant sentence to the vms/qemu/README.md build step (AC6); added --cpus (default 4, CI behaviour unchanged) to tests/qemu-smoke.py and tests/preload-spike.py. The Hyper-V spike below ran at 2 vCPUs at maintainer request, so its timings are conditioned on 2 vCPUs / 4 GiB and are not comparable with the 4-vCPU QEMU run. AC2/AC9 reconciliation: AC9 (pgAdmin retained per maintainer) contradicted AC2 and the description; AC2 now includes pgAdmin and the lab-app name, the duplicate AC9 is removed, and the description lists pgAdmin for SQL inspection.

Validation (2026-12-21, this 8-thread host). Host Docker: loaded all six bundle images, ran both deployments via stdin exactly as the spike does — records 1 and 2 created, record.created found in OpenObserve for both, pgAdmin ping OK, first row retained after the redeploy serving second. Bundled QEMU spike (trial .scratch/preload-t8sgf7uq, 4 vCPUs): Initial images 0, all six Verified loaded with manifest-matching IDs, images ready 112.6 s, first deployment 59.1 s, second 52.6 s (changed source served, PostgreSQL row retained, OpenObserve events found), reboot six Verified unchanged ready 32.8 s, exit 0. Hyper-V preload build (first build of the variant): exit 0 in 631 s, hyperv-preload-x86_64.vhdx 5108662272 bytes, qemu-img check clean, tests/check_gpt.py PASS. Converted-VHDX bundled spike (trial .scratch/preload-adke2dnj, 2 vCPUs): Initial images 0, six Verified loaded, images ready 405.3 s, first deployment 82.5 s, second 50.5 s, reboot six Verified unchanged ready 24.3 s, exit 0. Plain-closure eval: nixosConfigurations.qemu and .hyperv user services contain no lab-images, and only vms/flake.nix (qemu extraModules) and vms/hyperv/system-image-preload.nix import the preload service. Checks: nix fmt clean, flake check --no-build --all-systems pass, lychee --offline 0 errors, fixture unit tests 4 OK (uv lock --check plus unittest), compose config validates for fixture and preload checkout, bash -n and py_compile pass, ci.yml parses with preload matrix packages/artifacts, grep for gym outside backlog/.scratch/.git is clean.

Not run, explicitly: hosted Test VM images workflow (needs push/dispatch authorization — AC5 stays unchecked; local builds of both packages and the YAML wiring are proven, the hosted run is not), real Hyper-V Gen2 boot (converted QCOW2 spike only, as documented), desktop VS Code editor check on the preload variant (CI generic steps will cover it once dispatched), ARM64 preload (out of scope, online pull path). Task stays In Progress until the hosted run is authorised and green. Work committed locally on feat/generic-python-preload without pushing; parent submodule pointer untouched.

2026-12-21 hosted CI completion — maintainer authorised workflow_dispatch on feat/generic-python-preload (dd4dab9, already pushed to origin). Run 50788012795 (2026-12-21T11:13:12Z to 12:09:42Z) completed success with all seven jobs green: Check lab source; qemu-x86_64; qemu-x86_64-preload (11:15:24Z to 11:33:08Z — Build and check disk image, desktop Remote-SSH against the guest, Compose data/rebuild, and 'Check offline lab preload in the bundled guest' all success, which also covers the previously unrun desktop editor check on the preload variant); hyperv-x86_64; hyperv-preload-x86_64 (11:15:24Z to 11:27:50Z — 'Check offline lab preload in the bundled Hyper-V guest' and the converted-VHDX boot-under-QEMU/OVMF step success); qemu-aarch64; unkernel-aarch64. This is the hosted evidence for AC #5, replacing the earlier local-only proof; no failed steps in the run. Non-failing annotation on the hyperv-x86_64 and qemu-x86_64 jobs: artifact retention capped at 60 days by repository settings although the workflow requests 90 — no check impact. Still explicitly not run: a real Hyper-V Gen2 boot (the hosted and local proofs convert the VHDX to QCOW2, as documented in the workflow and testing.md) and ARM64 preload (out of scope; ARM guests use the online pull path). Parent course-repo submodule pointer untouched, per earlier direction.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Replaced the Gym-shaped offline preload with a generic Python lab preload (six pinned images plus Nix-built lab-app:1) on feat/generic-python-preload (dd4dab9). Fixed three deployment-blocking bugs found by host reproduction (compose build --pull never, pgAdmin reserved-domain email, compose exec stdin slurp under bash -s), removed a stray TODO comment, reconciled contradictory AC2/AC9 on pgAdmin, added the missing vms/qemu doc mention and a default-4 --cpus option. Proven locally (host deployments, bundled QEMU spike at 4 vCPU, Hyper-V preload build plus converted spike at 2 vCPU, fmt/flake-eval/lychee/fixture tests/compose/YAML checks) and hosted: Test VM images run 50788012795 on dd4dab9 completed success 2026-12-21 with all seven jobs green, including both preload guest checks and the desktop Remote-SSH check on qemu-x86_64-preload, satisfying AC #5. Remaining by design: real Hyper-V Gen2 boot (converted-QCOW2 proof only) and ARM64 preload (online pull path). Parent submodule pointer untouched.
<!-- SECTION:FINAL_SUMMARY:END -->
