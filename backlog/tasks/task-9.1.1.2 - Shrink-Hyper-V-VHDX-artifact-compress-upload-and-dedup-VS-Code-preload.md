---
id: TASK-9.1.1.2
title: 'Shrink Hyper-V VHDX artifact: compress upload and dedup VS Code preload'
status: In Progress
assignee: []
created_date: '2026-12-11 12:57'
updated_date: '2026-12-11 12:57'
labels:
  - department
dependencies: []
references:
  - .github/workflows/ci.yml
  - vms/hyperv/make-vhdx.nix
  - 'https://github.com/inno-s27-set/lab-vms/actions/runs/48776137404'
parent_task_id: TASK-9.1.1
type: chore
ordinal: 31000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Follow-up to TASK-9.1.1, tracked separately so the completed produce-the-VHDX evidence in TASK-9.1.1 is not rewritten. Run 48776137404 uploaded hyperv-x86_64 at 5528093159 bytes while the same guest as qemu-x86_64 qcow2-compressed was 1749352792 bytes. Causes measured 2026-12-11: qemu-img cannot compress VHDX (Compression not supported for this file format) and the CI matrix stored the artifact at compression 0; the VS Code preload (926 MB unpacked, measured) was present twice in the image, once in /nix/store for the lab-vscode-preload seed service and once baked into /home/student/.vscode-server via make-disk-image contents. The 20 GiB virtual disk size is not the cause: the dynamic VHDX stores only allocated blocks (about 4.65 GiB allocated on a retained image map). Scope is options A (artifact compression 9) and C (remove the baked preload copy, seed from the store copy on first boot) from the TASK-9.1.1 analysis. Option B, smaller VHDX block_size, is deferred to spike TASK-9.1.1.1. The QEMU image is unchanged.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Hosted rerun uploads hyperv-x86_64 with compression-level 9 and records an artifact size materially below 5528093159 bytes (run 48776137404), with SHA256SUMS verifying the extracted vhdx
- [ ] #2 hyperv-image contents contain only the rebuild source (no baked /home/student/.vscode-server copy), while the evaluated hyperv closure still contains classroom-vscode-profile and lab-seed-vscode and lab-vscode-preload remains wanted by multi-user.target
- [ ] #3 Hosted rerun hyperv boot smoke passes across reboot with the student home seeded by lab-vscode-preload on first boot; any failure is investigated from logs rather than suppressed
- [ ] #4 Dated implementation notes explain the main decisions and tradeoffs, the alternatives rejected and why, and the validation evidence; anything not run (full local build, hosted rerun, real Hyper-V import) is recorded explicitly instead of inferred
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. A: set hyperv-x86_64 matrix compression to 9 in ci.yml (done locally 2026-12-11). 2. C: remove config.system.build.labVscodePreload from vms/hyperv/make-vhdx.nix contents (done locally 2026-12-11). 3. Local validation: YAML parse, nix fmt, check_docs, flake check --no-build, derivation-closure evidence that the preload store path and seed service remain (done locally 2026-12-11; see notes). 4. Commit and push only with maintainer authorization, dispatch a hosted rerun, and record per-job results, the new artifact size and SHA-256. 5. Real Hyper-V Gen2 import/boot remains the TASK-9.1 pilot test and is not inferred from CI.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-11 Moscow: implemented locally, not yet committed or pushed and no hosted rerun dispatched (push needs maintainer authorization). A) .github/workflows/ci.yml hyperv-x86_64 matrix compression 0 to 9 with an explanatory comment citing run 48776137404; qemu entries remain 0, unkernel remains 1 (YAML parse confirms). qemu-img convert -c is rejected for vhdx (Compression not supported for this file format, verified locally), so upload-artifact deflate is the only compression layer; expected artifact about 1.7 to 1.9 GB is an estimate from the qcow2-compressed equivalent (1749352792 bytes in run 48776137404), not a hosted measurement. The extracted .vhdx bytes are unchanged by this option. C) vms/hyperv/make-vhdx.nix contents no longer include config.system.build.labVscodePreload, with a comment recording why. Preload measured today at 926 MB apparent unpacked (server tree 694 MB, extensions 265 MB by du); duplication verified in the retained Dec-05 qemu image filesystem, where both the classroom-vscode-profile store path and /home/student/.vscode-server were present. Derivation evidence after the change: the raw nixos-disk-image drv has sources_=(rebuildSource) targets_=(/etc/nixos) only and no .vscode-server string, while nix-store -qR of both the vhdx wrapper drv and the hyperv toplevel drv still list classroom-vscode-profile-1.148.0.drv and lab-seed-vscode.drv, and lab-vscode-preload.wantedBy evaluates to multi-user.target. Scope is the hyperv image only; QEMU keeps its baked copy. Local validation today: nix fmt 0 changed, check_docs passed, flake check --no-build --all-systems passed, YAML parse passed. Not run: full local hyperv-image build, hosted rerun (new artifact size and boot smoke exercising first-boot seeding), real Hyper-V Gen2 import (TASK-9.1 pilot). Option B deferred to spike TASK-9.1.1.1.
<!-- SECTION:NOTES:END -->
