---
id: TASK-12
title: 'Retire plan.md: checklist into testing.md and retarget references'
status: Done
assignee:
  - '@lead'
created_date: '2026-12-09 23:03'
updated_date: '2026-12-09 23:15'
labels:
  - docs
milestone: m-0
dependencies:
  - TASK-11
ordinal: 25000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
plan.md after the earlier slimming holds only the objective (moving to milestone m-1 in TASK-10), the reusable shared acceptance checklist, and a per-section index to TASK-3 to TASK-9. Once the checklist lives inline in the testing runbook, plan.md has no remaining content and is deleted; every inbound link and Backlog reference is retargeted, and AGENTS/README rules are rewritten for the Backlog-only workflow. TODO.md is explicitly out of scope and untouched.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Shared acceptance checklist and student-shell subsection from plan.md are present in testing.md as '## Shared acceptance test' and '### Verify the student shell', wording preserved
- [x] #2 plan.md is deleted and no living-document markdown link or Backlog reference points at it (grep inventory clean, python3 tests/check_docs.py . passes)
- [x] #3 Backlog descriptions, acceptance criteria, and references that named plan.md, progress.md, or VALIDATION.md are updated via the CLI to the testing.md sections and task-note evidence
- [x] #4 AGENTS.md and README.md describe the Backlog-only workflow: m-1 remaining work, evidence in task implementation notes/final summaries, dated notes append-only
- [x] #5 nix fmt run at the repository root (second run a no-op) and backlog doctor clean
- [x] #6 TASK-10, TASK-11, and TASK-13 are completed and milestone m-0 is archived; TODO.md is untouched and remains untracked
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Insert the shared acceptance checklist and student-shell subsection from plan.md verbatim (self-links adjusted) into testing.md as '## Shared acceptance test' after the VM smoke checks, per the inline option A decision.
2. Retarget every living plan.md link (testing.md, README.md, vms/qemu/README.md, vms/unkernel/README.md, vms/hyperv/README.md, vms/department.md) to testing.md anchors or TASK references; rewrite AGENTS.md/README.md rules for the Backlog-only workflow.
3. Update Backlog via the CLI: replace refs on all tasks naming retired files, rewrite descriptions/ACs naming plan.md/progress.md/VALIDATION.md, then check the recording-worded criteria the migrated evidence satisfies (TASK-5.3 #6, TASK-5.5 #3, TASK-7 #3, TASK-8.5 #4).
4. Delete plan.md; run nix fmt (twice), check_docs, backlog doctor, and a full grep inventory.
5. Check TASK-12 ACs, final summary, mark Done, archive milestone m-0, complete TASK-10/11/12, checkpoint commit.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-10 verification: checklist inserted into testing.md ('## Shared acceptance test' plus '### Verify the student shell', self-links adjusted); plan.md deleted. Living-doc grep for plan.md, progress.md, and VALIDATION.md (excluding backlog/ and the untouched untracked TODO.md) finds no mentions. Backlog references field is clean for every task (checked via task list --json); descriptions and ACs naming retired files were rewritten, and recording criteria TASK-5.3 #6, TASK-5.5 #3, TASK-7 #3, and TASK-8.5 #4 were checked against the migrated notes (TASK-5.6 #3 deliberately left unchecked: its runtime result does not exist yet). Remaining retired-filename mentions inside backlog/ are historical provenance only: source lines in migrated evidence notes, the archived m-0 description (the CLI cannot edit milestone descriptions), and the migration tasks' own descriptions/notes/final summaries including TASK-1/TASK-1.1 historical notes. Milestone m-0 archived via the CLI before completion; TASK-11 note file-links were stripped to plain text before completion because completed storage sits one directory deeper and would break relative links. Verification: nix fmt run twice (first run 2 files changed, second run 0 changed), python3 tests/check_docs.py . passes, backlog doctor clean.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
plan.md is retired. Its objective and target table live in milestone m-1's description (TASK-10); the shared acceptance checklist and student-shell subsection now live inline in testing.md as '## Shared acceptance test' with '### Verify the student shell' (option A: procedure in the runbook, instances and evidence in Backlog). Every living plan.md link was retargeted to testing.md anchors or TASK references (README, testing, vms/qemu, vms/unkernel, vms/hyperv, department), and AGENTS/README now describe the Backlog-only workflow with no plan/progress/VALIDATION roles. All Backlog references fields naming retired files were replaced via the CLI (verified empty by JSON scan), descriptions and AC texts naming them were rewritten, and the recording criteria the migrated evidence satisfies were checked: TASK-5.3 #6, TASK-5.5 #3, TASK-7 #3, TASK-8.5 #4 (TASK-5.6 #3 left open because its runtime result does not exist yet). Remaining retired-filename mentions in backlog/ are historical provenance in migrated notes, the archived m-0 description, and migration-task records. Milestone m-0 is archived and TASK-10/11/12 are completed. Validated with nix fmt (twice; second run 0 changed), check_docs pass, backlog doctor clean, and a clean living-doc grep. TODO.md untouched and untracked throughout.
<!-- SECTION:FINAL_SUMMARY:END -->
