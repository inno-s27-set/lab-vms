---
id: TASK-5.5
title: Verify student shell on QEMU x86-64 offline image
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - shell
  - qemu
milestone: m-1
dependencies: []
references:
  - plan.md#verify-the-student-shell
  - testing.md#boot-a-qemu-image-and-run-the-checks-automatically
parent_task_id: TASK-5
ordinal: 10000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The corrected configuration seeds a comment-only .zshrc to skip the first-run wizard; hosted run 227c1d9 passed the shell gate on CI images, and the 2026-12-08 plugin additions still need QEMU boot checks. This is the local fresh-overlay run on the corrected offline image.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Corrected x86-64 offline image and its integrity check are collected; base checksum recorded
- [ ] #2 tests/qemu-smoke.py --student-shell passes on a fresh four-vCPU overlay: first login without the wizard, quiet remote commands, Git and nix-shell completion, history across reconnect and reboot, customized .zshrc preserved
- [ ] #3 Guest result and base checksum recorded in vms/qemu/VALIDATION.md and progress.md
<!-- AC:END -->
