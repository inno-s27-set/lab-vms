# Course lab status

Updated 2026-12-02 Moscow. See the [remaining work](plan.md) and
[maintainer handoff](handoff.md).

| Target | Latest evidence | Open checks |
| --- | --- | --- |
| QEMU/KVM | The shared NixOS 26.11 pin built both images, which passed `qemu-img check`; the standard image passed the packaged-flake rebuild, switch, reboot and rollback, and the preloaded image exposed the writable five-extension profile with offline input resolution. Earlier four-vCPU clone-first images passed rootless Compose, desktop Remote-SSH, Python tooling, two exercises and reboot persistence. [QEMU validation](vms/qemu/VALIDATION.md) | Repeat outbound Git, registry, PyPI and Nix cache access on other host networks, and repeat the desktop Remote-SSH check with the current images. |
| Node Unkernel | Both the ARM64 configuration and packaged rebuild starter evaluated on x86-64. The retained four-vCPU prototype booted and ran the exercise. A recovered copy passed desktop forwarding and Python tooling after extension-host reconnects. [Node validation](vms/unkernel/VALIDATION.md) | Build and boot the clone-first image on a fresh disk, verify rebuild and rollback, reproduce the editor timeouts, and measure total host memory and first-use performance. The 8 GB, Windows and macOS checks remain open. |
| Department VMs | The shared student and rebuild modules evaluated together with a sample department configuration. [Provisioning](vms/department.md) | Agree on the platform and access with IT, then run the concurrent pilot on that platform. |

Both local image recipes share the [nixpkgs lock](vms/flake.lock) at
`3fa8acbc070d` and set `system.stateVersion = "26.11"`. The all-systems
flake check passed without building the images. The new local image recipes
enable flakes and package the shared VM flake in `/etc/nixos`. The extension
catalog is locked at `8689236c7e2d`, and the VM flake pins the x86-64 VS Code
1.148.0 preload. Offline source checks showed that the packaged flake
reproduces all three system derivations and picks up edits to
`configuration.nix`. Both shared-pin images then built and passed
`qemu-img check`; the standard image passed the packaged-flake rebuild and
rollback, and the preloaded image passed the offline profile check on a
fresh overlay.
[VM build flake](vms/README.md#vm-build-flake)

The retired Go prototype and its maintainer probes were removed from the
checkout. Local build artifacts and test evidence are retained under `.scratch/`.

The observability exercise passed local Git clone, setup rerun, Compose
render, Python lock and application unit checks. Its course Git URL and
student-account access are pending. [Exercise source](exercises/observability/README.md)
