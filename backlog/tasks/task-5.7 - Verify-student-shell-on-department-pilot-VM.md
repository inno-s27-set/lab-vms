---
id: TASK-5.7
title: Verify student shell on department pilot VM
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:13'
labels:
  - shell
  - department
milestone: m-1
dependencies:
  - TASK-9.2
references:
  - testing.md#verify-the-student-shell
  - vms/department.md#platform
parent_task_id: TASK-5
ordinal: 12000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
On 2026-12-08 the four plugins, widgets, Up/Down bindings and _node completion passed in a temporary test generation on the pilot, then the original generation was restored. History across reconnect/reboot, the four-vCPU shell gate and a persistent deployment remain open.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Login and history checks pass on a persistent pilot deployment, not a temporary generation
- [ ] #2 History survives reconnect and reboot
- [ ] #3 Four-vCPU shell gate passes once the pilot reaches the 4 vCPU baseline
- [ ] #4 Plugins, completion and Up/Down bindings rechecked on the persistent deployment
- [ ] #5 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated evidence (added 2026-12-10 by TASK-11): dated entries moved from the retired VALIDATION.md/progress.md logs. Wording is preserved verbatim apart from link targets (surviving files relinked; links to retired files reduced to plain text or a TASK reference). Each heading names the acceptance criteria the entry supports; 'partial' entries do not by themselves satisfy a criterion.

### Migrated evidence: Zsh plugins on 2026-12-08 Moscow — supports AC #4; partial — temporary test generation only; persistent deployment AC #1-#3 open

Source: `vms/hyperv/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The shared `vms/student-shell.nix` module was built and activated as a temporary `nixos-rebuild test` generation on the pilot.
The build took **31.7 s** and activation **14.3 s** on the 2-vCPU guest.
The generation contained zsh-autosuggestions 0.7.1, zsh-syntax-highlighting 0.8.0, zsh-history-substring-search 1.1.0 and zsh-completions 0.36.0.

An interactive login with `TERM=xterm-256color` passed the Starship prompt, the existing Git and `nix-shell` completion checks, 10,000-entry shared history, the autosuggestions and syntax-highlighting functions, both history-substring-search widgets and their Up/Down bindings, and the `_node` completion from zsh-completions.

The original generation was activated again in **2.3 s**, and a fresh shell confirmed that the plugin sources and `zsh-completions` entry were gone.
The temporary checkout under `/tmp` was removed, and the student-owned `~/nixos-config` checkout remained clean.
No reboot was performed, so history across reboot and the four-vCPU shell gate remain open.
Raw interaction evidence is in `.scratch/plugin-shell/vm-shell.log`.
<!-- SECTION:NOTES:END -->
