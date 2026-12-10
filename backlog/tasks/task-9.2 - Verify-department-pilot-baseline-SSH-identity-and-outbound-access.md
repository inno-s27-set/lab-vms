---
id: TASK-9.2
title: 'Verify department pilot baseline, SSH identity and outbound access'
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:13'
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
The pilot guest reports 2 vCPU and 3.7 GiB, so the baseline must be raised before timing any workload. Per-VM key rotation, peer/password rejection, the guest mount check and outbound access on the department platform remain open (see implementation notes).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 A NixOS release supported through the course term is confirmed
- [ ] #2 4-vCPU and 4 GiB configuration is verified on the target platform
- [ ] #3 Two fresh guests with different student keys verify per-VM SSH identity, peer-key and password rejection, and key rotation across reboot
- [ ] #4 DNS and outbound access to course repositories, container registries, Python dependencies and desktop editor downloads are verified
- [ ] #5 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated evidence (added 2026-12-10 by TASK-11): dated entries moved from the retired VALIDATION.md/progress.md logs. Wording is preserved verbatim apart from link targets (surviving files relinked; links to retired files reduced to plain text or a TASK reference). Each heading names the acceptance criteria the entry supports; 'partial' entries do not by themselves satisfy a criterion.

### Migrated evidence: vms/hyperv/VALIDATION.md introduction — supports context for AC #2; pilot state as recorded 2026-12-08: 2 vCPU / 3.7 GiB, below the 4 vCPU / 4 GiB baseline

Source: `vms/hyperv/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

## Hyper-V pilot VM validation

The pilot guest runs NixOS 26.11 at 10.93.26.233 on Microsoft Hyper-V Gen2 UEFI firmware with Secure Boot disabled.
It has 2 vCPU and 3.7 GiB RAM, below the 4-vCPU, 4-GiB pilot baseline.
See the [platform notes](../../vms/department.md#platform) and [Hyper-V instructions](../../vms/hyperv/README.md).

### Migrated evidence: Compose and Remote-SSH on 2026-12-08 Moscow — supports AC #4; partial — below-baseline 2 vCPU / 3.7 GiB pilot; AC #2 baseline open

Source: `vms/hyperv/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The guest was reinstalled from Ubuntu with `nixos-anywhere`, replacing the previous host keys.
SSH now presents the ED25519 host key `SHA256:SyqN7NsTJcC7JB28D+RgzVLYQOdIxU+FzSFGrhQNiq4`; the student key `~/.ssh/set-uni` authenticates the `student` account.
The department smoke runner stopped at its four-vCPU expectation because the guest reports two online vCPUs.
Direct checks passed student SSH, x86-64, zero failed system units, rootless Docker and Compose 5.7.1.

The checked-in observability exercise was copied to `/home/student/observability`.
Its locked setup created the `.env` and the x86-64 virtual environment.
With no cached images, `docker compose up --build --wait` pulled and built the four services and reached all healthy in **110 s**. `docker compose down` followed by `up --wait` took **20 s**.
The app imported psycopg 3.2.3 and pydantic-core as x86-64 binaries.
Record 1 and its matching `record.created` event were found after the down/up cycle and again after a reboot.
The checkout, `.env`, `.venv` and both named Docker volumes survived.
Student SSH returned in about 30 s after `systemctl reboot`, the boot ID changed, and all four containers restarted automatically.

The writable VS Code 1.148.0 preload, its commit `661626d0e72f97806550790a98fb87116c9db825`, and the five pinned extension versions matched the built profile.
The server bootstrap and `node` SHA-256 values were identical before and after the editor run.
An isolated desktop profile with Remote-SSH 0.128.0 loaded the checkout probe.
Its report passed in **15.542 s** with the saved remote edit, all four services in the integrated terminal, a definition inside `.venv/.../psycopg/connection_async.py`, `AsyncClient` completion, a cleared MD001 Markdown diagnostic, hovers for `database`, `httpx.AsyncClient` and `psycopg.AsyncConnection` (5.112 s, 1.701 s and 0.104 s), and HTTP `status: ok` through both VS Code forwards on ports 8080 and 5080.
Remote-SSH logged `Found existing installation at /home/student/.vscode-server...`, and the preload was unchanged after the connection.

This host's sandbox has a read-only `/run/user/1000`, and the scratch path is longer than a Unix socket permits.
The run set `XDG_RUNTIME_DIR=/tmp/vsc-rt` and disabled VS Code AI features in the isolated profile.
Both are host-only changes; the guest observations are unchanged.
This was a single-user run at 2 vCPU.
Timings at the requested 4-vCPU, 4-GiB baseline, concurrent first-use load, memory accounting, per-VM key rotation, desktop/server/extension upgrades, the guest mount check and the student-shell check remain open.

Local evidence is under `.scratch/dept-pilot.2026-12-08/`.
The passing report is `editor/editor-report.json`; the cold pull is in `compose-up.log` and the post-reboot state is in `post-reboot-state.log` and `record-verify-reboot.log`.
<!-- SECTION:NOTES:END -->
