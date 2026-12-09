---
id: TASK-6
title: Repeat QEMU outbound access checks on additional host networks
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-09 23:03'
labels:
  - qemu
  - network
milestone: m-1
dependencies: []
references:
  - plan.md#local-qemu
  - testing.md#repeat-the-qemu-exercise-checks
ordinal: 4000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Outbound Git, registry and package access passed on this host only with the temporary IPv4 DNS relay after the default resolver failed for public GitHub. Additional supported host networks, including the Nix binary cache and when first use needs the relay, are unproven.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Outbound Git clone/fetch succeeds on additional supported host networks with the shared-pin image
- [ ] #2 Container registry pulls succeed on those networks
- [ ] #3 Python package access succeeds on those networks
- [ ] #4 Nix binary cache access is verified on those networks
- [ ] #5 Per network, it is checked and recorded whether first use needs the IPv4 DNS relay
<!-- AC:END -->
