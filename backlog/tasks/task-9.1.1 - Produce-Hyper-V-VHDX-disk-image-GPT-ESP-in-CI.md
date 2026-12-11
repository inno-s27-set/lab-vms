---
id: TASK-9.1.1
title: Produce Hyper-V VHDX disk image (GPT/ESP) in CI
status: In Progress
assignee: []
created_date: '2026-12-11 10:26'
updated_date: '2026-12-11 11:18'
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

6. CI fix follow-up (2026-12-11): wrap both check_gpt.py invocations in ci.yml step 'Build and check disk image' in the same nix shell nixpkgs#qemu-utils that already runs qemu-img check, so qemu-img is on PATH; validate YAML/shell locally reproducing the exact wrapped invocation against a tiny GPT image with qemu-img stripped from PATH; nix fmt + check_docs.py; commit with run 48769337692 cited; push and dispatch rerun; if the vhdx QEMU smoke then fails on hv_* units without /dev/vmbus, verify from serial log before any ConditionPathExists fix.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-11 Moscow: implementation progress. Added vms/hyperv/system-image.nix (hyperv system + disk-image module, 20 GiB disk, serial console, virtio initrd modules for the QEMU smoke only) and vms/hyperv/make-vhdx.nix (make-disk-image partitionTableType=efi, bootSize 512M to match disko ESP, raw then qemu-img convert -O vhdx in a wrapper derivation); exposed as packages.x86_64-linux.hyperv-image. Chose a separate CI matrix entry over an extra step in the x86 job: failure isolation (a failing VHDX step must not block the qemu-x86_64 artifact upload), parallel runners/disk, and the existing one-artifact-per-entry convention; the cost is duplicated job setup. Added tests/check_gpt.py (asserts protective MBR, EFI PART header, ESP + Linux filesystem partition types via qemu-img dd) and wired it into both the qcow2 and new vhdx CI cases; the vhdx boot smoke converts to QCOW2 and runs tests/qemu-smoke.py basic mode, with editor/integration steps guarded out for vhdx. Verified locally: flake check --no-build --all-systems passes, workflow YAML parses with intended conditions, check_gpt.py passes on the retained GPT qcow2 and rejects an unpartitioned image, qemu-img check -f vhdx works on QEMU 8.2.2 (tiny test image), nix fmt + check_docs.py pass. Local full build: started 13:28 Moscow, killed at maintainer direction after ~32 min still in guest-closure phase (this sandbox has no /dev/kvm; store activity confirmed progress but the disk-image derivation had not started); outputs deleted. First full build/smoke is therefore the hosted CI run triggered for this change; its result is recorded in a follow-up note. Real Hyper-V Gen2 import/boot remains untested (needs IT pilot, TASK-9.1 AC #1 still open) and is not inferred from the QEMU smoke.

2026-12-11 Moscow — HANDOVER: CI run 48769337692 failed at the new GPT check; one-line fix specified, then rerun. Read this note first.

STATE OF THE WORK
- Committed and pushed: `eff6181 feat(lab): build Hyper-V VHDX GPT image in CI` on `main` (origin github.com/inno-s27-set/lab-vms). Working tree otherwise clean except pre-existing untracked TODO.md (leave it alone) and backlog note edits.
- Delivered in eff6181: `vms/hyperv/system-image.nix` (hyperv system + disk-image module, 20 GiB, serial console, virtio initrd modules for the QEMU smoke only), `vms/hyperv/make-vhdx.nix` (make-disk-image `partitionTableType="efi"`, `bootSize="512M"` matching disko ESP, raw -> `qemu-img convert -O vhdx` wrapper), `packages.x86_64-linux.hyperv-image` in vms/flake.nix, `tests/check_gpt.py`, CI matrix entry + vhdx case + boot-smoke step, and living-doc updates (vms/hyperv/README.md prebuilt-VHDX section, vms/department.md, vms/README.md tables, testing.md artifact list).
- Design decision to preserve: separate CI matrix entry for hyperv-x86_64 instead of an extra step in the qemu-x86_64 job (failure isolation so a broken VHDX step cannot block the QEMU artifact upload, parallel runner/disk, one-artifact-per-entry convention). The maintainer questioned this; if they prefer the step variant, only ci.yml wiring changes (conditions/guards), package and scripts stay.

CI RUN 48769337692 (workflow_dispatch on eff6181, https://github.com/inno-s27-set/lab-vms/actions/runs/48769337692)
- Check lab source (149929140513): success.
- hyperv-x86_64 on ubuntu-24.04 (149929698920): FAILURE at step 5 "Build and check disk image" — but the image itself built: log shows `hyperv-x86_64-vhdx` drv built, `qemu-img info` printed file format vhdx, virtual size 20 GiB, disk size 4.64 GiB, file length 5.16 GiB, and `qemu-img check -f vhdx` printed "No errors were found on the image."
- qemu-x86_64 (149929699025) and qemu-aarch64 (149929699022): FAILURE at the same step, after their images built and passed `qemu-img check -f qcow2`.
- unkernel-aarch64 (149929698972): still in_progress when this note was written (ext4 branch does not call check_gpt.py; check its final conclusion first thing).
- All later steps (smoke, editor, integration, uploads) were skipped in the failed jobs, so NO artifact was uploaded by this run and the Hyper-V boot smoke has not run yet.

ROOT CAUSE (exact, from the hyperv job log ~11:09:45Z)
`tests/check_gpt.py` line 29 in `read_header()` calls `qemu-img dd`, but at step 5 the runner PATH has no qemu-img: the apt-installed qemu-utils only arrive in the later "Install QEMU smoke test dependencies" step, and the working `qemu-img check` in step 5 runs inside a transient `nix shell ... nixpkgs#qemu-utils` that exits immediately. Traceback: `FileNotFoundError: [Errno 2] No such file or directory: 'qemu-img'` (check_gpt.py:106 -> main:54 -> read_header:29). This is a wiring bug in the new check only; the script itself passed locally against the retained GPT qcow2 and a negative zero image.

FIX FOR THE NEXT SESSION (apply, commit, rerun)
In .github/workflows/ci.yml step "Build and check disk image", wrap both python3 invocations in the same nix shell that provides qemu-img, e.g. replace `python3 tests/check_gpt.py "$image" qcow2` (and the vhdx twin) with:
  nix shell --no-write-lock-file --inputs-from path:./vms nixpkgs#qemu-utils --command sh -c 'python3 tests/check_gpt.py "$1" "$2"' _ qcow2 "$image"
(adjust "$2"/format per branch). Alternatives rejected: moving the apt dependency step before the build step (touches ARM jobs and step ordering for one binary), resolving a qemu-utils store path into an env var (more plumbing than the nix-shell wrap).
Then: `nix fmt` (root), `python3 tests/check_docs.py .`, commit (suggested: `fix(lab): run GPT check with qemu-utils on PATH`, body must state this root cause and cite run 48769337692), push to main, and dispatch again: `gh workflow run ci.yml --ref main`. Watch the hyperv-x86_64 job: expected path is build -> vhdx check + GPT pass -> "Check Hyper-V image boots under QEMU/OVMF" (converts vhdx to qcow2, runs tests/qemu-smoke.py basic mode) -> upload `hyperv-x86_64` artifact (hyperv-x86_64.vhdx + SHA256SUMS). Also confirm qemu-x86_64/qemu-aarch64 pass end-to-end again (they now also run check_gpt.py).
Known possible next failure to investigate if the smoke step fails: tests/guest-smoke.sh asserts zero failed systemd units; hypervGuest daemons (hv_kvp_daemon etc.) under QEMU have no /dev/vmbus. If that is the failure, the principled fix is ConditionPathExists=/dev/vmbus on those units in vms/hyperv/system-image.nix (units still run on real Hyper-V) — verify from the serial log first, do not suppress the assertion.
While a run is in progress, per-job logs are fetchable via `gh api repos/inno-s27-set/lab-vms/actions/jobs/<job_id>/logs` (the `gh run view --log` form refuses until the whole run completes). Job ids are in the run view output.

AFTER A GREEN RERUN (acceptance evidence still owed)
- Download the artifact (`gh run download <id> --name hyperv-x86_64`), verify `sha256sum -c SHA256SUMS`, `qemu-img check -f vhdx`, and `python3 tests/check_gpt.py <file> vhdx`; record size + SHA-256.
- Extract the ESP from the downloaded vhdx (qemu-img dd the ESP partition, mdir) and confirm systemd-bootx64.efi + EFI/BOOT/BOOTX64.EFI; extract initrd.efi and confirm hv_vmbus/hv_storvsc/hv_netvsc present (zstd -dc | cpio -t | grep). This closes AC #1/#2 with artifact-level evidence.
- Real Hyper-V Gen2 import/boot is still NOT proven by any of this (CI cannot boot Hyper-V); it remains the IT pilot test under TASK-9.1 AC #1, which stays open. Do not check it off from CI evidence.
- AC #3 (docs) is done in eff6181. AC #4 (these notes) is satisfied by this note plus the result note to append after the rerun.

LOCAL BUILD STATUS (for completeness)
A local full build was started 13:28 Moscow and killed at maintainer direction after ~32 min still in the guest-closure phase (no /dev/kvm in that sandbox; store activity showed progress). No local vhdx exists; the CI build above is the first full build and it succeeded at the derivation level.

2026-12-11 Moscow: CI fix applied locally (rerun pending at note time). Reconfirmed root cause in job 149929698920 log: vhdx built (20 GiB virtual, 5.16 GiB file), qemu-img check -f vhdx passed, then tests/check_gpt.py:29 FileNotFoundError 'qemu-img' — the transient nix shell for qemu-img check exits before the bare python3 invocation, and apt qemu-utils only arrive in a later step. Fix: in .github/workflows/ci.yml step 'Build and check disk image', both qcow2 and vhdx branches now run check_gpt.py inside the same nixpkgs#qemu-utils nix shell (sh -c wrapper). Deviation from the handover snippet above, caught by local reproduction: the snippet passed format as $1 and image as $2, i.e. swapped versus the script's argv (image, format) — argparse rejected the image path as an invalid format choice; corrected order is _ "$image" qcow2|vhdx. Alternatives remain as rejected in the handover (moving the apt step earlier touches ARM ordering; resolving a store path is more plumbing). Local validation: ci.yml parses (ruby YAML), extracted step passes bash -n; tiny 200 MiB GPT images built with sfdisk and converted to qcow2/vhdx tested with qemu-img stripped from PATH (symlink-only bin dir): plain invocation reproduces the CI FileNotFoundError (exit 1); the exact wrapped invocation passes for both formats (ESP 50 MiB, Linux root 148 MiB), qemu-img resolving to the nix-store qemu-utils 11.1.2 binary; a zeroed raw image correctly fails with 'missing protective MBR' (negative control). nix fmt: 0 changed; python3 tests/check_docs.py .: passed. Not yet run: hosted rerun (will record its run id and per-job results, incl. whether the vhdx QEMU smoke hits hv_* units without /dev/vmbus), artifact ESP/initrd extraction checks from the handover 'after a green rerun' list, and any real Hyper-V Gen2 import/boot (still the IT pilot test under TASK-9.1 AC #1). unkernel-aarch64 job of run 48769337692 was still in_progress at check time; it does not call check_gpt.py.
<!-- SECTION:NOTES:END -->
