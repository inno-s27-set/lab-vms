---
id: TASK-7.2
title: 'Spike: fetch locked nixpkgs and extension catalog on first rebuild'
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-12 09:41'
labels:
  - qemu
milestone: m-1
dependencies:
  - TASK-6
  - TASK-7.1
  - TASK-7.3
references:
  - vms/README.md#verify-guest-rebuilds
parent_task_id: TASK-7
type: spike
ordinal: 14000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Later candidate saving, only if further savings are needed after the QEMU preload dedup (TASK-7.1), the documentation spike (TASK-7.3), and outbound access verification on supported networks. Both sources stay bundled in the image until this spike passes.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Locked nixpkgs and VS Code extension catalog sources are fetched on the first rebuild of a fresh clone whose store lacks them
- [ ] #2 Compressed image size and first-rebuild time are compared with the bundled-sources image
- [ ] #3 Switch, reboot and rollback are verified on that clone
- [ ] #4 Bundled sources are not removed unless the spike passes
- [ ] #5 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->
