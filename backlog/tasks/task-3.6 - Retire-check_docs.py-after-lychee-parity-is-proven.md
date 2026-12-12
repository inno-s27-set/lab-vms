---
id: TASK-3.6
title: Retire check_docs.py after lychee parity is proven
status: To Do
assignee: []
created_date: '2026-12-12 08:46'
labels:
  - ci
milestone: m-1
dependencies:
  - TASK-3.5
parent_task_id: TASK-3
priority: low
ordinal: 34000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
TASK-3.5 adds lychee alongside tests/check_docs.py instead of replacing it in the same change, so the two anchor implementations can be compared on the real corpus and on synthetic edge cases first. Synthetic probes on 2026-12-12 found lychee matches GitHub slugs where check_docs.py deviates (underscore headings, punctuation spacing, percent-encoded unicode) and is lenient where check_docs.py is strict (fragment case). Retiring check_docs.py is therefore a separate, later step once a hosted lychee gate is green, not part of the adoption change.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 At least one hosted CI source-job run with the lychee step is green, or the failure investigation is recorded in TASK-3.5 notes; local-only parity is not treated as hosted proof
- [ ] #2 tests/check_docs.py, its CI step and its documentation mentions are removed in one change, and grep shows no remaining references outside dated Backlog notes
- [ ] #3 The accepted parity deviations are recorded in the final notes: backlog/ and TODO.md are no longer link-checked, fragment case is lenient in lychee, and external-link checking now depends on network access in CI
- [ ] #4 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->
