---
id: TASK-5.1
title: 'Shared acceptance: local QEMU x86-64 Linux guest'
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:12'
labels:
  - acceptance
  - qemu
milestone: m-1
dependencies:
  - TASK-3.1
references:
  - testing.md#shared-acceptance-test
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
- [ ] #9 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated evidence (added 2026-12-10 by TASK-11): dated entries moved from the retired VALIDATION.md/progress.md logs. Wording is preserved verbatim apart from link targets (surviving files relinked; links to retired files reduced to plain text or a TASK reference). Each heading names the acceptance criteria the entry supports; 'partial' entries do not by themselves satisfy a criterion.

### Migrated evidence: Automated SSH smoke checks on 2026-12-07 Moscow — supports AC #2; partial — downloaded x86-64 image

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The shared smoke runner passed on the x86-64 QCOW2 downloaded from run `47539018234`.
QEMU 8.2.2 used TCG on Linux with UEFI, four vCPUs, 4096 MiB RAM, a dedicated overlay and a NoCloud seed.
SSH was bound to loopback and pinned to the host key fingerprint from the guest console.
The runner confirmed four online vCPUs, zero failed system units, rootless Docker and a working Compose CLI.
It reconnected after reboot, observed a changed boot ID and confirmed the same Git commit on the persistent overlay.
The guest powered off cleanly and `qemu-img check` passed.
Logs are in `.scratch/vm-smoke-qemu.6nLUvh/`.
[Smoke check procedure](../../testing.md#run-the-vm-smoke-checks)

### Migrated evidence: Student configuration repository — supports AC #8; partial — seeded clean student-owned repo and staged module recognised; activation/switch/rollback open

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

A separate four-vCPU KVM overlay of the downloaded image booted the current NixOS configuration using `nixos-rebuild boot --elevate=sudo`.
The rebuild fetched 12 paths from the Nix cache, totaling 1.8 MiB downloaded, using a temporary address override for `cache.nixos.org`.

On first login to the updated generation, `~/nixos-config` was writable and owned by `student`.
Its clean baseline commit matched the source used to build the generation, and its flake evaluated offline to the running system.
The student staged a new NixOS module, verified its setting with offline flake evaluation, committed it, and cloned the observability exercise from a local Git bundle over the guest SSH connection.
The clean configuration repository and the exercise checkout survived reboot.
Both systemd managers reported zero failed units.
The guest powered off cleanly and the overlay passed `qemu-img check`.
The checkout activation and rollback sequence and first boot from a newly assembled image remain open.
Logs are in `.scratch/qemu-x86-git.4PA7Cn/updated.1MfKbA/`.

Migrated-evidence pointer (2026-12-10): the Compose persistence/rebuild and desktop-probe entries of 2026-12-07 are recorded canonically in TASK-3.1's implementation notes (local x86-64 runs); they partially support AC #3-#6 here, while clone-first from a course Git URL (AC #3) remains pending TASK-4.
<!-- SECTION:NOTES:END -->
