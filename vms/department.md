# Department-provided VMs: handover and reference

Maintainers prepare the guest and hand it over: a dedicated NixOS VM per student for the system configuration exercises, assumed to have four vCPUs and 4 GiB RAM per guest for the pilot.
Host capacity for concurrent first-use workloads is measured with the maintainers during the pilot.

This page is that handover summary plus reference material, not a task list for IT.
It records what the handed-over guest provides, and — if IT inspects the guest or provisions one itself — how the student account is put together.
The student account provides:

- A persistent home
- Key-based SSH with local forwarding
- Rootless Docker with Compose
- Git, Python 3.13 and uv
- The pinned VS Code Server, Remote-SSH bootstrap and four course extensions, preinstalled by the student module

## Platform

IT receives the x86_64 guest only.
The ARM64 images (local QEMU and Unkernel) stay with maintainers and students for local use and are not handed to IT.

Observed pilot evidence on 2026-12-08 Moscow (the pilot guest runs Ubuntu; this records what was measured, not a requirement):

| Property       | Value                                                        | Consequence                                                |
| -------------- | ------------------------------------------------------------ | ---------------------------------------------------------- |
| Hypervisor     | Microsoft Hyper-V, `systemd-detect-virt` reports `microsoft` | Generation 2 VM, synthetic SCSI disk and network adapter   |
| Firmware       | UEFI, Secure Boot disabled                                   | The systemd-boot chain boots without signing               |
| Architecture   | x86-64                                                       | Use the x86-64 artifacts                                   |
| Disk           | 60 GiB GPT: 1 GiB ESP at `/boot/efi`, ext4 root              | The QEMU image's root grows on boot; its ESP does not grow |
| CPU and memory | 2 vCPU, 3.7 GiB RAM                                          | Below the 4 vCPU / 4 GiB pilot baseline                    |

The installed Hyper-V layout uses a 512 MiB ESP at `/boot` and an ext4 root, not the pilot's 1 GiB ESP at `/boot/efi`; the QEMU image uses a smaller ESP.
Confirm with IT whether the ESP size is a requirement.

The department's EFI-with-GPT requirement is already met: the [QEMU image](qemu/README.md) is built with `partitionTableType = "efi"`, which produces a GPT, a FAT32 EFI system partition and an ext4 root, and its ESP carries the `EFI/BOOT/BOOTX64.EFI` fallback that Gen2 firmware uses when no NVRAM entry exists.

A Hyper-V Gen2 guest boots its disk through the synthetic SCSI controller, so the storage modules must be in the initrd.
The QEMU image requests virtio and SATA modules only and does not boot on Hyper-V as built: add `hv_vmbus`, `hv_storvsc` and `hv_netvsc` to `boot.initrd.availableKernelModules` and import `virtualisation.hypervGuest` for KVP, heartbeat and clean shutdown.
The flake's `nixosConfigurations.hyperv` carries those changes and the [Hyper-V instructions](hyperv/README.md) install it with nixos-anywhere, which replaces the target disk with the GPT/ESP layout.

## NixOS

Reference for a guest provisioned from the department's own configuration:

- Importing [student/default.nix](student/default.nix) creates a `student` account with a locked password.
- It applies immutable-user and public-key-only SSH authentication defaults that the host configuration can override.
- It enables SSH with local forwarding and rootless Docker with a lingering user service.
- It provides Compose, Git, Python 3.13, uv and the runtime libraries used by VS Code Remote-SSH.
- It imports the pinned [VS Code preload](vscode/preload.nix), which seeds the matching server, Remote-SSH bootstrap and four extensions into the student home on first boot.

The student profile itself is architecture-independent, but the department guest is x86_64 only (see [Platform](#platform)).
The VM keeps the student's checkouts, editor state and Docker data under the persistent home directory.
Import [student/rebuild.nix](student/rebuild.nix) to give that account guest administrator access through sudo.
Isolate student VMs at the hypervisor or network layer and make SSH available through the campus network, VPN or bastion.
Apply IT security updates and test new templates before expanding provisioning.

If the department imports images, use an image for its hypervisor and add its provisioning mechanism.
The [QEMU image](qemu/README.md) is the QEMU/KVM implementation and adds NoCloud access provisioning.
For Hyper-V, CI builds `hyperv-x86_64.vhdx` from the flake's `hyperv` configuration: a GPT disk with a 512 MiB ESP and an ext4 root, integrity- and GPT-checked and boot-smoked under QEMU/OVMF in CI.
Importing that VHDX into a Gen2 VM is the template path; the import itself is pilot-tested with IT (TASK-9.1), since CI cannot boot Hyper-V.
CI also builds `hyperv-preload-x86_64.vhdx` from the same configuration plus the [lab image service](preload/service.nix).
Its guest carries the six pinned generic lab images in the store and loads them into rootless Docker on first student login.
Use that variant for department guests that run course labs offline.
Converting the QEMU image's QCOW2 to VHDX does not boot on the synthetic SCSI controller: its initrd has virtio and SATA storage only.
Use the in-place nixos-anywhere path in the [Hyper-V instructions](hyperv/README.md) for the static-IP pilot variant.
On an existing NixOS VM, keep the host's boot, storage, network, SSH access policy and `system.stateVersion`.
Add the module to the host's NixOS source and give `student` the public key through the host's provisioning mechanism.
Here is an example with NixOS-managed keys.

```nix
{
  imports = [
    /path/to/set/vms/student
    /path/to/set/vms/student/rebuild.nix
  ];

  users.users.student.openssh.authorizedKeys.keyFiles = [ ./student.pub ];
}
```

The student module imports the shared [shell module](student/shell.nix) and [VS Code module](vscode/default.nix).
The VS Code module reads its catalog pin from the VM flake's lock file.
Keep the `student/` and `vscode/` directories and `flake.lock` together, or import the flake outputs below.

If the department uses a flake, it can import `nixosModules.student` and `nixosModules.student-rebuild` from the [course VM flake](flake.nix) into its existing host configuration.
The department selects the nixpkgs input for its own systems.

Apply from the administrative account with `nixos-rebuild`.
For a dedicated student VM, provision a student-owned Git checkout of the approved configuration, its local imports and the nixpkgs pin on the guest's persistent disk.
Keep machine credentials in IT's provisioning system.
Give the student the checkout path and the command to rebuild from it.
For a non-flake configuration, configure the root Nix search path for the pin and point `nixos-rebuild` at the checked-out module with `-I nixos-config="$HOME/nixos-config/configuration.nix"`.
For a flake, give the student its configuration name.
On the course's NixOS release, run `nixos-rebuild switch --elevate=sudo --flake "$HOME/nixos-config#NAME"`.
Provide console or snapshot recovery through IT for changes that disrupt SSH or boot.

Before a student receives the VM, the maintainer verifies student SSH access, then runs these checks as the student (IT can repeat them):

```sh
getconf _NPROCESSORS_ONLN
sudo -n true
docker info --format '{{json .SecurityOptions}}'
docker compose version
```

Confirm four online CPUs and Docker's `name=rootless` security option.
An existing SSH policy must permit local port forwarding for the student account.
Give the student the SSH address, port, username, trusted host fingerprint and any access instructions.
Verify that the guest can reach the course Git repositories, container registries and Python package index.
Keep hypervisor host directory sharing disabled and verify that students can clone the course repositories inside their VMs.
Check that `~/.vscode-server/extensions/extensions.json` lists the four course extensions and that desktop VS Code reuses the preinstalled server.
Run the [department pilot](#platform) (TASK-9 in Backlog) and the [rebuild check](README.md#verify-guest-rebuilds) on the actual platform.
The 2026-12-08 pilot results are recorded in TASK-9.2 implementation notes in Backlog.
