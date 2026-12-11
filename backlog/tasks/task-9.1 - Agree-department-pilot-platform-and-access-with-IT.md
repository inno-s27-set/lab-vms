---
id: TASK-9.1
title: Agree department pilot platform and access with IT
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-11 07:37'
labels:
  - department
milestone: m-1
dependencies: []
references:
  - vms/department.md#platform
  - vms/hyperv/README.md
parent_task_id: TASK-9
ordinal: 20000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The 2026-12-08 pilot was installed with nixos-anywhere on Hyper-V; what IT itself will do per student (import a VHDX or provision NixOS) is not yet agreed.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 IT confirms whether it imports a VHDX per guest or provisions NixOS itself
- [ ] #2 Private network, VM access lifecycle and course dates are agreed
- [ ] #3 How students receive the SSH destination and trusted host identity is agreed
- [ ] #4 One dedicated VM per student, guest sudo, editable NixOS source and an IT recovery route are confirmed
- [ ] #5 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-11 Moscow: maintainer clarified that IT receives x86_64 only; the ARM64 QEMU and Unkernel images remain local maintainer/student artifacts. Docs audit: the x86_64-only scope was not stated unambiguously before — department.md recorded x86-64 only as observed pilot evidence ("not a requirement") and also said "x86-64 and ARM64 guests are supported", and the root README's IT section named no architecture. Clarified in the living docs: department.md (new scope lines under Platform; profile sentence now qualifies the department guest as x86_64 only), root README IT section, vms/README.md department section, and vms/hyperv/README.md prerequisites (Gen2 x86_64 VM). Validation: `nix fmt` clean (0 changed), `python3 tests/check_docs.py .` passed. No image was rebuilt for this note.

EFI/GPT state verified on the retained CI-built x86_64 artifact `.scratch/release-artifacts-47539018234/x86_64/qemu-x86_64.qcow2` (SHA-256 `8f1c0848dce729e56f3872d77d5b684b4a138009fdc3a4df7871a605a58e10e2`): the GPT header at LBA1 (`EFI PART`, protective MBR type 0xEE) holds an ESP of type C12A7328 spanning 249 MiB and an ext4 root filling the 20 GiB disk. The extracted ESP is FAT with label ESP and contains `EFI/systemd/systemd-bootx64.efi`, the `EFI/BOOT/BOOTX64.EFI` fallback, a systemd-boot loader entry and the kernel/initrd `.efi` files. Source: `partitionTableType = "efi"` in vms/qemu/default.nix via nixpkgs `make-disk-image.nix` (GPT label, FAT32 ESP from 8 MiB to the 256M bootSize default, ext4 root). CI already produces this artifact: the `qemu-x86_64` matrix job in .github/workflows/ci.yml builds `packages.x86_64-linux.qemu-image` on ubuntu-24.04 with KVM (workflow_dispatch and release only, not pull requests), runs `qemu-img check`, boots the image under OVMF with fresh firmware variables in tests/qemu-smoke.py (which exercises the BOOTX64.EFI fallback implicitly), and uploads the image with SHA256SUMS (90-day retention). Gap: CI has no explicit partition-table assertion — `qemu-img check` verifies QCOW2 integrity only, so a future layout regression would surface only as a boot failure. Proposed assertion: read the first 34 sectors (`qemu-img dd`) and check the `EFI PART` header plus ESP type, or `sfdisk -l` on a sparse raw conversion; not implemented yet.

Hyper-V path: the GPT/ESP layout IT's platform needs already exists as configuration (vms/hyperv/disko.nix: GPT, 512M ESP type EF00, ext4 root; vms/hyperv/system.nix: systemd-boot with EFI variables, hv_* initrd modules, virtualisation.hypervGuest), but it is installed in place by maintainers with nixos-anywhere — there is no Hyper-V disk-image package and CI builds none (the hyperv configuration is only evaluated by the `--no-build` flake check). Converting the QEMU QCOW2 to VHDX was rejected and stays rejected: the QEMU initrd has virtio/SATA storage only and does not boot on the Gen2 synthetic SCSI controller. If AC #1 concludes that IT imports a VHDX per guest, the producible-in-CI route is a new `hyperv-image` package feeding the hyperv configuration (plus the disk-image module and disk size, which hyperv/system.nix does not import) through `make-disk-image.nix` with `partitionTableType = "efi"`, then `qemu-img convert -O vhdx` inside the derivation or CI step, because make-disk-image's formats are qcow2/qcow2-compressed/vdi/vpc/raw with no vhdx. That build runs a builder VM like the qemu-image job, so the ubuntu-24.04 KVM runner can build it; GitHub CI cannot boot-test Hyper-V itself, so the ceiling there is OVMF/QEMU boot of the raw or reconverted image plus GPT/ESP assertions, with the real import test left to the pilot. The vpc (legacy VHD) format was considered and not preferred for a Gen2 template. AC #1 (VHDX import vs IT provisions NixOS) remains open pending IT; nothing in this note decides it. Not run: no Hyper-V image built or imported, no CI GPT assertion added, pilot baseline still 2 vCPU / 3.7 GiB per TASK-9.2.
<!-- SECTION:NOTES:END -->
