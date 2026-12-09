# QEMU image: maintainer notes

This file is for course staff who build and refresh the QEMU image.
Students do not need it; the student guide is [README.md](README.md).

## VS Code Server preload

The QEMU image installs the server, Remote-SSH bootstrap and four course extensions in the QCOW2 template.
The local pin is VS Code 1.148.0 Stable, commit `661626d0e72f97806550790a98fb87116c9db825`, tested with Remote-SSH 0.128.0.
[Preload pin](../vscode/preload.nix)

```sh
mkdir -p .scratch/shared-nixpkgs
nix --extra-experimental-features 'nix-command flakes' build path:./vms#qemu-image \
  --out-link .scratch/shared-nixpkgs/qemu-image
```

Nix checks both archive hashes, extracts the binaries and installs the four extensions during the image build.
A fresh clone starts with a writable, student-owned `/home/student/.vscode-server` directory.
SSH can start as soon as guest SSH provisioning is ready.

To refresh the preload for a new managed Stable desktop, take the version and full commit from that client's `code --version` and confirm the channel in its About dialog.
Download both Linux archives for each supported architecture using that commit.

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

Update `version`, `commit`, `channel` and the two SHA-256 values per supported architecture together in the preload module.
Rebuild the image, then use fresh clones to check that the managed desktop reuses both binaries with downloads disabled and that a different desktop can transfer its matching server with local downloads enabled.
Check the four installed versions and verify Python completion with both desktops.
Record the desktop and Remote-SSH versions, the image hash, and the first-connection results.
Existing student profiles stay in place when the image configuration changes.
Results are recorded in the performing task's implementation notes in Backlog.

The VM flake pins the Marketplace catalog.
The shared extension module hash-checks the Linux x86-64, ARM64 or universal VSIX files during the image build and installs them without Marketplace access.
Retest the set against the managed desktop and matching server when updating either pin.
[Extension module](../vscode/extensions.nix) · [Catalog pin](../flake.lock)

## Rootless Docker notes

Rootless Docker runs under the student UID, and the user service persists across logout.
The student uses sudo for NixOS configuration and runs Compose in the student session.
Rootless Compose supports the sample's high ports and named volumes.
Allow SSH local forwards for VS Code and use Fail2ban on the SSH journal.
Decide how to handle shared NAT or bastion addresses during the pilot so a ban does not disrupt an entire class.
[Docker rootless documentation](https://docs.docker.com/engine/security/rootless/)
