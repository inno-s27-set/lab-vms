---
id: TASK-10
title: 'Split milestones: m-0 historical, m-1 remaining student-ready work'
status: Done
assignee:
  - '@lead'
created_date: '2026-12-09 22:56'
updated_date: '2026-12-09 23:05'
labels:
  - docs
milestone: m-0
dependencies: []
ordinal: 23000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Milestone m-0 currently mixes two roles: its description is provenance for the old ad-hoc files (source plan.md, evidence in progress.md and the target VALIDATION.md logs), while its 26 tasks are the remaining student-ready work. Split by tense so provenance stays accurate for finished history and the remaining work gets a clean milestone whose description can carry the plan objective.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 m-0 renamed to a historical title via the CLI; its existing description is retained unchanged as provenance (the CLI has no milestone-description edit)
- [x] #2 New milestone m-1 created with the original title Student-ready lab VMs on three targets and a description carrying the objective and target table from plan.md
- [x] #3 All 26 existing tasks TASK-3 to TASK-9 are assigned to m-1; the migration tasks are assigned to m-0
- [x] #4 backlog doctor reports no errors and backlog milestone list shows m-1 with 26 open tasks
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Rename m-0 via 'backlog milestone rename' to a historical title (its description stays as provenance; the CLI cannot edit milestone descriptions).
2. Create m-1 'Student-ready lab VMs on three targets' with the plan.md objective and target table as its description.
3. Reassign TASK-3 to TASK-9 (26 tasks) to m-1 in one multi-ID edit; migration tasks TASK-10/11/12 stay on m-0.
4. Verify with backlog doctor, milestone list, and a JSON task list check that all 26 tasks carry m-1.
5. Check ACs, write final summary, mark Done, checkpoint commit.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-10: Renamed m-0 to 'Course lab plan, progress and validation history' (CLI updated 29 referencing tasks; description retained verbatim as provenance, including its plan.md/progress.md/VALIDATION.md source lines). Created m-1 'Student-ready lab VMs on three targets' with the plan.md objective and three-target table as its description. Reassigned TASK-3 to TASK-9 (26 tasks) to m-1 in one multi-ID edit; TASK-10/11/12 remain on m-0. Verified: backlog milestone list shows m-0 (0/3) and m-1 (0/26); backlog task list --json shows milestone m-1 on all 26 and m-0 on TASK-10/11/12; backlog doctor clean. Note: an initial TASK-12 created with a typo in its title was archived via the CLI and recreated as TASK-12 with the correct title (placeholder preserved under backlog/archive/tasks/).
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Milestones split by tense. m-0 is now the historical milestone 'Course lab plan, progress and validation history' (3 migration tasks, description retained as provenance). New m-1 'Student-ready lab VMs on three targets' carries the plan objective and target table in its description and holds all 26 remaining-work tasks TASK-3 to TASK-9, verified via backlog milestone list and task list --json. backlog doctor clean. No files outside backlog/ changed.
<!-- SECTION:FINAL_SUMMARY:END -->
