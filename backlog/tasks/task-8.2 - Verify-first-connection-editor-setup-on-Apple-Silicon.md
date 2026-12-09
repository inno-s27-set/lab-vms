---
id: TASK-8.2
title: Verify first-connection editor setup on Apple Silicon
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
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
<!-- AC:END -->
