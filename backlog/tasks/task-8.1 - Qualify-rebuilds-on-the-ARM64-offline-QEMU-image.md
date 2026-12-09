---
id: TASK-8.1
title: Qualify rebuilds on the ARM64 offline QEMU image
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - apple-silicon
  - qemu
  - rebuild
milestone: m-1
dependencies: []
references:
  - testing.md#build-and-boot-the-arm64-qemu-image
parent_task_id: TASK-8
ordinal: 15000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Rebuild checks on the offline recipe remain pending (progress.md). If the offline image cannot qualify, the plan fallback is a KVM-capable self-hosted ARM64 Linux runner.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 A student edit to the packaged /etc/nixos flake is tested with nixos-rebuild test and switched to on the ARM64 offline image
- [ ] #2 Reboot into the new generation and rollback are verified before the recipe is adopted
- [ ] #3 If the offline image fails to qualify, a KVM-capable self-hosted ARM64 Linux runner is used as the fallback and the decision is recorded
<!-- AC:END -->
