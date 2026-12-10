---
id: TASK-8.3
title: Test packaged student experience on Apple Silicon and x86-64
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:13'
labels:
  - apple-silicon
  - qemu
milestone: m-1
dependencies: []
references:
  - testing.md#download-and-verify-the-qemu-images
parent_task_id: TASK-8
ordinal: 17000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
This task provides the short host-side launch procedure and runs the shared checklist on physical hardware; the checklist instance itself is tracked in the shared-acceptance subtask. Cold-boot, editor-readiness, Compose and host-memory measurements on an 8 GB Mac are required before claiming support for that memory size.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Short launch procedure with host QEMU, firmware and seed tools is provided; Nix and Docker stay inside the guest
- [ ] #2 Each CI-built candidate's SHA-256 is verified and it is booted with a fresh overlay
- [ ] #3 On physical Apple Silicon: HVF acceleration, per-instance NoCloud and loopback SSH verified
- [ ] #4 Shared checklist runs with native ARM64 container images and Python extensions on the Mac, and repeats with native x86-64 dependencies on x86-64 Linux
- [ ] #5 Cold boot, editor readiness, cold Compose and total host memory are recorded on an 8 GB Mac before claiming support for that memory size
- [ ] #6 Untested host or macOS versions are recorded explicitly
- [ ] #7 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated evidence (added 2026-12-10 by TASK-11): dated entries moved from the retired VALIDATION.md/progress.md logs. Wording is preserved verbatim apart from link targets (surviving files relinked; links to retired files reduced to plain text or a TASK reference). Each heading names the acceptance criteria the entry supports; 'partial' entries do not by themselves satisfy a criterion.

### Migrated evidence: Downloaded ARM64 artifact boot on 2026-12-06 Moscow — supports AC #2; partial — TCG on x86-64 Linux

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The downloaded `qemu-aarch64.qcow2` from artifact `15940254117` passed its SHA-256 manifest and `qemu-img check`.
On an x86-64 Intel i7-1165G7 Linux host, QEMU 8.2.2 used TCG, the `virt` machine, `cortex-a72`, a RAM framebuffer, four vCPUs, 4096 MiB RAM, and AAVMF 2024.02.
The test used a fresh QCOW2 overlay and firmware variables, a read-only NoCloud ISO on VirtIO block, and loopback SSH forwarding.
Host file sharing and guest outbound access were disabled.
[GitHub Actions artifact](https://github.com/inno-s27-set/lab-vms/actions/runs/47539018234/artifacts/15940254117)

UEFI booted to the `ttyAMA0` console, with ext4 on `/dev/vda2` and the FAT ESP on `/dev/vda1`.
NoCloud read the seed from `/dev/vdb` and applied the hostname and student login key.
Student SSH with the host key verified against the serial console succeeded at **198 s** from launch, including a retry with a longer key-scan timeout.
The guest reported `aarch64` and four CPUs.
The booted generation matched the installed Nix profile, its Nix store registration was readable, and the bundled `/etc/nixos` flake evaluated offline to the booted system.
The writable VS Code Server profile contained five extension directories.
Rootless Docker and Compose 5.7.1 responded, with zero failed system units.

The guest reached pinned SSH **130 s** after QEMU relaunched from a guest reboot.
The hostname, host key, booted generation, and a student-home test file persisted.
Rootless Docker responded and there were zero failed system units after reboot.
The guest powered off cleanly and the overlay passed `qemu-img check`.
Guest rebuild and rollback remain open, along with physical Apple Silicon HVF.

The same QEMU version aborted with `-cpu max` both through UEFI and when booting the kernel and initrd extracted from the artifact.
QEMU reported an assertion in `regime_is_user`.
Test logs are in `.scratch/qemu-aarch64-artifact-smoke.2ShKFO/`, with the two aborts in `.scratch/qemu-aarch64-artifact-smoke.PXCiEZ/` and `.scratch/qemu-aarch64-artifact-direct.CGmbTH/`.
<!-- SECTION:NOTES:END -->
