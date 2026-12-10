---
id: TASK-8.1
title: Qualify rebuilds on the ARM64 offline QEMU image
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:13'
labels:
  - apple-silicon
  - qemu
  - rebuild
milestone: m-1
dependencies: []
references:
  - testing.md#build-and-boot-the-arm64-qemu-image
parent_task_id: TASK-8
ordinal: 15000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Rebuild checks on the offline recipe remain pending (see implementation notes). If the offline image cannot qualify, the plan fallback is a KVM-capable self-hosted ARM64 Linux runner.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 A student edit to the packaged /etc/nixos flake is tested with nixos-rebuild test and switched to on the ARM64 offline image
- [ ] #2 Reboot into the new generation and rollback are verified before the recipe is adopted
- [ ] #3 If the offline image fails to qualify, a KVM-capable self-hosted ARM64 Linux runner is used as the fallback and the decision is recorded
- [ ] #4 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated evidence (added 2026-12-10 by TASK-11): dated entries moved from the retired VALIDATION.md/progress.md logs. Wording is preserved verbatim apart from link targets (surviving files relinked; links to retired files reduced to plain text or a TASK reference). Each heading names the acceptance criteria the entry supports; 'partial' entries do not by themselves satisfy a criterion.

### Migrated evidence: Hosted build without KVM on ARM64 on 2026-12-05 Moscow — supports context for AC #3; hosted ARM64 build succeeded without KVM; offline qualification AC #1/#2 open

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The manual workflow at commit `107c703` ran on `ci/qemu-offline-check`.
Both jobs used Nix 2.35.2 and passed `qemu-img check`.
The step duration includes the image build and disk check.
[Actions run](https://github.com/inno-s27-set/lab-vms/actions/runs/47536985260)

| Architecture | Runner image version                 | Recipe               | KVM probe      | Build and check | QCOW2 end offset               | Free disk at end                                                                                 |
| ------------ | ------------------------------------ | -------------------- | -------------- | --------------- | ------------------------------ | ------------------------------------------------------------------------------------------------ |
| x86-64       | `ubuntu-24.04`, `20261129.29.1`      | `qemu-image`         | Passed in 16 s | 4 min 27 s      | 1,749,417,984 bytes (1.63 GiB) | 81 GiB [Job](https://github.com/inno-s27-set/lab-vms/actions/runs/47536985260/job/145726511532)  |
| ARM64        | `ubuntu-24.04-arm`, `20261129.199.1` | `qemu-image-offline` | Skipped        | 4 min 27 s      | 1,367,932,928 bytes (1.27 GiB) | 100 GiB [Job](https://github.com/inno-s27-set/lab-vms/actions/runs/47536985260/job/145726511751) |

The disks stayed on the runners.
Both build steps wrote the SHA-256 digest to their job summary.
The downloaded logs under `.scratch/actions-qemu-47536985260/` show the disk checks and byte offsets.
Boot, NoCloud SSH, guest rebuild and rollback, and physical Apple Silicon validation remain open.

### Migrated evidence: Offline disk assembly prototype on 2026-12-05 Moscow — supports AC #1, #2; partial — prototype disk only; student rebuild/rollback qualification open

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The workflow selects `qemu-image` on the x86-64 KVM runner and `qemu-image-offline` on the native ARM64 runner.
Both jobs check the QCOW2 and report build time, compressed byte count and SHA-256.
The offline recipe installs the guest closure and generation 1 with `nixos-install`, then assembles a 20 GiB GPT disk from FAT and ext4 filesystem images.
The existing first-boot service copies the bundled VS Code profile into the student home.
[Recipe](../../vms/qemu/offline-image.nix) · [Workflow](../../.github/workflows/ci.yml)

- The offline all-systems flake evaluation and workflow lint passed.
  The ARM64 derivation targets `aarch64-linux`, includes `EFI/BOOT/BOOTAA64.EFI`, and has an empty `requiredSystemFeatures` value.
- The first local attempt reached `nixos-install` and hit the Nix sandbox's user-namespace restriction during repartitioning.
  The revised recipe uses `systemd-repart` with preformatted partition images.
  On the x86-64 Linux host, it installed the closure and profile, assembled the GPT disk and reached QCOW2 compression.
  Disk integrity and guest boot checks were pending at the time of this log entry.
- The revised hosted workflow later completed the native ARM64 build.
  Guest rebuild and rollback and physical Apple Silicon validation remain open.

Local logs and the dedicated x86-64 TCG smoke procedure are under `.scratch/qemu-repart.KYXUmT/`.
<!-- SECTION:NOTES:END -->
