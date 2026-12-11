---
id: TASK-15
title: 'Consolidate student profile: dedup SSH/users policy and group under student/'
status: To Do
assignee: []
created_date: '2026-12-11 06:42'
labels: []
milestone: m-1
dependencies: []
type: chore
ordinal: 25000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The student profile is shared by the QEMU, Unkernel and department Hyper-V guests, but its policy is split: vms/student.nix defines the account and SSH forwarding defaults while the identical SSH authentication hardening, immutable-users settings and student uid are duplicated verbatim in vms/qemu/configuration.nix and vms/unkernel/nix/configuration.nix. Duplication can drift again — TASK-14 fixed exactly that drift for the profile import, and the parity assertions in check-config.nix exist only to detect it. Separately, the three student modules sit as loose files at the vms/ top level next to the flake entry point and backend directories, even though earlier grouping (commit 946c1a4) put functional helpers under rebuild/ and vscode/. Consolidate the policy into the profile first, then group the modules under vms/student/, keeping department-importable flake outputs and evaluated guest behavior unchanged.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Subtask 1 (SSH/users dedup into the student profile) is Done with all acceptance criteria checked and implementation notes recording decisions, alternatives and validation evidence
- [ ] #2 Subtask 2 (grouping modules under vms/student/) is Done with all acceptance criteria checked and implementation notes recording decisions, alternatives and validation evidence
- [ ] #3 Evaluated guest configurations (QEMU x86_64, QEMU ARM64, Unkernel, Hyper-V) show identical values for the deduplicated settings before and after both subtasks; remaining QEMU/Unkernel differences are only the documented platform and deployment ones
- [ ] #4 Implementation notes on this parent task explain the sequencing (dedup before rename), why a generic shared/ directory was rejected, why top-level shim files were rejected, and link the per-subtask evidence; notes criterion covers this task and its subtasks and stays unchecked until all notes and validation evidence are recorded
<!-- AC:END -->
