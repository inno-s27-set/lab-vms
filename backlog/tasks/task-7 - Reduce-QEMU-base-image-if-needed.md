---
id: TASK-7
title: Reduce QEMU base image if needed
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:13'
labels:
  - qemu
milestone: m-1
dependencies: []
ordinal: 5000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Conditional work: only if the base needs to shrink further. The current flake image is a 1.63 GiB zlib-compressed QCOW2 (see implementation notes); both bundled sources stay bundled until a spike proves fetching on first rebuild works.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Any adopted saving is measured (compressed size, first-boot time to SSH, per-clone overlay growth) against the current image
- [ ] #2 Fresh clones verify QEMU boot, NoCloud provisioning and rootless Docker before adoption
- [x] #3 Measurements are recorded in implementation notes with date and conditions
- [ ] #4 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated evidence (added 2026-12-10 by TASK-11): dated entries moved from the retired VALIDATION.md/progress.md logs. Wording is preserved verbatim apart from link targets (surviving files relinked; links to retired files reduced to plain text or a TASK reference). Each heading names the acceptance criteria the entry supports; 'partial' entries do not by themselves satisfy a criterion.

### Migrated evidence: QCOW2 compression trial on 2026-12-03 Moscow — supports baseline for AC #1; AC #3 (recording — check deferred to the TASK-12 criteria rewrite); baseline measurements, 2026-12-03

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

QEMU 8.2.2 converted the unbooted preload-only template at `.scratch/preload-only/qemu/classroom-nixos.qcow2`.
Both compressed QCOW2 copies retained 20 GiB of virtual capacity.
Sizes are host file lengths.

| Artifact                                                  |         Bytes |  GiB |
| --------------------------------------------------------- | ------------: | ---: |
| Original QCOW2                                            | 4,999,741,440 | 4.66 |
| QCOW2 with `qemu-img convert -c` (zlib)                   | 1,750,269,952 | 1.63 |
| QCOW2 with `qemu-img convert -c -o compression_type=zstd` | 1,689,124,864 | 1.57 |
| Archive of the original QCOW2 with `zstd -T4 -6`          | 1,417,112,588 | 1.32 |

Both compressed QCOW2 copies passed `qemu-img check` and `qemu-img compare` against the original.
A fresh overlay passed `qemu-img check` and matched its zstd backing image in `qemu-img compare`.
The original archive `.scratch/qemu-compression.ACul20/qemu-original.qcow2.zst` passed `zstd -t`.
On 2026-12-07 Moscow, cleanup removed both generated variants and their obsolete test overlays.
Decompress the archive to repeat the conversions.

#### KVM boot comparison

On the same Intel i7-1165G7 host with NVMe storage and QEMU 8.2.2, three fresh clones of each image booted sequentially with four vCPUs, 4096 MiB RAM, Q35/OVMF, and separate NoCloud seeds and overlays.
The compressed base was the zlib conversion of the original template.
Before each boot, the harness advised eviction of that base file from the host page cache.
It measured elapsed time from immediately before QEMU launch to the first successful authenticated SSH command, polling approximately every 0.5 s.

| Base       | Fresh boot to SSH, seconds | Median, seconds | Reboot to SSH, seconds |
| ---------- | -------------------------- | --------------: | ---------------------: |
| Original   | 23.42, 20.39, 20.39        |           20.39 |                  21.10 |
| Zlib QCOW2 | 20.90, 20.39, 20.90        |           20.90 |                  21.11 |

The 0.51 s median difference was about one polling interval.
The six clones exposed all five preloaded extensions and ran rootless Docker with Compose available.
The final clone of each base kept its SSH host key and a student-home marker through reboot.
All six overlays passed `qemu-img check` after shutdown.
Logs are in `.scratch/qemu-boot-comparison.pNCXyF/`.

#### Compressed flake image

The shared-pin `qemu-image` build produced `qemu-x86_64.qcow2` at 1,750,073,344 bytes (1.63 GiB), a 65% reduction from the retained uncompressed template. `qemu-img info` reported zlib and a 20 GiB virtual disk. `qemu-img check` found no errors.
The offline flake check evaluated both guest architectures.
The image is retained at `.scratch/qemu-boot-comparison.pNCXyF/nix-image`, with its SHA-256 in `.scratch/qemu-boot-comparison.pNCXyF/nix-image.sha256`.

A fresh clone reached SSH in 25.93 s and rebooted to SSH in 26.14 s, keeping its host key and student-home marker.
One isolated VS Code 1.148.0 profile per image connected to each guest after reboot using Remote-SSH 0.128.0.
Both sessions reused the preloaded server and passed the remote edit and integrated-terminal checks.
Time from desktop launch to probe pass was 10.84 s on the original image and 8.11 s on the compressed flake image.
These are single-run desktop timings.

Rootless Compose built the observability app and started all four services using the temporary IPv4 DNS relay.
OpenObserve closed the first search request without a response.
During shutdown with Compose running, the student user manager was still stopping when the harness terminated QEMU at its 60 s deadline.
The overlay passed `qemu-img check` before recovery.
The first PostgreSQL record survived, and its event was unavailable after recovery.
A second record returned a matching `record.created` event.
After stopping Compose, rebooting the guest, and restarting Compose from its cached images, both the second record and its event remained available.
The overlay passed `qemu-img check` again after shutdown.

#### Candidates for further reduction

The guest's Nix store metadata reports about 931 MiB for the VS Code preload, 108 MiB for the Python, NixOS HTML, and Nix documentation outputs combined, and 143 MiB for the kernel module package.
These are NAR sizes before QCOW2 compression.
The image builder also copies the VS Code profile to the student home.
[Image recipe](../../vms/qemu/default.nix) · [Profile seed service](../../vms/vscode/preload.nix)

The closure analysis followed [Nixcademy's image guide](https://nixcademy.com/posts/minimizing-nixos-images/).
The [LowEndSpirit RAM tuning write-up](https://lowendspirit.com/discussion/11543/shrinking-nixos-ram-footprint-and-resource-requirements-to-the-bare-minimum) and [Natkr's live ISO experiment](https://natkr.com/2026-06-19-nixos-but-smol/) also informed the follow-up candidates.
The course requires in-guest NixOS rebuilds, SSH, and runtime kernel modules for the lab workload.
<!-- SECTION:NOTES:END -->
