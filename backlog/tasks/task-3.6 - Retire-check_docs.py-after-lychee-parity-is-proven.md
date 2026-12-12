---
id: TASK-3.6
title: Retire check_docs.py after lychee parity is proven
status: Done
assignee:
  - '@lead'
created_date: '2026-12-12 08:46'
updated_date: '2026-12-12 09:25'
labels:
  - ci
milestone: m-1
dependencies:
  - TASK-3.5
references:
  - .github/workflows/ci.yml
  - AGENTS.md
  - testing.md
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
- [x] #1 At least one hosted CI source-job run with the lychee step is green, or the failure investigation is recorded in TASK-3.5 notes; local-only parity is not treated as hosted proof
- [x] #2 tests/check_docs.py, its CI step and its documentation mentions are removed in one change, and grep shows no remaining references outside dated Backlog notes
- [x] #3 The accepted parity deviations are recorded in the final notes: backlog/ and TODO.md are no longer link-checked, fragment case is lenient in lychee, and external-link checking now depends on network access in CI
- [x] #4 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Verify hosted lychee parity: run 48956488058 source job green at 344a6b0. 2. Delete tests/check_docs.py with its CI step and living-doc mentions (AGENTS.md, testing.md) in one change. 3. Validate lychee --offline, nix fmt, treefmt check derivation, CI YAML parse and grep inventory. 4. Record dated notes and final summary, check acceptance criteria, mark Done, commit locally without pushing.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-12 Moscow: check_docs.py retired (TASK-3.6). Hosted gate first: run 48956488058 at head 344a6b0 (contains lychee commit 335a44e); source job 150575599928 success; the last check_docs step and the lychee step both passed, with hosted online lychee at Total 135, Successful 135, Errors 0. Removal landed in one change: tests/check_docs.py deleted, the CI source-job step removed, the AGENTS.md post-edit instruction now runs lychee --offline, and testing.md describes the single lychee check. Accepted parity deviations (AC #3): backlog/ and TODO.md are no longer link-checked (check_docs scanned backlog/; TASK-15.2 had to retarget a backlog link for that reason; lychee excludes backlog/ because dated notes carry auth-only artifact URLs that return 404 unauthenticated and dated evidence must not be rewritten to chase link rot); fragment matching is case-lenient in lychee, so a wrong-case anchor can pass CI yet fail on GitHub; external-link checking in CI now depends on network access, with --offline as the fast local variant. Alternatives rejected: keeping check_docs.py indefinitely (two anchor implementations to maintain; regex slug bugs for underscore, punctuation-spacing and percent-encoded headings; scans links inside code fences; misses reference-style links and autolinks that lychee catches); adding a separate offline lychee pass over backlog/ in this change (needs a config split around the backlog exclude_path in lychee.toml, was not probed, and AC #3 accepts the gap; revisit only if dead backlog links recur). Validation on this tree, 2026-12-12: nix fmt reports 0 changed; lychee --offline passes (135 total, 0 errors); the treefmt check derivation builds; ci.yml parses with only the lychee link step; grep finds no check_docs references outside dated Backlog notes. NOT run: no hosted run of the retirement commit itself (push needs maintainer authorization), so post-retirement CI rests on the same lychee step and config that passed hosted at 344a6b0; no guest or editor checks (docs and CI only change).

2026-12-12 Moscow: post-retirement hosted proof added after the retirement note above. Maintainer pushed 0400300 and dispatched run 48957275895; head SHA 0400300bb704c543106fe00cd65b513db55aded4. Source job 150578104829 concluded success with only the lychee link step (no check_docs step); hosted online lychee Total 135, Successful 135, Errors 0 at 2026-12-12T09:23:21Z. Overall workflow image jobs were still in progress at verification time, so this note proves the source gate only. This closes the NOT run item for the retirement commit source job.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Retired tests/check_docs.py after hosted lychee parity: run 48956488058 (head 344a6b0) source job green with lychee online 135 successful / 0 errors. Deleted the script and its CI step in one change; AGENTS.md now instructs lychee --offline after Markdown edits and testing.md documents the single lychee check. Accepted deviations recorded in notes: backlog/ and TODO.md no longer link-checked, lychee fragment matching is case-lenient, CI external checking needs network. Verified locally 2026-12-12: lychee --offline 0 errors, nix fmt 0 changed, treefmt check builds, CI YAML parses, grep clean outside dated Backlog notes. Follow-up: push and hosted rerun of this commit still need maintainer authorization.
<!-- SECTION:FINAL_SUMMARY:END -->
