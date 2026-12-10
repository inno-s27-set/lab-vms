---
id: TASK-8.5
title: Retire Unkernel after ARM64 replacement validates
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:13'
labels:
  - unkernel
  - apple-silicon
milestone: m-1
dependencies:
  - TASK-8.3
references:
  - vms/unkernel/README.md
parent_task_id: TASK-8
ordinal: 19000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Gated twice: the ARM64 replacement must pass the Mac checklist and retirement must be authorized. Historical validation, retained runtime pins, instances, disks and GC roots are preserved either way.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Retirement is authorized and the packaged-experience/Mac checklist task passes before anything is removed
- [ ] #2 Active Unkernel flake outputs and launcher references are removed
- [ ] #3 Packaged rebuild source and maintainer instructions are checked for dependencies on the removed paths
- [x] #4 Historical validation, retained runtime pins, instances, disks and GC roots are preserved
- [ ] #5 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated-evidence pointer (2026-12-10): Unkernel validation history is preserved in TASK-11's orphan-history notes and in TASK-3.2/TASK-5.3/TASK-5.6 implementation notes. That preservation is the intent of AC #4; it is not checked here until the retirement decision is taken.

2026-12-10: Historical Unkernel validation is preserved in TASK-11 orphan-history notes and in TASK-3.2/TASK-5.3/TASK-5.6 implementation notes by the TASK-11 migration. AC #4 is checked on that basis; retirement itself (AC #1-#3) is unchanged and still gated on the Mac checklist and authorization.
<!-- SECTION:NOTES:END -->
