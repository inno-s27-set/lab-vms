# Course lab status

Updated 2026-12-02 Moscow. See the [remaining work](plan.md) and
[maintainer handoff](handoff.md).

| Target | Latest evidence | Open checks |
| --- | --- | --- |
| QEMU/KVM | The shared NixOS 26.11 pin evaluated for both images and built the pinned VS Code profile. Earlier four-vCPU clone-first images passed rootless Compose, desktop Remote-SSH, Python tooling, two exercises and reboot persistence. The previous standard image also passed the in-guest rebuild and rollback. [QEMU validation](vms/qemu/VALIDATION.md) | Complete and check both shared-pin QCOW2 builds, boot fresh overlays, verify the packaged rebuild inputs and preload, and repeat outbound access on other host networks. |
| Node Unkernel | Both the ARM64 configuration and packaged rebuild starter evaluated on x86-64. The retained four-vCPU prototype booted and ran the exercise. A recovered copy passed desktop forwarding and Python tooling after extension-host reconnects. [Node validation](vms/unkernel/VALIDATION.md) | Build and boot the clone-first image on a fresh disk, verify rebuild and rollback, reproduce the editor timeouts, and measure total host memory and first-use performance. The 8 GB, Windows and macOS checks remain open. |
| Department VMs | The shared student and rebuild modules evaluated together with a sample department configuration. [Provisioning](vms/department.md) | Agree on the platform and access with IT, then run the concurrent pilot on that platform. |

Both local image recipes share the [nixpkgs lock](vms/flake.lock) at
`3fa8acbc070d` and set `system.stateVersion = "26.11"`. The all-systems
flake check passed without building the images. Both packaged starters
reproduced their image system derivations, and a marker edit changed each
derivation.
[VM build flake](vms/README.md#vm-build-flake)

The retired Go prototype and its maintainer probes were removed from the
checkout. Local build artifacts and test evidence are retained under `.scratch/`.

The observability exercise passed local Git clone, setup rerun, Compose
render, Python lock and application unit checks. Its course Git URL and
student-account access are pending. [Exercise source](exercises/observability/README.md)
