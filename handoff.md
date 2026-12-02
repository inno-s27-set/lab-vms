# Course VM maintainer handoff

Use the [plan](plan.md) for acceptance checks and [progress](progress.md)
for current evidence. Run new tests on dedicated disks. Keep retained
instances and GC roots in place. Use the [probe guide](handoff/README.md)
for maintainer tooling.

## Continue student NixOS rebuild validation

The shared NixOS 26.11 image recipes are in the [VM flake](vms/flake.nix).
The packaged `/etc/nixos/configuration.nix` uses the image's locked nixpkgs
source even when invoked through sudo. QEMU ships the pinned editor catalog
with the rebuild inputs. Node Unkernel initializes its system profile on
persistent storage and uses the selected generation when its `init` is
available. Otherwise it starts the baked generation.

1. Check the build logs and look for the standard and preloaded image links
   under `.scratch/shared-nixpkgs/`. Resume any missing image with the
   [QEMU build commands](vms/qemu/README.md#build-and-provision) and run
   `qemu-img check` on both templates.
2. Use a fresh standard overlay for the [rebuild, restart and rollback check](vms/README.md#verify-guest-rebuilds).
   This host has an optional smoke script. Run it from the repository root
   with an unused loopback port and the standard image output directory.

   ```sh
   bash .scratch/rebuild-validation/qemu-smoke.sh 25437 .scratch/shared-nixpkgs/qemu
   ```

   The helper creates an overlay and seed, clones from a local Git bundle,
   checks a rootless Compose volume across both reboots, and uses a temporary
   IPv4 relay if guest DNS cannot resolve the Nix cache. The earlier run
   passed on `.scratch/classroom-image-student-rebuild`.
   [QEMU rebuild evidence](vms/qemu/VALIDATION.md#student-rebuild-configuration-on-2026-12-02-moscow)
3. Boot a separate preloaded overlay. Verify the editable configuration and
   packaged nixpkgs, then run the [VS Code preload checks](vms/qemu/README.md#optional-vs-code-server-preload).
4. On an ARM64-capable builder, realize and stage the
   [clone-first Node image](vms/unkernel/README.md#build-the-clone-first-node-unkernel-image).
   Verify profile initialization, switch and rollback by cleanly stopping
   and relaunching the same instance. Verify fallback on a separate
   disposable instance with a missing system profile. Check pinned SSH,
   persistent data and Compose build with the crun adapter.
5. When IT supplies the pilot VM, use the
   [department provisioning instructions](vms/department.md) and repeat the
   rebuild check with that platform's boot, network and recovery setup.

## Repeat the QEMU exercise checks

Use a fresh [QEMU clone](vms/qemu/README.md#boot-a-local-qemu-clone) and one
isolated desktop window. The local reproduction inputs are under
`.scratch/course-clone-first.rIyRIq/`, including both Git bundles and
`clone-language-probe-corrected.vsix` for `/home/student/observability`.
Install the probe after the course extensions, create `.run-python-probe`
in the checkout, and open or reload the folder. Require a fresh
`passed: true` report with a psycopg definition in the checkout's `.venv`
and completion including `AsyncClient`. Check both checkouts and their
data after reboot, then power off and check the overlay.
[Clone-first evidence](vms/qemu/VALIDATION.md#clone-first-classroom-image-on-2026-12-01-moscow)

On another supported host network, record default resolver access to Git,
the registries, the Python package index and the Nix cache. If DNS fails,
save the failing check and repeat with the temporary IPv4 relay.

## Repeat the ARM64 editor diagnostics

Use the clone-first image on dedicated test disks and compare fresh VS Code
profiles with Python and Pylance disabled and enabled. Run one isolated
window at a time. Collect timestamped renderer, extension-host and Pylance
logs alongside a pinned SSH heartbeat. Check HTTP through each reported
port forward and require a fresh passing language report. After each trial,
verify the launcher's instance path, interrupt it once and check for
`clean: true` and release of `running.lock`.

The recovered prototype in `.scratch/unkernel-four-cpu-editor.X3ey19/`
reused an installed ARM64 server with the Remote-SSH local server disabled
and a 120 s SSH setup timeout. It passed forwarding and language checks
despite extension-host reconnects. The first two timeouts preceded the
Pylance client startup, and the recovered workspace had an existing lock.
[Timeout timeline](vms/unkernel/VALIDATION.md#timeout-timeline-reviewed-on-2026-12-02-moscow)
