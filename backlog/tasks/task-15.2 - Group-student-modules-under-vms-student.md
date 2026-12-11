---
id: TASK-15.2
title: Group student modules under vms/student/
status: In Progress
assignee:
  - '@lead'
created_date: '2026-12-11 06:43'
updated_date: '2026-12-11 06:50'
labels: []
milestone: m-1
dependencies:
  - TASK-15.1
parent_task_id: TASK-15
type: chore
ordinal: 27000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
vms/student.nix, vms/student-shell.nix and vms/student-rebuild.nix sit as loose files at the vms/ top level beside the flake entry point and the backend directories (qemu/, unkernel/, hyperv/), next to the functional helper directories rebuild/ and vscode/ created by commit 946c1a4. Group them by function as vms/student/default.nix (the profile, directory-importable), vms/student/shell.nix and vms/student/rebuild.nix. The flake outputs nixosModules.student and nixosModules.student-rebuild keep their names, so department flake consumers are unaffected; the documented absolute-path import example must be updated to the new location. The in-guest rebuild source fileset ships the same relative layout into /etc/nixos and the seeded ~/nixos-config, so update its manifest in the same change. Existing guests keep their seeded flat copy because seeding only happens when ~/nixos-config is absent.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 student.nix, student-shell.nix and student-rebuild.nix no longer exist at the vms/ top level; their content lives at student/default.nix, student/shell.nix and student/rebuild.nix with internal imports adjusted (shell relative import, ../vscode)
- [ ] #2 All consumers import the new paths: vms/qemu/configuration.nix, vms/unkernel/nix/configuration.nix, vms/rebuild/guest.nix, the vms/flake.nix outputs (names unchanged) and the vms/rebuild/source.nix fileset, which ships the student/ layout into the seeded guest configuration sources
- [ ] #3 Living docs (vms/README.md, vms/department.md including the absolute-path import example, vms/unkernel/README.md, AGENTS.md) reference the new paths and python3 tests/check_docs.py . passes
- [ ] #4 nix fmt and nix flake check --no-build --all-systems path:./vms pass, and evaluated guest option values match the pre-move evaluation spot-check for the shared profile settings
- [ ] #5 Implementation notes explain the main decisions and tradeoffs including alternatives rejected (generic shared/ directory, transitional top-level shims, keeping old filenames inside the directory) and record dated validation evidence, including that existing seeded guest checkouts keep the flat layout until reprovisioned; this criterion stays unchecked until the notes and evidence are recorded
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. git mv student.nix to student/default.nix, student-shell.nix to student/shell.nix, student-rebuild.nix to student/rebuild.nix; adjust internal imports (./shell.nix, ../vscode). 2. Update consumers: qemu/configuration.nix and unkernel configuration import the directory ../student resp. ../../student; rebuild/guest.nix imports ../student/rebuild.nix; flake.nix outputs import ./student and ./student/rebuild.nix (output names unchanged); rebuild/source.nix fileset unions the whole ../student directory instead of three files. 3. Update stale filename comments in the unkernel configuration and check-config. 4. Update living docs (department.md incl. absolute-path example, vms/README.md, unkernel/README.md, AGENTS.md) and repair the single backlog/task-5 markdown link target to the moved shell module (link hygiene only, evidence text untouched). 5. Validate: nix fmt, flake check --all-systems, check_docs.py, byte-compare evaluated configs against the post-dedup evaluation, and list the rebuild source tree to confirm the student/ layout ships.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
## 2026-12-11 — Group the student modules under vms/student/

Layout: student.nix became student/default.nix, student-shell.nix became student/shell.nix, and student-rebuild.nix became student/rebuild.nix, moved with git mv so history follows the content.
Consumers now import the directory (../student from QEMU, ../../student from Unkernel, ./student in the flake outputs) and student/rebuild.nix explicitly where only the sudo module is wanted.
The rebuild source fileset unions the whole student directory instead of listing three files.
The vscode directory stayed at the vms top level because it is already a functional grouping and moving it would churn preload and catalog references for no gain.

Decisions:
- default.nix naming makes directory imports resolve the profile and shortens consumer paths.
- The flake output names nixosModules.student and nixosModules.student-rebuild are unchanged, so department flake consumers are unaffected; only the documented absolute-path example changed.
- Existing guests keep the flat layout in their seeded ~/nixos-config copy because seeding happens only when the checkout is absent, and that copy keeps working standalone until the VM is reprovisioned.
- The single TASK-5 markdown link to the shell module was retargeted with its wording preserved verbatim, following the migration convention recorded in that task, because check_docs.py scans backlog/ and fails on dead links.
- Dated backlog evidence elsewhere still names the old files and was not rewritten.

Alternatives rejected:
- A generic shared directory was rejected because this repository groups helpers by function (rebuild/, vscode/) and a shared/ bucket would not say what its contents are for.
- Transitional shim files at the old top-level paths were rejected because they would keep the clutter the move removes forever; the department example now points at the new location instead.
- Keeping the old filenames inside the directory was rejected because student/student-shell.nix stutters where shell.nix is clear.

Evidence recorded 2026-12-11 on this x86_64 sandbox host:
- nix fmt passed and reformatted one file (the vms/README.md table padding).
- nix flake check --no-build --all-systems path:./vms passed.
- python3 tests/check_docs.py . passed.
- Re-evaluated qemu, qemu-aarch64, hyperv, hyperv-pilot and unkernel configurations are byte-identical to the post-dedup evaluation.
- The built rebuild source tree lists student/default.nix, student/shell.nix and student/rebuild.nix and no top-level student files.
- A standalone evaluation importing vms/student and vms/student/rebuild.nix by absolute path (the department.md example) yields student uid 1000, mutableUsers false, publickey authentication and the student sudo rule.
- Boot validation is pending the hosted CI dispatch recorded in a follow-up note.
<!-- SECTION:NOTES:END -->
