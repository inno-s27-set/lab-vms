---
id: TASK-3
title: Validate the new CI checks
status: In Progress
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:13'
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
- [ ] #4 Dated implementation notes on this task and its subtasks explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
Fix hosted source-job failure (run 48532738122): unkernel-config check derivation embeds guest drvPaths, dragging toplevel/image drvs into a source-only check and failing fresh-store flake check under Nix 2.35.2. Strip string context, verify in fresh store, re-run all source steps, record evidence on TASK-3, commit. Do not push without authorization.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-10 Moscow: CI source gate. Removed the pull_request-only condition from the source job in .github/workflows/ci.yml and made the build matrix need source, keeping the non-pull_request condition on build. Pull requests now stop after source; workflow_dispatch and release builds start their three image jobs only after source passes, so a formatting, flake-evaluation, Compose, app-test, probe-syntax or docs failure no longer spends an image build. testing.md and vms/README.md updated to match. Local validation on this tree: workflow YAML parsed (source has no event condition, build needs source and keeps the non-PR condition); actionlint passes; nix fmt reports 0 changed; the source job steps pass locally (vms flake check --no-build --all-systems, docker compose config --quiet, uv lock --check and 4 unittest tests, node --check on probe and launcher sources, check_docs.py, treefmt check derivation). Hosted gating (source actually preceding the matrix on a manual/release run, and PRs skipping build) is pending a pushed run under TASK-3.1/TASK-3.2; no TASK-3 acceptance criterion is checked by this note.

2026-12-10 Moscow: hosted failure investigation for run 48532738122 (workflow_dispatch at ca0e1b8, the first manual run with the source gate). The Check lab source job failed in 29 s at its first step, nix flake check --no-build --all-systems path:./vms, with path /nix/store/66m605x4y5kbyxcnrk13i8zyx6ca7kb5-nixos-system-unkernel-lab-26.11pre-git.drv is not valid while checking checks.aarch64-linux.unkernel-config; the build matrix was correctly skipped by needs. Root cause: vms/unkernel/nix/check-config.nix embeds the guest toplevel and image drvPath values in its result, so the flake writeText check inherits their string context and becomes a derivation with 2,886 direct drv inputs (verified locally before the fix), including the unkernel toplevel. That contradicts the file's own stated intent (a source check that does not build or boot the guest), and on a fresh store under Nix 2.35.2 (CI; reproduced identically with Nix 2.35.6 in an isolated store) derivationStrict rejects the guest toplevel drv, which the preceding package and nixosConfiguration checks have not registered; the populated local store under Nix 2.34 masked it. Fix: wrap the system, image and bundle drvPaths in builtins.unsafeDiscardStringContext in check-config.nix, keeping the recorded strings and the assertion throw unchanged. After the fix the check derivation has 2 direct drv inputs. Validation on this tree: isolated fresh-store flake check with Nix 2.35.6 passes (all checks passed) where it previously reproduced the CI error verbatim; main-store flake check, nix fmt (0 changed), treefmt check build, docker compose config --quiet, uv lock --check plus 4 app unittests, node --check on probe and launcher sources, and check_docs.py all pass; a flipped-copy negative test still throws Lab configuration checks failed. Hosted rerun of the source job (and the gated build matrix) is pending a push; no acceptance criterion is checked by this note. Run: https://github.com/inno-s27-set/lab-vms/actions/runs/48532738122/job/149104062641
<!-- SECTION:NOTES:END -->
