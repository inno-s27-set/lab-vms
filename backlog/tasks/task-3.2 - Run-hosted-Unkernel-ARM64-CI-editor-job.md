---
id: TASK-3.2
title: Run hosted Unkernel ARM64 CI editor job
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - ci
  - unkernel
milestone: m-1
dependencies: []
references:
  - testing.md#run-the-unkernel-ci-editor-check
  - vms/unkernel/VALIDATION.md
parent_task_id: TASK-3
ordinal: 5000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Local Unkernel trials reached Python/Pylance late and the first hover timed out (progress.md, 2026-12-07); the hosted job is the open gate. The runner now verifies clean shutdown even when a check fails.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Hosted job runs from the revised branch, staging the pinned four-vCPU launcher from a fresh checkout
- [ ] #2 Four-extension preload is verified in the guest
- [ ] #3 Passing report: Python hover, completion and definition, remote edit, all four Compose services in the terminal, and HTTP through both port forwards
- [ ] #4 PostgreSQL record and OpenObserve event persistence across relaunch is verified
- [ ] #5 Clean shutdown is verified before image upload, including when a check fails
- [ ] #6 If language checks time out, hosted extension-host startup is compared with the local retry and the difference recorded
<!-- AC:END -->
