---
id: TASK-7.3
title: 'Spike: prune documentation outputs while keeping man pages'
status: To Do
assignee: []
created_date: '2026-12-12 09:40'
labels:
  - qemu
milestone: m-1
dependencies:
  - TASK-7.1
references:
  - vms/student/default.nix
  - vms/unkernel/nix/check-config.nix
  - testing.md
parent_task_id: TASK-7
type: spike
ordinal: 13500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Follow-up to TASK-7 under the conditional image-size work. The student profile does not set documentation options, so the evaluated QEMU defaults install doc, info, and man outputs (extraOutputsToInstall is man, info, doc) plus the NixOS HTML manual. TASK-7 measured about 108 MiB NAR for the Python, NixOS HTML, and Nix documentation outputs combined, before QCOW2 compression; text compresses well, so the downloaded saving is likely much smaller and must be measured, not assumed. Disabling doc and info removes the HTML manual and nixos-help, so man pages, including configuration.nix(5), must stay. The student profile is shared by QEMU, Unkernel, and department guests, and check-config.nix currently asserts documentation.enable for Unkernel parity, so adoption is a shared-profile decision. Kernel module pruning is out of scope for this spike. Test separately from the QEMU preload dedup in TASK-7.1 so the savings are not confounded.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 With documentation.doc.enable=false and documentation.info.enable=false while documentation.man.enable=true, evaluated closures for the QEMU x86_64 and aarch64 configurations exclude doc and info outputs and manualHTML/nixos-help, include the configuration.nix(5) man page, and leave the kernel module package unchanged
- [ ] #2 Compressed image size, first-boot time to SSH, per-clone overlay growth, and in-guest rebuild time are measured against the pre-pruning image on fresh clones, with date and conditions recorded
- [ ] #3 Fresh clones verify QEMU boot, NoCloud provisioning, rootless Docker and Compose, and the VS Code editor probe; the offline-help consequences (no HTML manual or nixos-help, working man configuration.nix) are recorded explicitly, and any failure from a missing /share/doc or info dependency is investigated rather than suppressed
- [ ] #4 The spike records an adopt-or-reject recommendation for the shared student profile based on the measured saving against the documentation loss; the Unkernel check-config.nix documentation assertion is updated only if adoption proceeds
- [ ] #5 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->
