---
id: TASK-8.3
title: Test packaged student experience on Apple Silicon and x86-64
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - apple-silicon
  - qemu
milestone: m-1
dependencies: []
references:
  - testing.md#download-and-verify-the-qemu-images
  - vms/qemu/VALIDATION.md
parent_task_id: TASK-8
ordinal: 17000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
This task provides the short host-side launch procedure and runs the shared checklist on physical hardware; the checklist instance itself is tracked in the shared-acceptance subtask. Cold-boot, editor-readiness, Compose and host-memory measurements on an 8 GB Mac are required before claiming support for that memory size.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Short launch procedure with host QEMU, firmware and seed tools is provided; Nix and Docker stay inside the guest
- [ ] #2 Each CI-built candidate's SHA-256 is verified and it is booted with a fresh overlay
- [ ] #3 On physical Apple Silicon: HVF acceleration, per-instance NoCloud and loopback SSH verified
- [ ] #4 Shared checklist runs with native ARM64 container images and Python extensions on the Mac, and repeats with native x86-64 dependencies on x86-64 Linux
- [ ] #5 Cold boot, editor readiness, cold Compose and total host memory are recorded on an 8 GB Mac before claiming support for that memory size
- [ ] #6 Untested host or macOS versions are recorded explicitly
<!-- AC:END -->
