---
id: TASK-7.1
title: 'Spike: seed VS Code profile from store copy and test doc pruning'
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:13'
labels:
  - qemu
milestone: m-1
dependencies: []
parent_task_id: TASK-7
type: spike
ordinal: 13000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
First candidate saving in the plan: seed the writable student home from the store copy of the VS Code profile before SSH starts, instead of carrying the seeded home in the base. Documentation and kernel-module pruning are separate, later levers.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Store-copy seeding of the writable student home before SSH is tested on a fresh clone
- [ ] #2 Base size, first-boot time to SSH and per-clone overlay growth are compared with the current image
- [ ] #3 Disabling documentation.doc.enable is tested separately while keeping local man pages
- [ ] #4 Kernel module pruning is considered only if more savings are still needed
- [ ] #5 QEMU boot, NoCloud provisioning and rootless Docker are verified on fresh clones
- [ ] #6 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->
