# Hyper-V guest

Install the course guest on the department's Hyper-V platform with [nixos-anywhere](https://github.com/nix-community/nixos-anywhere).
The run replaces the target disk with a GPT containing a 512 MiB EFI system partition and an ext4 root, then installs the Hyper-V configuration.

This is a maintainer procedure: the maintainers prepare the pilot guest on the department platform and hand the finished VM over (see the [department handover](../department.md)).
Students then connect to it with the [shared SSH instructions](../README.md#connect-from-vs-code); the steps below are not IT tasks.

The configuration imports the QEMU guest: the same student profile, pinned VS Code preload and student-owned rebuild checkout.
It adds the Hyper-V synthetic SCSI and network modules to the initrd and enables `virtualisation.hypervGuest` for KVP, heartbeat and clean shutdown.

## Prerequisites

- A Gen2 (UEFI) x86_64 VM with Secure Boot disabled and 4 vCPUs, 4 GiB RAM.
- Root SSH key access.
  Ubuntu images allow `root` with `prohibit-password`; confirm with `ssh -o PreferredAuthentications=publickey root@HOST true`.
- `cat /sys/kernel/security/lockdown` reports `none`.
  A lockdown level blocks the kexec that nixos-anywhere needs.
- A hypervisor snapshot and the console open.
  The run destroys `/dev/sda`, and the rollback is the snapshot.
- The installed system has no console password: root login is disabled and the student and lab-admin passwords are locked.
  The console only reaches a locked login prompt, so keep an out-of-band recovery path until SSH works.

## Run

The installed guest reads SSH keys from `/etc/classroom/authorized_keys/`, so the key must be copied into the new root during installation.
Run from the repository root.

The pilot segment has no DHCP server, so use `#hyperv-pilot`.
Use `#hyperv` only when the segment supplies DHCP; it enables DHCP on all interfaces.

`nixos-anywhere` extracts `--extra-files` with the source modes, and `sshd` ignores the key when any parent directory is group- or world-writable (`StrictModes`).
A `umask 002` shell creates the tree as `0775`, which locks the guest out of SSH on first boot.
Create the tree with explicit modes.
Replace `KEY.pub` with the public key for the account you will use; the current pilot uses `~/.ssh/set-uni.pub`.
Do not assume `~/.ssh/id_ed25519.pub` exists.

```sh
install -d -m 0755 .scratch/hyperv-extra/etc/classroom/authorized_keys
install -m 0644 ~/.ssh/KEY.pub \
  .scratch/hyperv-extra/etc/classroom/authorized_keys/student
install -m 0644 ~/.ssh/KEY.pub \
  .scratch/hyperv-extra/etc/classroom/authorized_keys/lab-admin
chmod -R go-w .scratch/hyperv-extra

nix run github:nix-community/nixos-anywhere -- \
  --flake path:./vms#hyperv-pilot \
  --kexec PATH/TO/kexec.tar.gz \
  --extra-files .scratch/hyperv-extra \
  root@HOST
```

The upstream default kexec image omits `hv_netvsc` from its initrd, so the installer cannot be reached after the kexec handover.
Build a tarball from the [nixos-images](https://github.com/nix-community/nixos-images) kexec installer module with `hv_vmbus`, `hv_storvsc`, `hv_netvsc`, `hv_utils` and `hv_balloon` in `boot.initrd.availableKernelModules`, and pass it as `--kexec`.

The default phases end with a reboot.
If the run stops at `### Done! ###` without `### Rebooting ###`, the target is still running the installer; reboot the VM from the Hyper-V console before continuing.
The installed system does not boot until the host reboots it.
To check the new root first, pass `--phases kexec,disko,install` and inspect `/mnt/etc/fstab` and the `/etc/classroom` modes before rebooting.

Keep `.scratch/` out of Git; it holds the key material for this run.
The installation regenerates the guest's SSH host keys.
Remove the old entries with `ssh-keygen -R HOST` and verify the new fingerprint from the Hyper-V console or IT before accepting it.

After the reboot, verify the guest as the student account.

```sh
ssh student@HOST
ssh lab-admin@HOST
hostnamectl
ip -br addr
systemctl --failed
sudo bootctl list
findmnt / /boot
getconf _NPROCESSORS_ONLN
sudo -n true
docker info --format '{{json .SecurityOptions}}'
docker compose version
```

The installed flake is seeded at `~/nixos-config`.
Rebuild the pilot with `nixos-rebuild test --elevate=sudo --flake .#hyperv-pilot`; use `#hyperv` only on the DHCP variant.
A switch back to the QEMU name would install a different root filesystem and initrd and would not boot this disk.

Then run the [VM smoke checks](../../testing.md#run-the-vm-smoke-checks) and the shared Compose and editor checks from [the shared acceptance test](../../testing.md#shared-acceptance-test).
The 2026-12-08 pilot results and the outstanding 4-vCPU baseline are recorded in TASK-9.2 implementation notes in Backlog.

## Prebuilt VHDX image

CI also builds `hyperv-x86_64.vhdx` from the same `hyperv` configuration, assembled as a 20 GiB GPT disk with a 512 MiB ESP and an ext4 root.
The image is the template to import into a Gen2 VM (UEFI firmware, Secure Boot disabled, 4 vCPUs, 4 GiB RAM) instead of installing in place.
It uses the DHCP `hyperv` configuration; the static-IP pilot segment still uses the nixos-anywhere path above (`#hyperv-pilot`) or an in-guest rebuild of the imported template.
Build it locally on an x86_64 host with KVM:

```sh
nix --extra-experimental-features 'nix-command flakes' build \
  path:./vms#packages.x86_64-linux.hyperv-image \
  --out-link .scratch/hyperv-image
sha256sum .scratch/hyperv-image/hyperv-x86_64.vhdx
qemu-img check -f vhdx .scratch/hyperv-image/hyperv-x86_64.vhdx
python3 tests/check_gpt.py .scratch/hyperv-image/hyperv-x86_64.vhdx vhdx
```

The preload variant, `hyperv-image-preload`, adds the offline generic lab images to the same template.
It produces `hyperv-preload-x86_64.vhdx` for department guests that run course labs without registry access.
The guest carries the six pinned linux/amd64 archives from [the lab bundle](../preload/default.nix) in its store.
On first student login the `lab-images` user service loads and verifies them into rootless Docker.
It skips unchanged images on later boots.
Like `qemu-image-preload`, the bundle is a package variant only.
An in-guest rebuild with `#hyperv` does not include the lab images service.
Sizes and the matched control comparison are recorded under [Measure offline lab image loading](../../testing.md#measure-offline-lab-image-loading-on-x86-64).

```sh
nix --extra-experimental-features 'nix-command flakes' build \
  path:./vms#packages.x86_64-linux.hyperv-image-preload \
  --out-link .scratch/hyperv-preload-image
sha256sum .scratch/hyperv-preload-image/hyperv-preload-x86_64.vhdx
qemu-img check -f vhdx .scratch/hyperv-preload-image/hyperv-preload-x86_64.vhdx
python3 tests/check_gpt.py .scratch/hyperv-preload-image/hyperv-preload-x86_64.vhdx vhdx
```

The CI job runs the same integrity and GPT checks and boot-smokes a QCOW2 conversion of the image under QEMU/OVMF.
The `hyperv-preload-x86_64` job additionally runs the bundled preload measurement against a QCOW2 conversion of its VHDX.
Importing the VHDX into Hyper-V itself remains a pilot test with IT (TASK-9.1), because GitHub runners cannot boot Hyper-V.

## If kexec cannot find the disk

The installer image is generic, but a failure at this point leaves the target untouched.
Restore the snapshot and retry the install, or provide a kexec image that includes `hv_vmbus`, `hv_storvsc` and `hv_netvsc`.
Converting the QEMU image's QCOW2 to VHDX does not boot on Hyper-V either: its initrd contains virtio and SATA storage only, without the `hv_*` modules above.
