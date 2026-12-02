# Course VM maintainer handoff

Use the [plan](plan.md) for acceptance checks and [progress](progress.md)
for current evidence. Run new tests on dedicated disks. Keep retained
instances and GC roots in place. Use the [probe guide](handoff/README.md)
for maintainer tooling.

The standard image and its runtime `lab-install-extensions` path are retired.
Every supported image now ships the pinned VS Code Server, Remote-SSH
bootstrap and five course extensions. `vms/vscode-preload.nix` is the shared
pin and seed service; `vms/student.nix` imports it for department VMs.

## Continue student NixOS rebuild validation

The local images ship the [VM flake](vms/flake.nix) and its lock file in
`/etc/nixos`, with the pinned nixpkgs and editor catalog in the guest store.
Rebuild with `sudo nixos-rebuild` and the configuration name for the image.
[Guest rebuild check](vms/README.md#verify-guest-rebuilds)
Node Unkernel initializes its system profile on
persistent storage and uses the selected generation when its `init` is
available. Otherwise it starts the baked generation.

Before the preload-only consolidation, the 2026-12-02 shared-pin standard
image passed the packaged-flake rebuild, switch, reboot and rollback check on
a fresh overlay, including offline input resolution and a rootless Compose
volume across both boots. The preloaded image passed the offline flake check
and exposed the writable five-extension profile. Both images passed
`qemu-img check`. Evidence is in
[QEMU validation](vms/qemu/VALIDATION.md#packaged-images-and-guest-rebuild-on-2026-12-02-moscow)
and `.scratch/guest-flake-validation/`.

The preload-only image built on 2026-12-02 as
`.scratch/preload-only/qemu`, passed `qemu-img check`, and gave a fresh
four-vCPU guest all five extensions in a writable student profile. The
first-boot seed unit restored the profile after the baked copy was removed.
Evidence is in
[QEMU validation](vms/qemu/VALIDATION.md#preload-only-image-on-2026-12-02-moscow)
and `.scratch/preload-only/qemu-test.Qyp0TL/`. The remaining QEMU network and
desktop checks are in the section below.

1. On an ARM64-capable builder, realize and stage the
   [clone-first Node image](vms/unkernel/README.md#build-the-clone-first-node-unkernel-image).
   Verify profile initialization, switch and rollback by cleanly stopping
   and relaunching the same instance. Verify fallback on a separate
   disposable instance with a missing system profile. Check pinned SSH,
   persistent data and Compose build with the crun adapter.
2. When IT supplies the pilot VM, use the
   [department provisioning instructions](vms/department.md) and repeat the
   rebuild check with that platform's boot, network and recovery setup.

## Repeat the QEMU exercise checks

Use a fresh [QEMU clone](vms/qemu/README.md#boot-a-local-qemu-clone) from
the current shared-pin image and one isolated desktop window. The
local reproduction inputs are under
`.scratch/course-clone-first.rIyRIq/`, including both Git bundles and
`clone-language-probe-corrected.vsix` for `/home/student/observability`.
Install the probe after the course extensions, create `.run-python-probe`
in the checkout, and open or reload the folder. Require a fresh
`passed: true` report with a psycopg definition in the checkout's `.venv`
and completion including `AsyncClient`. The
[Python hover probe](handoff/README.md#python-hover) passed separately on
the preload-only image.
Check both checkouts and their data after reboot, then power off and check
the overlay.
[Clone-first evidence](vms/qemu/VALIDATION.md#clone-first-classroom-image-on-2026-12-01-moscow)

On a fresh compressed clone, check the first `record.created` event after
cold Compose startup. Time guest shutdown with the stack still running
and keep the serial log through the student user manager's stop deadline.
[Compressed image evidence](vms/qemu/VALIDATION.md#compressed-flake-image)

On another supported host network, record default resolver access to Git,
the registries, the Python package index and the Nix cache. If DNS fails,
save the failing check and repeat with the temporary IPv4 relay.

## Repeat the ARM64 editor diagnostics

Use the clone-first image on dedicated test disks and compare fresh VS Code
profiles with Python and Pylance disabled and enabled. Run one isolated
window at a time. Collect timestamped renderer, extension-host and Pylance
logs alongside a pinned SSH heartbeat. Check HTTP through each reported
port forward and require fresh passing language and
[hover reports](handoff/README.md#python-hover) with Python and Pylance
enabled. After each trial, verify the launcher's instance path, interrupt
it once and check for `clean: true` and release of `running.lock`.

The recovered prototype in `.scratch/unkernel-four-cpu-editor.X3ey19/`
reused an installed ARM64 server with the Remote-SSH local server disabled
and a 120 s SSH setup timeout. It passed forwarding and language checks
despite extension-host reconnects. The first two timeouts preceded the
Pylance client startup, and the recovered workspace had an existing lock.
[Timeout timeline](vms/unkernel/VALIDATION.md#timeout-timeline-reviewed-on-2026-12-02-moscow)
