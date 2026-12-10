---
id: TASK-9.3
title: Measure department pilot demand under concurrent first use
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:13'
labels:
  - department
milestone: m-1
dependencies:
  - TASK-9.2
references:
  - vms/hyperv/README.md
parent_task_id: TASK-9
ordinal: 22000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
A single-student pilot run took 110 s cold and the editor probe 15.5 s at below-baseline spec (see TASK-9.2 implementation notes, 2026-12-08). Concurrent first-use demand at the raised baseline and managed-desktop upgrades are unmeasured.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 CPU, memory, disk and network demand are measured during a small concurrent first-use pilot with Compose and desktop VS Code
- [ ] #2 Timings are repeated at the 4 vCPU / 4 GiB baseline, not the current 2 vCPU pilot spec
- [ ] #3 If IT uses course images, the approved image is verified serving the pilot
- [ ] #4 An upgrade of the managed desktop, its server and the course extensions is checked
- [ ] #5 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated-evidence pointer (2026-12-10): the single-student 110 s cold Compose and 15.5 s editor-probe timings at the below-baseline spec are recorded canonically in TASK-9.2's implementation notes; AC #1/#2 concurrent and at-baseline measurements remain open.
<!-- SECTION:NOTES:END -->
