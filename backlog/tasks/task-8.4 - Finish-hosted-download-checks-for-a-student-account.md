---
id: TASK-8.4
title: Finish hosted download checks for a student account
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:13'
labels:
  - release
  - qemu
milestone: m-1
dependencies: []
references:
  - testing.md#download-and-verify-the-qemu-images
parent_task_id: TASK-8
ordinal: 18000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Maintainer downloads and checksum verification passed on 2026-12-05 and artifacts request 90 days of retention. Student-account download is unproven, and student bundle acceptance requires separate authorization (not this task).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 A student account can download both the x86-64 and ARM64 artifacts
- [ ] #2 SHA-256 checksums are verified from the student account
- [ ] #3 Retention is confirmed to cover the planned course use, with the expiry recorded
- [ ] #4 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated evidence (added 2026-12-10 by TASK-11): dated entries moved from the retired VALIDATION.md/progress.md logs. Wording is preserved verbatim apart from link targets (surviving files relinked; links to retired files reduced to plain text or a TASK reference). Each heading names the acceptance criteria the entry supports; 'partial' entries do not by themselves satisfy a criterion.

### Migrated evidence: Release artifact download on 2026-12-05 Moscow — supports AC #3; partial — maintainer download passed; student-account AC #1/#2 open

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The manual workflow at commit `23fdcea` on `ci/release-artifacts` uploaded each checked disk with its `SHA256SUMS` as a per-architecture artifact.
Both jobs used Nix 2.35.2.
The x86-64 job passed the forced-KVM probe, and each build step ran `qemu-img check` before the upload.
The artifacts expire on 2027-03-05 after the requested 90 days.
[Actions run](https://github.com/inno-s27-set/lab-vms/actions/runs/47539018234)

| Architecture | Runner image                         | Build and check | Upload | Image bytes   | SHA-256                                                            |
| ------------ | ------------------------------------ | --------------- | ------ | ------------- | ------------------------------------------------------------------ |
| x86-64       | `ubuntu-24.04`, `20261129.29.1`      | 4 min 23 s      | 31 s   | 1,749,483,520 | `8f1c0848dce729e56f3872d77d5b684b4a138009fdc3a4df7871a605a58e10e2` |
| ARM64        | `ubuntu-24.04-arm`, `20261129.199.1` | 4 min 29 s      | 15 s   | 1,367,932,928 | `5e07e9ab636fb93c39a7f766cae026d0a7ccc4dc1edb6836f898add58ac39044` |

Both archives were downloaded from the run's signed artifact URLs into `.scratch/release-artifacts-47539018234/`.
Their SHA-256 values matched the artifact API digests. `sha256sum -c SHA256SUMS` and `qemu-img check` passed for both disks.
The runners reported 79 GiB and 99 GiB free at the end of the x86-64 and ARM64 jobs.
Both disks subsequently booted.
x86-64 boot and Git check · ARM64 boot check Guest rebuild and rollback and downloading with a student account remain open for these artifacts.

### Migrated evidence: GitHub Actions build on 2026-12-05 Moscow — supports AC #3; partial — hosted build and artifact context

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The manual workflow ran at commit `365bcaf` with Nix 2.35.2 in daemon mode on both GitHub-hosted runners.
The KVM probe used the locked Nixpkgs VM helper and forced hardware acceleration.
[Actions run](https://github.com/inno-s27-set/lab-vms/actions/runs/47530398446)

| Architecture | Runner and image version             | Result                                                                                                                                                                                                                                                                                                            |
| ------------ | ------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| x86-64       | `ubuntu-24.04`, `20261129.29.1`      | The KVM probe passed in 22 s. The full build and `qemu-img check` passed in 5 min 34 s. The QCOW2 end offset was 1,749,155,840 bytes (1.63 GiB). The runner reported 85 GiB free before the probe and 78 GiB at the end. [Job](https://github.com/inno-s27-set/lab-vms/actions/runs/47530398446/job/145706058626) |
| ARM64        | `ubuntu-24.04-arm`, `20261129.199.1` | `/dev/kvm` was absent and the image build was skipped. The repository had no self-hosted runner available. [Job](https://github.com/inno-s27-set/lab-vms/actions/runs/47530398446/job/145706058308)                                                                                                               |

The generated x86-64 disk stayed on the runner.
Local copies of the job logs are under `.scratch/actions-qemu.b2nYVS/`.
<!-- SECTION:NOTES:END -->
