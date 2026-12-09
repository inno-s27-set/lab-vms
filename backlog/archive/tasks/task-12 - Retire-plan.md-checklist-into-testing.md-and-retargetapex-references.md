---
id: TASK-12
title: 'Retire plan.md: checklist into testing.md and retarget references'
status: To Do
assignee: []
created_date: '2026-12-09 22:56'
updated_date: '2026-12-09 22:57'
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
- [ ] #1 Shared acceptance checklist and student-shell subsection from plan.md are present in testing.md as '## Shared acceptance test' and '### Verify the student shell', wording preserved
- [ ] #2 plan.md is deleted and no living-document markdown link or Backlog reference points at it (grep inventory clean, python3 tests/check_docs.py . passes)
- [ ] #3 Backlog descriptions, acceptance criteria, and references that named plan.md, progress.md, or VALIDATION.md are updated via the CLI to the testing.md sections and task-note evidence
- [ ] #4 AGENTS.md and README.md describe the Backlog-only workflow: m-1 remaining work, evidence in task implementation notes/final summaries, dated notes append-only
- [ ] #5 nix fmt run at the repository root (second run a no-op) and backlog doctor clean
- [ ] #6 TASK-10, TASK-11, and TASK-12 are completed and milestone m-0 is archived; TODO.md is untouched and remains untracked
<!-- AC:END -->
