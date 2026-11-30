# NixOS classroom VM — remaining work

## Objective

Validate the IT-managed classroom lab on the department's target platform.
The classroom proof of concept now targets NixOS 26.11 beta with 2 vCPUs,
4 GiB RAM, rootless Docker and per-clone NoCloud provisioning. The full local
Compose and desktop VS Code results cover the earlier 26.05 image.
[Classroom validation](classroom-vm/VALIDATION.md)

Go Unkernel and Unkernel work is postponed until the user explicitly resumes
it. Do not build or run their runtimes, launch the laptop bundle, or restart a
retained Unkernel guest. The laptop bundle's capacity and platform gates are
recorded in [its validation log](lab/VALIDATION.md).

## Remaining work

1. Confirm the department's hypervisor, image format, provisioning interface,
   private network, VM access lifecycle and course dates with IT.
2. Choose a NixOS release supported through the course term. Verify the
   2-vCPU, 4-GiB image and provisioning on the target platform, including
   DNS and outbound access for the pinned workload and desktop editor.
3. Measure CPU, memory, disk and network demand during a small concurrent
   first-use pilot with Compose and desktop VS Code. Measure first-use
   downloads with and without the editor preload and verify an upgrade of
   the managed desktop build with its matching server and extensions.

Use dedicated test disks and preserve existing instances and GC roots. Keep
checkpoints local, preserving externally staged changes and the existing
Unkernel gitlink change. Publishing, fleet rollout and student-bundle acceptance
require separate authorization.
