---
id: TASK-19
title: Add qemu-image-gym to the CI matrix with offline preload check
status: In Progress
assignee: []
created_date: '2026-12-18T16:28:35Z'
updated_date: '2026-12-21T09:44:42Z'
labels:
  - ci
  - nix
  - docker
milestone: m-1
dependencies: []
references:
  - .github/workflows/ci.yml
  - tests/gym-spike.py
  - testing.md
  - vms/flake.nix
  - vms/gym/default.nix
type: enhancement
ordinal: 38000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The opt-in Gym image (qemu-image-gym, TASK-17) and its zstd bundle (TASK-18) are only validated when a maintainer manually runs tests/gym-spike.py locally. The Test VM images workflow builds qemu-image, hyperv-image, qemu-image-offline and unkernel-image, but not qemu-image-gym, so bundle regressions (pin or codec changes, manifest image-ID prediction, guest Docker upgrades) surface late or never. Add a qemu-x86_64-gym matrix entry on the x86_64 KVM runner and a gym-specific step that runs the bundled spike against the built image, so manual and release runs prove the fresh guest loads and verifies the preloaded archives offline. This is distinct from TASK-9.1.1.3, which tracks the Hyper-V gym variant for IT.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Test VM images workflow builds packages.x86_64-linux.qemu-image-gym as the qemu-x86_64-gym artifact on manual and release runs, with the existing qemu-img and GPT checks and the upload-after-checks gating unchanged for every matrix entry
- [ ] #2 The gym job runs tests/gym-spike.py --bundled against the built image and the gym-bundle: all seven archives load into rootless Docker with manifest-matching image IDs, reboot skips unchanged images, both offline deployments serve the changed source, and the PostgreSQL retained row survives container recreation
- [ ] #3 Standard coverage is not silently dropped for the gym entry: the boot/preload smoke, desktop Remote-SSH editor check and Compose integration steps still run for it, or any step explicitly skipped is recorded with its rationale in the workflow and task notes
- [ ] #4 testing.md describes the gym CI job and workflow YAML parses cleanly; nix fmt is clean
- [ ] #5 Dated implementation notes give validation evidence with conditions, decisions and tradeoffs including rejected alternatives, and checks not run (notably the hosted workflow run, which needs push or dispatch authorization) are recorded explicitly
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Add a qemu-x86_64-gym matrix entry to .github/workflows/ci.yml (ubuntu-24.04, x86_64, package qemu-image-gym, qcow2, compression 0, KVM, qemu config preload, linux-x64) directly after qemu-x86_64, leaving all other entries unchanged.
2. Keep the generic steps enabled for the gym entry (boot/preload smoke, desktop Remote-SSH editor check, Compose integration) so coverage is not silently dropped relative to qemu-x86_64.
3. Add a gym-only step after the integration step and before upload: build gym-bundle next to the artifact (derivation already in the gym image closure, so it links from the store) and run tests/gym-spike.py --bundled on the built qcow2; gate on the qemu-dependencies outcome, timeout 45 minutes.
4. Update testing.md QEMU CI section to describe the gym job.
5. Validate locally: YAML parse of ci.yml, nix fmt, lychee offline, flake check --no-build for ./vms, and confirm the gym-bundle build command links the same store path the image was built from. Record that the hosted workflow run itself was not dispatched (needs push/dispatch authorization) rather than inferring it.
6. Record dated notes, check acceptance criteria, complete the task and commit locally.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-21 supersession note (dated, historical notes above unchanged): the gym naming this task wires into CI is being replaced by TASK-20 (generic Python lab preload for lecture-polls). CI matrix entries, steps and artifacts are renamed there to qemu-x86_64-preload, hyperv-preload-x86_64, lab-bundle and tests/preload-spike.py, and a latent filename bug is fixed: qemu-image-gym never set image.baseName, so its output would be qemu-x86_64.qcow2 while CI expects file = artifact.format (qemu-x86_64-gym.qcow2); TASK-20 adds vms/preload/qemu.nix setting baseName qemu-x86_64-preload. TASK-19 acceptance criteria should be re-evaluated against the renamed wiring under TASK-20 rather than edited here.
<!-- SECTION:NOTES:END -->
