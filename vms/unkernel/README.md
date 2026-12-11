# Local Unkernel VM

> **Official ARM64 path.**
> Unkernel is one of the official local ARM64 options, equal to QEMU ARM64 (see [Local QEMU/KVM](../qemu/README.md)); students choose by host and platform.
> One part of this file is machine-private: the pinned-bundle notes in [Pinned launcher and assets](#pinned-launcher-and-assets) refer to `.scratch/gcroots/` and `/nix/store/...` paths that exist only on the maintainer's machine.
> Those paths are provenance for the retained bundle the maintainers hand over, not steps that work from a fresh clone.
> Students can also download the CI-built artifact described in [testing.md](../../testing.md#download-and-verify-the-unkernel-root-image).

The ARM64 image uses the pinned Unkernel runtime with four vCPUs and 3072 MiB of guest memory.
Use a host with at least four available CPU threads, Node.js 24 or newer and an unused loopback SSH port 2222.
Run from the repository root and use a dedicated test disk.
See the [shared Remote-SSH instructions](../README.md#connect-from-vs-code) and the validation evidence in TASK-3.2, TASK-5.3 and TASK-5.6 implementation notes in Backlog.

## How this guest differs from QEMU

The guest imports the same shared [student profile](../student/default.nix) as QEMU, so the student account, shell, packages, VS Code preload and SSH forwarding policy match.
The remaining differences are the local runtime mechanics and the settings a remotely deployed guest needs:

- **Boot and storage:** the pinned launcher supplies the kernel and base initramfs, so there is no bootloader or guest initrd.
- **Boot and storage:** the root image is immutable and the persistent 16 GiB data disk at `/data` holds the home directory, Docker data, the Nix store database and the SSH keys.
- **Docker:** a rootful daemon with the `lab-crun` default runtime, because the pinned runtime needs the OCI adaptation for Docker Engine and embedded BuildKit.
- **Docker:** the student reaches that daemon through the `docker` group instead of a rootless socket.
- **Network:** `systemd-networkd` with DHCP on `eth0` and `systemd-resolved` replace QEMU's DHCP client and resolver.
- **Local only:** there is no NoCloud seed, `lab-admin` account, classroom authorized-key file, firewall or fail2ban, because the launcher on the student's own host provisions the single student key.
- **Platform:** udev, LVM, timesyncd, audit, power management and the console stay disabled for the pinned runtime (see [unkernel.nix](nix/unkernel.nix)).

## Build the clone-first Unkernel image

Use a Nix builder that can run `aarch64-linux` derivations.
The root image uses the same [NixOS 26.11 pin](../flake.lock) as QEMU and sets `system.stateVersion = "26.11"` for new guests.
It includes the pinned ARM64 VS Code Server, Remote-SSH bootstrap and four course extensions.
A first-boot service seeds them into the persistent student home before SSH starts.
The staging script uses the kernel, data seed and npm runtime from the protected Node bundle.
Start the launcher with a new instance directory and use VS Code to forward the ports listed by each exercise.

```sh
mkdir -p .scratch
nix --extra-experimental-features 'nix-command flakes' build \
  path:./vms#packages.aarch64-linux.unkernel-image --out-link .scratch/unkernel-clone-first-root
suite=$(mktemp -d .scratch/unkernel-clone-first.XXXXXX)
python3 vms/unkernel/prepare-unkernel-four-cpu.py \
  .scratch/gcroots/lab-bundle-two-cpu "$suite/launch" \
  --root-image .scratch/unkernel-clone-first-root
(cd "$suite/launch" && npm ci --offline --no-audit --no-fund)
node "$suite/launch/launcher.mjs" --instance "$suite/instance"
```

Connect with `ssh -F "$suite/instance/ssh_config" unkernel-lab`.
In desktop VS Code set `remote.SSH.configFile` to the absolute path of the generated SSH config and connect to `unkernel-lab`.
Before cloning, check ARM64, CPUs `0-3`, the empty student workspace, healthy system services, and the Docker/BuildKit crun path.
Then run the [shared acceptance test](../../testing.md#shared-acceptance-test).
The hosted clone-first image booted on x86-64 Linux and passed the desktop Remote-SSH edit and terminal probe (evidence in TASK-5.3 implementation notes).

The clone-first image enables flakes, seeds a [NixOS configuration repository](../README.md#change-the-nixos-configuration) in the persistent student home, and grants the `student` account sudo inside its dedicated VM.
At launch the image init reads the generation selected in the persistent system profile.
The preload is seeded once; an existing student profile is left untouched.
The launcher supplies the kernel and base initramfs.
Validate the [guest rebuild workflow](../README.md#verify-guest-rebuilds) before handing out this image.
Use a clean shutdown and relaunch the same instance for each restart check.

## Reproduce the four-vCPU Unkernel trial

Stage a new wrapper from the protected two-vCPU Node output.
It shares the immutable image and npm tarball and changes the launcher CPU count to four.
The retained prototype also needs unused loopback ports 8080 and 5080.

```sh
suite=$(mktemp -d .scratch/unkernel-four-cpu.XXXXXX)
python3 vms/unkernel/prepare-unkernel-four-cpu.py \
  .scratch/gcroots/lab-bundle-two-cpu "$suite/launch"
(cd "$suite/launch" && npm ci --offline --no-audit --no-fund)
node "$suite/launch/launcher.mjs" --instance "$suite/instance"
```

Connect with `ssh -F "$suite/instance/ssh_config" unkernel-lab`.
Check that `/sys/devices/system/cpu/online` reads `0-3`, then clone the standalone exercise into `~/observability` and follow its README.
The prototype still provides its historical exercise in `~/lab`.
Use VS Code SSH forwarding for guest port 8080, since the prototype's direct host mapping for port 8080 goes to guest port 80.
Use the local ports shown by VS Code.

Press Ctrl+C once to shut down.
Check the clean exit and disk flush before running the same instance again.
Trial evidence is recorded in TASK-5.3 and TASK-11 implementation notes in Backlog.

The completed cold trial and its logs are under `.scratch/unkernel-four-cpu.yfa44lrd/`.
The launcher exited with a stale lock.
See the TASK-5.3 implementation notes for the separate recovered disks and restart evidence.

## Pinned launcher and assets

Private maintainer notes.
Nothing in this section is reproducible from a fresh clone without the retained bundle described below.

The [CI editor check](../../testing.md#run-the-unkernel-ci-editor-check) uses a checkout copy of the launcher and instance helpers from `c798aff376071de1058bce3ae2d10d153de1802b`, with the four-vCPU clone-first settings from the staging script.
It installs the same pinned npm tarball and generates a blank ext4 data seed.

On a fresh checkout, obtain the retained two-vCPU bundle from the maintainer's local archive.
The GC root at `.scratch/gcroots/lab-bundle-two-cpu` points to `/nix/store/k2ydn227pbdlissa04avi6f2bnkv4v3s-unkernel-nixos-lab`.
Its `checksums.json` covers the launcher, root image, sparse data seed and `unkernel-0.2.0-261128-df6d726.tgz`, which includes the matching kernel and base initramfs.
The stage and launch steps check the manifest.

To rebuild the historical wrapper and assets, use a separate checkout at `c798aff` from the retained PoC source under `.scratch/retired-checkouts.C0eXKb/nix-config`.
On an ARM64-capable builder, run `nix build --file lib/lab-build.nix bundle` there.
The recipe pins the npm tarball and generates the original root image, data seed and manifest.
Keep the existing GC root for repeats of the measured trial.
