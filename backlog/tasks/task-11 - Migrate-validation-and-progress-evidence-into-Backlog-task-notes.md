---
id: TASK-11
title: Migrate validation and progress evidence into Backlog task notes
status: To Do
assignee: []
created_date: '2026-12-09 22:56'
labels:
  - docs
milestone: m-0
dependencies:
  - TASK-10
ordinal: 24000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The dated evidence currently lives in three per-target VALIDATION.md logs plus the cross-target progress.md digest. The goal is Backlog as the single system of record: each entry becomes an implementation note on the task whose acceptance criteria it supports (headed with the AC numbers it evidences, checked only where it fully satisfies a criterion), orphan history with no open AC lands in this task's notes, and duplicate digest copies are dropped once the canonical entry is migrated. TODO.md is explicitly out of scope and untouched.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Every heading section of the three VALIDATION.md files and every progress.md paragraph is inventoried and classified (destination task note, this task's orphan-history notes, or duplicate of a migrated canonical entry) with the mapping recorded in this task's notes/final summary
- [ ] #2 AC-relevant dated entries are appended as implementation notes on the owning m-1 task, wording preserved verbatim apart from link-target retargeting to surviving files or plain TASK-N references
- [ ] #3 AC boxes are checked only where a migrated entry fully satisfies the criterion; partial or local-only evidence is labelled as such in the note heading
- [ ] #4 progress.md and the three VALIDATION.md files are deleted and no living-document markdown link points at them; python3 tests/check_docs.py . and backlog doctor pass
<!-- AC:END -->
