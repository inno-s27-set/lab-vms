---
id: TASK-8
title: Apple Silicon image and release
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:13'
labels:
  - apple-silicon
milestone: m-1
dependencies: []
references:
  - testing.md#build-and-boot-the-arm64-qemu-image
ordinal: 6000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
ARM64 QEMU evidence so far is TCG on x86-64 Linux (boot, NoCloud SSH, Docker, desktop edit/terminal probe). Still open: HVF on a physical Mac, offline rebuild qualification, the packaged student experience, student-account downloads, and Unkernel retirement. Student bundle acceptance requires separate authorization and is not part of these tasks.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Offline ARM64 rebuilds qualified, or the KVM runner fallback is in use (subtask)
- [ ] #2 First-connection editor setup verified on Apple Silicon with clean and different-version desktop profiles (subtask)
- [ ] #3 Packaged experience runs the shared checklist on physical Apple Silicon and x86-64, with 8 GB measurements recorded before any support claim (subtask)
- [ ] #4 Student-account download and retention confirmed (subtask)
- [ ] #5 Unkernel retired only after the Mac checklist passes and retirement is authorized (subtask)
- [ ] #6 Dated implementation notes on this task and its subtasks explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->
