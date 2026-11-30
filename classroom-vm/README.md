# NixOS classroom VM

Use QEMU/KVM for current local classroom guest tests. The
[validation handoff](VALIDATION.md#resume-and-verify) records image and clone
paths.

The prototype uses a standard x86-64 NixOS VM with UEFI, a 20 GiB virtual disk,
and a target of **2 vCPUs and 4 GiB RAM**. IT sets CPU and RAM on the VM.
The single-vCPU laptop lab supplies the Compose exercise and editor setup.
The classroom image pins NixOS 26.11 beta and selects the pin's latest stable
kernel, Linux 7.3.6. Fresh clones use `system.stateVersion = "26.11"`.
See [validation status](VALIDATION.md).

## Build and provision

1. Confirm the hypervisor, CPU architecture, firmware, disk format, and
   provisioning mechanism with IT. This prototype produces a QCOW2 image for
   QEMU/KVM with UEFI, and accepts NoCloud metadata on a config drive. Use
   the same [NixOS module](configuration.nix) with the appropriate platform
   image and metadata integration if IT uses another hypervisor.
   [NixOS image documentation](https://nixos.org/manual/nixos/stable/#sec-image-nixos-rebuild-build-image)
2. Build on an x86-64 Nix builder with KVM. Run from the repository root.
   Retain the source revision, pinned input and SHA-256 with the artifact.

   ```sh
   mkdir -p .scratch
   nix --extra-experimental-features nix-command build \
     --file classroom-vm/default.nix image --out-link .scratch/classroom-image-26.11-beta-vscode
   sha256sum .scratch/classroom-image-26.11-beta-vscode/classroom-nixos.qcow2
   ```

3. Import the unbooted image as a template. For every student, allocate a
   writable clone, distinct instance ID and hostname, and attach its NoCloud
   config drive. Use a campus-only network, VPN, or bastion for SSH and
   enforce cross-VM isolation at the hypervisor or network layer. The guest
   firewall permits inbound TCP 22. The sample app and OpenObserve publish
   on VM loopback for curl and VS Code port forwarding.
   [NoCloud documentation](https://docs.cloud-init.io/en/latest/reference/datasources/nocloud.html)
4. Maintain the image source and rollout separately from student disks. Apply
   security updates through IT and test an updated image before provisioning
   more VMs. Choose a NixOS release supported through the end of term before
   rollout. [NixOS 26.11 release schedule](https://github.com/NixOS/nixpkgs/issues/567567)

### Optional VS Code Server preload

Build with `vscodePreload` to prepare the server, Remote-SSH bootstrap and
five course extensions before the first SSH login. The local pin is VS Code
1.148.0 Stable, commit `661626d0e72f97806550790a98fb87116c9db825`, tested with
Remote-SSH 0.128.0. The default image build ships the five VSIX archives.
[Preload pin](vscode-preload-pin.nix)

```sh
nix --extra-experimental-features nix-command build \
  --file classroom-vm/default.nix \
  --arg vscodePreload 'import ./classroom-vm/vscode-preload-pin.nix' \
  image --out-link .scratch/classroom-image-26.11-beta-vscode-preload
```

Nix checks both archive hashes on the builder. On first boot,
`classroom-vscode-preload.service` extracts the archives and runs
`lab-install-extensions` as `student`. It publishes the completed profile
at `/home/student/.vscode-server` and skips provisioning if that profile
already exists. Inspect the unit with `sudo journalctl -u classroom-vscode-preload`.
After resolving a provisioning error, restart it with
`sudo systemctl restart classroom-vscode-preload`.

To refresh the preload for a new managed Stable desktop, take the version
and full commit from that client's `code --version` and confirm the channel
in its About dialog. Download both Linux x86-64 archives using that commit.

```sh
commit=FULL_DESKTOP_COMMIT
channel=stable
for artifact in server-linux-x64 cli-linux-x64; do
  curl --fail --location --output "$artifact.tar.gz" \
    "https://update.code.visualstudio.com/commit:$commit/$artifact/$channel"
done
sha256sum server-linux-x64.tar.gz cli-linux-x64.tar.gz
```

Update `version`, `commit`, `channel` and the two SHA-256 values together in
the pin. Rebuild the image, then use fresh clones to check that the managed
desktop reuses both binaries with downloads disabled and that a different
desktop can transfer its matching server with local downloads enabled. Check
the five installed versions and verify Python completion and Markdown lint
with both desktops. Record the desktop and Remote-SSH versions, the image
hash, and the first-connection results. Existing student profiles stay in
place when the image configuration changes.
[Validation procedure and results](VALIDATION.md)

### Per-VM access

Each student generates a passphrase-protected Ed25519 key locally. They upload
only the `.pub` file via an authenticated course or IT portal and keep the
private key on their own device. IT maps the public key to the VM roster and
generates the config drive itself.

```sh
ssh-keygen -t ed25519 -f ~/.ssh/classroom_ed25519
```

In Windows PowerShell, use `"$env:USERPROFILE\.ssh\classroom_ed25519"` as the path.

For NoCloud, the seed generator uses Python 3 and `xorriso` on the IT host.
Give each clone a unique instance ID, stable across its reboots. Repeat
`--student-key` or `--admin-key` to authorize multiple keys. IT can omit the
admin key if it has an out-of-band recovery route, such as hypervisor rescue
media. The normal console login uses locked passwords.

```sh
python3 classroom-vm/make-seed.py \
  --hostname lab-001 --instance-id course-2026-lab-001 \
  --student-key /path/to/student.pub --admin-key /path/to/it-admin.pub \
  --output .scratch/lab-001-seed.iso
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
Restrict and audit that key separately from student access. The starter creates
random PostgreSQL and OpenObserve credentials in each student's `.env` with
mode `0600`. Docker exposes these values to the student who owns the lab.
IT service credentials belong in its secrets manager and should be provisioned
at runtime, outside Nix expressions, the Nix store and the config drive.

### Boot a local QEMU clone

Use `qemu-img`, `qemu-system-x86_64`, KVM, and UEFI firmware. The example
firmware path is from Debian and Ubuntu's OVMF package. The SSH port is
forwarded to host loopback for testing.

```sh
test_dir=$(mktemp -d .scratch/classroom-qemu.XXXXXX)
qemu-img create -f qcow2 -F qcow2 \
  -b "$(realpath .scratch/classroom-image-26.11-beta-vscode/classroom-nixos.qcow2)" "$test_dir/disk.qcow2"
cp /usr/share/OVMF/OVMF_VARS_4M.fd "$test_dir/ovmf-vars.fd"
qemu-system-x86_64 -machine q35,accel=kvm -cpu host -smp 2 -m 4096 -nographic \
  -drive if=pflash,unit=0,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
  -drive "if=pflash,unit=1,format=raw,file=$test_dir/ovmf-vars.fd" \
  -drive "if=virtio,format=qcow2,file=$test_dir/disk.qcow2" \
  -drive "media=cdrom,readonly=on,format=raw,file=.scratch/lab-001-seed.iso" \
  -nic user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:2422-:22
```

Use `HostName 127.0.0.1` and `Port 2422` for this test. Compare the fingerprint
with the console. Keep the writable firmware variables file with the clone's
disk across restarts. Shut down through the optional admin account with
`sudo systemctl poweroff`, or send an ACPI shutdown from the hypervisor.

## Connect and do the exercise

Add an SSH config entry on the student's laptop using their assigned address.

```sshconfig
Host course-lab
    HostName lab-001.example.edu
    User student
    IdentityFile ~/.ssh/classroom_ed25519
    IdentitiesOnly yes
```

For the managed classroom handoff, IT boots each clone, verifies that the
preload service completed, and prepares the workspace as `student`. Run these
commands over SSH on the assigned VM. `lab-init` creates per-VM credentials.

```sh
lab-init
cd ~/lab
UV_PROJECT_ENVIRONMENT="$PWD/.venv" uv sync --project app --locked --no-python-downloads
```

Students using the matching desktop build open `/home/student/lab` on
`course-lab` from VS Code with the Microsoft Remote-SSH extension. For a
manually provisioned VM, run the workspace setup over SSH before connecting.
The image provides nix-ld and libraries for the server that VS Code installs
to match the desktop client.
[VS Code Remote-SSH documentation](https://code.visualstudio.com/docs/remote/ssh)

On the standard image, run `lab-install-extensions` in the VS Code remote
terminal, then use **Developer: Reload Window**. The command installs Python,
Pylance, markdownlint, Debugpy, and Python Environments from the VSIX archives
shipped in the image. The preloaded image installs these on first boot.
Subsequent connections reuse the extensions in the guest profile.

Run these commands in the remote terminal.

```sh
cd ~/lab
docker compose up --build -d
docker compose ps
curl -fsS http://127.0.0.1:8080/health
curl -fsS http://127.0.0.1:5080/healthz
.venv/bin/python -c 'import httpx; print(httpx.get("http://127.0.0.1:8080/health").json())'
```

Use **Python: Select Interpreter** to choose the project's `.venv`. The VS Code
**Ports** panel can forward remote port 8080 or 5080 to the laptop. Use
`docker compose logs` to investigate a service. `docker compose down` stops
the project and keeps its named volumes. `down -v` deletes their data.

Rootless Docker runs under the student UID, and the user service persists
across logout. The student has no sudo rights or membership in the rootful
Docker group. Rootless Compose supports the sample's high ports and named
volumes. Allow SSH local forwards for VS Code and use Fail2ban on the SSH
journal. Decide how to handle shared NAT or bastion addresses during the pilot
so a ban does not disrupt an entire class.
[Docker rootless documentation](https://docs.docker.com/engine/security/rootless/)

NixOS configures the system packages, Zsh and Starship directly. Home Manager
would help if the course also needs maintained per-user dotfiles and
preferences. The project recommends extensions in `.vscode/extensions.json`.
The classroom extension module pins the `nix-vscode-extensions` Marketplace
catalog. Nix fetches and hash-checks the Linux x86-64 or universal release VSIX
files during the image build. `lab-install-extensions` can install them without
Marketplace access. Retest the set against the managed desktop and its matching
server when updating the catalog pin or editor build.
[Classroom extension module](vscode-extensions.nix) ·
[nix-vscode-extensions catalog](https://github.com/nix-community/nix-vscode-extensions/tree/8689236c7e2da35d2fa4d69cc5db50220f745477)

## Pilot before rolling out 200 VMs

Use two fresh clones with different student keys. Verify the right key works on
each VM, a peer's key and SSH password auth are rejected, host fingerprints
differ, and a reboot preserves identity and data. Exercise real desktop
Remote-SSH, Python completion, Markdown lint, app port forwarding and the full
Compose workload on the department's target hypervisor.

Run a small concurrent pilot before the full class. At 200 VMs, the assignments
total **400 vCPUs and 800 GiB of configured guest RAM**. IT should measure
physical CPU, memory, disk growth, and network demand while students first start
Compose and VS Code together. The 20 GiB virtual disks add up to roughly 4 TiB
of logical capacity. Thin provisioning changes physical use, and backups and
snapshots have separate capacity costs. Plan outbound access or approved
caching for container images, Python packages, the VS Code server and extensions.
