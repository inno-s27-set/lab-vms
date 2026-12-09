# NixOS course lab — remaining work

Remaining work is tracked in Backlog under the milestone Student-ready lab VMs on three targets (m-0).
List open work with `backlog task list --status "To Do" --plain` from the repository root.
This file keeps the objective, the reusable shared acceptance checklist, and an index from each section to its tasks.
Section headings stay stable because other documents link to them.
When a task lands, check its acceptance criteria in Backlog and record the outcome in [progress](progress.md) and, when it is acceptance evidence, in the target validation log.
Dated entries in `progress.md` and the validation logs are historical evidence, so add a new dated entry instead of rewriting an old one.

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
See the [current status](progress.md) for recorded evidence.

## Validate the new CI checks

Hosted results for the revised workflow are still pending on both QEMU runners and the Unkernel job.
[Run and reproduce the CI checks](testing.md#run-the-qemu-ci-checks) before trusting a candidate image.

- TASK-3 — Validate the new CI checks.
- TASK-3.1 — Run the revised QEMU CI workflow and verify every gate before image upload.
- TASK-3.2 — Run the hosted Unkernel ARM64 CI editor job.

## Exercise distribution

The course Git URL and student-account clone access are still pending.
Publishing exercises requires separate authorization.

- TASK-4 — Choose the course Git host and publish each exercise repository.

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

Instances of this checklist are tracked per target.

- TASK-5 — Run the shared acceptance test on fresh clone-first guests.
- TASK-5.1 — Run the checklist on a local QEMU x86-64 Linux guest.
- TASK-5.2 — Run the checklist on QEMU ARM64 on physical Apple Silicon.
- TASK-5.3 — Run the checklist on the Unkernel ARM64 reference guest.
- TASK-5.4 — Repeat the checklist on the department pilot VM.

### Verify the student shell

Shell checks are tracked separately because the corrected image and the department persistent deployment are still open.
Use the [check procedure](testing.md#boot-a-qemu-image-and-run-the-checks-automatically) for the QEMU run.

- TASK-5.5 — Run the student-shell check on the corrected QEMU x86-64 offline image.
- TASK-5.6 — Run the student-shell check on the Unkernel ARM64 image from CI run 47844687687.
- TASK-5.7 — Verify the student shell on a persistent department pilot deployment.

## Local QEMU

Outbound access has only been proven on this host, with the temporary IPv4 DNS relay.
[Continuation](testing.md#repeat-the-qemu-exercise-checks) covers the networks still to repeat.

- TASK-6 — Repeat outbound Git, registry, Python package and Nix cache access on additional supported host networks.

### Reduce the QEMU base image

Further shrinking is conditional on a task spike showing a measured saving.
Both the locked nixpkgs source and the VS Code extension catalog stay bundled until then.
[Compression measurements](vms/qemu/VALIDATION.md#qcow2-compression-trial-on-2026-12-03-moscow) are the baseline.

- TASK-7 — Reduce the QEMU base image if needed.
- TASK-7.1 — Spike seeding the writable VS Code profile from the store copy and test documentation pruning.
- TASK-7.2 — Spike fetching the locked sources on the first rebuild.

## Apple Silicon image and release

ARM64 evidence so far comes from QEMU TCG on x86-64 Linux.
Physical Mac HVF, offline rebuild qualification and the packaged student experience remain open.
[Offline assembly evidence](vms/qemu/VALIDATION.md#offline-disk-assembly-prototype-on-2026-12-05-moscow) covers the prototype disk.
[Download procedure](testing.md#download-and-verify-the-qemu-images) and its [evidence](vms/qemu/VALIDATION.md#release-artifact-download-on-2026-12-05-moscow) cover the maintainer download checks.
[Unkernel validation](vms/unkernel/VALIDATION.md) is the history the retirement task must preserve.

- TASK-8 — Finish the Apple Silicon image and release.
- TASK-8.1 — Qualify rebuilds on the ARM64 offline image.
- TASK-8.2 — Verify first-connection editor setup on Apple Silicon.
- TASK-8.3 — Test the packaged student experience on Apple Silicon and x86-64.
- TASK-8.4 — Finish hosted download checks from a student account.
- TASK-8.5 — Retire Unkernel after the ARM64 replacement passes the Mac checklist and retirement is authorized.

## Department pilot

The pilot platform is Microsoft Hyper-V on x86-64 with Generation 2 UEFI firmware and Secure Boot disabled.
See the [platform notes](vms/department.md#platform) for the agreed guest shape.
Use dedicated test disks and preserve existing instances and GC roots.
Keep checkpoints local and preserve any externally staged changes.
Publishing, fleet rollout and student-bundle acceptance require separate authorization.

- TASK-9 — Run the department pilot on Microsoft Hyper-V.
- TASK-9.1 — Agree the pilot platform, access lifecycle and SSH identity delivery with IT.
- TASK-9.2 — Verify the pilot baseline, per-VM SSH identity and outbound access.
- TASK-9.3 — Measure concurrent first-use demand and check managed desktop upgrades.
- TASK-5.4 and TASK-5.7 above track the shared checklist and student shell on the pilot deployment.
