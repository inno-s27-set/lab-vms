# Course VMs

Every supported guest image ships the pinned VS Code Server, the Remote-SSH bootstrap and four course extensions.
Students do not install them.

In this document, in the order students use them:

- **Use the guest:** [Connect from VS Code](#connect-from-vs-code), then [Get the exercise files](#get-the-exercise-files).
- **Change the running guest:** [Change the NixOS configuration](#change-the-nixos-configuration) rewrites one VM in place (`~/nixos-config`).
- **Rebuild your own image:** [Customize and rebuild your own image](#customize-and-rebuild-your-own-image) forks this repository and builds a fresh image with GitHub Actions.

Below that fence is maintainer material: course staff prepare and validate the course images and hand them to students and to IT (see [Department-provided VMs](#department-provided-vms) for what IT receives).

- Maintainers: read [Build an image](#build-an-image) and [Verify guest rebuilds](#verify-guest-rebuilds).

Guest choices:

- [Local QEMU/KVM](qemu/README.md) builds and provisions an x86-64 QCOW2.
- [Local Unkernel](unkernel/README.md) runs the four-vCPU ARM64 image.
- [Hyper-V guest](hyperv/README.md) installs the course guest on the department's Hyper-V platform with nixos-anywhere, or imports the prebuilt VHDX template, including the preload variant for offline labs.
- [Department-provided VM](department.md) covers the IT pilot and the shared [NixOS student profile](student/default.nix).

## Connect from VS Code

Use the actual SSH destination, account, public host fingerprint and any VPN or bastion instructions supplied with the VM.
For local QEMU, use the SSH port mapped to host loopback.
For a department VM, use the address and port from IT.
The Unkernel launcher supplies its own SSH config.
For the local QEMU clone in the QEMU guide, use this SSH config entry.

```text
Host qemu-local
    HostName 127.0.0.1
    Port 2422
    User student
    IdentityFile ~/.ssh/qemu_ed25519
    IdentitiesOnly yes
```

Set `IdentityFile` to your key path if it differs from the example.
Run `ssh qemu-local` for this example and compare the host fingerprint with the trusted value before accepting it.
If `ssh` prints a host key warning, ask course staff or IT whether the VM was rebuilt; do not delete the entry on your own.

Connect to the same alias in desktop VS Code with **Remote-SSH: Connect to Host**.
If the Remote-SSH window stays on "Setting up SSH host", open the **Output** panel and select **Remote-SSH** for the connection log, then recheck `ssh qemu-local` in a terminal.
The guest profile already contains the pinned Python, Pylance, Debugpy and Python Environments extensions, so there is no install step.
You can freely update the preloaded extensions in VS Code if necessary.
Press **Developer: Reload Window** if the window shows no extensions after connecting.

The supported desktop is the pinned VS Code Stable release, currently 1.148.0 with Remote-SSH 0.128.0 ([preload pin](vscode/preload.nix)).
A newer desktop first offers to download its own matching server into your home directory.
Either update the desktop back to the pinned release or allow that download; on a guest without outbound network access, use the pinned release.

Interactive sessions for `student` use Zsh with the Starship prompt.
Zsh shares up to 10,000 history entries across terminals and saves them in `~/.zsh_history` on the guest's persistent disk.
It also enables syntax highlighting, inline history autosuggestions, the extra `zsh-completions` definitions and history substring search on the Up and Down arrow keys.

### Get the exercise files

Course VMs keep host file sharing disabled.
In the VS Code remote terminal, set `EXERCISE_URL` to the Git URL supplied by the course and clone it into the guest's persistent home.

```sh
cd ~
git clone "$EXERCISE_URL"
```

Open the checkout in the Remote-SSH window and follow the exercise README.
Use the VS Code **Ports** panel for the application ports listed there; for the course's observability exercise that is 8080 and 5080.
Keep the checkout and Docker volumes on the VM's persistent disk.

The [observability example lab](../fixtures/lab-observability/README.md) in this repository is a maintainer copy of that exercise.
Compare your clone against it only if course staff ask you to.

## Change the NixOS configuration

Changes to this checkout reach a guest in one of two ways.
A rebuild inside the guest changes one running VM immediately.
A new image changes every fresh VM built from it.
Use a rebuild for your own guest; use an image build ([customize and rebuild](#customize-and-rebuild-your-own-image)) only for files baked into the template, such as the VS Code preload or the default `/etc/nixos` content.

Open `~/nixos-config` in a VS Code Remote-SSH window.
The repository starts with a baseline commit containing the flake, `flake.lock` and its local modules.
Set your Git identity in this repository before your first commit.

```sh
cd ~/nixos-config
git config user.name "Your Name"
git config user.email "your-course-email@example.org"
```

Edit `configuration.nix`, then stage the change.
Run the rebuild as `student` with `--elevate=sudo` so that Git and Nix read your checkout as its owner and activation uses sudo.
Replace `qemu` with `qemu-aarch64` for ARM64 QEMU, `unkernel` for Unkernel, `hyperv-pilot` for the installed Hyper-V pilot, or `hyperv` for a Hyper-V guest on a DHCP segment.

```sh
git add configuration.nix
nixos-rebuild test --elevate=sudo --flake .#qemu
```

Run `git add` on any new module before testing so Nix includes it in the flake.
Once you've checked the change, commit it and select the new boot generation.

```sh
git commit -m "Describe your NixOS change"
nixos-rebuild switch --elevate=sudo --flake .#qemu
```

Keep credentials outside the checkout.
The commit history is local to your VM.

If `nixos-rebuild` fails to fetch a locked input, check that the guest can reach `cache.nixos.org` and GitHub.
The image ships the locked inputs for the first rebuild; later changes may need the network.

### Start from an older course image

If your course image has the bundled flake in `/etc/nixos` and no `~/nixos-config`, create a student-owned copy.
Review the source and the staged files for credentials before creating the baseline commit.

```sh
mkdir -m 0700 ~/nixos-config &&
  cp -R /etc/nixos/. ~/nixos-config/ &&
  chmod -R u+rwX ~/nixos-config &&
  git -C ~/nixos-config init --initial-branch=main
```

Set your Git identity as above, then run `git add .`, review the staged files with `git diff --cached` and run `git commit -m "Record the course configuration"`.
On an older release, check `nixos-rebuild --help` for the available sudo activation option.
For a department VM, use the source path and rebuild command supplied with the VM (see the [department handover and reference](department.md)).

## Customize and rebuild your own image

You do not need this section to complete the labs.
Use it when you want packages, services, kernel options or editor extensions in your own VM.

This produces an image you boot yourself, so it applies where you control the boot (a local QEMU or Unkernel clone).
On a department VM prepared by the maintainers and hosted by IT, the template is controlled there: change the running guest in place ([change the configuration](#change-the-nixos-configuration)), or open a pull request from your fork for the maintainers to consider.

1. **Fork this repository on GitHub.**
   Build from your fork, not from this checkout.
2. **Enable Actions in the fork.**
   Open the fork's **Actions** tab and, if GitHub shows a banner, click **I understand my workflows, go ahead and enable them**.
   GitHub disables workflows in a new fork, and the workflow does not appear in **Run workflow** until you enable them.
3. **Make the change on a branch.**
   Keep it small and reviewable.

   | What you want                        | Edit                                                                           |
   | ------------------------------------ | ------------------------------------------------------------------------------ |
   | Packages, services, kernel settings  | [`qemu/configuration.nix`](qemu/configuration.nix)                             |
   | Student account, SSH, Docker         | [`student/default.nix`](student/default.nix)                                   |
   | Extra VS Code extensions             | [`vscode/extensions.nix`](vscode/extensions.nix)                               |
   | A newer NixOS, VS Code or Docker pin | the matching [`flake.lock`](flake.lock) input and the hashes that depend on it |

   A change that only affects the guest after first boot does not need a new image.
   Edit `~/nixos-config` on the VM instead ([change the configuration](#change-the-nixos-configuration)).

4. **Run the workflow manually.**
   Push the branch, then open **Actions → Test VM images → Run workflow**, select the branch and start the run.
   Opening a pull request does not build images: the source checks run first, and the build jobs then run for `workflow_dispatch` and for published releases only.
5. **Collect the checked artifact.**
   Each successful job prints the image size and SHA-256 in its run summary and uploads the disk with a `SHA256SUMS` file.
   Failed checks stop the upload, so a missing artifact means a check failed; inspect the job log before retrying.
6. **Review before sharing.**
   A fork is public.
   Remove the change, or keep it on a private branch, before sharing the fork URL or the image.
   To contribute the change back, open a pull request against this repository: the pull request runs the source checks and course staff run the image build.

The build jobs:

| Artifact                | Guest                                                          | Runner                      |
| ----------------------- | -------------------------------------------------------------- | --------------------------- |
| `qemu-x86_64`           | x86-64 QEMU/KVM image                                          | `ubuntu-24.04` with KVM     |
| `qemu-x86_64-preload`   | x86-64 QEMU/KVM image with bundled offline lab images          | `ubuntu-24.04` with KVM     |
| `hyperv-x86_64`         | x86-64 Hyper-V Gen2 VHDX image                                 | `ubuntu-24.04` with KVM     |
| `hyperv-preload-x86_64` | x86-64 Hyper-V Gen2 VHDX image with bundled offline lab images | `ubuntu-24.04` with KVM     |
| `qemu-aarch64`          | ARM64 QEMU image for Apple Silicon                             | `ubuntu-24.04-arm` with TCG |
| `unkernel-aarch64`      | ARM64 Unkernel root image                                      | `ubuntu-24.04-arm`          |

Limits:

- The x86-64 build took about 5.5 minutes once Nix had cached inputs, and the runner needs about 85 GiB of free disk.
  A cold run with no cache takes longer.
  Artifacts are kept for 90 days.
- The ARM64 images need an ARM64 Linux builder.
  The hosted `ubuntu-24.04-arm` runner provides one; an x86-64 laptop cannot build them.
- The Unkernel image is the ARM64 reference root filesystem.
  It does not rebuild the kernel or base initramfs, which stay with the retained launcher bundle.

## Build an image

> **Maintainer material.**
> The sections from here to the end of this file are for course staff who prepare and validate the course images.
> Students do not need them.
> Rebuilding your own image as a student is described above in [Customize and rebuild your own image](#customize-and-rebuild-your-own-image).

Run these commands from the repository root.
The x86-64 QEMU image and the ARM64 Unkernel image share the [flake's](flake.nix) `github:nixos/nixpkgs/nixos-26.11` input.
The [lock file](flake.lock) pins nixpkgs and the `nix-vscode-extensions` catalog.
The shared [preload module](vscode/preload.nix) pins the x86-64 and ARM64 VS Code Server and Remote-SSH bootstrap archives.
Both guest configurations set `system.stateVersion = "26.11"` for new instances.

| Image package          | Build system                      | NixOS configuration      | Output                                                                |
| ---------------------- | --------------------------------- | ------------------------ | --------------------------------------------------------------------- |
| `qemu-image`           | `x86_64-linux`                    | `qemu`                   | `qemu-x86_64.qcow2` with the pinned VS Code preload                   |
| `qemu-image`           | `aarch64-linux` with KVM          | `qemu-aarch64`           | `qemu-aarch64.qcow2` for the ARM64 pilot                              |
| `qemu-image-offline`   | `x86_64-linux` or `aarch64-linux` | `qemu` or `qemu-aarch64` | Experimental QCOW2 assembled with `systemd-repart`                    |
| `hyperv-image`         | `x86_64-linux`                    | `hyperv`                 | `hyperv-x86_64.vhdx` GPT/ESP template                                 |
| `hyperv-image-preload` | `x86_64-linux`                    | `hyperv`                 | `hyperv-preload-x86_64.vhdx` GPT/ESP template with bundled lab images |
| `qemu-image-preload`   | `x86_64-linux`                    | `qemu`                   | `qemu-x86_64-preload.qcow2` with bundled lab images                   |
| `lab-bundle`           | `x86_64-linux`                    | (none)                   | Pinned offline lab image archives and manifest                        |
| `unkernel-image`       | `aarch64-linux`                   | `unkernel`               | Clone-first Unkernel ext4 root image with the preload                 |

The [testing runbook](../testing.md#qualify-the-github-actions-runners) tracks the offline build and Apple Silicon validation.

Evaluate all image and system outputs and the Unkernel configuration assertions from either architecture.

```sh
nix --extra-experimental-features 'nix-command flakes' flake check \
  --no-build --all-systems path:./vms
```

The local images enable `nix-command` and `flakes`.
The shared [rebuild source list](rebuild/source.nix) selects the VM flake, its lock file, the student-editable `configuration.nix` and the modules to ship in `/etc/nixos`.
The locked inputs are included in the guest Nix store.
At first boot, the image seeds a Git repository from the same packaged source in the student's persistent home.
Use the configuration name from the table when rebuilding a guest from one of these images.
For an older guest, check the installed `/etc/nixos/flake.nix` for its configuration name.

### Department-provided VMs

Maintainers hand IT a prepared x86_64 guest or image, not a task list.
What IT receives — and, if IT inspects or provisions a guest itself, the reference material for importing `nixosModules.student` and `nixosModules.student-rebuild`, or using the QEMU image if it fits the department platform — is summarized in the [department handover and reference](department.md).

## Verify guest rebuilds

This is a validation procedure for course staff and IT.
Use a fresh dedicated guest with the student administration module, its NixOS source on disk, and access to the configured Nix binary cache.
For a previously built course image, first initialize the checkout using the steps above.

Connect as `student`, check that `~/nixos-config` has a clean working tree and one baseline commit, and add this setting inside `configuration.nix`.

```nix
environment.etc."rebuild-check".text = "rebuild passed\n";
```

Use `qemu` for the x86-64 QEMU image, `qemu-aarch64` for ARM64 QEMU, `unkernel` for Unkernel, or the configuration name supplied with the VM for a flake-based department VM.
On a non-flake department VM, use `sudo nixos-rebuild test` and `sudo nixos-rebuild switch`.

```sh
cd ~/nixos-config
git add configuration.nix
nixos-rebuild test --elevate=sudo --flake .#qemu
test "$(cat /etc/rebuild-check)" = "rebuild passed" && echo "marker: PASS"
```

`nixos-rebuild test` activates the generation without making it the boot default.
Check that `/nix/var/nix/profiles/system` still selects the original generation.
Commit the edit, then run `nixos-rebuild switch --elevate=sudo --flake .#qemu` and check that the profile selects the new generation.
After a clean restart, reconnect over SSH and verify that the commit is still at `HEAD`, the working tree is clean, `/run/booted-system` resolves to the new generation, the marker still exists, and Docker and any existing exercise data are intact.
Run `nixos-rebuild switch --rollback --elevate=sudo --flake .#qemu` from the checkout, restart again, and verify that the original generation boots and the source commit remains at `HEAD`.
On a non-flake department VM, use `sudo nixos-rebuild switch --rollback`.
