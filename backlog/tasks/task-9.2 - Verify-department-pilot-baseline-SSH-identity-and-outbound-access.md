---
id: TASK-9.2
title: 'Verify department pilot baseline, SSH identity and outbound access'
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - department
milestone: m-1
dependencies: []
references:
  - vms/department.md#platform
parent_task_id: TASK-9
ordinal: 21000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The pilot guest reports 2 vCPU and 3.7 GiB, so the baseline must be raised before timing any workload. Per-VM key rotation, peer/password rejection, the guest mount check and outbound access on the department platform remain open (progress.md).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 A NixOS release supported through the course term is confirmed
- [ ] #2 4-vCPU and 4 GiB configuration is verified on the target platform
- [ ] #3 Two fresh guests with different student keys verify per-VM SSH identity, peer-key and password rejection, and key rotation across reboot
- [ ] #4 DNS and outbound access to course repositories, container registries, Python dependencies and desktop editor downloads are verified
<!-- AC:END -->
