---
id: TASK-8.2
title: Verify first-connection editor setup on Apple Silicon
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:13'
labels:
  - apple-silicon
  - vscode
milestone: m-1
dependencies: []
references:
  - vms/qemu/MAINTAINER.md#vs-code-server-preload
parent_task_id: TASK-8
ordinal: 16000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
TCG evidence reused a preloaded server from a fresh VS Code 1.148.0 profile on Linux. The managed-desktop first-connection experience on a Mac, clean-profile and different-version cases, are open.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Managed desktop reuses the preloaded server on first connection with a clean desktop profile
- [ ] #2 Remote edit and integrated-terminal checks pass on that first connection
- [ ] #3 VS Code shows all four course extensions in the remote profile and their course features work
- [ ] #4 A different desktop version installs its matching server with downloads enabled and works
- [ ] #5 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated evidence (added 2026-12-10 by TASK-11): dated entries moved from the retired VALIDATION.md/progress.md logs. Wording is preserved verbatim apart from link targets (surviving files relinked; links to retired files reduced to plain text or a TASK reference). Each heading names the acceptance criteria the entry supports; 'partial' entries do not by themselves satisfy a criterion.

### Migrated evidence: ARM64 desktop Remote-SSH on 2026-12-06 Moscow — supports AC #1, #2, #3; partial — TCG on x86-64 Linux with a fresh five-extension-era profile; HVF/Mac open

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The same downloaded artifact booted on a dedicated fresh overlay with four vCPUs and 4096 MiB RAM in QEMU 8.2.2 TCG on x86-64 Linux.
A fresh desktop VS Code 1.148.0 Stable profile with Remote-SSH 0.128.0 connected over pinned loopback SSH.
The guest had no outbound access or host file mounts, and Remote-SSH local server downloads were disabled.
The Remote-SSH log showed `arch==aarch64==`, an existing server installation, no local download, and a running remote extension host.
The remote server CLI listed all five preloaded course extensions before and after the connection.
The bootstrap and server binary checksums and file metadata matched across both checks.

The desktop probe opened and saved a remote Python file and ran a command in the integrated terminal that wrote `editor-terminal-ok aarch64`.
SSH confirmed both markers on the guest disk.
The probe reported `passed: true` **117.6 s** after desktop launch and **80.0 s** after probe activation.
Remote shell environment discovery timed out during startup.
The integrated terminal subsequently completed the check.
The guest had no failed system units, powered off cleanly, and the overlay passed `qemu-img check`.
This single run tested the pinned desktop with a small probe workspace.
The course extensions' editor features, a different desktop version, and physical Apple Silicon HVF remain open.
Local evidence is in `.scratch/qemu-aarch64-editor.Wocqpg/`.
<!-- SECTION:NOTES:END -->
