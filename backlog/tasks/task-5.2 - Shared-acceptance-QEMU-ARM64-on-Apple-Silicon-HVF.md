---
id: TASK-5.2
title: 'Shared acceptance: QEMU ARM64 on Apple Silicon (HVF)'
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 22:33'
labels:
  - acceptance
  - apple-silicon
  - qemu
milestone: m-0
dependencies:
  - TASK-8.3
references:
  - plan.md#shared-acceptance-test
  - plan.md#apple-silicon-image-and-release
parent_task_id: TASK-5
ordinal: 7000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Fresh clone-first instance of the shared checklist on a physical Mac. The packaged-experience task supplies the launch procedure, verified candidate and HVF boot; this subtask runs the full checklist clauses on that candidate.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Host file sharing is disabled in the launch configuration and findmnt inside the guest shows no host directories mounted
- [ ] #2 Four online vCPUs under HVF; fresh desktop VS Code Remote-SSH profile connects; workspace is empty before cloning and the documented setup provides all four course extensions in the remote profile
- [ ] #3 From the remote terminal, the first exercise is cloned from its course Git URL into persistent home, set up with native ARM64 images, and started with docker compose up --build -d
- [ ] #4 Python completion, definition lookup and hover are verified with native ARM64 extensions
- [ ] #5 Ports 8080 and 5080 are forwarded; a record created through the app matches a record.created event in OpenObserve
- [ ] #6 Record and event persist after docker compose down/up and after reboot, with SSH, checkout and both volumes intact
- [ ] #7 A second exercise with a different published port is cloned, run and reached from the same connection, image and firewall settings
- [ ] #8 ~/nixos-config rebuild, switch, reboot and rollback verified as in the checklist, with SSH, Git commit and exercise data intact after each step
<!-- AC:END -->
