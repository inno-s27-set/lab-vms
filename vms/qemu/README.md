# Local QEMU/KVM VM

The x86-64 QEMU/KVM guest uses UEFI, a 20 GiB virtual disk, **4 vCPUs and
4 GiB RAM**. Use a host with at least four CPU threads available. The image
uses the shared [NixOS 26.11 pin](../flake.lock) and sets
`system.stateVersion = "26.11"` for new guests. It includes rootless Docker,
Compose and a [NixOS configuration repository](../README.md#change-the-nixos-configuration)
in the persistent student home. The `student` account has guest sudo. Each
student gets a dedicated VM and clones their exercises into that home.
[Validation status](VALIDATION.md)

## Build and provision

1. Build on an x86-64 Nix builder with KVM. Run from the repository root.
   Retain the source revision, pinned input and SHA-256 with the artifact.

   ```sh
   mkdir -p .scratch/shared-nixpkgs
   nix --extra-experimental-features 'nix-command flakes' build path:./vms#qemu-image \
     --out-link .scratch/shared-nixpkgs/qemu-image
   sha256sum .scratch/shared-nixpkgs/qemu-image/qemu-x86_64.qcow2
   ```

2. Run `qemu-img check` on the QCOW2 before using it as an unbooted template.
   Give each clone its own writable disk, unique instance ID and hostname,
   and its own NoCloud seed. The guest firewall permits inbound TCP 22.
   Forward exercise ports through VS Code. For IT-managed guests, follow the
   [department provisioning guide](../department.md).

### VS Code Server preload

The QEMU image installs the server, Remote-SSH bootstrap and five course
extensions in the QCOW2 template. The local pin is VS Code 1.148.0 Stable,
commit `661626d0e72f97806550790a98fb87116c9db825`, tested with Remote-SSH
0.128.0. [Preload pin](../vscode/preload.nix)

```sh
mkdir -p .scratch/shared-nixpkgs
nix --extra-experimental-features 'nix-command flakes' build path:./vms#qemu-image \
  --out-link .scratch/shared-nixpkgs/qemu-image
```

Nix checks both archive hashes, extracts the binaries and installs the five
extensions during the image build. A fresh clone starts with a writable,
student-owned `/home/student/.vscode-server` directory. SSH can start as soon
as guest SSH provisioning is ready.

To refresh the preload for a new managed Stable desktop, take the version
and full commit from that client's `code --version` and confirm the channel
in its About dialog. Download both Linux archives for each supported
architecture using that commit.

```sh
commit=FULL_DESKTOP_COMMIT
channel=stable
for arch in x64 arm64; do
  for artifact in server cli; do
    curl --fail --location --output "$artifact-linux-$arch.tar.gz" \
      "https://update.code.visualstudio.com/commit:$commit/$artifact-linux-$arch/$channel"
  done
done
sha256sum server-linux-x64.tar.gz cli-linux-x64.tar.gz \
  server-linux-arm64.tar.gz cli-linux-arm64.tar.gz
```

Update `version`, `commit`, `channel` and the two SHA-256 values per supported
architecture together in the preload module. Rebuild the image, then use fresh
clones to check that the managed desktop reuses both binaries with downloads
disabled and that a different desktop can transfer its matching server with
local downloads enabled. Check the five installed versions and verify Python
completion and Markdown lint with both desktops. Record the desktop and
Remote-SSH versions, the image hash, and the first-connection results. Existing
student profiles stay in place when the image configuration changes.
[Validation procedure and results](VALIDATION.md)

### Per-VM access

Each student generates a passphrase-protected Ed25519 key locally. They upload
only the `.pub` file via an authenticated course or IT portal and keep the
private key on their own device. IT maps the public key to the VM roster and
generates the config drive itself.

```sh
ssh-keygen -t ed25519 -f ~/.ssh/qemu_ed25519
```

In Windows PowerShell, use `"$env:USERPROFILE\.ssh\qemu_ed25519"` as the path.

For NoCloud, the seed generator uses Python 3 and `xorriso` on the IT host.
Give each clone a unique instance ID, stable across its reboots. Repeat
`--student-key` or `--admin-key` to authorize multiple keys. IT can omit the
admin key if it has an out-of-band recovery route, such as hypervisor rescue
media. The normal console login uses locked passwords.

```sh
python3 vms/qemu/make-seed.py \
  --hostname qemu-001 --instance-id qemu-001 \
  --student-key /path/to/student.pub --admin-key /path/to/it-admin.pub \
  --output .scratch/qemu-001-seed.iso
```

OpenSSH reads root-owned per-account files under
`/etc/classroom/authorized_keys/`. For an existing VM, IT rotates or revokes
access by replacing the appropriate file through the administrative path.
Cloud-init applies the seed once per instance. Remove lost keys promptly and
update the provisioning roster for future rebuilds.

Each clone generates its own SSH **host** key. IT gets the public fingerprint
from a trusted management path, such as the hypervisor console's first-boot
key-generation log, or exports a trusted `known_hosts` file. Students verify the
fingerprint on first connection and check with IT if it changes. Keep each VM's
host private key on its own disk and retain it through normal reboots. At fleet
scale, an existing SSH CA can sign host keys so clients can trust one host CA.

The template contains no student private keys, shared passwords, or app
credentials. The optional `lab-admin` account has sudo via an IT-managed key.
Restrict and audit that key separately from student access. Each exercise
manages its own application credentials. Provision IT service credentials at
runtime through its secrets manager.

### Boot a local QEMU clone

Use `qemu-img`, `qemu-system-x86_64`, KVM, and UEFI firmware. The example
uses the Debian and Ubuntu OVMF paths and the seed created above. Generate a
new seed before booting each fresh clone. SSH listens on host loopback.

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

Use `HostName 127.0.0.1` and `Port 2422` for this test. Compare the fingerprint
with the console. On subsequent boots, run QEMU with the existing overlay,
writable firmware variables file and seed. Shut down with
`sudo systemctl poweroff` or send an ACPI shutdown from the hypervisor.
Run `qemu-img check` on the overlay after the guest stops.

## Connect and do the exercise

For a local clone, use the `qemu-local` SSH alias. For a department-provided
VM, use the SSH destination supplied by IT. Check the Docker daemon and
Compose from the student SSH session. IT runs this check on each QEMU clone
before handing it over. [VM access](../README.md#connect-from-vs-code)

```sh
ssh qemu-local 'docker info --format "{{json .SecurityOptions}}" && docker compose version'
```

Check that Docker reports `name=rootless`. Connect to the same SSH destination
from VS Code with the Microsoft Remote-SSH extension. Open the remote terminal
and clone the exercise Git URL supplied by the course. The image provides
nix-ld and libraries for the VS Code server that matches the desktop client.
[VS Code Remote-SSH documentation](https://code.visualstudio.com/docs/remote/ssh)

The image already contains Python, Pylance, markdownlint, Debugpy, and Python
Environments in the student profile. There is no extension-install step:
connect with Remote-SSH, use **Developer: Reload Window** if the desktop has
cached an older profile, and subsequent connections reuse the guest profile.

For the first exercise, set `EXERCISE_URL` to its Git URL and run these
commands in the remote terminal. Then use **File: Open Folder** to open
`/home/student/observability` and follow the exercise README.

```sh
git clone "$EXERCISE_URL" ~/observability
```

Each exercise lists its ports with `docker compose ps`. Use the VS Code
**Ports** panel to forward them to the laptop. Keep checkouts and Docker
data on the VM's persistent Linux disk.
To check the VM with a representative Compose stack, follow the
[observability example lab](../../fixtures/lab-observability/README.md).

Rootless Docker runs under the student UID, and the user service persists
across logout. The student uses sudo for NixOS configuration and runs
Compose in the student session. Rootless Compose supports the sample's high
ports and named volumes. Allow SSH local forwards for VS Code and use Fail2ban on the SSH
journal. Decide how to handle shared NAT or bastion addresses during the pilot
so a ban does not disrupt an entire class.
[Docker rootless documentation](https://docs.docker.com/engine/security/rootless/)

The VM flake pins the Marketplace catalog. The shared extension module
hash-checks the Linux x86-64, ARM64 or universal VSIX files during the image
build and installs them without Marketplace access. Retest the set against the
managed desktop and matching server when updating either pin.
[Extension module](../vscode/extensions.nix) · [Catalog pin](../flake.lock)

## Pilot before rolling out 200 VMs

At 200 VMs, the assignments total 800 vCPUs, 800 GiB of configured guest
RAM and about 4 TiB of logical disk capacity before snapshots and backups.
Measure physical usage and concurrent first-use traffic in the
[department pilot](../../plan.md#department-pilot).
