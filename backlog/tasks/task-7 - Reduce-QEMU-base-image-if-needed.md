---
id: TASK-7
title: Reduce QEMU base image if needed
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - qemu
milestone: m-1
dependencies: []
references:
  - plan.md#reduce-the-qemu-base-image
ordinal: 5000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Conditional work: only if the base needs to shrink further. The current flake image is a 1.63 GiB zlib-compressed QCOW2 (progress.md); both bundled sources stay bundled until a spike proves fetching on first rebuild works.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Any adopted saving is measured (compressed size, first-boot time to SSH, per-clone overlay growth) against the current image
- [ ] #2 Fresh clones verify QEMU boot, NoCloud provisioning and rootless Docker before adoption
- [ ] #3 Measurements are recorded in vms/qemu/VALIDATION.md with date and conditions
<!-- AC:END -->
