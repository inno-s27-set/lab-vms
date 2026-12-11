---
id: TASK-15
title: 'Consolidate student profile: dedup SSH/users policy and group under student/'
status: Done
assignee: []
created_date: '2026-12-11 06:42'
updated_date: '2026-12-11 07:45'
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
- [x] #1 Subtask 1 (SSH/users dedup into the student profile) is Done with all acceptance criteria checked and implementation notes recording decisions, alternatives and validation evidence
- [x] #2 Subtask 2 (grouping modules under vms/student/) is Done with all acceptance criteria checked and implementation notes recording decisions, alternatives and validation evidence
- [x] #3 Evaluated guest configurations (QEMU x86_64, QEMU ARM64, Unkernel, Hyper-V) show identical values for the deduplicated settings before and after both subtasks; remaining QEMU/Unkernel differences are only the documented platform and deployment ones
- [x] #4 Implementation notes on this parent task explain the sequencing (dedup before rename), why a generic shared/ directory was rejected, why top-level shim files were rejected, and link the per-subtask evidence; notes criterion covers this task and its subtasks and stays unchecked until all notes and validation evidence are recorded
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
## 2026-12-11 — Consolidation complete

- Sequencing: the dedup subtask ran first because it changes where SSH and user policy is defined, then the rename subtask grouped the modules with no content change beyond imports, so each step could be proven evaluation-identical on its own.
- Both subtasks landed in one branch commit (3b23796) because the hosted CI boot validation exercises the combined tree, while the per-step byte-identical evaluation diffs recorded in the subtask notes attribute neutrality to each step separately.
- A generic shared/ directory was rejected because commit 946c1a4 already set the convention of grouping by function (rebuild/, vscode/), and student/ says what its contents are for.
- Transitional shim files at the old top-level paths were rejected because they would preserve the clutter permanently; the flake output names are the stable department interface and the documented absolute-path example was updated instead.
- Evidence: TASK-15.1 and TASK-15.2 notes record the before/after evaluation diffs, local fmt, flake check and docs checks, the department path-import evaluation, the built rebuild source listing, and hosted CI run 48731578920 with all four jobs successful (source, qemu-x86_64 KVM, qemu-aarch64 TCG, unkernel-aarch64).
- Remaining limits: merging the branch is a maintainer review decision outside this task, no department pilot guest was rebuilt, and existing seeded guest checkouts keep the flat layout until reprovisioned.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Consolidated the student profile in two steps under TASK-15.1 and TASK-15.2, both Done with checked criteria and evidence notes. TASK-15.1 moved the duplicated SSH authentication settings, mutableUsers, allowNoPasswordLogin and student uid into the profile as lib.mkDefault defaults; TASK-15.2 grouped the modules under vms/student/ (default.nix, shell.nix, rebuild.nix) with all consumers, the rebuild source fileset and living docs updated and flake output names unchanged. Evaluated qemu, qemu-aarch64, hyperv, hyperv-pilot and unkernel configurations are byte-identical across both steps, and hosted CI run 48731578920 passed all four jobs including KVM boot/SSH and guest rebuild/rollback on the seeded layout. The branch awaits maintainer review; no department pilot guest was rebuilt and existing seeded guests keep the flat layout until reprovisioned, as recorded in the notes.
<!-- SECTION:FINAL_SUMMARY:END -->
