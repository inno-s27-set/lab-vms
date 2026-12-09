---
id: TASK-5.1
title: 'Shared acceptance: local QEMU x86-64 Linux guest'
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - acceptance
  - qemu
milestone: m-1
dependencies:
  - TASK-3.1
references:
  - plan.md#shared-acceptance-test
  - testing.md#run-the-vm-smoke-checks
parent_task_id: TASK-5
ordinal: 6000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Fresh clone-first instance of the shared checklist on the local x86-64 target. Depends on the revised QEMU CI gates passing so the candidate image is the one CI verified.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Host file sharing is disabled in the launch configuration and findmnt inside the guest shows no host directories mounted
- [ ] #2 Four online vCPUs; fresh desktop VS Code Remote-SSH profile connects; workspace is empty before cloning and the documented setup provides all four course extensions in the remote profile
- [ ] #3 From the remote terminal, the first exercise is cloned from its course Git URL into persistent home, set up, and started with docker compose up --build -d
- [ ] #4 Python completion, definition lookup and hover are verified
- [ ] #5 Ports 8080 and 5080 are forwarded; a record created through the app matches a record.created event in OpenObserve
- [ ] #6 Record and event persist after docker compose down/up and after reboot, with SSH, checkout and both volumes intact
- [ ] #7 A second exercise with a different published port is cloned, run and reached from the same connection, image and firewall settings
- [ ] #8 ~/nixos-config is student-owned with a clean baseline commit at first SSH; as student, a staged change is activated with nixos-rebuild test --elevate=sudo, committed and switched; reboot into the generation, rollback and reboot again leave SSH, the Git commit and exercise data available
<!-- AC:END -->
