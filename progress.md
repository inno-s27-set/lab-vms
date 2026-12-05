# Course lab status

Updated 2026-12-05 Moscow. See the [remaining work](plan.md) and
[maintainer handoff](handoff.md).

| Target | Latest evidence | Open checks |
| --- | --- | --- |
| QEMU/KVM | On 2026-12-05 Moscow, the revised GitHub Actions workflow passed the forced-KVM probe and built and checked the compressed x86-64 disk in 4 min 27 s. A prior local four-vCPU clone exposed all five extensions, passed a desktop Remote-SSH edit and terminal probe, and retained a record and its OpenObserve event across a clean reboot. The preload-only image passed Python hover and profile re-seeding checks. [QEMU validation](vms/qemu/VALIDATION.md) | Repeat outbound Git, registry, PyPI and Nix cache access on other host networks. Repeat desktop forwarding, completion, definition and Markdown checks with the current image. Check first OpenObserve event delivery and shutdown with the stack running after cold Compose startup. |
| QEMU/HVF on Apple Silicon | On 2026-12-05 Moscow, `ubuntu-24.04-arm` built the native `qemu-image-offline` disk without KVM and passed `qemu-img check` in a 4 min 27 s build-and-check step. [Runner evidence](vms/qemu/VALIDATION.md#hosted-build-without-kvm-on-arm64-on-2026-12-05-moscow) | Boot the ARM64 disk, verify rebuild and rollback, and test HVF on physical Apple Silicon. A KVM-capable ARM64 Linux runner is the fallback if the offline recipe fails to qualify. [Plan](plan.md#apple-silicon-image-and-release) |
| Node Unkernel | Both the ARM64 configuration and packaged rebuild starter evaluated on x86-64. The retained four-vCPU prototype booted and ran the exercise. A recovered copy passed desktop forwarding and Python tooling after extension-host reconnects. [Node validation](vms/unkernel/VALIDATION.md) | Keep the prototype as reference during the QEMU pilot. A fresh clone-first image build and boot, rebuild and rollback, editor and memory checks, and Windows and macOS checks remain unverified. [Maintainer notes](handoff.md#node-unkernel-reference) |
| Department VMs | The shared student and rebuild modules evaluated together with a sample department configuration. [Provisioning](vms/department.md) | Agree on the platform and access with IT, then run the concurrent pilot on that platform. |

The hosted workflow validated disk integrity for the KVM recipe on x86-64
and the offline recipe on ARM64. NoCloud SSH and rebuild checks on the
offline recipe remain pending.
[Offline assembly evidence](vms/qemu/VALIDATION.md#offline-disk-assembly-prototype-on-2026-12-05-moscow)

The workflow builds on published releases and on manual dispatch, and uploads
each checked QCOW2 with a SHA-256 manifest as a 90-day GitHub Actions
artifact. The images include the pinned VS Code preload. On 2026-12-05
Moscow, a manual run uploaded both disks, and maintainer downloads passed
the archive digest, `sha256sum -c` and `qemu-img check`. The artifacts
expire on 2027-03-05. Student-account download and booting the downloaded
disks remain open.
[Download evidence](vms/qemu/VALIDATION.md#release-artifact-download-on-2026-12-05-moscow) ·
[Procedure](handoff.md#download-and-verify-the-qemu-images)

Both local image recipes share the [nixpkgs lock](vms/flake.lock) at
`3fa8acbc070d` and set `system.stateVersion = "26.11"`. The all-systems
flake check passed without building the images. The local image recipes
enable flakes and package the shared VM flake in `/etc/nixos`. The extension
catalog is locked at `8689236c7e2d`, and the shared preload pins VS Code
1.148.0 for x86-64 and ARM64. Offline source checks showed that the packaged
flake reproduces both system derivations and picks up edits to
`configuration.nix`. The preload-only QEMU image built and passed
`qemu-img check` and a fresh-clone extension check; the standard image and
runtime installer were retired. The ARM64 preload integration evaluates and
resolves its archives, but its image build and boot remain pending on an
ARM64 builder.
[VM build flake](vms/README.md#vm-build-flake)

The `qemu-image` package is available for x86-64 with guest configuration
`qemu`, and for ARM64 with `qemu-aarch64`. The disks are named
`qemu-x86_64.qcow2` and `qemu-aarch64.qcow2`. The ARM64
`node-unkernel-image` uses `node-unkernel`. On 2026-12-05, the local image recipes
switched to taking the locked nixpkgs path from the VM flake, and
`checks.aarch64-linux.node-unkernel-config` replaced the standalone Node
config check. The offline all-systems flake check passed with image builds
disabled.

The offline all-systems check also passed after moving the shared helpers
into `vms/rebuild/` and `vms/vscode/`. Both image derivations reference the
packaged source, which reproduces both checkout system derivations and picks
up an edit to `configuration.nix`. The department's direct module imports
evaluated with the locked VS Code preload. These were source checks with
image builds disabled.
[Rebuild source list](vms/rebuild/source.nix)

The QEMU flake now builds a 1.63 GiB zlib-compressed QCOW2 with a 20 GiB
virtual disk. It passed `qemu-img check`. Three fresh KVM boots per image
on an NVMe host had median SSH times of 20.39 s for the 4.66 GiB original
template and 20.90 s for its zlib conversion. The difference was about one
polling interval. A fresh clone of the compressed flake image passed
desktop Remote-SSH edit and terminal checks using its preloaded server.
Rootless Compose built the app and started all four services with the
temporary IPv4 DNS relay. A record and its OpenObserve event persisted
across reboot after stopping and restarting Compose.
[Compression trial](vms/qemu/VALIDATION.md#qcow2-compression-trial-on-2026-12-03-moscow)

The retired Go prototype and its maintainer probes were removed from the
checkout. Local build artifacts and test evidence are retained under `.scratch/`.

Students clone course repositories inside the guest, with host file sharing
disabled. Source review confirmed that the documented QEMU boot command and
pinned Node launcher attach virtual disks for guest storage. Offline
evaluation on 2026-12-03 Moscow confirmed that neither local NixOS
configuration declares host-directory mounts or automounts. The Node
Unkernel `/home` bind mount uses its persistent guest disk. The department
platform still needs the guest mount check during the pilot.
[Student file workflow](vms/README.md#get-the-exercise-files)

The standalone observability checkout provides a Python 3.13 development
shell for x86-64 and ARM64 Linux. The shell gets uv 0.13.10 from locked
nixpkgs, and the app image resolves a patch release in the `0.13.*` series
declared in `pyproject.toml`.
The Linux host validated the lock with both the shell and Docker's uv
0.13.12. Setup reruns and all four application tests passed on the host and
in a fresh QEMU clone. All four Compose services reached healthy under
rootless Docker using the temporary IPv4 DNS relay. A source-only rebuild
on the host reused the uv and dependency layers. The updated toolchain
still needs a guest run on ARM64. The course Git URL and student-account
access are pending.
[Exercise source](exercises/observability/README.md) ·
[QEMU validation](vms/qemu/VALIDATION.md#observability-toolchain-on-2026-12-03-moscow)
