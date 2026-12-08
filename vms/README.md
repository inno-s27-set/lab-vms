# Course VMs

- [Local QEMU/KVM](qemu/README.md) builds and provisions an x86-64 QCOW2.
- [Local Unkernel](unkernel/README.md) runs the four-vCPU ARM64 trial.
- [Hyper-V guest](hyperv/README.md) installs the course guest on the
  department's Hyper-V platform with nixos-anywhere.
- [Department-provided VM](department.md) covers the IT pilot and the shared [NixOS student profile](student.nix).
- Every supported guest image ships the pinned VS Code Server, Remote-SSH
  bootstrap and five course extensions. Students do not install them.

## VM build flake

Run the build commands from the repository root. The x86-64 QEMU image
and the ARM64 Unkernel image share the [flake's](flake.nix)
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
| `unkernel-image` | `aarch64-linux` | `unkernel` | Clone-first Unkernel ext4 root image with the preload |

The [maintainer handoff](../handoff.md#qualify-the-github-actions-runners)
tracks the offline build and Apple Silicon validation.

Evaluate all image and system outputs and the Unkernel configuration assertions
from either architecture.

```sh
nix --extra-experimental-features 'nix-command flakes' flake check \
  --no-build --all-systems path:./vms
```

The local images enable `nix-command` and `flakes`. The shared
[rebuild source list](rebuild/source.nix) selects the VM flake, its lock file,
the student-editable `configuration.nix` and the modules to ship in
`/etc/nixos`. The locked inputs are included in the guest Nix store. At first
boot, the image seeds a Git repository from the same packaged source in the
student's persistent home. Use the configuration name from the table when
rebuilding a guest from one of these images.
For an older guest, check the installed `/etc/nixos/flake.nix` for its
configuration name.

Department-provided VMs use the NixOS configuration selected by IT. IT can
import `nixosModules.student` and `nixosModules.student-rebuild` into its
own flake or use the QEMU image if it fits the department platform.

## Connect from VS Code

Use the SSH destination, account, public host fingerprint and any VPN or
bastion instructions supplied with the VM. For local QEMU use the SSH port
mapped to host loopback. For a department VM use the address and port from
IT. The Unkernel launcher supplies its own SSH config. For the local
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

Interactive sessions for `student` use Zsh with the Starship prompt. Zsh
shares up to 10,000 history entries across terminals and saves them in
`~/.zsh_history` on the guest's persistent disk. It also enables syntax
highlighting, inline history autosuggestions, the extra `zsh-completions`
definitions and history substring search on the Up and Down arrow keys.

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

## Change the NixOS configuration

Open `~/nixos-config` in a VS Code Remote-SSH window. The repository starts
with a baseline commit containing the flake, `flake.lock` and its local
modules. Set your Git identity in this repository before your first commit.

```sh
cd ~/nixos-config
git config user.name "Your Name"
git config user.email "your-course-email@example.org"
```

Edit `configuration.nix`, then stage the change. Run the rebuild as
`student` with `--elevate=sudo` so that Git and Nix read your checkout as
its owner and activation uses sudo. Replace `qemu` with `qemu-aarch64` for
ARM64 QEMU, `unkernel` for Unkernel, `hyperv-pilot` for the installed
Hyper-V pilot, or `hyperv` for a Hyper-V guest on a DHCP segment.

```sh
git add configuration.nix
nixos-rebuild test --elevate=sudo --flake .#qemu
```

Run `git add` on any new module before testing so Nix includes it in the
flake. Once you've checked the change, commit it and select the new boot
generation.

```sh
git commit -m "Describe your NixOS change"
nixos-rebuild switch --elevate=sudo --flake .#qemu
```

Keep credentials outside the checkout. The commit history is local to
your VM.

### Start from an older course image

If your course image has the bundled flake in `/etc/nixos` and no
`~/nixos-config`, create a student-owned copy. Review the source and the
staged files for credentials before creating the baseline commit.

```sh
mkdir -m 0700 ~/nixos-config &&
  cp -R /etc/nixos/. ~/nixos-config/ &&
  chmod -R u+rwX ~/nixos-config &&
  git -C ~/nixos-config init --initial-branch=main
```

Set your Git identity as above, then run `git add .`, review the staged files
with `git diff --cached` and run `git commit -m "Record the course configuration"`.
On an older release, check `nixos-rebuild --help` for the available sudo
activation option. For a department VM, follow its [provisioning
instructions](department.md) and use the source path and rebuild command
supplied by IT.

## Verify guest rebuilds

Use a fresh dedicated guest with the student administration module, its
NixOS source on disk, and access to the configured Nix binary cache.
For a previously built course image, first initialize the checkout using
the steps above.
Connect as `student`, check that `~/nixos-config` has a clean working tree
and one baseline commit, and add this setting inside `configuration.nix`.

```nix
environment.etc."rebuild-check".text = "rebuild passed\n";
```

Use `qemu` for the x86-64 QEMU image, `qemu-aarch64` for ARM64 QEMU,
`unkernel` for Unkernel, or the configuration name supplied by IT
for a flake-based department VM. On a non-flake department VM, use
`sudo nixos-rebuild test` and `sudo nixos-rebuild switch`.

```sh
cd ~/nixos-config
git add configuration.nix
nixos-rebuild test --elevate=sudo --flake .#qemu
cat /etc/rebuild-check
```

Check that `/nix/var/nix/profiles/system` still selects the original
generation. Commit the edit, then run
`nixos-rebuild switch --elevate=sudo --flake .#qemu` and check that the
profile selects the new generation. After a clean restart, reconnect over
SSH and verify that the commit is still at `HEAD`, the working tree is clean,
`/run/booted-system` resolves to the new generation, the marker still
exists, and Docker and any existing exercise data are intact. Run
`nixos-rebuild switch --rollback --elevate=sudo --flake .#qemu` from the
checkout, restart again, and verify that the original generation boots and
the source commit remains at `HEAD`. On a non-flake department VM, use
`sudo nixos-rebuild switch --rollback`.
