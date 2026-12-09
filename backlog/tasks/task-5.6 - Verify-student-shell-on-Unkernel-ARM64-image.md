---
id: TASK-5.6
title: Verify student shell on Unkernel ARM64 image
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - shell
  - unkernel
milestone: m-1
dependencies: []
references:
  - plan.md#verify-the-student-shell
  - vms/unkernel/README.md
parent_task_id: TASK-5
ordinal: 11000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Shell runtime checks on Unkernel remain open while source/architecture checks passed (progress.md, 2026-12-07).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Runs on the verified ARM64 Unkernel image from CI run 47844687687 with the pinned launcher and a fresh dedicated data disk
- [ ] #2 Student-shell check passes: first login, quiet remote commands, Git and nix-shell completion, history across reconnect and reboot, customized .zshrc preserved
- [ ] #3 Result recorded in vms/unkernel/VALIDATION.md
<!-- AC:END -->
