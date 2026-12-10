---
id: TASK-3.1
title: Run revised QEMU CI workflow and verify all gates
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:12'
labels:
  - ci
  - qemu
milestone: m-1
dependencies: []
references:
  - testing.md#run-the-qemu-ci-checks
  - testing.md#boot-a-qemu-image-and-run-the-checks-automatically
parent_task_id: TASK-3
ordinal: 4000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Plan steps 1-3 are one workflow run, not three separate runs: both QEMU jobs must pass the preload, shell, editor, persistence and rebuild checks before either uploads its image. Local x86-64 evidence passes the preload, Compose persistence/rebuild and desktop probe pieces (see implementation notes, 2026-12-07); hosted results for the revised workflow are pending.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Test VM images runs from the revised branch on x86-64 KVM and ARM64 TCG
- [ ] #2 Each job verifies the writable VS Code preload and all four pinned extension versions across reboot
- [ ] #3 Each job passes the student-shell checks
- [ ] #4 Each job produces a passing VS Code report: server preload reuse, a remote edit, all four Compose services from the integrated terminal, Python hover/completion/definition, and HTTP through both VS Code port forwards, under the current four-extension profile (markdownlint was removed 2026-12-09; fresh-guest revalidation is pending in progress.md)
- [ ] #5 The original PostgreSQL record and its OpenObserve event survive the reboot (verified before opening the editor) and again after Compose down/up, on each job
- [ ] #6 Student rebuild, booted generation and rollback across two reboots are verified on each job
- [ ] #7 Any DNS, dependency pull, startup or editor failure is investigated rather than waived
- [ ] #8 Both jobs upload images and checksums, with their editor reports, only after all checks pass
- [ ] #9 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated evidence (added 2026-12-10 by TASK-11): dated entries moved from the retired VALIDATION.md/progress.md logs. Wording is preserved verbatim apart from link targets (surviving files relinked; links to retired files reduced to plain text or a TASK reference). Each heading names the acceptance criteria the entry supports; 'partial' entries do not by themselves satisfy a criterion.

### Migrated evidence: CI preload check on 2026-12-07 Moscow — supports AC #2; partial — local x86-64 run; five-extension profile at the time, four-extension revalidation pending

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The revised smoke runner booted the retained x86-64 offline image in a fresh four-vCPU, 4096 MiB QEMU TCG overlay with restricted guest networking.
It verified pinned student SSH after **179.0 s**.
On that boot the student owned the writable VS Code profile, the 1.148.0 server and bootstrap matched the built preload, and the server CLI registered all five pinned extension versions.
The across-reboot result was pending at that point.
This run used the earlier offline image and the SSH preload check.

A separate fresh KVM overlay completed the SSH smoke and preload checks on the same base.
Pinned SSH took **64.7 s** on first boot and **37.4 s** after reboot.
Both boots verified the writable server and all five pinned extension versions, four online vCPUs, rootless Docker, and no failed system units.
The checkout and commit survived reboot, and `qemu-img check` passed after power-off.
The offline base SHA-256 was `e2a3d785e3198b6d77be3621eb77a36d21719fd17561b2e1450d4f16b48e5c54`.

Local evidence is in `.scratch/qemu-smoke-x86_64.9preufmn/` (TCG) and `.scratch/qemu-smoke-x86_64.ggq8m3t_/` (KVM).
[CI checks](../../testing.md#run-the-qemu-ci-checks)

### Migrated evidence: Compose persistence and rebuild on 2026-12-07 Moscow — supports AC #5, #6; partial — local x86-64 run

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The x86-64 image from [CI run 47844687687](https://github.com/inno-s27-set/lab-vms/actions/runs/47844687687) passed `SHA256SUMS` and `qemu-img check`.
A fresh 4-vCPU, 4096 MiB KVM overlay booted to pinned student SSH in **40.4 s**.
Exercise setup and image pulls used the temporary IPv4 DNS relay after the guest's default resolver failed.
The suite built the current observability app under rootless Docker, verified its native x86-64 Python imports, and found the first PostgreSQL record and its matching `record.created` event in OpenObserve.
Both persisted after Compose down/up.

The student tested and switched a staged NixOS module, committed it, and rebooted into the new generation.
Pinned SSH returned after **30.4 s**.
After rollback, SSH returned after **23.3 s** and the guest booted the original generation with the student's commit still in Git.
Both reboots retained the original record and event.
The guest powered off and its overlay passed `qemu-img check`.

The image and run log are under `.scratch/ci-current-image.ai6g3H/`.
The overlay and serial logs are in `.scratch/qemu-integration-x86_64.qsmun6e2/`.

### Migrated evidence: Desktop VS Code and Compose on 2026-12-07 Moscow — supports AC #4; partial — local x86-64 run; five-extension profile and Markdown lint at the time

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The earlier x86-64 offline image also started the stack in a fresh four-vCPU, 4096 MiB TCG overlay.
Its four container images reported `linux/amd64`.
The first PostgreSQL record and matching OpenObserve event survived reboot with Compose running.
That trial used the temporary IPv4 DNS relay and the current comment-only `.zshrc` to skip the first-login wizard on the older image.
Its serial and Compose logs are under `.scratch/qemu-vscode-x86_64.8_i6lo3j/`.

VS Code initially marked the probe extension as removed because the harness had copied it into a profile with an existing extension registry.
The harness now loads the probe with `--extensionDevelopmentPath`.
The retry booted the current CI artifact's KVM integration overlay with guest outbound networking restricted.
It verified the original record and event before connecting with VS Code 1.148.0 and Remote-SSH 0.128.0.
Remote-SSH reported finding the server, and the server and bootstrap hashes and inodes and all five extension versions matched before and after the connection.

The corrected probe reported `passed: true` in **13.0 s** from activation.
It saved a remote edit, saw all four Compose services from the integrated terminal, passed all three Python hover checks, resolved the psycopg definition into the locked `.venv`, found `AsyncClient` in completion, and detected and cleared Markdown MD001.
The app `/health` and OpenObserve `/healthz` returned healthy responses through the desktop forwards.
Clean power-off with the stack running took **3.1 s** from the SSH shutdown request to QEMU exit.
The overlay passed `qemu-img check` afterward.

The final report and Remote-SSH log are under `.scratch/qemu-editor-continuation.bqwldhi0/`.
The launcher and shutdown timing are in `.scratch/ci-current-image.ai6g3H/kvm-desktop-retry.log`.

### Migrated evidence: CI QEMU smoke runner on 2026-12-07 Moscow — supports AC #1; partial — local exercises of the smoke runner

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The CI smoke runner was exercised locally against both QCOW2 files from run `47539018234` using QEMU 8.2.2 on an Intel i7-1165G7 Linux host.
Each guest used four vCPUs, 4096 MiB RAM, a fresh overlay and NoCloud seed, and a console-verified SSH key.
QEMU restricted networking to the loopback SSH forward and attached no host directories.
The runs overlapped on the same host.
The table measures QEMU launch to authenticated SSH with the provisioned hostname.

| Guest and accelerator | First SSH | SSH after reboot |
| --------------------- | --------: | ---------------: |
| x86-64 KVM            |    36.6 s |           37.4 s |
| x86-64 TCG            |   161.1 s |          133.5 s |
| ARM64 TCG             |   244.3 s |          154.7 s |

All three guests passed the shared smoke checks on both boots, kept their Git commit and tracked file across reboot, and powered off cleanly.
The overlays passed `qemu-img check`.
The downloaded base files passed their SHA-256 manifests.
The updated image-build workflow passed `actionlint`.
Local logs are in `.scratch/qemu-smoke-x86_64.wdydsbce/`, `.scratch/qemu-smoke-x86_64.yssekjaa/` and `.scratch/qemu-smoke-aarch64.6lachp94/`.

A second local pass used the same downloaded images and fresh overlays, with the x86-64 KVM and ARM64 TCG runs overlapping.
The x86-64 guest reached SSH in 22.4 s on first boot and 23.3 s after reboot.
The ARM64 guest took 143.4 s and 108.3 s.
Both runs passed, including checkout persistence, clean poweroff and overlay integrity.
Logs are in `.scratch/qemu-smoke-x86_64.ppa72ejp/` and `.scratch/qemu-smoke-aarch64.m8s7km46/`.
[Runner procedure](../../testing.md#boot-a-qemu-image-and-run-the-checks-automatically)

### Migrated evidence: Hosted QEMU smoke checks on 2026-12-07 Moscow — supports AC #1, #8; partial — hosted smoke passed in the later run; full revised workflow still pending

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The manual workflow ran from `main` at `ef83889` with Nix 2.35.2.
Both QEMU candidates passed `qemu-img check` before the four-vCPU, 4096 MiB boot trials.
Build step time includes the integrity check and artifact staging.
SSH times measure authenticated student SSH with the provisioned hostname.
[Actions run](https://github.com/inno-s27-set/lab-vms/actions/runs/47710224480)

| Guest and accelerator | Runner and image version             | Build step | Boot and upload result                                                                                                                                                                                                            |
| --------------------- | ------------------------------------ | ---------: | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| x86-64 KVM            | `ubuntu-24.04`, `20261129.29.1`      | 4 min 22 s | SSH in 22.3 s on first boot and 23.2 s after reboot. Both smoke passes, checkout persistence and overlay integrity passed before upload. [Job](https://github.com/inno-s27-set/lab-vms/actions/runs/47710224480/job/146273943927) |
| ARM64 TCG             | `ubuntu-24.04-arm`, `20261129.199.1` | 4 min 41 s | QEMU exited before guest boot because `efi-virtio.rom` was missing. Upload was skipped. [Job](https://github.com/inno-s27-set/lab-vms/actions/runs/47710224480/job/146273943668)                                                  |

The workflow installs dependencies with `--no-install-recommends`.
Ubuntu's `ipxe-qemu` package supplies the missing virtio ROM.
The Unkernel job on the same ARM64 runner image passed `e2fsck -fn` and uploaded its ext4 image.
Job logs are in `.scratch/actions-smoke-47710224480/`.
[Ubuntu package files](https://packages.ubuntu.com/noble/all/ipxe-qemu/filelist) · [Unkernel job](https://github.com/inno-s27-set/lab-vms/actions/runs/47710224480/job/146273943923)

### Migrated evidence: 2026-12-09 four-extension profile change (progress.md header note) — supports AC #2, #4; fresh-guest revalidation pending

Source: `progress.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

On 2026-12-09 Moscow, markdownlint was removed from the guest preload (four Python extensions remain) and from maintainer linting, which is ESLint-only on the host.
The desktop probe no longer checks Markdown lint.
Fresh-guest image and probe revalidation remains pending; the dated entries below describe the previous five-extension profile.

### Migrated evidence: Workflow configuration recorded 2026-12-07 (progress.md) — supports context for AC #1; configuration as of 2026-12-07, not a result

Source: `progress.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

For manual image builds and release builds, both QEMU jobs are configured to run the student-shell and writable VS Code preload checks, the desktop Remote-SSH course probe, and the Compose persistence and NixOS rebuild and rollback checks before image upload.
The x86-64 job uses KVM and the ARM64 job uses TCG.
Each uses a pinned Linux desktop build for its architecture and uploads its own editor report.
Pull requests run the source checks.
[Workflow](../../.github/workflows/ci.yml) · [CI checks](../../testing.md#run-the-qemu-ci-checks)

### Migrated evidence: Desktop probe loading fix (progress.md digest sentence) — supports context for AC #4

Source: `progress.md` digest sentence preserved during the 2026-12-10 migration (TASK-11).

The desktop probe now loads from the checkout so VS Code activates it in the isolated profile (progress.md, 2026-12-07 digest of the Desktop VS Code and Compose entry in these notes).

Migrated-evidence pointer (2026-12-10): the hosted student-shell entry (run 227c1d9) is recorded canonically in TASK-5.5's implementation notes; it supports the hosted part of AC #3 here.

2026-12-10 Moscow: hosted source-gate failure in run 48532738122 at ca0e1b8 (Check lab source flake check, unkernel-config drv not valid on a fresh store under Nix 2.35.2) blocked the build matrix via needs before any QEMU job started. Root cause and fix are recorded in detail on TASK-3 (discard drvPath string context in check-config.nix; fresh-store Nix 2.35.6 flake check now passes). Hosted QEMU rerun remains pending a push; no criterion here is checked by that note.
<!-- SECTION:NOTES:END -->
