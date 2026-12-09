---
id: TASK-8.4
title: Finish hosted download checks for a student account
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - release
  - qemu
milestone: m-1
dependencies: []
references:
  - testing.md#download-and-verify-the-qemu-images
  - vms/qemu/VALIDATION.md#release-artifact-download-on-2026-12-05-moscow
parent_task_id: TASK-8
ordinal: 18000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Maintainer downloads and checksum verification passed on 2026-12-05 and artifacts request 90 days of retention. Student-account download is unproven, and student bundle acceptance requires separate authorization (not this task).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 A student account can download both the x86-64 and ARM64 artifacts
- [ ] #2 SHA-256 checksums are verified from the student account
- [ ] #3 Retention is confirmed to cover the planned course use, with the expiry recorded
<!-- AC:END -->
