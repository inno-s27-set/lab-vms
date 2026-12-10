---
id: TASK-3.2
title: Run hosted Unkernel ARM64 CI editor job
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:12'
labels:
  - ci
  - unkernel
milestone: m-1
dependencies: []
references:
  - testing.md#run-the-unkernel-ci-editor-check
  - testing.md#repeat-the-arm64-editor-diagnostics
parent_task_id: TASK-3
ordinal: 5000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Local Unkernel trials reached Python/Pylance late and the first hover timed out (see implementation notes, 2026-12-07); the hosted job is the open gate. The runner now verifies clean shutdown even when a check fails.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Hosted job runs from the revised branch, staging the pinned four-vCPU launcher from a fresh checkout
- [ ] #2 Four-extension preload is verified in the guest
- [ ] #3 Passing report: Python hover, completion and definition, remote edit, all four Compose services in the terminal, and HTTP through both port forwards
- [ ] #4 PostgreSQL record and OpenObserve event persistence across relaunch is verified
- [ ] #5 Clean shutdown is verified before image upload, including when a check fails
- [ ] #6 If language checks time out, hosted extension-host startup is compared with the local retry and the difference recorded
- [ ] #7 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated evidence (added 2026-12-10 by TASK-11): dated entries moved from the retired VALIDATION.md/progress.md logs. Wording is preserved verbatim apart from link targets (surviving files relinked; links to retired files reduced to plain text or a TASK reference). Each heading names the acceptance criteria the entry supports; 'partial' entries do not by themselves satisfy a criterion.

### Migrated evidence: CI editor trial on 2026-12-07 Moscow — supports AC #2, #3, #4, #5; partial — local trial on the downloaded image; hosted job open, first hover timed out

Source: `vms/unkernel/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The new runner staged the pinned npm package and a new data disk on x86-64 Linux with an Intel i7-1165G7, Node.js 25.9.0 and VS Code 1.148.0 under Xvfb.
It used the downloaded ARM64 clone-first image and its embedded preload as the reference.
The guest had four vCPUs and 3072 MiB of RAM.
The cold launcher reached readiness in **61.5 s**.
Pinned SSH, the five-extension preload, the locked Python environment and cold startup of all four Compose services passed.

The container's native Python imports exceeded the original 30 s SSH command deadline.
On relaunch, the VS Code Server CLI also exceeded 30 s while Compose started.
Both guests shut down cleanly.
With the Unkernel command deadline raised to 180 s, the retry passed the preload and ARM64 imports, found the new PostgreSQL record and its OpenObserve event, and shut down cleanly.
Its editor-phase relaunch reached launcher readiness in **59.7 s** and passed pinned SSH with a changed boot ID.
The original supervisor exited during the editor phase.
A continuation checked the same running guest over pinned SSH and confirmed that PostgreSQL record 1 and its matching OpenObserve event survived relaunch.
It verified the writable server and all five extension versions, and Remote-SSH logged that it found the existing server installation.

The desktop saved its edit and saw all four Compose services from the integrated terminal.
The remote extension host missed its 60 s startup deadline.
Its guest log shows that the process started and acquired the workspace lock, with no Python or Pylance activation recorded.
The probe got no Python hover content within 120 s and reported `passed: false`.
The launcher logged that it flushed disk writes and released the lock.
The stopped data disk passed `e2fsck -fn` with one optional extent-tree optimization.

In a fresh isolated desktop profile with VS Code AI features disabled, the next launch reached readiness in **55.7 s**.
The retry confirmed the saved record and event, the preload, the remote edit and all four Compose services in the integrated terminal.
Python and Pylance activated.
The Python log recorded the language server starting **37 s** before the first hover deadline.
The request still timed out and the report recorded `passed: false`.
The launcher flushed the disk and released the lock.
The stopped disk passed `e2fsck -fn` again.
The hosted editor check remains pending.

The first report and desktop logs are under `.scratch/unkernel-vscode-aarch64.ovwr7sxd/`.
The persistence, shutdown and disk-check output is in `continue-editor.log` and `retry-editor.log` under `.scratch/unkernel-ci-inputs.GZygZU/`.
[Run the editor check](../../testing.md#run-the-unkernel-ci-editor-check)

### Migrated evidence: Runner clean-shutdown change (progress.md digest sentence) — supports AC #5 configuration

Source: `progress.md` digest sentence preserved during the 2026-12-10 migration (TASK-11).

The runner now verifies clean shutdown even when a check fails (progress.md, 2026-12-07 digest). Hosted verification remains open under AC #1/#5.

2026-12-10 Moscow: hosted source-gate failure in run 48532738122 at ca0e1b8 (Check lab source flake check, unkernel-config drv not valid on a fresh store under Nix 2.35.2) blocked the build matrix via needs before the Unkernel job started. Root cause and fix are recorded in detail on TASK-3 (discard drvPath string context in check-config.nix; fresh-store Nix 2.35.6 flake check now passes). Hosted Unkernel rerun remains pending a push; no criterion here is checked by that note.
<!-- SECTION:NOTES:END -->
