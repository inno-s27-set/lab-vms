---
id: TASK-9.1.1.3
title: Add Gym-bundled Hyper-V VHDX for IT department
status: In Progress
assignee: []
created_date: '2026-12-18T16:20:42Z'
updated_date: '2026-12-21T09:44:42Z'
labels:
  - department
  - nix
  - docker
dependencies: []
references:
  - vms/flake.nix
  - vms/hyperv/make-vhdx.nix
  - vms/gym/service.nix
  - .github/workflows/ci.yml
modified_files:
  - vms/flake.nix
  - vms/hyperv/make-vhdx.nix
  - vms/hyperv/system-image-gym.nix
  - .github/workflows/ci.yml
  - tests/gym-spike.py
  - vms/hyperv/README.md
  - vms/department.md
  - vms/README.md
  - testing.md
parent_task_id: TASK-9.1.1
type: feature
ordinal: 37000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The opt-in Debugging Gym bundle (seven pinned linux/amd64 images, zstd archives, verified by TASK-17/TASK-18) is only built into the local QEMU image (qemu-image-gym). Department guests are x86_64 Hyper-V Gen2 VMs handed over as the prebuilt hyperv-image VHDX, so a student on a department VM has no equivalent offline-first image and would need registry access for the same Gym images. Add a hyperv-image-gym variant that mirrors qemu-image-gym: the same hyperv system-image configuration plus the gym user service, assembled as a distinct VHDX artifact for IT, with CI build/check/boot-smoke coverage and living-doc updates. The plain hyperv-image stays unchanged and the real Hyper-V Gen2 import remains the TASK-9.1 pilot test.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 packages.x86_64-linux.hyperv-image-gym builds hyperv-gym-x86_64.vhdx (GPT, 512 MiB ESP, ext4 root) whose evaluated system closure contains the gym bundle and the gym-images user service, while the plain hyperv-image closure still contains neither (its shipped rebuild-source flake gains the new package, as with qemu-image-gym)
- [x] #2 A fresh guest booted from the bundled VHDX (converted to qcow2 for the local QEMU harness) loads and verifies all seven Gym images into rootless Docker via tests/gym-spike.py --bundled and skips unchanged images on reboot
- [ ] #3 The Test VM images workflow builds hyperv-gym-x86_64 on the x86_64 KVM runner, runs qemu-img and GPT checks, boot-smokes it under QEMU/OVMF, runs the bundled gym-spike step on the converted image, and uploads it deflated (compression 9) with SHA256SUMS
- [x] #4 Living docs (vms/hyperv/README.md, vms/department.md, vms/README.md tables, testing.md) describe the bundled variant, its size cost and how to build/verify it, with no stale statements about VHDX contents
- [x] #5 Dated implementation notes explain main decisions and tradeoffs including alternatives rejected, record validation evidence with dates/conditions/units, and record checks not run (real Hyper-V import, hosted rerun if not dispatched, VS Code editor check excluded for vhdx in CI) explicitly instead of inferring success
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Parametrize make-vhdx.nix by image baseName so the wrapper derivation and .vhdx filename follow config.image.baseName (plain hyperv-image output unchanged).
2. Add vms/hyperv/system-image-gym.nix (system-image + ../gym/service.nix + image.baseName hyperv-gym-x86_64) and eval it in vms/flake.nix as packages.x86_64-linux.hyperv-image-gym, mirroring qemu-image-gym extraModules wiring.
3. Add hyperv-gym-x86_64 CI matrix entry (ubuntu-24.04 KVM, vhdx, compression 9); the existing vhdx checks and QEMU/OVMF boot-smoke steps cover it by format.
4. Update living docs: vms/hyperv/README.md (bundled VHDX build/verify), vms/department.md, vms/README.md (artifact + package tables), testing.md (gym measurement section).
5. Validate: nix fmt, flake check --no-build --all-systems, YAML parse, derivation-closure evidence that plain hyperv-image lacks the bundle and the gym variant has it, full local hyperv-image-gym build (qemu-img + GPT checks), convert to qcow2 and run tests/gym-spike.py --bundled on a fresh clone; record sizes/times.
6. Record dated implementation notes and final summary in TASK-9.1.1.3; do not push or dispatch CI without authorization, and record the real Hyper-V import as not run.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-18 Moscow — implementation and local validation (this host: 8 threads, /dev/kvm for direct QEMU, 69 GiB free on the workspace filesystem after maintainer cleanup; Nix sandbox KVM was permission-denied so the disk-image builder VM fell back to TCG).

What landed. (1) vms/hyperv/make-vhdx.nix now derives the wrapper derivation name and .vhdx file name from config.image.baseName instead of hardcoding hyperv-x86_64, so a variant configuration produces its own artifact. (2) New vms/hyperv/system-image-gym.nix imports system-image.nix plus ../gym/service.nix and sets image.baseName to hyperv-gym-x86_64 via lib.mkForce (flake check caught the plain-vs-gym definition conflict at equal priority). (3) vms/flake.nix evaluates that configuration and exposes packages.x86_64-linux.hyperv-image-gym, mirroring qemu-image-gym; no new nixosConfiguration, so an in-guest rebuild with #hyperv does not include the gym service (documented in vms/hyperv/README.md). (4) CI: a hyperv-gym-x86_64 matrix entry (ubuntu-24.04, vhdx, compression 9 like hyperv-x86_64) and a gym step that converts the VHDX to QCOW2 and runs tests/gym-spike.py --bundled, mirroring the conversion the Hyper-V boot smoke already uses and the qemu-x86_64-gym step added concurrently in TASK-19. (5) tests/gym-spike.py gained --boot-timeout (default 360, matching qemu-smoke.py) replacing the hardcoded 180 s; see the first-attempt failure below. Living docs updated in vms/hyperv/README.md, vms/department.md, vms/README.md (both tables) and testing.md.

Decisions and alternatives rejected. Distinct hyperv-gym-x86_64 file/artifact name over reusing hyperv-x86_64: IT must tell the offline template from the plain one and the CI matrix expects file = artifact.format. Parametrising make-vhdx.nix over duplicating it: one GPT/ESP/conversion path to maintain. Package-only variant over a hyperv-gym nixosConfiguration: mirrors qemu-image-gym exactly; the configuration name students rebuild with stays #hyperv. Disk size unchanged at 20 GiB: the bundled guest here retained 9374330880 bytes free after the workload (below), and TASK-17 measured the same fit on QEMU. Separate CI matrix entry over a step inside the hyperv-x86_64 job: the TASK-9.1.1 decision (failure isolation, one artifact per entry). Converting qemu-image-gym's QCOW2 to VHDX rejected as before: no hv_* initrd modules, cannot boot Gen2 synthetic SCSI. VS Code editor check stays excluded for vhdx entries: the desktop Remote-SSH steps gate on format != vhdx, GitHub runners cannot boot Hyper-V itself, and a conversion-based editor run is possible (the basic smoke already boots the conversion) but was not plumbed; this mirrors plain hyperv-x86_64 and is recorded here rather than silently dropped. The maintainer asked whether VS Code checks run for this entry in CI; the answer is no, for the reasons above.

Evidence. Dry-run closure: the hyperv-image-gym derivation closure contains gym-bundle.drv and the gym-images unit derivations; the plain hyperv-image closure contains no gym-bundle. The plain hyperv toplevel drvPath differs from HEAD (kccn9spl... vs ds74abva...); derivation-show diffing attributes the propagation to the etc/activate inputs embedding the rebuilt rebuild-source, whose flake.nix now also exposes hyperv-image-gym — the same effect qemu-image-gym already has on its base image. Full local build: nix build path:./vms#packages.x86_64-linux.hyperv-image-gym ran 19:34-19:53 MSK (TCG fallback in the sandbox); hyperv-gym-x86_64.vhdx is 5142216704 bytes (virtual 20 GiB), SHA-256 93f5ee10fa3948cc793f54eff2c58ceaeb1fc5e29b5448448c4399850c97c56c, qemu-img check -f vhdx clean, check_gpt.py PASS (ESP 505 MiB at LBA 16384-1050623, root 19966 MiB at LBA 1050624-41940991), and the build log shows hv_vmbus/hv_storvsc/hv_netvsc as initrd root modules. Bundle rebuilt identical to TASK-18: seven .tar.zst archives totalling 598333537 bytes, manifest image IDs unchanged. Basic smoke on the QCOW2 conversion (tests/qemu-smoke.py, trial .scratch/qemu-smoke-x86_64.wkj3iwdv): verified student SSH after 149.6 s initial and 29.4 s reboot, no failed system units, persistence PASS. First bundled spike attempt (trial .scratch/gym-cakhw_og) timed out at the hardcoded 180 s SSH wait; its serial log shows cloud-init final and sshd-keygen completed with no failed units, and the 149.6 s smoke measurement explains the miss (Hyper-V first boot seeds the VS Code preload from the store copy — the TASK-9.1.1.2 dedup path — unlike the QEMU image's baked copy; TASK-17 measured 41.3 s initial SSH for the bundled QEMU guest). Rerun with --boot-timeout 360 (trial .scratch/gym-j77mv_mk, log .scratch/task9113/gym-spike-hyperv-bundled.log; fresh 4 vCPU/4096 MiB guest, loopback SSH only, network none builds, pull never): SSH after 148.9 s; Initial images: 0 with Verified loaded for all seven archives and every image ID matching the manifest; images ready 522.5 s; initial Used 9560891392 bytes, Avail 9802440704, Docker root 4178755584, overlay allocated 5530832896; first deployment 179.0 s and second 70.3 s served the changed source with the PostgreSQL retained row intact (initial Used 9987706880/9989001216, Docker 4605468672/4606750720); reboot SSH 23.2 s, images ready 23.9 s, Initial images: 9 with Verified unchanged for all seven. n=1 per arm on this host; deployment and load times vary with host load (TASK-18 QEMU bundled arm was 326.7 s images-ready), so no speed claim is made against QEMU. Validation of the tree: nix fmt clean, lychee --offline 0 errors, nix flake check --no-build --all-systems path:./vms passing including hyperv-image-gym, ci.yml YAML parses with the hyperv-gym-x86_64 entry (vhdx, compression 9) and the new step's shell passes bash -n.

Not run, explicitly: the hosted Test VM images run for hyperv-gym-x86_64 (needs push/dispatch authorization; AC #3 covers the workflow wiring, which is proven locally by the equivalent build/check/smoke/spike steps above); a real Hyper-V Gen2 import/boot (TASK-9.1 pilot with IT, unchanged); the desktop VS Code editor check on this guest (excluded in CI for vhdx, see decision above); ARM64 and system/rootful Docker (the bundle pins linux/amd64 rootless only, as in TASK-17/18). The built VHDX and converted QCOW2 are retained under .scratch/task9113/ and the spike trial under .scratch/gym-j77mv_mk.

2026-12-21 supersession note (dated, historical notes above unchanged): the Gym-bundled Hyper-V variant is being renamed by TASK-20 to the generic preload variant for lecture-polls: package hyperv-image-preload, file hyperv-preload-x86_64.vhdx, module vms/hyperv/system-image-preload.nix, service lab-images, bundle lab-bundle. AC#3 (CI builds hyperv-gym-x86_64) is superseded by the renamed entry; re-evaluate against TASK-20 evidence. The real Hyper-V Gen2 import pilot test remains outstanding and unchanged.
<!-- SECTION:NOTES:END -->
