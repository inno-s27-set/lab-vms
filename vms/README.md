# Course VMs

- [Local QEMU/KVM](qemu/README.md) builds and provisions an x86-64 QCOW2.
- [Local Node Unkernel](unkernel/README.md) runs the four-vCPU ARM64 trial.
- [Department-provided VM](department.md) covers the IT pilot and the shared [NixOS student profile](student.nix).
- Every supported guest image ships the pinned VS Code Server, Remote-SSH
  bootstrap and five course extensions. Students do not install them.

## VM build flake

Run the build commands from the repository root. The x86-64 QEMU image
and the ARM64 Node Unkernel image share the [flake's](flake.nix)
`github:nixos/nixpkgs/nixos-26.11` input. The [lock file](flake.lock) pins
nixpkgs and the `nix-vscode-extensions` catalog. The shared
[preload module](vscode/preload.nix) pins the x86-64 and ARM64 VS Code Server
and Remote-SSH bootstrap archives. Both guest configurations set
`system.stateVersion = "26.11"` for new instances.

| Image package | Build system | NixOS configuration | Output |
| --- | --- | --- | --- |
| `qemu-image` | `x86_64-linux` | `qemu` | `qemu-x86_64.qcow2` with the pinned VS Code preload |
| `qemu-image` | `aarch64-linux` with KVM | `qemu-aarch64` | `qemu-aarch64.qcow2` for the ARM64 pilot |
| `qemu-image-offline` | `x86_64-linux` or `aarch64-linux` | `qemu` or `qemu-aarch64` | Experimental QCOW2 assembled with `systemd-repart` |
| `node-unkernel-image` | `aarch64-linux` | `node-unkernel` | Clone-first Node Unkernel ext4 root image with the preload |

The [maintainer handoff](../handoff.md#qualify-the-github-actions-runners)
tracks the offline build and Apple Silicon validation.

Evaluate all image and system outputs and the Node configuration assertions
from either architecture.

```sh
nix --extra-experimental-features 'nix-command flakes' flake check \
  --no-build --all-systems path:./vms
```

The local images enable `nix-command` and `flakes`. The shared
[rebuild source list](rebuild/source.nix) selects the VM flake, its lock file,
an editable `configuration.nix` and the modules to ship in `/etc/nixos`.
The locked sources are included in the guest Nix store. Use the configuration
name from the table when rebuilding a guest from one of these images.
For an older guest, check the installed `/etc/nixos/flake.nix` for its
configuration name.

Department-provided VMs use the NixOS configuration selected by IT. IT can
import `nixosModules.student` and `nixosModules.student-rebuild` into its
own flake or use the QEMU image if it fits the department platform.

## Connect from VS Code

Use the SSH destination, account, public host fingerprint and any VPN or
bastion instructions supplied with the VM. For local QEMU use the SSH port
mapped to host loopback. For a department VM use the address and port from
IT. The Node Unkernel launcher supplies its own SSH config. For the local
QEMU clone in the QEMU guide, use this SSH config entry.

```sshconfig
Host qemu-local
    HostName 127.0.0.1
    Port 2422
    User student
    IdentityFile ~/.ssh/qemu_ed25519
    IdentitiesOnly yes
```

Set `IdentityFile` to the path of your key if it differs from the example.
Run `ssh qemu-local` for this example and compare the host fingerprint with
the trusted value before accepting it.
Connect to the same alias in desktop VS Code with **Remote-SSH: Connect to
Host**. The guest profile already contains the pinned Python, Pylance,
markdownlint, Debugpy and Python Environments extensions; there is no install
step.

### Get the exercise files

Course VMs keep host file sharing disabled. In the VS Code remote terminal,
set `EXERCISE_URL` to the Git URL supplied by the course and clone it into
the guest's persistent home.

```sh
cd ~
git clone "$EXERCISE_URL"
```

Open the checkout in the Remote-SSH window and follow the exercise README.
Use the VS Code **Ports** panel for the listed application ports. Keep the
checkout and Docker volumes on the VM's persistent disk.

## Verify guest rebuilds

Use a fresh dedicated guest with the student administration module, its
NixOS source on disk, and access to the configured Nix binary cache.
Connect as `student` and edit `/etc/nixos/configuration.nix` with `sudoedit`.
Add this setting inside the configuration module to make the change
observable.

```nix
environment.etc."rebuild-check".text = "rebuild passed\n";
```

Use `qemu` for the x86-64 QEMU image, `qemu-aarch64` for ARM64 QEMU,
`node-unkernel` for Node Unkernel, or the configuration name supplied by IT
for a flake-based department VM. On a non-flake department VM, use
`sudo nixos-rebuild test` and `sudo nixos-rebuild switch`.

```sh
sudo nixos-rebuild test --flake /etc/nixos#qemu
cat /etc/rebuild-check
```

Check that `/nix/var/nix/profiles/system` still selects the original
generation. Then run `sudo nixos-rebuild switch --flake /etc/nixos#qemu`
and check that the profile selects the new generation. After a clean
restart, reconnect over SSH and verify that
`/run/booted-system` resolves to the new generation, the marker still
exists, and Docker and any existing exercise data are intact. Run
`sudo nixos-rebuild switch --rollback --flake /etc/nixos#qemu`, restart
again, and verify that the original generation boots and the source edits
remain. On a non-flake department VM, use `sudo nixos-rebuild switch --rollback`.
