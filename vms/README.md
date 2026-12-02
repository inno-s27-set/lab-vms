# Course VMs

- [Local QEMU/KVM](qemu/README.md) builds and provisions an x86-64 QCOW2.
- [Local Node Unkernel](unkernel/README.md) runs the four-vCPU ARM64 trial.
- [Department VM provisioning](department.md) covers the IT pilot and the shared [NixOS student profile](student.nix).
- Every supported guest image ships the pinned VS Code Server, Remote-SSH
  bootstrap and five course extensions. Students do not install them.

## VM build flake

Run the build commands from the repository root. The x86-64 QEMU image
and the ARM64 Node Unkernel image share the [flake's](flake.nix)
`github:nixos/nixpkgs/nixos-26.11` input. The [lock file](flake.lock) pins
nixpkgs and the `nix-vscode-extensions` catalog. The shared
[preload module](vscode-preload.nix) pins the x86-64 and ARM64 VS Code Server
and Remote-SSH bootstrap archives. Both guest configurations set
`system.stateVersion = "26.11"` for new instances.

| Package | System | Output |
| --- | --- | --- |
| `qemu` | `x86_64-linux` | Classroom QCOW2 with the pinned VS Code preload |
| `node-unkernel` | `aarch64-linux` | Clone-first Node Unkernel ext4 root image with the preload |

Evaluate all image and system outputs and the Node configuration assertions
from either architecture.

```sh
nix --extra-experimental-features 'nix-command flakes' flake check \
  --no-build --all-systems path:./vms
```

The flake exports `nixosModules.student` and `nixosModules.student-rebuild`
for department flakes. The local images enable `nix-command` and `flakes`
and ship the VM flake, its lock file and an editable `configuration.nix`
in `/etc/nixos`. The locked sources are included in the guest Nix store.
Use the configuration name that matches the image when rebuilding.

| Image package | NixOS configuration |
| --- | --- |
| `qemu` | `classroom` |
| `node-unkernel` | `node-unkernel` |

## Connect from VS Code

Use the SSH destination, account, public host fingerprint and any VPN or
bastion instructions supplied with the VM. For local QEMU use the SSH port
mapped to host loopback. For a department VM use the address and port from
IT. A local launcher can supply an SSH config with those values already set.

```sshconfig
Host course-lab
    HostName lab-001.example.edu
    User student
    IdentityFile ~/.ssh/classroom_ed25519
    IdentitiesOnly yes
```

Set `Port` if the VM uses a port other than 22. Run `ssh course-lab` and
compare the host fingerprint with the trusted value before accepting it.
Connect to the same alias in desktop VS Code with **Remote-SSH: Connect to
Host**. The guest profile already contains the pinned Python, Pylance,
markdownlint, Debugpy and Python Environments extensions; there is no install
step. In the remote terminal, clone the Git URL supplied by the course, open
the checkout and follow the exercise README. Use the VS Code **Ports** panel
for the listed application ports. Keep the checkout and Docker volumes on the
VM's persistent disk.

## Verify guest rebuilds

Use a fresh dedicated guest with the student administration module, its
NixOS source on disk, and access to the configured Nix binary cache.
Connect as `student` and edit `/etc/nixos/configuration.nix` with `sudoedit`.
Add this setting inside the configuration module to make the change
observable.

```nix
environment.etc."course-rebuild-check".text = "rebuild passed\n";
```

On the QEMU image, use the following commands. Substitute `node-unkernel` for
the ARM64 image. On a non-flake department VM, use `sudo nixos-rebuild test`
and `sudo nixos-rebuild switch`.

```sh
sudo nixos-rebuild test --flake /etc/nixos#classroom
cat /etc/course-rebuild-check
```

Check that `/nix/var/nix/profiles/system` still selects the original
generation. Then run `sudo nixos-rebuild switch --flake /etc/nixos#classroom`
and check that the profile selects the new generation. After a clean
restart, reconnect over SSH and verify that
`/run/booted-system` resolves to the new generation, the marker still
exists, and Docker and any existing exercise data are intact. Run
`sudo nixos-rebuild switch --rollback --flake /etc/nixos#classroom`, restart
again, and verify that the original generation boots and the source edits
remain. On a non-flake department VM, use `sudo nixos-rebuild switch --rollback`.
