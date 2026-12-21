# Local QEMU/KVM VM

**For students:** boot the image, connect and clone your exercise.
You do not need anything else on this page.

**For builders:** see [build and provision](#build-and-provision) and [maintainer notes](MAINTAINER.md).

The x86-64 QEMU/KVM guest uses UEFI, a 20 GiB virtual disk, **4 vCPUs and 4 GiB RAM**.
Use a host with at least four CPU threads available and about 10 GiB of free disk for the image, its clone and the build cache.
The image uses the shared [NixOS 26.11 pin](../flake.lock) and sets `system.stateVersion = "26.11"` for new guests.
It includes rootless Docker, Compose and a [NixOS configuration repository](../README.md#change-the-nixos-configuration) in the persistent student home.
The `student` account has guest sudo.
Each student gets a dedicated VM and clones their exercises into that home.
Validation evidence is recorded in the implementation notes of TASK-3.1, TASK-5.5, TASK-7 and TASK-8.1 in Backlog.

## For students

### What you need

- The course image or a link to it, with its `SHA256SUMS`.
- A desktop computer on Linux, macOS or Windows with:
  - `qemu-img` and `qemu-system-x86_64`;
  - UEFI firmware: the `ovmf` package on Debian/Ubuntu, `qemu` on Homebrew, and the QEMU bundle on Windows;
  - `xorriso` to build the NoCloud seed (`brew install xorriso` on macOS, `winget install xorriso` or WSL on Windows);
  - desktop VS Code with the Microsoft Remote-SSH extension;
  - about 10 GiB of free disk.
- Your SSH key pair, if the course did not provide one.

### Verify, seed and boot

Run these steps once per VM.
Keep every file for this VM in its own directory; a second student needs a second directory and a second seed.

1. Verify the download.
   Put the image and `SHA256SUMS` in one directory.

   ```sh
   mkdir -p ~/course-vm
   cd ~/course-vm
   shasum -a 256 -c SHA256SUMS        # macOS; use sha256sum -c on Linux
   qemu-img check -f qcow2 qemu-x86_64.qcow2
   ```

2. Create your SSH key and your first-boot seed.
   Send only the `.pub` file to course staff; they confirm it and give you the trusted host fingerprint.
   On Windows PowerShell, use `"$env:USERPROFILE\.ssh\qemu_ed25519"` as the path.

   ```sh
   ssh-keygen -t ed25519 -f ~/.ssh/qemu_ed25519
   python3 vms/qemu/make-seed.py \
     --hostname qemu-001 --instance-id qemu-001 \
     --student-key ~/.ssh/qemu_ed25519.pub \
     --output ~/course-vm/seed.iso
   ```

   `make-seed.py` needs Python 3 and `xorriso`.
   If the course gave you a seed file or a preconfigured department VM, skip this step.

3. Create your writable clone of the template disk and a copy of the UEFI variables.

   ```sh
   cd ~/course-vm
   qemu-img create -f qcow2 -F qcow2 -b "$(realpath qemu-x86_64.qcow2)" disk.qcow2
   cp /usr/share/OVMF/OVMF_VARS_4M.fd ovmf-vars.fd
   ```

   Use the OVMF paths of your distribution.
   On macOS with Homebrew this is `$(brew --prefix)/share/qemu/edk2-x86_64-code.fd` for the firmware and `edk2-i386-vars.fd` for the variables.
   On Windows, both files are in the QEMU installation directory.

4. Start the VM from the same directory.
   The console shows the boot log.

   ```sh
   qemu-system-x86_64 -machine q35,accel=kvm -cpu host -smp 4 -m 4096 -nographic \
     -drive if=pflash,unit=0,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
     -drive if=pflash,unit=1,format=raw,file=ovmf-vars.fd \
     -drive if=virtio,format=qcow2,file=disk.qcow2 \
     -drive media=cdrom,readonly=on,format=raw,file=seed.iso \
     -nic user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:2422-:22
   ```

   Replace `accel=kvm` with `accel=whpx` on Windows.
   On Apple Silicon, do not use this x86-64 command: use the ARM64 image and the [ARM64 build and boot instructions](../../testing.md#build-and-boot-the-arm64-qemu-image).
   If the host has no hardware acceleration, use `accel=tcg`: the guest still boots, but much slower.

5. Connect from VS Code.
   Wait for `sshd` on the console, then follow the shared [connect instructions](../README.md#connect-from-vs-code) and its SSH config example.
   Check that the fingerprint matches the trusted value before accepting it.

On later boots, keep the same `disk.qcow2`, `ovmf-vars.fd` and directory.
The seed applies once per instance, so you do not need it again, but you may leave it attached.

Shut down from the guest with `sudo systemctl poweroff`.
Closing the QEMU window without a guest shutdown can lose the last seconds of writes, which includes your Git commits and Docker volumes.

### Troubleshooting

| Symptom                                                 | What to check                                                                                                                                    |
| ------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| VS Code stays on "Setting up SSH host"                  | Open the **Output** panel and select **Remote-SSH**; the log names the failing step. Recheck `ssh qemu-local` in a terminal.                     |
| `Permission denied (publickey)`                         | The seed must carry the public half of the key named in your SSH config. Create a fresh seed only for a **fresh** clone.                         |
| The host key changed                                    | The VM was rebuilt or is a different VM. Confirm the new fingerprint with course staff or IT before accepting it.                                |
| Extensions do not appear                                | Run **Developer: Reload Window**. The preloaded profile is reused after the first connection.                                                    |
| QEMU exits with `Could not access KVM kernel module`    | KVM is unavailable. Use `accel=tcg`, or enable virtualization in the host firmware and add your user to the `kvm` group.                         |
| `OVMF_CODE_4M.fd: No such file or directory`            | Install your distribution's OVMF package and adjust both firmware paths.                                                                         |
| The guest boots but SSH times out                       | Wait for the console to show `sshd`; the first boot seeds the student profile. Check that the seed was attached and that host port 2422 is free. |
| The first boot repeats the initial setup after a reboot | The disk was replaced or the seed was attached to a new instance ID. Keep `disk.qcow2` and do not recreate it.                                   |

### After connecting

Check Docker and Compose from the student SSH session.

```sh
docker info --format '{{json .SecurityOptions}}'
docker compose version
```

Docker must report `name=rootless`.
Then clone your exercise from the remote terminal, as described in [get the exercise files](../README.md#get-the-exercise-files), open the checkout and follow its README.

## Build and provision

This section is for the people preparing VMs: course maintainers, and — where a guest is provisioned outside the maintainers — IT staff acting as preparer.
It covers both provisioning models, which converge on the same guest: a _student-prepared local clone_ (the student sections above) and a _maintainer-prepared clone_ handed to the student ready to connect.
To change existing images, see [customize and rebuild your own image](../README.md#customize-and-rebuild-your-own-image); the pinning procedure lives in [maintainer notes](MAINTAINER.md).

1. Build on an x86-64 Nix builder with KVM.
   Run from the repository root.
   Retain the source revision, pinned input and SHA-256 with the artifact.

   ```sh
   mkdir -p .scratch/shared-nixpkgs
   nix --extra-experimental-features 'nix-command flakes' build path:./vms#qemu-image \
     --out-link .scratch/shared-nixpkgs/qemu-image
   sha256sum .scratch/shared-nixpkgs/qemu-image/qemu-x86_64.qcow2
   ```

   Build `path:./vms#qemu-image-preload` instead for the `qemu-x86_64-preload` variant, which bundles the [offline lab images](../../testing.md#measure-offline-lab-image-loading-on-x86-64) for guests without registry access.

2. Run `qemu-img check` on the QCOW2 before using it as an unbooted template.
   Give each clone its own writable disk, unique instance ID and hostname, and its own NoCloud seed.
   The guest firewall permits inbound TCP 22.
   Forward exercise ports through VS Code.
   For IT-managed guests, follow the [department provisioning guide](../department.md).

### Per-VM access

Two models share this section:

- **Student-prepared local clone:** the student generates their own key and seed and boots their own clone, as in [Verify, seed and boot](#verify-seed-and-boot).
  There is no roster and no upload; the seed carries only the public half.
- **Maintainer-prepared clone** (the rest of this section): the student still generates the key locally, but the preparer — a maintainer, or IT where IT provisions the guest — maps the public key to the VM roster and generates the seed and host identity.

For a maintainer-prepared clone, each student generates a passphrase-protected Ed25519 key locally.
They upload only the `.pub` file via an authenticated course or IT portal and keep the private key on their own device.
The preparer maps the public key to the VM roster and generates the config drive itself.

```sh
ssh-keygen -t ed25519 -f ~/.ssh/qemu_ed25519
```

In Windows PowerShell, use `"$env:USERPROFILE\.ssh\qemu_ed25519"` as the path.

For NoCloud, the seed generator uses Python 3 and `xorriso` on the preparer's host.
Give each clone a unique instance ID, stable across its reboots.
Repeat `--student-key` or `--admin-key` to authorize multiple keys.
The preparer can omit the admin key if it has an out-of-band recovery route, such as hypervisor rescue media.
The normal console login uses locked passwords.

```sh
python3 vms/qemu/make-seed.py \
  --hostname qemu-001 --instance-id qemu-001 \
  --student-key /path/to/student.pub --admin-key /path/to/it-admin.pub \
  --output .scratch/qemu-001-seed.iso
```

OpenSSH reads root-owned per-account files under `/etc/classroom/authorized_keys/`.
For an existing VM, the preparer rotates or revokes access by replacing the appropriate file through the administrative path.
Cloud-init applies the seed once per instance.
Remove lost keys promptly and update the provisioning roster for future rebuilds.

Each clone generates its own SSH **host** key.
The preparer gets the public fingerprint from a trusted management path, such as the hypervisor console's first-boot key-generation log, or exports a trusted `known_hosts` file.
Students verify the fingerprint on first connection and check with the preparer if it changes.
Keep each VM's host private key on its own disk and retain it through normal reboots.
At fleet scale, an existing SSH CA can sign host keys so clients can trust one host CA.

The template contains no student private keys, shared passwords, or app credentials.
The optional `lab-admin` account has sudo via a preparer-managed key.
Restrict and audit that key separately from student access.
Each exercise manages its own application credentials.
Provision IT service credentials at runtime through its secrets manager.

### Build a local test clone

Use `qemu-img`, `qemu-system-x86_64`, KVM, and UEFI firmware.
The example uses the Debian and Ubuntu OVMF paths and the seed created above.
Generate a new seed before booting each fresh clone.
SSH listens on host loopback.

```sh
test_dir=$(mktemp -d .scratch/qemu.XXXXXX)
qemu-img create -f qcow2 -F qcow2 \
  -b "$(realpath .scratch/shared-nixpkgs/qemu-image/qemu-x86_64.qcow2)" "$test_dir/disk.qcow2"
cp /usr/share/OVMF/OVMF_VARS_4M.fd "$test_dir/ovmf-vars.fd"
qemu-system-x86_64 -machine q35,accel=kvm -cpu host -smp 4 -m 4096 -nographic \
  -drive if=pflash,unit=0,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
  -drive "if=pflash,unit=1,format=raw,file=$test_dir/ovmf-vars.fd" \
  -drive "if=virtio,format=qcow2,file=$test_dir/disk.qcow2" \
  -drive "media=cdrom,readonly=on,format=raw,file=.scratch/qemu-001-seed.iso" \
  -nic user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:2422-:22
```

Use `HostName 127.0.0.1` and `Port 2422` for this test.
Compare the fingerprint with the console.
On subsequent boots, run QEMU with the existing overlay, writable firmware variables file and seed.
Shut down with `sudo systemctl poweroff` or send an ACPI shutdown from the hypervisor.
Run `qemu-img check` on the overlay after the guest stops.

## Verify a clone before handing it over

IT and course staff run this on each clone before a student receives it.
The [VM access](../README.md#connect-from-vs-code) instructions give the SSH alias.

```sh
ssh qemu-local 'docker info --format "{{json .SecurityOptions}}" && docker compose version'
```

Check that Docker reports `name=rootless`.
Then complete [the shared acceptance test](../../testing.md#shared-acceptance-test).
Keep the image hash and the run log with the result.

## Pilot before rolling out 200 VMs

At 200 VMs, the assignments total 800 vCPUs, 800 GiB of configured guest RAM and about 4 TiB of logical disk capacity before snapshots and backups.
Measure physical usage and concurrent first-use traffic in the [department pilot](../../vms/department.md#platform) (TASK-9 in Backlog).
