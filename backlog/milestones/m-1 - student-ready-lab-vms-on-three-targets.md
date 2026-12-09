---
id: m-1
title: "Student-ready lab VMs on three targets"
---

## Description

Give students the same VS Code Remote-SSH workflow on three targets.

Build downloadable x86-64 and ARM64 NixOS images from one locked flake with Git, rootless Docker, Compose, Python, uv, SSH and a student-owned NixOS configuration repository. Students clone their assigned exercises into a persistent guest home. Use four vCPUs per guest and keep host file sharing disabled.

| Target | Guest and provisioning |
| --- | --- |
| Local QEMU/KVM on Linux | x86-64 UEFI QCOW2, 4 GiB RAM and per-instance NoCloud provisioning |
| Local QEMU/HVF on Apple Silicon macOS | ARM64 UEFI QCOW2, a 4 GiB starting point and per-instance NoCloud provisioning |
| Department-provided VM | IT provisions the guest and grants SSH access. Start the pilot at 4 GiB RAM. |

Use the same exercise checkout, Compose commands and editor checks on all three targets. Keep Unkernel available as the ARM64 reference during the QEMU pilot.

Remaining work is tracked by the tasks in this milestone.
