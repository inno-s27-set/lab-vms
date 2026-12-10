---
id: TASK-9
title: Department pilot on Microsoft Hyper-V
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:13'
labels:
  - department
milestone: m-1
dependencies: []
references:
  - vms/department.md#platform
  - vms/hyperv/README.md
ordinal: 7000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Pilot platform is Hyper-V Gen2 UEFI with Secure Boot disabled; the current pilot guest runs 2 vCPU and 3.7 GiB against the 4 vCPU/4 GiB baseline. Publishing, fleet rollout and student-bundle acceptance require separate authorization.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Platform, access lifecycle and SSH identity delivery agreed with IT (subtask)
- [ ] #2 Pilot baseline, per-VM SSH identity/key rotation and outbound access verified at 4 vCPU/4 GiB (subtask)
- [ ] #3 Concurrent first-use demand measured and desktop upgrade checked (subtask)
- [ ] #4 Shared acceptance checklist and student-shell checks pass on the persistent pilot deployment (shared-acceptance subtasks)
- [ ] #5 Dated implementation notes on this task and its subtasks explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->
