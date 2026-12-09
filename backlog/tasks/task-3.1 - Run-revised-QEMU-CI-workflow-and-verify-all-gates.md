---
id: TASK-3.1
title: Run revised QEMU CI workflow and verify all gates
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - ci
  - qemu
milestone: m-1
dependencies: []
references:
  - testing.md#run-the-qemu-ci-checks
  - vms/qemu/VALIDATION.md
  - progress.md
parent_task_id: TASK-3
ordinal: 4000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Plan steps 1-3 are one workflow run, not three separate runs: both QEMU jobs must pass the preload, shell, editor, persistence and rebuild checks before either uploads its image. Local x86-64 evidence passes the preload, Compose persistence/rebuild and desktop probe pieces (progress.md, 2026-12-07); hosted results for the revised workflow are pending.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Test VM images runs from the revised branch on x86-64 KVM and ARM64 TCG
- [ ] #2 Each job verifies the writable VS Code preload and all four pinned extension versions across reboot
- [ ] #3 Each job passes the student-shell checks
- [ ] #4 Each job produces a passing VS Code report: server preload reuse, a remote edit, all four Compose services from the integrated terminal, Python hover/completion/definition, and HTTP through both VS Code port forwards, under the current four-extension profile (markdownlint was removed 2026-12-09; fresh-guest revalidation is pending in progress.md)
- [ ] #5 The original PostgreSQL record and its OpenObserve event survive the reboot (verified before opening the editor) and again after Compose down/up, on each job
- [ ] #6 Student rebuild, booted generation and rollback across two reboots are verified on each job
- [ ] #7 Any DNS, dependency pull, startup or editor failure is investigated rather than waived
- [ ] #8 Both jobs upload images and checksums, with their editor reports, only after all checks pass
<!-- AC:END -->
