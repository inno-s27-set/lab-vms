---
id: TASK-5.4
title: 'Shared acceptance: department pilot VM'
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - acceptance
  - department
milestone: m-1
dependencies:
  - TASK-9.2
references:
  - plan.md#shared-acceptance-test
  - vms/hyperv/VALIDATION.md
parent_task_id: TASK-5
ordinal: 9000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Repeat the shared checklist on an IT-provisioned VM when the pilot starts. Partial pilot evidence from 2026-12-08 (Compose healthy in 110 s, editor probe passed) was at 2 vCPU/3.7 GiB; the full checklist at the 4 vCPU/4 GiB baseline remains open.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Host file sharing / guest mount check passes on the pilot guest (no host directories mounted)
- [ ] #2 Fresh desktop VS Code Remote-SSH profile connects; four course extensions present in the remote profile
- [ ] #3 First exercise cloned from its course Git URL into persistent home, set up and started with docker compose up --build -d; Python completion, definition and hover verified
- [ ] #4 Ports forwarded per the exercise; record and OpenObserve event persist after Compose down/up and reboot
- [ ] #5 Second exercise with a different published port runs from the same connection, image and firewall settings
- [ ] #6 In-guest rebuild from the IT-provided ~/nixos-config checkout, switch, reboot and rollback verified; SSH, Git commit and exercise data intact
<!-- AC:END -->
