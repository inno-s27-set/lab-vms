# Course lab VMs

Course VMs are NixOS guests that run the lab work for this course.
Each student connects with desktop VS Code Remote-SSH, clones the assigned exercise repository inside the guest, and runs its services with Docker Compose.
The guest provides:

- Git, rootless Docker with Compose, Python 3.13 and uv
- Zsh as the student shell
- A pinned VS Code Server with four course extensions

Every guest gives the `student` account sudo so it can edit and rebuild its own NixOS configuration.

Assignments are distributed in separate repositories.
This repository builds, provisions and validates the VMs.

## I'm a student: start here

Your VM is either one you boot yourself — the official local images are QEMU x86-64, QEMU ARM64 and ARM64 Unkernel — or one the course prepared for you on a department platform.
The steps differ only in who creates the key and seed and who boots the VM:

1. **Local images:** download your image and verify it.
   Follow [Download and verify the QEMU images](testing.md#download-and-verify-the-qemu-images) for QEMU, or the download steps linked from the [Unkernel instructions](vms/unkernel/README.md).
   Or use the image link and checksum that the course sends you.
2. Create a passphrase-protected SSH key.
   - **Local image:** create your seed yourself and boot your own clone ([key, seed and boot](vms/qemu/README.md#verify-seed-and-boot) for QEMU; the Unkernel staging steps for Unkernel).
     Send the `.pub` file to nobody — the private key never leaves your machine, and the seed carries only the public half.
   - **Prepared for you:** send only the `.pub` file to course staff ([per-VM access](vms/qemu/README.md#per-vm-access)); they provision the VM and give you its SSH destination and host fingerprint.
3. Boot the image (local) and connect from desktop VS Code, or connect directly to the prepared VM ([connect](vms/README.md#connect-from-vs-code), [boot a local clone](vms/qemu/README.md#verify-seed-and-boot)).
4. Clone your exercise repository inside the guest and start it ([get the exercise files](vms/README.md#get-the-exercise-files)).
5. Read [troubleshooting](#troubleshooting) if VS Code cannot connect or a tool is missing.

Optional lab readings: [observability example lab](fixtures/lab-observability/README.md) shows the Compose stack the course uses.

### Troubleshooting

| Symptom                                         | Try                                                                                                                                                                                   |
| ----------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| VS Code cannot connect or keeps retrying        | Run `ssh <alias>` in a terminal first and confirm the host fingerprint. Then open **Remote-SSH: Connect to Host** again.                                                              |
| `Permission denied (publickey)`                 | Confirm you uploaded the matching `.pub` file and that `IdentityFile` in your SSH config points at the private key. File permissions must be `0600` and not group- or world-writable. |
| `docker: permission denied`                     | Rootless Docker needs your user session. Reconnect over SSH, then confirm with `docker info`.                                                                                         |
| Extensions are missing in the remote window     | Run **Developer: Reload Window**. The guest seeds the profile on first boot only.                                                                                                     |
| Ports do not open from the browser              | Forward the port in the VS Code **Ports** panel, not on the host.                                                                                                                     |
| Rebuild says `nixos-rebuild: command not found` | Run it as `student` from `~/nixos-config`; it elevates with `--elevate=sudo`.                                                                                                         |

### I want to change my VM

- **Change a package, service or setting:** edit `~/nixos-config` on the guest and run `nixos-rebuild` ([change the configuration](vms/README.md#change-the-nixos-configuration)).
- **Change what a fresh VM contains** (extra extensions, default files, kernel options): fork this repository and build your own image with GitHub Actions ([customize and rebuild](vms/README.md#customize-and-rebuild-your-own-image)).
  That gives you an image you boot yourself locally; a department VM prepared for you is controlled by the maintainers/IT, so there use the in-guest rebuild, or contribute the fork change back by pull request.

## I'm course staff: maintain this repository

| Document                    | Purpose                                                                                                                        |
| --------------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| [Course VMs](vms/README.md) | Guest images, SSH access, configuration and rebuild                                                                            |
| [Checks](testing.md)        | How to reproduce every automated and by-hand check, including [tmate debug sessions](testing.md#debug-a-manual-run-with-tmate) |
| Backlog board               | Milestone m-1 objective and tasks; evidence in task notes                                                                      |

- The examples under [fixtures/](fixtures/) are maintainer copies.
  Students clone the published exercise repositories instead.
- Build commands run from the repository root, and their output belongs under the ignored `.scratch/` directory.
- `AGENTS.md` describes the same rules for AI agents.
  It is not student or IT documentation.

## I'm from IT or the department

Maintainers hand IT the prepared image or guest; there is nothing IT must do in this repository to receive it.
IT receives x86_64 guests only (see the [platform notes](vms/department.md#platform)); the ARM64 images are for students and maintainers on local hardware.
If you need to inspect what you received, or to provision a guest yourself:

- [Department handover and reference](vms/department.md) summarizes what is handed over, the assumed platform, and the shared NixOS student profile as reference.
- [Hyper-V guest](vms/hyperv/README.md) is the maintainer procedure that installs the course guest on department Hyper-V with nixos-anywhere, before handover.
- Department pilot (TASK-9 in Backlog; [platform notes](vms/department.md#platform)) indexes the pilot tasks that maintainers and IT agree on before rollout.
