---
id: TASK-3
title: Validate the new CI checks
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - ci
milestone: m-1
dependencies: []
references:
  - plan.md#validate-the-new-ci-checks
  - testing.md#run-the-qemu-ci-checks
ordinal: 1000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The revised workflow is configured but hosted full-workflow results are still pending on both QEMU runners and the Unkernel job (progress.md, 2026-12-07). Local evidence already passes individual pieces on x86-64; this parent tracks the hosted gates that must pass before images upload.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Revised QEMU workflow passes all gates on x86-64 KVM and ARM64 TCG (subtask)
- [ ] #2 Hosted Unkernel ARM64 job passes and uploads only after a clean shutdown (subtask)
- [ ] #3 Hosted results, including any failure investigation, are recorded in progress.md/VALIDATION.md
<!-- AC:END -->
