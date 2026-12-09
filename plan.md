# NixOS course lab — remaining work

## Objective

Give students the same VS Code Remote-SSH workflow on three targets.
Build downloadable x86-64 and ARM64 NixOS images from one locked flake with Git, rootless Docker, Compose, Python, uv, SSH and a student-owned NixOS configuration repository.
Students clone their assigned exercises into a persistent guest home.
Use four vCPUs per guest and keep host file sharing disabled.

| Target                                | Guest and provisioning                                                         |
| ------------------------------------- | ------------------------------------------------------------------------------ |
| Local QEMU/KVM on Linux               | x86-64 UEFI QCOW2, 4 GiB RAM and per-instance NoCloud provisioning             |
| Local QEMU/HVF on Apple Silicon macOS | ARM64 UEFI QCOW2, a 4 GiB starting point and per-instance NoCloud provisioning |
| Department-provided VM                | IT provisions the guest and grants SSH access. Start the pilot at 4 GiB RAM.   |

Use the same exercise checkout, Compose commands and editor checks on all three targets.
Keep Unkernel available as the ARM64 reference during the QEMU pilot.
See [current status](progress.md).

## Validate the new CI checks

1. Run **Test VM images** from the revised branch.
   Confirm that x86-64 KVM and ARM64 TCG each verify the writable VS Code preload and all four pinned extension versions across reboot and pass the student-shell checks.
2. Require a passing VS Code report from each QEMU job with server preload reuse, a remote edit, all four Compose services seen from the integrated terminal, Python hover/completion/definition, Markdown diagnostics, and HTTP responses through both VS Code port forwards.
   Confirm that the original PostgreSQL record and its OpenObserve event survive the reboot before opening the editor.
3. On each QEMU job, require the original record and event after Compose down/up, and verify the student rebuild, the booted generation, and rollback across two reboots.
   Investigate any DNS, dependency pull, startup, or editor failure.
   Confirm both jobs upload their images and checksums after all checks pass.
   [Run and reproduce the CI checks](testing.md#run-the-qemu-ci-checks)
4. Run the hosted Unkernel ARM64 job from the revised branch.
   Require the four-extension preload, a passing report for Python hover, completion and definition and both port forwards, and a clean shutdown before image upload.
   If the language checks time out, compare the hosted extension-host startup with the local retry.
   [Local trial evidence](vms/unkernel/VALIDATION.md#ci-editor-trial-on-2026-12-07-moscow) · [Run and reproduce the Unkernel editor check](testing.md#run-the-unkernel-ci-editor-check)

## Exercise distribution

Choose the course Git host and publish each exercise repository once authorized.
Provide the Git URLs and verify that student accounts can clone them from inside each VM.

## Shared acceptance test

Use this checklist for fresh clone-first guests.
The target sections below track the remaining checks.
Repeat the checklist on an IT-provisioned VM when the pilot starts.
Start with the [automated SSH smoke checks](testing.md#run-the-vm-smoke-checks).

1. Confirm host file sharing is disabled in the VM launch or hypervisor configuration.
   Start a fresh VM and use `findmnt` inside the guest to verify that no host directories are mounted.
   Verify four online vCPUs and connect through a fresh desktop VS Code Remote-SSH profile.
   Verify an empty exercise workspace before cloning and confirm that the documented editor setup provides all four course extensions in the remote profile.
   From the remote terminal, clone the first exercise from its course Git URL into the guest's persistent home, run its setup, and start it with `docker compose up --build -d`.
   Verify Python completion, definition lookup and [hover](testing.md#python-hover).
2. Forward ports 8080 and 5080 for this exercise.
   Create a record through the app and find the matching `record.created` event in OpenObserve.
   Run `docker compose down`, start the stack again, and verify that the record and event persist.
   Reboot and verify SSH, the checkout, and both volumes.
3. Clone and run a second exercise with a different published port.
   Reach it from the same VS Code connection using the same VM image and firewall settings.
4. Boot fresh QEMU x86-64, QEMU ARM64 and Unkernel guests on dedicated test disks.
   At first SSH login, check that `~/nixos-config` is student-owned and has a clean baseline commit containing the packaged flake and lock.
   As `student`, edit and stage a change, activate it with `nixos-rebuild test --elevate=sudo`, commit it and switch.
   Reboot into the selected generation, roll back and reboot again.
   Verify that SSH, the Git commit and exercise data remain available.
   Repeat in the department pilot with the checkout provided by IT.
   [Rebuild check](vms/README.md#verify-guest-rebuilds)

### Verify the student shell

1. Collect the corrected x86-64 offline image and its integrity check.
   Run `tests/qemu-smoke.py --student-shell` on a fresh four-vCPU overlay to verify first login, quiet remote commands, Git and `nix-shell` completion, history across reconnect and reboot, and preservation of a customized `.zshrc`.
   Record the guest result and base checksum.
   [Check procedure](testing.md#boot-a-qemu-image-and-run-the-checks-automatically)
2. Run the shell check on the verified ARM64 Unkernel image from run `47844687687`.
   Use the pinned launcher and a fresh dedicated data disk, and record the result in the Unkernel validation log.
   [Unkernel staging](vms/unkernel/README.md#reproduce-the-four-vcpu-unkernel-trial)
3. Repeat the login and history checks on a department pilot VM.
   Plugin startup and Up/Down bindings passed in a temporary test generation on 2026-12-08; history across reconnect and reboot, the four-vCPU shell gate, and a persistent deployment remain open.

## Local QEMU

On x86-64, repeat outbound Git, registry and Python package access on additional supported host networks with the shared-pin image.
Include the Nix binary cache and check when first use needs the IPv4 DNS relay.
[Continuation](testing.md#repeat-the-qemu-exercise-checks)

### Reduce the QEMU base image

1. If the base needs to shrink further, test using the store copy of the VS Code profile to seed the writable student home before SSH starts.
   Compare base size, first-boot time to SSH, and per-clone overlay growth.
   Test disabling `documentation.doc.enable` separately while keeping local man pages.
   Consider pruning kernel modules only if more savings are needed, and verify QEMU boot, NoCloud provisioning, and rootless Docker on fresh clones.
2. If further savings are needed after outbound access is verified on supported networks, test fetching the locked nixpkgs and VS Code extension catalog sources on the first rebuild.
   Keep both sources bundled until then.
   Compare compressed image size and first rebuild time on a fresh clone without the sources in its store, and verify switch, reboot, and rollback.
   [Guest rebuild check](vms/README.md#verify-guest-rebuilds)

[Compression measurements](vms/qemu/VALIDATION.md#qcow2-compression-trial-on-2026-12-03-moscow)

## Apple Silicon image and release

Finish the local x86-64 smoke run on the offline prototype.
Confirm disk integrity, UEFI boot, NoCloud SSH, and an in-guest rebuild and rollback.
[Offline assembly evidence](vms/qemu/VALIDATION.md#offline-disk-assembly-prototype-on-2026-12-05-moscow)

1. **Qualify rebuilds on the ARM64 offline image.**
   Check that a student edit to the packaged `/etc/nixos` flake can be tested and switched to, then verify reboot and rollback before adopting the recipe.
   If the offline image fails to qualify, use a KVM-capable self-hosted ARM64 Linux runner as a fallback.
   [Implementation notes](testing.md#build-and-boot-the-arm64-qemu-image)
2. **Verify first-connection editor setup on Apple Silicon.**
   Repeat the managed desktop's preloaded server, edit and integrated terminal checks with a clean desktop profile.
   Verify that VS Code shows all four course extensions and that their course features work.
   Verify that a different desktop version can install its matching server with downloads enabled.
   [Preload validation procedure](vms/qemu/MAINTAINER.md#vs-code-server-preload)
3. **Test the packaged student experience.**
   Provide a short launch procedure with host QEMU, firmware and seed tools.
   Keep Nix and Docker inside the guest.
   Verify each CI-built candidate's SHA-256 and boot it with a fresh overlay.
   On a physical Apple Silicon Mac, verify HVF acceleration, per-instance NoCloud and loopback SSH, then run the shared checklist with native ARM64 container images and Python extensions.
   Repeat on x86-64 Linux with native x86-64 dependencies.
   Record cold boot, editor readiness, cold Compose and total host memory with the editor and browser on an 8 GB Mac before claiming support for that memory size.
   Record untested host or macOS versions explicitly.
4. **Finish hosted download checks.**
   Maintainer downloads and checksum verification passed on 2026-12-05, and the artifacts request 90 days of retention.
   Confirm that a student account can download and verify both artifacts and that the retention covers the planned course use.
   Student bundle acceptance requires separate authorization.
   [Download procedure](testing.md#download-and-verify-the-qemu-images) · [Evidence](vms/qemu/VALIDATION.md#release-artifact-download-on-2026-12-05-moscow)
5. **Retire Unkernel after validation.**
   Once the ARM64 replacement passes the Mac checklist and retirement is authorized, remove the active Unkernel flake outputs and launcher references.
   Check packaged rebuild source and maintainer instructions for dependencies on the removed paths.
   Preserve historical validation, retained runtime pins, instances, disks and GC roots.
   [Unkernel validation](vms/unkernel/VALIDATION.md)

## Department pilot

1. The pilot platform is Microsoft Hyper-V on x86-64 with Generation 2 UEFI firmware and Secure Boot disabled; see the [platform notes](vms/department.md#platform).
   Confirm with IT whether it imports a VHDX per guest or provisions NixOS itself, plus the private network, VM access lifecycle and course dates.
   Agree on how students receive the SSH destination and trusted host identity.
   Confirm one dedicated VM per student, guest sudo, editable NixOS source and an IT recovery route.
2. Confirm a NixOS release supported through the course term.
   Verify the 4-vCPU, 4-GiB configuration on the target platform; the current pilot guest reports 2 vCPU and 3.7 GiB, so request the baseline before timing any workload.
   Use two fresh guests with different student keys to check per-VM SSH identity, peer-key and password rejection, and key rotation across reboot.
   Verify DNS and outbound access to course repos, container registries, Python dependencies and desktop editor downloads.
3. Measure CPU, memory, disk and network demand during a small concurrent first-use pilot with Compose and desktop VS Code.
   If IT uses course images, verify that the approved image serves the pilot.
   Then check an upgrade of the managed desktop, its server and the course extensions.

Use dedicated test disks and preserve existing instances and GC roots.
Keep checkpoints local and preserve any externally staged changes.
Publishing, fleet rollout and student-bundle acceptance require separate authorization.
