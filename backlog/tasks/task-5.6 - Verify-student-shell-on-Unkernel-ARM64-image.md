---
id: TASK-5.6
title: Verify student shell on Unkernel ARM64 image
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:12'
labels:
  - shell
  - unkernel
milestone: m-1
dependencies: []
references:
  - testing.md#verify-the-student-shell
  - vms/unkernel/README.md
parent_task_id: TASK-5
ordinal: 11000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Shell runtime checks on Unkernel remain open while source/architecture checks passed (progress.md, 2026-12-07).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Runs on the verified ARM64 Unkernel image from CI run 47844687687 with the pinned launcher and a fresh dedicated data disk
- [ ] #2 Student-shell check passes: first login, quiet remote commands, Git and nix-shell completion, history across reconnect and reboot, customized .zshrc preserved
- [ ] #3 Result recorded in implementation notes
- [ ] #4 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated evidence (added 2026-12-10 by TASK-11): dated entries moved from the retired VALIDATION.md/progress.md logs. Wording is preserved verbatim apart from link targets (surviving files relinked; links to retired files reduced to plain text or a TASK reference). Each heading names the acceptance criteria the entry supports; 'partial' entries do not by themselves satisfy a criterion.

### Migrated evidence: Corrected student-shell image on 2026-12-07 Moscow — supports AC #1; partial — image checksums verified; runtime shell check AC #2 open

Source: `vms/unkernel/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The ARM64 artifact built from commit `227c1d9` passed the GitHub archive SHA-256, the image manifest and `e2fsck -fn`.
The root image is 3,599,122,432 bytes with SHA-256 `549c12966c1664bf0874a15aaa0b7bd858c717c3af9ff91288d72eab6acf8582`.
The image and verification log are in `.scratch/unkernel-shell-artifact.M1DEWc/`.
The interactive shell checks on a fresh Unkernel data disk are pending.
[GitHub Actions artifact](https://github.com/inno-s27-set/lab-vms/actions/runs/47844687687/artifacts/16069847952)
<!-- SECTION:NOTES:END -->
