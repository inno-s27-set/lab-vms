# NixOS course lab — remaining work

## Objective

Give students the same VS Code Remote-SSH workflow on three targets. Every
image ships the pinned VS Code Server, Remote-SSH bootstrap and five course
extensions; students do not install extensions. Students clone each exercise
repo into a persistent home and use Docker Compose to run and stop its
services. Assume at least four host CPU threads are available and configure
four vCPUs per guest.

| Target | Guest and provisioning |
| --- | --- |
| Local QEMU/KVM | x86-64 QCOW2, 4 GiB RAM and per-clone NoCloud provisioning |
| Local Node Unkernel | ARM64 guest. Use the pinned 3 GiB prototype as the test baseline. |
| Department-provided VM | IT provisions the guest and grants SSH access. Start the pilot at 4 GiB RAM. |

Use the same exercise checkout, Compose commands and editor workflow on all
three targets. See [current status](progress.md).

## Exercise distribution

Choose the course Git host and publish each exercise repository once
authorized. Provide the Git URLs and verify that student accounts can clone
them from inside each VM.

## Shared acceptance test

Use this checklist for fresh clone-first guests. The target sections below
track the remaining checks. Repeat the checklist on an IT-provisioned VM
when the pilot starts.

1. Confirm host file sharing is disabled in the VM launch or hypervisor
   configuration. Start a fresh VM and use `findmnt` inside the guest to
   verify that no host directories are mounted. Verify four online vCPUs and
   connect through desktop VS Code Remote-SSH. Verify that the image ships without
   exercise files and that the five course extensions are already present in
   the guest profile. From the remote terminal, clone the first exercise
   from its course Git URL into the guest's persistent home, run its setup,
   and start it with `docker compose up --build -d`. Verify Python
   completion, definition lookup, and [hover](handoff/README.md#python-hover)
   inside the checkout.
2. Forward ports 8080 and 5080 for this exercise. Create a record through the
   app and find the matching `record.created` event in OpenObserve. Run
   `docker compose down`, start the stack again, and verify that the record
   and event persist. Reboot and verify SSH, the checkout, and both volumes.
3. Clone and run a second exercise with a different published port. Reach
   it from the same VS Code connection using the same VM image and firewall
   settings.
4. On a dedicated VM, verify the student can edit the installed NixOS
   configuration, test, switch, reboot into the selected generation, and
   roll back while keeping SSH and exercise data available.
   [Rebuild check](vms/README.md#verify-guest-rebuilds)

## Local QEMU

Repeat outbound Git, registry and Python package access on additional
supported host networks with the shared-pin image. Include the Nix binary
cache and check when first use needs the IPv4 DNS relay. Repeat the desktop
Remote-SSH forwarding, Python completion and definition lookup, and
Markdown checks with the preloaded image. Repeat cold Compose startup to
check first OpenObserve event delivery and guest shutdown while the stack
is running.
[Continuation](handoff.md#repeat-the-qemu-exercise-checks)

### Reduce the QEMU base image

1. If the base needs to shrink further, test using the store copy of the VS Code
   profile to seed the writable student home before SSH starts. Compare base
   size, first-boot time to SSH, and per-clone overlay growth. Test disabling
   `documentation.doc.enable` separately while keeping local man pages.
   Consider pruning kernel modules only if more savings are needed, and
   verify QEMU boot, NoCloud provisioning, and rootless Docker on fresh clones.
2. If further savings are needed after outbound access is verified on supported
   networks, test fetching the locked nixpkgs and VS Code extension catalog
   sources on the first rebuild. Keep both sources bundled until then. Compare
   compressed image size and first rebuild time on a fresh clone without the
   sources in its store, and verify switch, reboot, and rollback.
   [Guest rebuild check](vms/README.md#verify-guest-rebuilds)

[Compression measurements](vms/qemu/VALIDATION.md#qcow2-compression-trial-on-2026-12-03-moscow)

## Local Unkernel with four vCPUs

1. Investigate recurring VS Code extension-host keepalive and
   unacknowledged-message timeouts. Compare fresh editor profiles with
   Python and Pylance disabled and enabled on the clone-first ARM64 image.
   [ARM64 handoff](handoff.md#repeat-the-arm64-editor-diagnostics)
2. Realize the clone-first root image from the shared `nixos-26.11` lock on
   an ARM64-capable Nix builder and boot it on a fresh disk. Verify an empty
   student workspace and the crun adapter with Compose and embedded BuildKit.
   [Build and staging](vms/unkernel/README.md#build-the-clone-first-node-unkernel-image)
   Run the rebuild check with the installed flake. Confirm the initial profile
   exists, the next launch selects the switched generation, and rollback boots
   the original generation. Check that a missing profile falls back to the
   image generation on a separate disposable instance.
3. Measure cold and cached boot, Compose, first VS Code readiness and total
   host memory with the editor and browser. Verify on an 8 GB laptop and test
   launch, shutdown, editor access and persistence on Windows and macOS
   before advertising those hosts.

## Department pilot

1. Confirm the department's hypervisor, image format, provisioning interface,
   private network, VM access lifecycle and course dates with IT. Ask whether
   IT supplies an existing guest or imports a course image. Agree on how
   students receive the SSH destination and trusted host identity. Confirm
   one dedicated VM per student, guest sudo, editable NixOS source and an
   IT recovery route.
2. Confirm a NixOS release supported through the course term. Verify the
   4-vCPU, 4-GiB configuration on the target platform. Use two fresh
   guests with different student keys to check per-VM SSH identity,
   peer-key and password rejection, and key rotation across reboot.
   Verify DNS and outbound access to course repos, container registries,
   Python dependencies and desktop editor downloads.
3. Measure CPU, memory, disk and network demand during a small concurrent
   first-use pilot with Compose and desktop VS Code. If IT uses course images,
   verify that the same preloaded image serves the pilot. Verify Python tooling
   and Markdown lint through a real Remote-SSH window, then check an upgrade
   of the managed desktop, its server and the course extensions.

Use dedicated test disks and preserve existing instances and GC roots. Keep
checkpoints local and preserve any externally staged changes. Publishing,
fleet rollout and student-bundle acceptance require separate authorization.
