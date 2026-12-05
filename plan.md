# NixOS course lab — remaining work

## Objective

Give students the same VS Code Remote-SSH workflow on three targets. Build
downloadable x86-64 and ARM64 NixOS images from one locked flake with Git,
rootless Docker, Compose, Python, uv, SSH and an editable `/etc/nixos`.
Students clone their assigned exercises into a persistent guest home. Use
four vCPUs per guest and keep host file sharing disabled.

| Target | Guest and provisioning |
| --- | --- |
| Local QEMU/KVM on Linux | x86-64 UEFI QCOW2, 4 GiB RAM and per-instance NoCloud provisioning |
| Local QEMU/HVF on Apple Silicon macOS | ARM64 UEFI QCOW2, a 4 GiB starting point and per-instance NoCloud provisioning |
| Department-provided VM | IT provisions the guest and grants SSH access. Start the pilot at 4 GiB RAM. |

Use the same exercise checkout, Compose commands and editor checks on all
three targets. Keep Node Unkernel available as the ARM64 reference during
the QEMU pilot. See [current status](progress.md).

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
   connect through a fresh desktop VS Code Remote-SSH profile. Verify an
   empty exercise workspace before cloning and confirm that the documented
   editor setup provides all five course extensions in the remote profile.
   From the remote terminal, clone the first exercise from its course Git
   URL into the guest's persistent home, run its setup, and start it with
   `docker compose up --build -d`. Verify Python completion, definition
   lookup, [hover](handoff/README.md#python-hover) and Markdown lint.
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

On x86-64, repeat outbound Git, registry and Python package access on
additional supported host networks with the shared-pin image. Include the
Nix binary cache and check when first use needs the IPv4 DNS relay. Repeat the desktop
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

## Apple Silicon image and release

Finish the local x86-64 smoke run on the offline prototype. Confirm disk
integrity, UEFI boot, NoCloud SSH, and an in-guest rebuild and rollback.
[Offline assembly evidence](vms/qemu/VALIDATION.md#offline-disk-assembly-prototype-on-2026-12-05-moscow)

1. **Qualify the hosted ARM64 build.** Run both jobs on an authorized
   revision. Confirm the x86-64 KVM build on `ubuntu-24.04` and complete
   the native `qemu-image-offline` build on `ubuntu-24.04-arm` before
   adopting the recipe. If offline assembly fails to qualify, use a
   KVM-capable self-hosted ARM64 Linux runner as a fallback.
   [Runner probe and interpretation](handoff.md#qualify-the-github-actions-runners)
2. **Check the CI artifacts.** Confirm both jobs report a passing
   `qemu-img check`, build time, compressed size and SHA-256. For an optional
   CI boot smoke test, use QEMU with TCG on a fresh overlay to check UEFI,
   serial console, VirtIO storage and NoCloud SSH. On the ARM64 guest,
   verify the registered Nix store, installed system profile and editable
   `/etc/nixos` flake, then verify switch, reboot and rollback before adopting
   the new recipe.
   [Implementation notes](handoff.md#build-and-boot-the-arm64-qemu-image)
3. **Agree on first-connection editor setup.** The existing preload contains
   Microsoft's VS Code Server, bootstrap and Marketplace extensions. For
   distribution, use a candidate image whose disk and Nix store closure omit
   those binaries unless redistribution is cleared. Have desktop Remote-SSH
   install the matching server and obtain the five extensions from their
   authorized source. Verify the real first-connection steps with an empty
   editor profile, and agree on them before replacing the current preloaded
   workflow. Confirm applicable distribution terms for the rest of the image.
   [VS Code Server terms](https://code.visualstudio.com/license/server) ·
   [Remote-SSH installation](https://code.visualstudio.com/docs/remote/faq)
4. **Test the packaged student experience.** Provide a short launch procedure
   with host QEMU, firmware and seed tools. Keep Nix and Docker inside the
   guest. Verify each CI-built candidate's SHA-256 and boot it with a fresh
   overlay. On a physical Apple Silicon Mac, verify HVF acceleration,
   per-instance NoCloud and loopback SSH, then run the shared checklist with
   native ARM64 container images and Python extensions. Repeat on x86-64
   Linux with native x86-64 dependencies.
   Record cold boot, editor readiness, cold Compose and total host memory
   with the editor and browser on an 8 GB Mac before claiming support for
   that memory size. Record untested host or macOS versions explicitly.
5. **Prepare the release workflow.** Build both images from the same tagged
   source and lock. Require checks on both outputs before staging an authorized
   draft. Attach standalone, unbooted, compressed disks named by
   architecture, SHA-256 checksums and launch instructions as GitHub Release
   assets. Verify each asset is under 2 GiB, and use an approved storage
   destination if a disk cannot fit. Confirm students can download the assets
   and verify the checksums with a student account. Publishing and declaring
   the bundle accepted require separate authorization.
   [GitHub Release limits](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases#storage-and-bandwidth-quotas)
6. **Retire Unkernel after validation.** Once the ARM64 replacement passes
   the Mac checklist and retirement is authorized, remove the active Unkernel
   flake outputs and launcher references. Check packaged rebuild source and
   maintainer instructions for dependencies on the removed paths. Preserve
   historical validation, retained runtime pins, instances, disks and GC roots.
   [Unkernel validation](vms/unkernel/VALIDATION.md)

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
   verify that the approved image serves the pilot. Verify Python tooling and
   Markdown lint through a real Remote-SSH window, then check an upgrade of
   the managed desktop, its server and the course extensions.

Use dedicated test disks and preserve existing instances and GC roots. Keep
checkpoints local and preserve any externally staged changes. Publishing,
fleet rollout and student-bundle acceptance require separate authorization.
