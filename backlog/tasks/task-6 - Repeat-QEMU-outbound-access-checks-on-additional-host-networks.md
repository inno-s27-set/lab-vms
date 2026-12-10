---
id: TASK-6
title: Repeat QEMU outbound access checks on additional host networks
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:13'
labels:
  - qemu
  - network
milestone: m-1
dependencies: []
references:
  - testing.md#repeat-the-qemu-exercise-checks
ordinal: 4000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Outbound Git, registry and package access passed on this host only with the temporary IPv4 DNS relay after the default resolver failed for public GitHub. Additional supported host networks, including the Nix binary cache and when first use needs the relay, are unproven.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Outbound Git clone/fetch succeeds on additional supported host networks with the shared-pin image
- [ ] #2 Container registry pulls succeed on those networks
- [ ] #3 Python package access succeeds on those networks
- [ ] #4 Nix binary cache access is verified on those networks
- [ ] #5 Per network, it is checked and recorded whether first use needs the IPv4 DNS relay
- [ ] #6 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated evidence (added 2026-12-10 by TASK-11): dated entries moved from the retired VALIDATION.md/progress.md logs. Wording is preserved verbatim apart from link targets (surviving files relinked; links to retired files reduced to plain text or a TASK reference). Each heading names the acceptance criteria the entry supports; 'partial' entries do not by themselves satisfy a criterion.

### Migrated evidence: x86-64 Git on 2026-12-07 Moscow — supports AC #1, #5; partial — this host only, via temporary Git address override after the default resolver failed

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The downloaded `qemu-x86_64.qcow2` from run `47539018234` passed its SHA-256 manifest and `qemu-img check`.
QEMU 8.2.2 booted it with KVM, UEFI, four vCPUs and 4096 MiB RAM on an Intel i7-1165G7 Linux host.
The test used a dedicated QCOW2 overlay and NoCloud seed, with host file sharing disabled.
The first boot and the reboot each reached student SSH with the verified host key in **23 s**.

Git 2.56.1 ran as `student` on the guest's ext4 disk.
The student cloned a test repository, created a branch, staged and committed an edit, pushed to a bare repository on the guest, and fetched the branch back.
The commit matched at both ends, `git fsck --full` passed, and the branch, commit and checkout files survived reboot.

With the default QEMU resolver at `10.0.2.3`, the guest could not resolve `github.com`.
A retry with a host-resolved IPv4 address supplied through Git's per-command `http.curloptResolve` cloned the public `octocat/Hello-World` repository over HTTPS in **0.893 s**, fetched from origin, and passed `git fsck --full`.
Course repository access with student credentials still needs a test once its URL is available.
The guest powered off cleanly and the overlay passed `qemu-img check`.
Logs are in `.scratch/qemu-x86-git.4PA7Cn/`.
<!-- SECTION:NOTES:END -->
