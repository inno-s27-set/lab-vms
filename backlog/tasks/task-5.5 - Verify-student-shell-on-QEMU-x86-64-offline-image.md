---
id: TASK-5.5
title: Verify student shell on QEMU x86-64 offline image
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:12'
labels:
  - shell
  - qemu
milestone: m-1
dependencies: []
references:
  - testing.md#verify-the-student-shell
  - testing.md#boot-a-qemu-image-and-run-the-checks-automatically
parent_task_id: TASK-5
ordinal: 10000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The corrected configuration seeds a comment-only .zshrc to skip the first-run wizard; hosted run 227c1d9 passed the shell gate on CI images, and the 2026-12-08 plugin additions still need QEMU boot checks. This is the local fresh-overlay run on the corrected offline image.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Corrected x86-64 offline image and its integrity check are collected; base checksum recorded
- [ ] #2 tests/qemu-smoke.py --student-shell passes on a fresh four-vCPU overlay: first login without the wizard, quiet remote commands, Git and nix-shell completion, history across reconnect and reboot, customized .zshrc preserved
- [x] #3 Guest result and base checksum recorded in implementation notes
- [ ] #4 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated evidence (added 2026-12-10 by TASK-11): dated entries moved from the retired VALIDATION.md/progress.md logs. Wording is preserved verbatim apart from link targets (surviving files relinked; links to retired files reduced to plain text or a TASK reference). Each heading names the acceptance criteria the entry supports; 'partial' entries do not by themselves satisfy a criterion.

### Migrated evidence: Hosted student shell checks on 2026-12-07 Moscow — supports AC #2; partial — hosted CI shell gate passed; local corrected-offline-image run with the Dec 8 plugins open

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The manual run on `ci/student-shell-227c1d9` built commit `227c1d9`.
Both base images passed `qemu-img check`.
The runner booted each candidate with UEFI, four vCPUs, 4096 MiB RAM, a fresh overlay and NoCloud seed.
SSH used the guest host key verified from the serial console.
The table measures QEMU launch to authenticated student SSH on each boot.
The ARM64 runner installed `ipxe-qemu` before launching QEMU.
[Actions run](https://github.com/inno-s27-set/lab-vms/actions/runs/47844687687)

| Guest and accelerator | Runner image version                 | First SSH | SSH after reboot |
| --------------------- | ------------------------------------ | --------: | ---------------: |
| x86-64 KVM            | `ubuntu-24.04`, `20261129.29.1`      |    22.3 s |           23.2 s |
| ARM64 TCG             | `ubuntu-24.04-arm`, `20261129.199.1` |   141.6 s |          111.5 s |

Both guests passed quiet non-interactive SSH, interactive Zsh and Starship, Git and Nix completions, and history across reconnect and reboot.
The customized `.zshrc` retained its contents, owner and mode after reapplying tmpfiles and rebooting.
The shared SSH checks and Git checkout persistence passed, both guests powered off cleanly, and both overlays passed `qemu-img check`.
The workflow uploaded both QCOW2 images and their SHA-256 manifests.
The ARM64 Unkernel job passed its ext4 integrity check and uploaded its image.
GitHub lists 2027-02-05 as the expiration date for all three artifacts.
Job logs are under `.scratch/actions-smoke-47844687687/`.

### Migrated evidence: Student shell build attempts on 2026-12-07 Moscow — supports AC #1, #2; partial — build attempts and fixes before the corrected artifacts

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The corrected x86-64 offline build installed the pinned guest closure and assembled the partitioned raw disk. `qemu-img convert` failed with `No space left on device` at output byte offset 1,041,301,504.
The `qemu-image-preserve` output link was absent.
The earlier QCOW2 in the same scratch directory passed disk integrity and booted in x86-64 TCG, but the Zsh wizard interrupted the first interactive login before the history and reboot checks.

The ARM64 build attempt used QEMU 8.2.2 TCG on an Intel i7-1165G7 Linux host, with four guest vCPUs, 4096 MiB RAM and a separate builder overlay.
The first builder boot reached authenticated SSH in 218.4 s and failed to resolve `cache.nixos.org`.
A fresh builder overlay reached SSH in 219.7 s.
The temporary DNS relay reached the Nix cache and the build began copying its closure into the offline assembly root.
SSH then timed out.
The test harness sent SIGTERM to QEMU after the 90 s poweroff wait expired.
The cause of the SSH timeout is unconfirmed.
There was no corrected ARM64 image available for a boot check.

The build logs are under `.scratch/student-shell.9UhCC7/`.
The second ARM64 builder overlay and console are under `.scratch/student-shell-arm-builder.bvigw4yp/`.

The tracked `--student-shell` runner rejected the earlier x86-64 QCOW2 after verified SSH at 42.5 s.
The non-interactive check passed, and the first interactive login displayed the Zsh wizard.
The runner exited with status 1 and saved the transcript under `.scratch/qemu-smoke-x86_64.81zdp_o0/`.
`actionlint` passed on the updated workflow.

At 17:35 MSK the x86-64 retry had installed the closure and assembled the raw disk.
The corrected output link was pending.
A separate 36 GiB ARM64 builder overlay used the stopped builder disk as its read-only backing.
The overlay passed `qemu-img check` before restart, then reached verified SSH in 198.8 s with four vCPUs, 4096 MiB RAM and 28 GiB free in the guest.
The new build and runner logs are under `.scratch/student-shell-resume.wLStny9L/`.
[Shell check procedure](../../testing.md#boot-a-qemu-image-and-run-the-checks-automatically)

### Migrated evidence: First offline image and first-login wizard failure (progress.md) — supports AC #1, #2; partial — failure that motivated the .zshrc seeding fix

Source: `progress.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The first x86-64 offline QCOW2 passed `qemu-img check` and a fresh four-vCPU TCG guest reached NoCloud student SSH in 150.6 s.
The shell probe found Starship after Zsh's first-run wizard interrupted its input.
The probe stopped before reboot.
The non-interactive SSH check passed and the seeded `~/nixos-config` contained `student-shell.nix`.
The original image, checksum and guest log are under `.scratch/student-shell.9UhCC7/`, and the console logs are under `.scratch/qemu-smoke-x86_64.vgd8sebv/`.

### Migrated evidence: Comment-only .zshrc seeding fix (progress.md) — supports AC #1, #2; partial — isolated systemd creation-only test, 2026-12-07

Source: `progress.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The current module seeds a comment-only `.zshrc` to skip the wizard.
An isolated test with pinned systemd 262.2 verified that the creation-only rule writes a missing file and preserves the contents and `0600` mode of an existing file.
The corrected configuration passed `nix flake check --offline --no-build --all-systems path:./vms`.
The packaged source seeded a clean Git checkout and reproduced all three guest system derivations.
The department sample evaluated with Zsh, Starship, completion and persistent history on both x86-64 and ARM64.
These source checks are under `.scratch/student-shell-source.CbozmM/`.
<!-- SECTION:NOTES:END -->
