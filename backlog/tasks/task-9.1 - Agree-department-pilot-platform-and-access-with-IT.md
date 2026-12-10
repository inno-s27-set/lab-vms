---
id: TASK-9.1
title: Agree department pilot platform and access with IT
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
parent_task_id: TASK-9
ordinal: 20000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The 2026-12-08 pilot was installed with nixos-anywhere on Hyper-V; what IT itself will do per student (import a VHDX or provision NixOS) is not yet agreed.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 IT confirms whether it imports a VHDX per guest or provisions NixOS itself
- [ ] #2 Private network, VM access lifecycle and course dates are agreed
- [ ] #3 How students receive the SSH destination and trusted host identity is agreed
- [ ] #4 One dedicated VM per student, guest sudo, editable NixOS source and an IT recovery route are confirmed
- [ ] #5 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->
