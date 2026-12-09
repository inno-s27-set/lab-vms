---
id: TASK-5.7
title: Verify student shell on department pilot VM
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 22:33'
labels:
  - shell
  - department
milestone: m-0
dependencies:
  - TASK-9.2
references:
  - plan.md#verify-the-student-shell
  - vms/hyperv/VALIDATION.md
parent_task_id: TASK-5
ordinal: 12000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
On 2026-12-08 the four plugins, widgets, Up/Down bindings and _node completion passed in a temporary test generation on the pilot, then the original generation was restored. History across reconnect/reboot, the four-vCPU shell gate and a persistent deployment remain open.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Login and history checks pass on a persistent pilot deployment, not a temporary generation
- [ ] #2 History survives reconnect and reboot
- [ ] #3 Four-vCPU shell gate passes once the pilot reaches the 4 vCPU baseline
- [ ] #4 Plugins, completion and Up/Down bindings rechecked on the persistent deployment
<!-- AC:END -->
