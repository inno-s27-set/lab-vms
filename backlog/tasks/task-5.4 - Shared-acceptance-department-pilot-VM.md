---
id: TASK-5.4
title: 'Shared acceptance: department pilot VM'
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:12'
labels:
  - acceptance
  - department
milestone: m-1
dependencies:
  - TASK-9.2
references:
  - testing.md#shared-acceptance-test
  - vms/department.md#platform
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
- [ ] #7 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated evidence (added 2026-12-10 by TASK-11): dated entries moved from the retired VALIDATION.md/progress.md logs. Wording is preserved verbatim apart from link targets (surviving files relinked; links to retired files reduced to plain text or a TASK reference). Each heading names the acceptance criteria the entry supports; 'partial' entries do not by themselves satisfy a criterion.

### Migrated evidence: Host file sharing source review 2026-12-03 (progress.md) — supports AC #1; partial — source review only; guest findmnt check on the pilot still open

Source: `progress.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

Students clone course repositories inside the guest, with host file sharing disabled.
Source review confirmed that the documented QEMU boot command and pinned Node launcher attach virtual disks for guest storage.
Offline evaluation on 2026-12-03 Moscow confirmed that neither local NixOS configuration declares host-directory mounts or automounts.
The Node Unkernel `/home` bind mount uses its persistent guest disk.
The department platform still needs the guest mount check during the pilot.
[Student file workflow](../../vms/README.md#get-the-exercise-files)

Migrated-evidence pointer (2026-12-10): the 2026-12-08 Compose/editor entry is recorded canonically in TASK-9.2's implementation notes (canonical for AC #4 there, below-baseline spec); it partially supports AC #2-#4 here at 2 vCPU / 3.7 GiB.
<!-- SECTION:NOTES:END -->
