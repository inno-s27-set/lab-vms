---
id: TASK-1.1
title: Format maintainer documentation with sentences-per-line and Prettier
status: Done
assignee: []
created_date: '2026-12-09 21:10'
updated_date: '2026-12-09 21:12'
labels:
  - docs
  - formatting
dependencies: []
modified_files:
  - AGENTS.md
  - README.md
  - fixtures/lab-observability/README.md
  - plan.md
  - progress.md
  - testing.md
  - vms/README.md
  - vms/department.md
  - vms/hyperv/README.md
  - vms/hyperv/VALIDATION.md
  - vms/qemu/MAINTAINER.md
  - vms/qemu/README.md
  - vms/qemu/VALIDATION.md
  - vms/unkernel/README.md
  - vms/unkernel/VALIDATION.md
parent_task_id: TASK-1
priority: medium
type: docs
ordinal: 2000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Bulk-format the lab-vms Markdown docs now that the TASK-1 sentences-per-line and Prettier tooling is in place. TASK-1 deliberately shipped no bulk migration (migrate as touched; CI gates only Markdown changed in a PR, and 9 of 15 maintainer Markdown files were Prettier-dirty with 2484 repo-wide ESLint sentence violations). The maintainer asked to try formatting the docs outright so the full tree passes lint and format checks, explicitly including fixtures/lab-observability/README.md despite the general fixtures exclusion in .prettierignore. Scope is Markdown only: no .nix, Python, shell, or JS code changes (no Python or shell formatter is configured in this repo; a nixfmt dry run found only vms/unkernel/nix/build-image.nix and vms/unkernel/nix/configuration.nix unformatted, deferred as a possible follow-up).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Repo-wide ESLint on Markdown passes with --max-warnings 0: eslint "**/*.md" reports 0 errors (was 2484)
- [x] #2 Prettier check on Markdown passes: prettier --check "**/*.md" reports all files use Prettier code style under prettier.config.mjs (proseWrap preserve)
- [x] #3 Formatting preserves wording: token-level comparison of HEAD vs working tree per file shows no lost or added words; only line breaks, table-separator padding, blockquote prefix consolidation, and emphasis marker changes
- [x] #4 Only structural edit beyond formatting is demoting skipped ### headings to ## in progress.md (4 headings) and vms/department.md (2 headings); heading texts and anchors unchanged
- [x] #5 fixtures/lab-observability/README.md is formatted by the same ESLint-then-Prettier pipeline per explicit maintainer authorization, overriding the general fixtures exclusion in .prettierignore for this file
- [x] #6 No non-Markdown files are changed; the tools/sentences-per-line submodule, backlog/, and untracked TODO.md are untouched
- [x] #7 Diff is reviewed for tables, lists, blockquotes, and the AGENTS.md Backlog block, tests/check_docs.py passes, and the change is committed as docs(lab): ... only after maintainer go-ahead
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Implemented in working tree 2026-12-10 (uncommitted, awaiting maintainer review and commit go-ahead): eslint "**/*.md" --fix, then prettier --write "**/*.md" (fixture README: eslint --fix plus prettier --write --ignore-path with an empty ignore file under .scratch/format-docs/), then heading demotions ### -> ## in progress.md and vms/department.md for pre-existing markdown/heading-increment errors. Result: 15 Markdown files changed, +1619/-2370. Verification: repo-wide eslint --max-warnings 0 exit 0 (second --fix round idempotent); prettier --check clean including forced fixture check; python3 tests/check_docs.py . passes; token audit (.scratch/format-docs/audit2.py) shows only benign diffs plus the intentional heading demotions. Hazard checks: AGENTS.md Backlog block token-identical; blockquote sentences correctly re-prefixed with > (vms/README.md, vms/unkernel/README.md); GFM tables intact apart from separator padding. Logs under .scratch/format-docs/round1.log. Residual: not committed; nixfmt follow-up for the 2 unformatted .nix files not started; parent TASK-1 AC #2 (VS Code GUI smoke) unaffected and still open.

2026-12-10: Maintainer reviewed the formatting diff and approved finalization. Fresh verification at finalization: eslint "**/*.md" --max-warnings 0 exit 0, prettier --check "**/*.md" clean, python3 tests/check_docs.py . passes. Committed as a docs(lab): checkpoint in the same change.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Bulk-formatted all 15 maintainer and fixture Markdown docs with the TASK-1 pipeline (ESLint sentences-per-line --fix, then Prettier with proseWrap preserve), reversing the earlier migrate-as-touched deferral at maintainer request. Repo-wide ESLint went from 2484 errors to 0, Prettier check is clean, and tests/check_docs.py passes; token-level audit proved no wording changes beyond line breaks, table padding, blockquote prefixes, and emphasis markers. Only structural edit: six skipped ### headings demoted to ## in progress.md and vms/department.md (anchors unchanged), required for the heading-increment lint rule. Maintainer reviewed the diff, approved finalization, and the checkpoint commit records this task Done. Follow-up candidate (not started): nixfmt the 2 unformatted .nix files under vms/unkernel/nix/. Parent TASK-1 remains In Progress for its open VS Code GUI smoke criterion.
<!-- SECTION:FINAL_SUMMARY:END -->
