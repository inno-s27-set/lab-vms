---
id: TASK-5
title: Run shared acceptance test on fresh clone-first guests
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-11 06:49'
labels:
  - acceptance
milestone: m-1
dependencies: []
references:
  - testing.md#shared-acceptance-test
ordinal: 3000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The checklist in testing.md#shared-acceptance-test is the reusable template; the subtasks track its instances per target, plus the student-shell checks (testing.md#verify-the-student-shell). Target sections in testing.md track the remaining per-target checks, so instances already covered by a target task cross-reference it instead of duplicating it.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Shared checklist passes on QEMU x86-64, Apple Silicon, Unkernel reference and department pilot guests (subtasks)
- [ ] #2 Student shell is verified on QEMU, Unkernel and department guests (subtasks)
- [ ] #3 Each run is recorded with dates and conditions in the performing task's implementation notes; untested items are recorded explicitly, not inferred
- [ ] #4 Dated implementation notes on this task and its subtasks explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated evidence (added 2026-12-10 by TASK-11): dated entries moved from the retired VALIDATION.md/progress.md logs. Wording is preserved verbatim apart from link targets (surviving files relinked; links to retired files reduced to plain text or a TASK reference). Each heading names the acceptance criteria the entry supports; 'partial' entries do not by themselves satisfy a criterion.

### Migrated evidence: Student shell module cross-target summary (progress.md) — supports parent context for AC #2; source checks 2026-12-07; runtime checks per subtask

Source: `progress.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The shared module configures Zsh and Starship for QEMU, Unkernel and department VMs that import the student profile.
Zsh saves 10,000 history entries in `~/.zsh_history`.
Before the first-login fix, the all-systems flake check passed, the department sample evaluated, and the packaged rebuild source reproduced all three guest configurations.
The pinned x86-64 binaries and generated startup files passed an isolated prompt and history check across two sessions.
The pinned ARM64 binaries passed architecture checks.
[Student shell module](../../vms/student/shell.nix)

### Migrated evidence: Shell plugin additions and cross-target status 2026-12-08 (progress.md) — supports parent context for AC #2; QEMU boot checks and Unkernel/pilot runtime checks pending at the time

Source: `progress.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

On 2026-12-08 Moscow, the shared shell module gained autosuggestions, syntax highlighting, additional completions and history substring search.
The all-systems flake evaluation passed, and the x86-64 QEMU system closure built with the four plugin packages without file collisions.
The same module was built and activated temporarily on the department pilot; an interactive login confirmed the four plugins, their widgets and Up/Down bindings, and the `_node` completion.
The original generation was restored and the temporary checkout removed.
The QEMU boot checks and the ARM64 and Unkernel runtime checks remain pending.
Pilot evidence · [Shell checks](../../tests/qemu-smoke.py)

2026-12-11 (TASK-15.2): the Student shell module link target above was retargeted from ../../vms/student-shell.nix to ../../vms/student/shell.nix because the module moved under vms/student/. Wording preserved verbatim apart from the link target, following the migration convention recorded in the notes above; check_docs.py scans backlog/ and would otherwise fail on the dead link.
<!-- SECTION:NOTES:END -->
