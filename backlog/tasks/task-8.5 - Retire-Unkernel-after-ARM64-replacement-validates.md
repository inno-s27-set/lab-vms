---
id: TASK-8.5
title: Retire Unkernel after ARM64 replacement validates
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - unkernel
  - apple-silicon
milestone: m-1
dependencies:
  - TASK-8.3
references:
  - vms/unkernel/VALIDATION.md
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
- [ ] #4 Historical validation, retained runtime pins, instances, disks and GC roots are preserved
<!-- AC:END -->
