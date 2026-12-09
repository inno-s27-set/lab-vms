---
id: TASK-5.3
title: 'Shared acceptance: Unkernel ARM64 reference guest'
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - acceptance
  - unkernel
milestone: m-1
dependencies: []
references:
  - plan.md#shared-acceptance-test
  - vms/unkernel/VALIDATION.md
parent_task_id: TASK-5
ordinal: 8000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Unkernel stays available as the ARM64 reference during the QEMU pilot. Progress.md lists open clone-first checks for it: rebuild/rollback, Compose down/up persistence, editor language checks and laptop memory/platform checks.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Run on a dedicated test disk with the pinned four-vCPU launcher, never attached to an existing student disk
- [ ] #2 Shared checklist clauses pass: no host mounts, four vCPUs, fresh Remote-SSH profile with four extensions, clone-first exercise setup and Compose up
- [ ] #3 Python hover, completion and definition pass in the editor probe
- [ ] #4 Record and event persist after Compose down/up and after a clean restart/relaunch
- [ ] #5 Student rebuild, switch, reboot and rollback verified, with SSH, Git commit and exercise data intact
- [ ] #6 Results recorded in vms/unkernel/VALIDATION.md with timings; anything not run is recorded as open, not assumed
<!-- AC:END -->
