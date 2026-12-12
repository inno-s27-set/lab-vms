---
id: TASK-7.1
title: 'Dedup VS Code preload in QEMU image: seed student home from store copy'
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-12 09:40'
labels:
  - qemu
milestone: m-1
dependencies: []
references:
  - vms/qemu/default.nix
  - vms/vscode/preload.nix
  - vms/qemu/offline-image.nix
parent_task_id: TASK-7
type: chore
ordinal: 13000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
QEMU equivalent of the Hyper-V dedup in TASK-9.1.1.2 option C. The QEMU make-disk-image contents bake config.system.build.labVscodePreload into the student home while the same profile is already in the closure for the lab-vscode-preload seed service, carrying the preload twice (926 MB unpacked measured for Hyper-V on 2026-12-11; about 931 MiB NAR in TASK-7 store metadata). Hyper-V, Unkernel, and department guests already seed from the store copy on first boot, and the experimental offline QEMU image never bakes the copy, so only the standard QEMU image (x86_64 and aarch64 via the shared vms/qemu/default.nix) keeps the duplicate. Removing the baked copy is conditional on the TASK-7 measurement criteria: the saving must be measured on fresh clones before adoption, separately from the documentation spike in TASK-7.3.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 QEMU image contents contain only the rebuild source (no baked /home/student/.vscode-server copy) for both x86_64 and aarch64, while the evaluated QEMU closures still contain classroom-vscode-profile and lab-seed-vscode and lab-vscode-preload remains wanted by multi-user.target before sshd.service
- [ ] #2 Compressed image size, first-boot time to SSH, and per-clone overlay growth are measured against the current 1.63 GiB compressed image on fresh clones, with date and conditions recorded
- [ ] #3 A fresh QEMU clone seeds the student home from the store copy on first boot before SSH, passes the VS Code editor probe with the preloaded server and course extensions, and keeps the seeded home and extensions across reboot
- [ ] #4 Fresh clones verify QEMU boot, NoCloud provisioning, and rootless Docker with Compose; any seeding failure is investigated from logs rather than suppressed, and per-architecture validation not run is recorded explicitly
- [ ] #5 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->
