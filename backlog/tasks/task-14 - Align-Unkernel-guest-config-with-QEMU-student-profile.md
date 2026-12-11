---
id: TASK-14
title: Align Unkernel guest config with QEMU student profile
status: Done
assignee: []
created_date: '2026-12-11 06:22'
updated_date: '2026-12-11 06:23'
labels: []
milestone: m-1
dependencies: []
type: chore
ordinal: 24000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Unkernel is a local guest like QEMU, but vms/unkernel/nix/configuration.nix hand-duplicated a subset of the shared student profile instead of importing student.nix. The copy drifted from the QEMU guest: SSH forwarding and authentication policy, linger, immutable users, student group, documentation and package list all differed. Align the student-visible config with QEMU ARM64 and keep only documented local-runtime and platform differences.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Unkernel imports the shared student profile; no duplicated student account, package-list or nix-ld definitions remain in its configuration
- [x] #2 Evaluated Unkernel config matches QEMU ARM64 on student account (linger, locked password, users group, immutable users), SSH policy (publickey only, no agent/X11 forwarding, local TCP/stream-local forwarding), student packages and documentation, with no global LD_LIBRARY_PATH
- [x] #3 The unkernel-config source check asserts the parity properties above and passes under flake check
- [x] #4 Living docs list the remaining intentional differences from QEMU (pinned kernel and immutable root, persistent data disk, rootful lab-crun Docker, networkd networking, local-only provisioning without NoCloud/lab-admin/firewall/fail2ban)
- [x] #5 Implementation notes explain the main decisions, rejected alternatives and tradeoffs, and record explicitly which checks were not run (no guest boot)
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
## 2026-12-11 — Align with the shared student profile

Method: evaluated roughly sixty options on `qemu` (x86_64), `qemu-aarch64` and `unkernel` and diffed QEMU ARM64 against Unkernel, because Unkernel is the official local ARM64 path equal to QEMU ARM64. The x86_64/QEMU-ARM64 diff was used as an arch-only sanity baseline.

Root cause: `vms/unkernel/nix/configuration.nix` imported `student-shell.nix` and `vscode/` directly and hand-copied the rest of `student.nix` (account, packages, nix-ld). The copy drifted. It now imports `../../student.nix` and keeps only Unkernel overrides.

Fixed divergences (eval-verified gone):
- Student account: `hashedPassword = "!"` plus `linger = true` from the shared profile (was `initialHashedPassword`, mutable users, no linger); primary group back to `users` (was a `students` group with gid 1000); `users.mutableUsers = false` and `allowNoPasswordLogin = true` as on QEMU. `provision-ssh.sh` now creates the home with `-g users`. Existing data disks keep their files owned by student uid 1000; only newly created files change group.
- SSH policy: `AuthenticationMethods = "publickey"`, `AllowAgentForwarding = false`, `X11Forwarding = false`, `LogLevel = "VERBOSE"`, and `AllowTcpForwarding`/`AllowStreamLocalForwarding = "local"` from the shared profile (were unset, i.e. OpenSSH defaults). Password/KbdInteractive off and `PermitRootLogin = "no"` already matched.
- Packages: the shared list (curl, docker-compose, git, gnutar, gzip, jq, python313, unzip, uv, wget) now comes from `student.nix`; Unkernel keeps only its diagnostics/tools (bashInteractive, xz, procps, iproute2, util-linux, e2fsprogs) plus `lab-provision`/`lab-ready`.
- Removed the global `LD_LIBRARY_PATH` and the duplicated nix-ld block: the pinned VS Code preload and the shared nix-ld shim resolve libraries as they do on QEMU ARM64.
- Removed `documentation.enable = false` so manuals match QEMU.

Kept, documented in `vms/unkernel/README.md`:
- Pinned launcher kernel/base initramfs, no bootloader or guest initrd, immutable root with the persistent 16 GiB `/data` disk (home, Docker data, Nix DB, SSH keys/host key), `lab-storage`/`register-nix-paths`/`lab-control`, and the udev/LVM/timesyncd/audit/power-management/console disables in `unkernel.nix`.
- Rootful Docker with the `lab-crun` default runtime and `DOCKER_BUILDKIT_RUNC_COMMAND` (AGENTS.md requires preserving this adapter; testing.md expects it). Student reaches it via the `docker` group; the rootless settings from `student.nix` are now explicitly overridden with `lib.mkForce false` instead of silently absent.
- `systemd-networkd` DHCP on eth0 plus `systemd-resolved` (readiness needs `RequiredForOnline=routable`), fixed hostname `unkernel-lab`.
- No NoCloud/cloud-init, `lab-admin`, classroom authorized-key path, firewall or fail2ban: those are department/Hyper-V deployment settings. Unkernel runs only locally behind the launcher loopback forward, the launcher provisions the one student key, and the student already has NOPASSWD sudo via `student-rebuild.nix`.

Rejected alternatives:
- Switching Unkernel to rootless Docker like QEMU: not validated against the pinned runtime (rootlesskit/userns/fuse-overlayfs behaviour, readiness and launcher `systemctl start docker.service` changes). The crun adapter constraint makes this a boot-risk experiment, not a config tidy-up; it needs its own boot-validated task.
- Raising guest memory 3072 MiB to QEMU's 4096 MiB and the data disk 16 GiB to 20 GiB: 3072 MiB / 16 GiB is the sizing recorded in CI and TASK-5.3 evidence for the pinned WASM runtime, and the launcher disk check pins existing instances to 16 GiB. The 16 GiB data disk also excludes the immutable root, so it is not directly comparable to QEMU's single 20 GiB disk. Left as documented remaining differences until a boot test proves the larger sizing.
- Enabling firewall + fail2ban for parity: deployment hardening for an exposed guest; locally SSH arrives only via the host loopback forward. Enabling nftables-based units on the pinned kernel without a boot test risks failed units at readiness.

Checks run 2026-12-11 (x86_64 host, source-level only):
- Before/after evaluated diff (QEMU ARM64 vs Unkernel): the fixed items above no longer appear; remaining differences are exactly the documented platform/deployment set.
- `nix fmt`: pass, 0 files changed.
- `nix flake check --no-build --all-systems path:./vms`: pass.
- `unkernel-config` source check force-evaluated: 13 checks pass, including the four new parity assertions (`sharedStudentProfile`, `opensshPolicy`, `studentPackages`, `dockerMode`) added to `check-config.nix`.
- `python3 tests/check_docs.py .`: pass.

Checks not run, explicitly: no guest boot, editor probe or Compose run. This host cannot build `aarch64-linux` check outputs (platform mismatch on the x86_64 host) and no Unkernel boot was attempted, so boot-level validation (lab-ready, Remote-SSH, Docker/BuildKit) still needs the hosted Unkernel CI job / TASK-5.3 procedure before a new image is handed out. The `students`-to-`users` group change and the `LD_LIBRARY_PATH` removal are the two behaviour changes a boot test should confirm first.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Aligned the Unkernel guest with the QEMU student profile: configuration.nix now imports the shared student.nix instead of hand-copying it, which fixes the drifted student account (linger, locked password, users group, immutable users), SSH policy (publickey only, no agent/X11 forwarding, local-only TCP/stream-local forwarding, VERBOSE logging), student packages and documentation, and removes the duplicated nix-ld block and global LD_LIBRARY_PATH. Four new assertions in check-config.nix (sharedStudentProfile, opensshPolicy, studentPackages, dockerMode) lock the parity in the source check, and vms/unkernel/README.md now lists the remaining intentional differences. Kept by design: pinned kernel/immutable root with persistent /data disk, rootful lab-crun Docker (explicitly overriding rootless), networkd/resolved networking, and the absence of deployment-only NoCloud/lab-admin/firewall/fail2ban for this local-only guest. Verified at source level on 2026-12-11: before/after evaluated QEMU-ARM64-vs-Unkernel diff, nix fmt, flake check --no-build --all-systems, force-evaluated unkernel-config check (13 passed), check_docs.py. No guest boot was run (no aarch64 build/boot on this x86_64 host); the hosted Unkernel CI job must validate the rebuilt image before handover.
<!-- SECTION:FINAL_SUMMARY:END -->
