---
id: TASK-3
title: Validate the new CI checks
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 11:07'
labels:
  - ci
milestone: m-1
dependencies: []
references:
  - testing.md#run-the-qemu-ci-checks
ordinal: 1000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The revised workflow is configured but hosted full-workflow results are still pending on both QEMU runners and the Unkernel job (see implementation notes, 2026-12-07). Local evidence already passes individual pieces on x86-64; this parent tracks the hosted gates that must pass before images upload.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Revised QEMU workflow passes all gates on x86-64 KVM and ARM64 TCG (subtask)
- [ ] #2 Hosted Unkernel ARM64 job passes and uploads only after a clean shutdown (subtask)
- [ ] #3 Hosted results, including any failure investigation, are recorded in implementation notes on TASK-3.1 and TASK-3.2
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-10 Moscow: CI source gate. Removed the pull_request-only condition from the source job in .github/workflows/ci.yml and made the build matrix need source, keeping the non-pull_request condition on build. Pull requests now stop after source; workflow_dispatch and release builds start their three image jobs only after source passes, so a formatting, flake-evaluation, Compose, app-test, probe-syntax or docs failure no longer spends an image build. testing.md and vms/README.md updated to match. Local validation on this tree: workflow YAML parsed (source has no event condition, build needs source and keeps the non-PR condition); actionlint passes; nix fmt reports 0 changed; the source job steps pass locally (vms flake check --no-build --all-systems, docker compose config --quiet, uv lock --check and 4 unittest tests, node --check on probe and launcher sources, check_docs.py, treefmt check derivation). Hosted gating (source actually preceding the matrix on a manual/release run, and PRs skipping build) is pending a pushed run under TASK-3.1/TASK-3.2; no TASK-3 acceptance criterion is checked by this note.
<!-- SECTION:NOTES:END -->
