---
id: TASK-9.1.1
title: Produce Hyper-V VHDX disk image (GPT/ESP) in CI
status: In Progress
assignee: []
created_date: '2026-12-11 10:26'
updated_date: '2026-12-11 11:02'
labels:
  - department
dependencies: []
references:
  - vms/hyperv/system.nix
  - vms/hyperv/disko.nix
  - vms/qemu/default.nix
  - .github/workflows/ci.yml
parent_task_id: TASK-9.1
ordinal: 28000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
IT asks for EFI and GPT in VM images and receives x86_64 only. The QEMU x86_64 image already has a GPT/ESP layout and is built in CI, but converting it to VHDX does not boot on Hyper-V Gen2 because its initrd has virtio/SATA storage only (verified: 0 hv_* modules). The hyperv configuration (systemd-boot, hv_vmbus/hv_storvsc/hv_netvsc in initrd, virtualisation.hypervGuest, disko GPT layout) exists only as an nixosConfigurations entry installed in place by maintainers with nixos-anywhere; no disk-image package produces a clonable Hyper-V template and CI builds none. This subtask adds that package and CI job so a GPT/ESP VHDX artifact can be handed to IT, without prejudging TASK-9.1 AC #1 (whether IT imports a VHDX per guest or provisions NixOS itself).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 packages.x86_64-linux.hyperv-image builds a .vhdx whose disk is GPT with a FAT ESP carrying systemd-boot and the EFI/BOOT/BOOTX64.EFI fallback plus an ext4 root, and whose initrd contains hv_vmbus, hv_storvsc and hv_netvsc
- [ ] #2 The Test VM images workflow builds the VHDX on the x86_64 KVM runner (workflow_dispatch/release), verifies image integrity and the GPT layout explicitly, boot-smokes the image under OVMF/QEMU, and uploads the .vhdx with SHA256SUMS
- [ ] #3 Living docs (vms/hyperv/README.md, vms/department.md, vms/README.md build tables, testing.md) describe the VHDX artifact and no longer state that no Hyper-V disk-image output exists; the nixos-anywhere in-place path remains documented for the static-IP pilot variant
- [ ] #4 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run (for example a real Hyper-V import/boot test) is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Research make-disk-image builder requirements (builder VM storage modules, output filename/format handling) in the pinned nixpkgs, and qemu-smoke.py modes/conditions in ci.yml. 2. Add vms/hyperv/image.nix (or flake wiring): eval hyperv system.nix + disk-image module (diskSize 20GiB, baseName, console param, virtio+hv initrd modules if the builder VM needs them), make-disk-image partitionTableType=efi with bootSize 512M to match disko ESP, contents = rebuild source + VS Code preload, then qemu-img convert raw->vhdx in a wrapper derivation; expose packages.x86_64-linux.hyperv-image. 3. Add tests/check_gpt.py (qemu-img dd first 34 sectors; assert EFI PART + ESP type) and wire it into ci.yml for qcow2/vhdx; add vhdx matrix entry (ubuntu-24.04 KVM), guarded OVMF boot smoke via vhdx->qcow2 conversion, editor/integration steps excluded for vhdx, artifact upload unchanged. 4. Validate locally: flake check --no-build, build hyperv-image, verify GPT/ESP contents and hv initrd modules, run qemu-smoke boot on the converted image. 5. Update living docs and re-run nix fmt + check_docs.py; record dated evidence (including not-run Hyper-V import) in implementation notes.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-11 Moscow: implementation progress. Added vms/hyperv/system-image.nix (hyperv system + disk-image module, 20 GiB disk, serial console, virtio initrd modules for the QEMU smoke only) and vms/hyperv/make-vhdx.nix (make-disk-image partitionTableType=efi, bootSize 512M to match disko ESP, raw then qemu-img convert -O vhdx in a wrapper derivation); exposed as packages.x86_64-linux.hyperv-image. Chose a separate CI matrix entry over an extra step in the x86 job: failure isolation (a failing VHDX step must not block the qemu-x86_64 artifact upload), parallel runners/disk, and the existing one-artifact-per-entry convention; the cost is duplicated job setup. Added tests/check_gpt.py (asserts protective MBR, EFI PART header, ESP + Linux filesystem partition types via qemu-img dd) and wired it into both the qcow2 and new vhdx CI cases; the vhdx boot smoke converts to QCOW2 and runs tests/qemu-smoke.py basic mode, with editor/integration steps guarded out for vhdx. Verified locally: flake check --no-build --all-systems passes, workflow YAML parses with intended conditions, check_gpt.py passes on the retained GPT qcow2 and rejects an unpartitioned image, qemu-img check -f vhdx works on QEMU 8.2.2 (tiny test image), nix fmt + check_docs.py pass. Local full build: started 13:28 Moscow, killed at maintainer direction after ~32 min still in guest-closure phase (this sandbox has no /dev/kvm; store activity confirmed progress but the disk-image derivation had not started); outputs deleted. First full build/smoke is therefore the hosted CI run triggered for this change; its result is recorded in a follow-up note. Real Hyper-V Gen2 import/boot remains untested (needs IT pilot, TASK-9.1 AC #1 still open) and is not inferred from the QEMU smoke.
<!-- SECTION:NOTES:END -->
