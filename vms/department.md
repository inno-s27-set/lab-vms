# Provision a department-provided VM

Allocate four vCPUs and 4 GiB RAM per guest for the pilot and measure host
capacity with concurrent first-use workloads.

Use a dedicated NixOS VM per student for the system configuration exercises.
If IT supplies an existing VM, confirm the student account has a
persistent home, key-based SSH with local forwarding, rootless Docker with
Compose, Git, Python 3.13 and uv. Import the student module to preinstall the
pinned VS Code Server, Remote-SSH bootstrap and five course extensions.
Use the department's supported packages and account provisioning.

### NixOS

Import [student.nix](student.nix) into the course VM. It creates a `student`
account with a locked password and enables SSH with local forwarding, rootless
Docker with a lingering user service, Compose, Git, Python 3.13, uv and the
runtime libraries used by VS Code Remote-SSH. It also imports the pinned
[VS Code preload](vscode/preload.nix), which seeds the matching server,
Remote-SSH bootstrap and five extensions into the student home on first boot.
x86-64 and ARM64 guests are supported. The VM keeps the student's checkouts,
editor state and Docker data under the persistent home directory.
Import [student-rebuild.nix](student-rebuild.nix) to give that account guest
administrator access through sudo. Isolate student VMs at the hypervisor or
network layer and make SSH available through the campus network, VPN or
bastion. Apply IT security updates and test new templates before expanding
provisioning.

If the department imports images, use an image for its hypervisor and add
its provisioning mechanism. The [QEMU image](qemu/README.md)
is the QEMU/KVM implementation and adds NoCloud access provisioning. On an
existing NixOS VM, keep the host's boot,
storage, network, SSH access policy and `system.stateVersion`. Add the
module to the host's NixOS source and give `student` the public key through
the host's provisioning mechanism. Here is an example with NixOS-managed keys.

```nix
{
  imports = [
    /path/to/set/vms/student.nix
    /path/to/set/vms/student-rebuild.nix
  ];

  users.users.student.openssh.authorizedKeys.keyFiles = [ ./student.pub ];
}
```

The student module imports the shared [shell module](student-shell.nix) and
[VS Code module](vscode/default.nix). The VS Code module reads its catalog
pin from the VM flake's lock file. Keep `student-shell.nix`, the `vscode/`
directory and `flake.lock` alongside the student module, or import the
flake outputs below.

If the department uses a flake, it can import `nixosModules.student` and
`nixosModules.student-rebuild` from the [course VM flake](flake.nix) into
its existing host configuration. The department selects the nixpkgs input
for its own systems.

Apply from the administrative account with `nixos-rebuild`. For a dedicated
student VM, provision a student-owned Git checkout of the approved
configuration, its local imports and the nixpkgs pin on the guest's
persistent disk. Keep machine credentials in IT's provisioning system.
Give the student the checkout path and the command to rebuild from it.
For a non-flake configuration, configure the root Nix search path for the
pin and point `nixos-rebuild` at the checked-out module with
`-I nixos-config="$HOME/nixos-config/configuration.nix"`. For a flake,
give the student its configuration name. On the course's NixOS release,
run `nixos-rebuild switch --elevate=sudo --flake "$HOME/nixos-config#NAME"`.
Provide console or snapshot recovery through IT for changes that disrupt
SSH or boot.

Verify student SSH access, then run these checks as the student.

```sh
getconf _NPROCESSORS_ONLN
sudo -n true
docker info --format '{{json .SecurityOptions}}'
docker compose version
```

Confirm four online CPUs and Docker's `name=rootless` security option.
An existing SSH policy must permit local port forwarding for the student
account. Give the student the SSH address,
port, username, trusted host fingerprint and any access instructions.
Verify that the guest can reach the course Git repositories, container
registries and Python package index. Keep hypervisor host directory sharing
disabled and verify that students can clone the course repositories inside
their VMs. Check that `~/.vscode-server/extensions/extensions.json` lists the
five course extensions and that desktop VS Code reuses the preinstalled
server. Run the
[department pilot](../plan.md#department-pilot) and the
[rebuild check](README.md#verify-guest-rebuilds) on the actual platform.
