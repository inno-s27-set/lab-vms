---
id: TASK-4
title: Choose course Git host and publish exercise repositories
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - exercises
milestone: m-1
dependencies: []
references:
  - plan.md#exercise-distribution
  - fixtures/lab-observability/README.md
ordinal: 2000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Students clone exercises from course Git URLs inside the guest; the URL and student-account access are still pending (progress.md). Publishing requires separate authorization, so this task must not publish before that is given.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Course Git host is chosen and publishing is authorized
- [ ] #2 Each exercise repository is published once on that host
- [ ] #3 Git URLs are provided in the validated student instructions
- [ ] #4 Student accounts can clone each exercise from inside each VM target (local QEMU x86-64, Apple Silicon ARM64 and department VM)
<!-- AC:END -->
