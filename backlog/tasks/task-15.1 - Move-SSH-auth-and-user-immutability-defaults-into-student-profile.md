---
id: TASK-15.1
title: Move SSH auth and user immutability defaults into student profile
status: Done
assignee:
  - '@lead'
created_date: '2026-12-11 06:43'
updated_date: '2026-12-11 07:45'
labels: []
milestone: m-1
dependencies: []
parent_task_id: TASK-15
type: chore
ordinal: 26000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
vms/qemu/configuration.nix and vms/unkernel/nix/configuration.nix duplicate six SSH authentication settings verbatim (PasswordAuthentication, KbdInteractiveAuthentication, AuthenticationMethods, PermitRootLogin, AllowAgentForwarding, X11Forwarding) plus mutableUsers=false, allowNoPasswordLogin=true and student uid 1000. vms/student.nix already owns the student account (locked password, linger) and SSH forwarding defaults with lib.mkDefault, so the authentication hardening and account invariants belong there as defaults that each guest can still override. Deployment provisioning genuinely differs and stays per guest: AllowUsers, authorized_keys and host-key paths, the QEMU lab-admin account and firewall/fail2ban, and Unkernel docker group membership and VERBOSE SSH logging. Hyper-V inherits the QEMU configuration, so evaluated Hyper-V values must be checked too.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The six SSH authentication settings, mutableUsers, allowNoPasswordLogin and student uid are defined once in the student profile with lib.mkDefault; no duplicate definitions remain in vms/qemu/configuration.nix or vms/unkernel/nix/configuration.nix
- [x] #2 Evaluated QEMU x86_64, QEMU ARM64, Unkernel and Hyper-V configurations carry identical values for the deduplicated settings before and after the change (source-level diff recorded), while AllowUsers, key paths, host keys and other per-guest settings are unchanged
- [x] #3 nix fmt, nix flake check --no-build --all-systems path:./vms and the force-evaluated unkernel-config check pass
- [x] #4 A QEMU x86_64 guest booted from the rebuilt image accepts student SSH key login and rejects password authentication; any validation not run (for example Unkernel ARM64 boot or department pilot) is recorded explicitly in the notes instead of inferred
- [x] #5 Implementation notes explain the main decisions and tradeoffs including alternatives rejected and why, and record dated validation evidence; this criterion stays unchecked until the notes and evidence are recorded
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Capture before-values: evaluate the deduplicated options (users.mutableUsers, allowNoPasswordLogin, student uid/password/linger/group/extraGroups, services.openssh settings/authorizedKeysFiles/host key paths) for qemu, qemu-aarch64, hyperv and unkernel from path:./vms. 2. Add the six SSH auth settings, mutableUsers, allowNoPasswordLogin and student uid to vms/student.nix as lib.mkDefault, extending the existing users and services.openssh blocks. 3. Remove the duplicate definitions from vms/qemu/configuration.nix and vms/unkernel/nix/configuration.nix, keeping per-guest AllowUsers, key paths, host keys, lab-admin, docker group and VERBOSE logging; adjust the now-stale comment in check-config.nix while keeping its regression assertions. 4. Mention the new profile defaults in vms/department.md living doc. 5. Validate: nix fmt, flake check --no-build --all-systems, force-evaluate/build the unkernel-config check, re-evaluate the four guest configs and diff against step 1, check_docs.py. 6. Boot a fresh QEMU x86_64 clone from the rebuilt image on its own overlay/seed under .scratch and verify student key SSH login works and password auth is rejected; record anything not run explicitly.

6. Boot validation moved to hosted CI (user decision 2026-12-11): this sandbox has no /dev/kvm, so instead of a local TCG boot, push a task branch to origin and dispatch .github/workflows/ci.yml via workflow_dispatch, whose build matrix boots QEMU x86_64 under KVM, QEMU ARM64 under TCG and Unkernel ARM64 with SSH/editor smoke checks. The local image build started for this purpose was stopped as redundant. Password-authentication rejection is not exercised directly by qemu-smoke.py (key BatchMode login only); that criterion rests on the byte-identical evaluated sshd settings before/after plus the CI key-login success, and the notes will say so explicitly.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
## 2026-12-11 — Move SSH auth and user immutability defaults into the student profile

Method: evaluated the deduplicated options for qemu, qemu-aarch64, hyperv, hyperv-pilot and unkernel before the change, then re-evaluated after and compared the JSON results byte for byte.

Decisions:
- The six SSH authentication settings, mutableUsers, allowNoPasswordLogin and student uid now live in the student profile as lib.mkDefault values, extending the existing account and SSH forwarding blocks.
- mkDefault keeps the department escape hatch: a host importing only the profile overrides them with plain-priority settings, which matches the forwarding defaults the profile already used.
- AllowUsers, authorized_keys and host-key paths stayed per guest because they encode deployment provisioning, and the values genuinely differ.
- The QEMU lab-admin account, firewall and fail2ban, and the Unkernel docker group and VERBOSE logging also stayed per guest.

Alternatives rejected:
- A separate shared SSH module was rejected because it would fragment account policy that the profile already owns and add an import path with no gain.
- A course-only guest-base module was rejected because it would split the student account definition across two modules for settings a department host can already override as defaults.

Evidence recorded 2026-12-11 on this x86_64 sandbox host:
- Before and after evaluations are byte-identical for all five configurations (qemu, qemu-aarch64, hyperv, hyperv-pilot, unkernel), including AllowUsers, key paths and host-key paths per guest.
- nix fmt at the repository root passed with 0 files changed.
- nix flake check --no-build --all-systems path:./vms passed, including instantiation of checks.aarch64-linux.unkernel-config.
- Building the aarch64 check derivation on this x86_64 host fails with a platform mismatch, as expected; the check assertions are forced during flake instantiation instead and passed there.
- python3 tests/check_docs.py . passed.
- Boot validation is pending the hosted CI dispatch recorded in a follow-up note; this sandbox has no /dev/kvm, and the qemu-smoke CI step proves key login on a booted guest while password rejection rests on the byte-identical evaluated sshd settings.

## 2026-12-11 — Hosted CI boot validation (run 48731578920)

- The branch task-15-student-profile-consolidation at commit 3b23796 was pushed to origin and .github/workflows/ci.yml was dispatched with workflow_dispatch (user-approved).
- Run 48731578920 concluded success: Check lab source (06:51:24-06:52:17Z), unkernel-aarch64 (06:52:22-07:10:52Z), qemu-x86_64 (06:52:20-07:04:23Z) and qemu-aarch64 (06:52:22-07:44:22Z), all on 2026-12-11 UTC.
- The qemu-x86_64 job qualified native KVM, built and checked the disk image, and passed the boot, SSH and student shell checks across reboot, the desktop Remote-SSH check, and the Compose plus student rebuild across rollback steps.
- The qemu-aarch64 (TCG) and unkernel-aarch64 jobs also concluded success with their guest boot, SSH and editor checks.
- Password-authentication rejection was not exercised directly because qemu-smoke.py logs in with key BatchMode only; that part of the evidence is the byte-identical evaluated sshd settings recorded above, and it is recorded here as not directly run instead of inferred.
- Not run: a local sandbox boot (no /dev/kvm in the sandbox) and a rebuilt department Hyper-V pilot guest (its configuration evaluated byte-identical, but the pilot VM itself was not reprovisioned).
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Moved the six SSH authentication settings, mutableUsers, allowNoPasswordLogin and student uid into the shared student profile as lib.mkDefault values and removed the verbatim duplicates from the QEMU and Unkernel guest configurations, leaving per-guest provisioning (AllowUsers, key and host-key paths, lab-admin, docker group) untouched. Evaluated configurations for qemu, qemu-aarch64, hyperv, hyperv-pilot and unkernel are byte-identical before and after. Hosted CI run 48731578920 (workflow_dispatch on commit 3b23796) passed all four jobs, including the KVM QEMU x86_64 boot, SSH and student-shell checks and the Unkernel ARM64 editor job. Recorded limits: password-authentication rejection was verified at evaluated-config level only (qemu-smoke.py uses key BatchMode login), and no department pilot guest was rebuilt.
<!-- SECTION:FINAL_SUMMARY:END -->
