---
id: TASK-9.1.1.1
title: 'Spike: smaller VHDX block size for the Hyper-V template'
status: To Do
assignee: []
created_date: '2026-12-11 12:42'
labels:
  - department
dependencies: []
references:
  - vms/hyperv/make-vhdx.nix
  - 'https://github.com/inno-s27-set/lab-vms/actions/runs/48776137404'
parent_task_id: TASK-9.1.1
type: spike
ordinal: 30000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Run 48776137404 hyperv artifact is 5528093159 bytes (5.51 GB displayed) although the dynamic VHDX virtual size is 20 GiB and only about 4.65 GiB of guest data is allocated. qemu-img convert defaults to 16 MiB VHDX blocks for this disk size (replicated locally from a retained qemu-x86_64.qcow2 on 2026-12-11: file length 5477761024 bytes, disk size 4.64 GiB, cluster_size 16777216). Block-occupancy computation from that image qemu-img map: allocated 4.65 GiB becomes 5.09 GiB of 16 MiB blocks (+9.4%), 4.81 GiB at 4 MiB, 4.69 GiB at 1 MiB. This spike measures whether a smaller block_size (-o block_size=...) is worthwhile and safe for the department Hyper-V Gen2 template; it is deliberately deferred while the artifact-compression and preload-dedup changes (TASK-9.1.1 plan step 9) land first.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Measured VHDX file length and conversion time for block_size 1 MiB, 4 MiB and 8 MiB against the current 16 MiB default on the same raw image, with the measurement date, source image and units recorded
- [ ] #2 Candidate block size imported and booted on a real Hyper-V Gen2 pilot guest (or the unavailability of a pilot recorded explicitly, not inferred from QEMU)
- [ ] #3 Documented decision adopts or rejects the smaller block size, covering BAT/metadata growth, expected I/O performance effect and Hyper-V support, with rejected alternatives and why
- [ ] #4 Dated implementation notes explain the main decisions and tradeoffs and the validation evidence behind them; anything not run is recorded explicitly instead of inferred
<!-- AC:END -->
