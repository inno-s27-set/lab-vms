---
id: TASK-17
title: >-
  Measure the cost of preloading Debugging Gym images with Nix for offline
  Compose
status: Done
assignee:
  - '@codex'
created_date: '2026-12-18T12:22:44Z'
updated_date: '2026-12-18T14:50:23Z'
labels:
  - nix
  - docker
milestone: m-1
dependencies: []
references:
  - vms/flake.nix
  - fixtures/lab-observability/compose.yaml
  - ../debugging-gym/docs/architecture/adr/ADR-003.md
modified_files:
  - testing.md
  - vms/flake.nix
  - vms/qemu/default.nix
  - vms/gym/default.nix
  - vms/gym/load.sh
  - vms/gym/manifest.py
  - vms/gym/service.nix
  - tests/gym-spike.py
  - tools/gym/deploy.sh
  - tools/gym/checkout/.dockerignore
  - tools/gym/checkout/Caddyfile
  - tools/gym/checkout/Dockerfile
  - tools/gym/checkout/compose.yaml
  - tools/gym/checkout/main.py
  - tools/gym/checkout/main.ts
  - tools/gym/checkout/web.Dockerfile
type: spike
ordinal: 35000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The Gym assumes students can rebuild a checkout offline after cloning. Bundling fixed images and build inputs avoids classroom registry traffic but may leave both Nix archives and unpacked Docker layers on disk. The pinned AMD64 fixture images for PostgreSQL, Caddy and OpenObserve alone measured 397,118,574 bytes via docker save piped to gzip -1. That excludes the rest of the stack and does not measure VM growth. Test this assumption with an opt-in experiment before changing release defaults.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Maintainers can build a pinned Nix bundle independently of the VM for PostgreSQL, pgAdmin, OpenObserve, Caddy, representative FastAPI and frontend build dependencies, and the verification runtime. Record versions, architectures and any stand-ins.
- [x] #2 On a fresh QEMU x86-64 guest with an empty Docker store, a NixOS service loads and verifies the expected images in the student rootless daemon. Reboot skips unchanged images.
- [x] #3 With registry and package access blocked, Compose builds and starts the staged checkout, then serves an observable source change after a rebuild while retaining database data.
- [x] #4 Compare matched baseline and bundled guests for compressed VM size, archive and Docker storage, time to SSH and Compose readiness, disk growth after redeployment and remaining free space.
- [x] #5 Dated notes give reproduction commands, results and a recommendation on bundling versus Harbor pulls. Identify untested targets and how ARM64 and system Docker affect applicability.
- [x] #6 Implementation notes explain the main decisions and tradeoffs, including alternatives rejected, with dated validation evidence; checks not run are recorded explicitly
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Pin AMD64 image IDs and reproducible build inputs for an isolated representative checkout. Build the archive bundle separately.
2. Add an opt-in QEMU variant with a rootless user service and verify image identity and reboot behavior.
3. Run matched fresh clones with restricted networking, exercise offline redeployment and persistence, and record costs, limitations and recommendation.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-18 — Standalone build and method. From lab-vms run nix build path:./vms#gym-bundle -o .scratch/task17/bundle and wc -c .scratch/task17/bundle/*.tar.gz. Manifest generation checked linux/amd64 and hashed the original image configs. Compressed bytes by image: PostgreSQL 17.6 174401600, pgAdmin 9.10 200178526, OpenObserve v1.2.0 198394280, Caddy 2.10.2 24295460, API 98607494, frontend 18657879, verification 92399168. Total 806934407 bytes. Registry digests plus dockerTools.pullImage output hashes fix the four services. Locked Nixpkgs supplies Python 3.13.18, FastAPI 0.141.1, Uvicorn 0.51.0 and esbuild 0.27.2. Minimal API and TypeScript builds and Python unittest import stand in for the unreleased Gym, frontend dependency graph and worker. The archives omit student code and credentials. The opt-in service compares config IDs because docker load need not restore registry digests. Streaming identical archives into the control avoids a second guest copy and isolates storage from registry variability. This is not a Harbor speed test. See testing.md, Measure offline Gym image loading on x86-64. Initial all-systems flake evaluation, Compose rendering, nix fmt and offline Lychee passed.

2026-12-18 continuation (manifest ID fix verified). Root cause of the preflight failure: the bundle in .scratch/task17/bundle was built at 15:46 with an earlier vms/gym/manifest.py; manifest.py was corrected at 15:53 but the bundle was never rebuilt, so its manifest predicted containerd image IDs that docker load does not produce. The current manifest.py logic (schemaVersion 2, docker distribution media types, uncompressed layer digests taken from rootfs.diff_ids, Go-compact JSON field order) reproduces all seven actual .Id values captured from the retained preflight guest (.scratch/task17/inspect.log): gym-api c99418b7, gym-frontend 3711c31e, gym-verify e1f75556, caddy df17219f, postgres 9a5c414b, pgadmin 32d77b64, openobserve c76cfd65. Archives themselves were unchanged and correct. Next steps: rebuild gym-bundle and qemu-image-gym with the fixed manifest, then run the control (streamed) and bundled gym-spike guests and record dated measurements. The control image does not include the gym service and is unaffected by the manifest.py change.

2026-12-18 continuation resumed. Verified .scratch/task17/bundle-fixed (built after the manifest fix) matches the captured guest image IDs in the previous note, and its seven archives total 806934407 bytes. The qemu-image-gym rebuild started at 16:58 local was interrupted with an empty log, so no bundled guest run exists yet with the fixed manifest. Next: rebuild qemu-image (control) and qemu-image-gym with the fixed bundle, then run tests/gym-spike.py for the streamed control and the bundled guest and record dated measurements. Host conditions at resume: 8 threads, /dev/kvm present, 29 GiB free on the workspace filesystem.

2026-12-18 — Matched control vs bundled measurements (completion). Rebuilt with the fixed manifest: `nix build path:./vms#qemu-image -o .scratch/task17/control` (1,749,876,736 bytes, `qemu-img check` clean) and `nix build path:./vms#qemu-image-gym -o .scratch/task17/preloaded` (2,555,772,928 bytes; +805,896,192 bytes, +46.1%), reusing bundle-fixed (806,934,407 bytes total). Ran `python3 tests/gym-spike.py .scratch/task17/control/qemu-x86_64.qcow2 .scratch/task17/bundle-fixed` (trial `.scratch/gym-s5x8b3ml`, log `.scratch/task17/spike-control.log`) and the same command against the preloaded image with `--bundled` (trial `.scratch/gym-frf8qx37`, log `.scratch/task17/spike-bundled.log`) on this 8-thread KVM host; guests are 4 vCPU / 4096 MiB, outbound restricted to loopback SSH forwarding, Compose builds use `network: none` and `up --pull never`. Results (seconds; guest Used/Avail and Docker-root bytes; overlay allocated bytes): control — SSH initial 26.3, images ready 387.4, initial Used 8966238208 Avail 10647896064 Docker 4178743296 overlay 4444880896; first deployment 98.0 (Used 9392963584, Docker 4605362176, overlay 4817612800); second 61.7 (Used 9394245632, Docker 4606631936, overlay 4832817152); reboot SSH 23.2, images ready 23.6 (Used 9403457536, Avail 10210676736, Docker 4606623744, overlay 4842401792). Bundled — SSH initial 41.3, images ready 358.0, initial Used 9773309952 Avail 9840824320 Docker 4178845696 overlay 4494233600; first 98.2 (Used 10199965696, Docker 4605399040, overlay 4902420480); second 64.5 (Used 10201243648, Docker 4606664704, overlay 4913692672); reboot SSH 23.2, images ready 24.0 (Used 10210402304, Avail 9403731968, Docker 4606664704, overlay 4923211776). The bundled service log shows `Initial images: 0` with `Verified loaded` for all seven images, and on reboot `Initial images: 9` (seven preloaded plus two locally built) with `Verified unchanged` for all seven, so reboot skips unchanged images. Both runs served the changed source (`first` to `second` in API and frontend) after an offline rebuild and retained the PostgreSQL `retained` row after container recreation. Deltas: bundled guest Used is 807071744 bytes higher at initial and 806949768 bytes higher at reboot (the retained archives; Docker-root differs by at most 102400 bytes), first-to-second redeployment growth is negligible in both (about 1.28 MB Used), and deployment times match within noise. Decisions and tradeoffs: keep the bundle opt-in (`qemu-image-gym` only; the standard image is unchanged) because the measured saving against locally streamed archives is small (29.4 s to images-ready, n=1 per arm) — rootless unpack dominates either way — so the case for bundling rests on deterministic offline availability and verified image IDs, not load speed. Rejected: treating the streamed control as a Harbor latency measurement (it streams local archives over loopback SSH and says nothing about registry throughput or availability); deleting retained trials or store paths to force a cleaner measurement (retained-data rules; trials kept under `.scratch/gym-*`); and predicting Docker image IDs by registry digest (the stale-manifest failure showed `docker load` need not restore them; the service therefore compares reconstructed containerd IDs and fails closed per image, which is brittle across Docker/containerd upgrades and must be re-verified whenever the pinned guest Docker changes). Recommendation: bundle for the offline-first x86-64 QEMU classroom image, accepting a one-time +805896192 compressed bytes (+46.1%) and about 807 MB less guest free space (Avail 9403731968 vs 10210676736 bytes after the workload on the 19.6 GB guest filesystem), with unpacked Docker storage, deployment times and reboot readiness (~24 s) unchanged. Untested and not implied by this result: ARM64 (the bundle pins amd64 digests and `manifest.py` asserts linux/amd64; ARM64 needs its own bundle and re-measurement), system/rootful Docker (the service targets the student rootless socket only), Harbor or any registry pull, the real Gym images and worker/frontend dependency graph (minimal FastAPI, esbuild and Python stand-ins were used), Windows/macOS hosts and 8 GB laptops, and the desktop editor steps of the shared acceptance test (not run for this spike). Validation of the final tree: `nix fmt` clean (one cosmetic reformat of `vms/gym/manifest.py`, after which the script reproduces the bundle-fixed manifest byte-for-byte), `lychee --offline` 0 errors, and `nix flake check --no-build --all-systems path:./vms` passing including `gym-bundle` and `qemu-image-gym` evaluation
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Opt-in spike complete: a pinned Nix bundle (806934407 bytes, seven linux/amd64 images) builds independently of the VM, and an experimental qemu-image-gym variant loads and verifies it into the student rootless Docker daemon with reboot skip for unchanged images. Matched fresh-guest measurements (2026-12-18, trials .scratch/gym-s5x8b3ml control and .scratch/gym-frf8qx37 bundled): compressed image 1749876736 vs 2555772928 bytes (+805896192, +46.1%); images ready 387.4 s streamed vs 358.0 s bundled; first/second offline deployments 98.0/61.7 s vs 98.2/64.5 s with changed source served and the PostgreSQL row retained; Docker-root storage identical within 102400 bytes at every stage; bundled guest has about 807 MB less free space (the retained archives). Recommendation: bundle for offline-first x86-64 QEMU use on determinism grounds, not speed; keep it opt-in. Not tested: ARM64, system Docker, Harbor pulls, the real Gym images, Windows/macOS/8 GB hosts, desktop editor steps. Follow-up decision needed before changing release defaults.
<!-- SECTION:FINAL_SUMMARY:END -->
