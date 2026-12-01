# Course VM access and NixOS profile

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
Host**. In the remote terminal, clone the Git URL supplied by the course,
open the checkout and follow the exercise README. Use the VS Code **Ports**
panel for the listed application ports. Keep the checkout and Docker
volumes on the VM's persistent disk.

## Provision a department VM

Allocate four vCPUs and 4 GiB RAM per guest for the pilot and measure host
capacity with concurrent first-use workloads.

If IT supplies an existing Linux VM, confirm the student account has a
persistent home, key-based SSH with local forwarding, rootless Docker with
Compose, Git, Python 3.13, uv and a working VS Code Remote-SSH server.
Use the department's supported packages and account provisioning.

### NixOS

Import `student.nix` into NixOS on a dedicated course VM. It creates a `student`
account with a locked password and enables SSH with local forwarding, rootless
Docker with a lingering user service, Compose, Git, Python 3.13, uv and the
runtime libraries used by VS Code Remote-SSH. The VM keeps the student's
checkouts, editor state and Docker data under the persistent home directory.

If the department imports images, use an image for its hypervisor and add
its provisioning mechanism. The [classroom image](../classroom-vm/README.md)
is the QEMU/KVM implementation and adds NoCloud access provisioning and
VS Code extension archives. On an existing NixOS VM, keep the host's boot,
storage, network, SSH access policy and `system.stateVersion`. Add the
module to the host's NixOS source and give `student` the public key through
the host's provisioning mechanism. Here is an example with NixOS-managed keys.

```nix
{
  imports = [ ./course-vm/student.nix ];

  users.users.student.openssh.authorizedKeys.keyFiles = [ ./student.pub ];
}
```

Apply from the administrative account with `nixos-rebuild`. Verify student
SSH access, then run these checks as the student.

```sh
getconf _NPROCESSORS_ONLN
docker info --format '{{json .SecurityOptions}}'
docker compose version
```

Confirm four online CPUs and Docker's `name=rootless` security option.
An existing SSH policy must permit local port forwarding for the student
account. Give the student the SSH address,
port, username, trusted host fingerprint and any access instructions.
Verify that the guest can reach the course Git repositories, container
registries and Python package index. The extension archives ship with the
classroom image. On an existing VM, verify desktop VS Code can install its
matching server and the course's recommended extensions. Run the
[department pilot](../plan.md#department-pilot) on the actual platform.
