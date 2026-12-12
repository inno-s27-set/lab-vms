---
id: TASK-16
title: Record completed TODO.md history in Backlog notes (m-0)
status: Done
assignee:
  - '@lead'
created_date: '2026-12-12 08:16'
updated_date: '2026-12-12 08:17'
labels:
  - docs
milestone: m-0
dependencies: []
references:
  - TODO.md
type: docs
ordinal: 33000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
TODO.md is untracked scratch, so its Done section is not durable history and mixes verified work with superseded, rejected and corrected entries. Following the TASK-11 precedent (orphan history in Backlog notes, TODO.md out of scope), inventory every Done item as triaged on 2026-12-12, classify each as verified, superseded, rejected or corrected, and give an evidence pointer (commit, file or owning task) in the implementation notes of this single history task. Remaining work is out of scope: open items stay in their m-1 tasks and in TODO.md. TODO.md is not changed by this task; removing its Done section later is a separate decision.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Every Done item in TODO.md as triaged on 2026-12-12 is listed in the implementation notes, classified verified, superseded, rejected/deferred or corrected, each with an evidence pointer (commit, file path or owning Backlog task)
- [x] #2 TODO.md is unchanged by this task (sha256 before and after recording are identical); no Done-section cleanup is done here
- [x] #3 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Inventory TODO.md Done items from the 2026-12-12 triage (hash recorded before any Backlog edit). 2. Classify each item verified, superseded, rejected/deferred or corrected, with commit, file or owning-task evidence pointers gathered during triage; record not-run validation explicitly. 3. Append the dated inventory and decision rationale to this task notes. 4. Verify TODO.md sha256 unchanged, run backlog doctor, check acceptance criteria, write final summary, mark Done and complete into m-0 historical storage following TASK-11.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-12 Moscow: TODO.md Done inventory from the triage earlier today (TODO.md sha256 before recording: a84e95f201c1d28c9d59ebb62645e86b20030de320f401bc7678822b6d3e98d0, untracked). Classification per item, with evidence pointers:

VERIFIED (shipped and present in source):
- Extensions via nix-vscode-extensions: vms/flake.nix pins the catalog; vms/vscode/extensions.nix ships the four Python extensions; vms/vscode/preload.nix installs server, bootstrap and extensions at image build, answering the download-every-time question.
- Unkernel with 4 CPUs instead of go-unkernel: vms/unkernel/launcher/ Node launcher plus prepare-unkernel-four-cpu.py; Go launcher renamed Roomette then removed in 743ef41.
- Use flake: root flake.nix, vms/flake.nix and fixtures/lab-observability/flake.nix.
- Pre-installed extensions and Remote-SSH server only: QEMU bakes the preload (vms/qemu/default.nix contents); Unkernel, department and Hyper-V seed from the store copy via the lab-vscode-preload service in vms/vscode/preload.nix.
- Hover tests: old handoff hover probe removed with Roomette in 743ef41; replacement tests/editor-probe/hover.cjs, asserted in tests/vscode_smoke.py and documented in testing.md (Python hover).
- In-place rebuild works: tests/guest-rebuild.sh (switch, rollback, verify) driven by tests/qemu-smoke.py and the CI Compose-and-rebuild step.
- Layered Docker image: fixtures/lab-observability/app/Dockerfile base/builder/runtime stages, only /opt/venv copied to runtime (98f1e3c).
- Nix config in git on NixOS: rebuild source shipped to /etc/nixos (vms/qemu/default.nix) and student-owned ~/nixos-config with clean baseline commit (testing.md first-login check).
- Automated tests in CI: .github/workflows/ci.yml source job plus build matrix smokes for QEMU, Hyper-V and Unkernel.
- Starship and zsh with completions and history in the image: vms/student/shell.nix. Tested in CI by tests/qemu-smoke.py Starship and plugin checks.
- uv Dockerfile pattern: Astral multistage pattern in 98f1e3c, adapted to pip-install the pinned uv instead of copying from the Astral image.
- Handoff scripts moved: dissolved into tests/ and tools/ in 728f2f6; retired Node SDK probe deleted there.
- fixtures/lab-observability as sample lab code: referenced as the example/reference stack in README.md and testing.md.
- Same uv as devshell: fixtures/lab-observability/flake.nix asserts tool.uv.required-version equals pkgs.uv.version; the Dockerfile installs exactly that requirement.
- NixOS config git-versioned mentioned: vms/README.md baseline-commit paragraphs and testing.md.

2026-12-12 Moscow: inventory continued.

VERIFIED, moved from TODO To do during triage:
- Backlog.md require implementation notes: 80ab471 added the criterion to all then-open tasks; AGENTS.md requires it for every task. Tasks completed before the policy (TASK-1.1, TASK-2, TASK-13) are historical and were not retrofitted.
- Git and Docker Compose work on the VM (automated scope): tests/guest-smoke.sh checks git version, checkout and Compose version; CI checks Compose persistence in the guest. Manual clone-first acceptance remains TASK-5 and is not claimed here.
- Check source on manual dispatch: ca0e1b8 made the CI source job gate image builds on dispatch and release (.github/workflows/ci.yml build job needs source, skipped on pull requests).
- README pub/password clarified: locked passwords and public-key-only SSH (student profile assertions); self-prepared clone sends the .pub file to nobody, maintainer-prepared clone uploads only .pub (README.md, vms/qemu/README.md per-VM access).

SUPERSEDED:
- Provide two CPUs, and Use 2 cores for local tests: replaced by the four-vCPU baseline (QEMU -smp 4, Unkernel four-CPU staging, CI four-online-vCPU assertion, AGENTS.md).

REJECTED OR DEFERRED (recorded so they are not re-litigated as done):
- Remove unkernel: decided not to for now. Node Unkernel at four vCPUs stays; retirement is gated on the ARM64 replacement validating plus authorization, TASK-8.5.
- Try Roomette (two duplicate Future-work entries): tried and rejected, one CPU with contention, prototype removed in 743ef41. Node Unkernel is the current path.

CORRECTED:
- Publish artifacts only on release: not release-only. Artifacts upload on workflow_dispatch and release; pull requests stop after source checks (.github/workflows/ci.yml triggers and build-job condition).
- Rename classroom vscode: guest flake attribute is now qemu (vms/README.md rebuild commands); classroom survives only in /etc/classroom/authorized_keys/ and the classroom-vscode-profile derivation name in vms/vscode/preload.nix. Internal renaming is cosmetic and not tracked in m-1.

2026-12-12 Moscow: decisions, rejected alternatives and validation.

Decisions and tradeoffs:
- One m-0 history task (this task) rather than one task per Done item: 27 items would pollute the board, most already have commit or owning-task evidence, and TASK-11 set the precedent of orphan history in a single task notes section under m-0. Tradeoff: this task is a pointer inventory, not full evidence copies; canonical evidence stays in git history and the owning m-1 tasks.
- Scattering notes into owning m-1 tasks (the TASK-11 pattern for AC evidence) was rejected here: most Done items predate Backlog or have no open acceptance criterion, so appending to open tasks would churn TASK-3, TASK-5, TASK-7, TASK-8 and TASK-9 with closed history. Items with live follow-up keep their pointer (TASK-5 manual acceptance, TASK-8.5 Unkernel retirement, TASK-9.1.1.2 preload dedup).
- Deleting the Done section without recording it was rejected: the rationale for rejected paths (Roomette one-CPU contention, keep-Unkernel-for-now, 2-to-4 vCPU supersession, publish-on-dispatch correction) would be lost or re-litigated.
- Keeping TODO.md as the canonical history was rejected: it is untracked, duplicates Backlog (the system of record per AGENTS.md), and mixed verified, superseded and rejected items in one list.

Validation evidence:
- Triage checked each Done claim against source files, git log and show for 743ef41, 98f1e3c, 728f2f6, 80ab471 and ca0e1b8, the CI workflow, and live Backlog task criteria (2026-12-12).
- python3 tests/check_docs.py . passed and nix fmt reported 0 changed after the TODO.md triage edit earlier today.
- Not run in this recording task: no guest boot, editor probe, hosted CI rerun or image build. This task records the triage outcome only; it does not re-validate the shipped images, and partial scopes are labelled above (manual TASK-5 acceptance, Hyper-V preload hosted rerun under TASK-9.1.1.2).
- TODO.md cleanup (removing or retiring the Done section) is deliberately not done here per maintainer instruction; it is a follow-up decision after this history record.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Recorded the 2026-12-12 TODO.md Done inventory in this m-0 history task: 27 items classified verified, superseded (2 CPUs and 2 cores replaced by the four-vCPU baseline), rejected or deferred (remove-Unkernel deferred to TASK-8.5, Roomette rejected and removed in 743ef41), or corrected (artifacts publish on dispatch and release, classroom rename residual names), each with commit, file or owning-task pointers. One history task was chosen over per-item tasks or scattering into open m-1 tasks, following the TASK-11 orphan-history precedent; canonical evidence stays in git and owning tasks. TODO.md was not changed (sha256 identical before and after; cleanup is a later decision). Validation: source and git-history checks during triage, check_docs and nix fmt passed earlier today, backlog doctor run at finalization; no guest boot, editor probe or hosted CI rerun was run for this recording task.
<!-- SECTION:FINAL_SUMMARY:END -->
