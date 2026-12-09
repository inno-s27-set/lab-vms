---
id: TASK-5
title: Run shared acceptance test on fresh clone-first guests
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - acceptance
milestone: m-1
dependencies: []
references:
  - plan.md#shared-acceptance-test
ordinal: 3000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The checklist in plan.md is the reusable template; the subtasks track its instances per target, plus the student-shell checks from the plan subsection. Target sections in the plan track the remaining per-target checks, so instances already covered by a target task cross-reference it instead of duplicating it.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Shared checklist passes on QEMU x86-64, Apple Silicon, Unkernel reference and department pilot guests (subtasks)
- [ ] #2 Student shell is verified on QEMU, Unkernel and department guests (subtasks)
- [ ] #3 Each run is recorded with dates and conditions in progress.md and the target VALIDATION.md; untested items are recorded explicitly, not inferred
<!-- AC:END -->
