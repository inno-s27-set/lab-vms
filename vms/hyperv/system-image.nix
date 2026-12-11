{
  lib,
  modulesPath,
  ...
}:
{
  imports = [
    ./system.nix
    (modulesPath + "/virtualisation/disk-image.nix")
  ];

  # Let NoCloud own the hostname, as in the QEMU image
  # (vms/qemu/configuration.nix): system.nix forces hyperv-001 for the
  # nixos-anywhere install, which boots without a seed, but the prebuilt
  # template is provisioned through a seed like the QEMU image. With
  # /etc/hostname set to hyperv-001, cloud-init treats the seed hostname
  # as user-overridden after the first boot ("previous-hostname differs
  # from /etc/hostname"), so it would flap back on reboot. Priority 10
  # beats system.nix's mkForce (50); a second mkForce would conflict.
  networking.hostName = lib.mkOverride 10 "";

  # The prebuilt template mirrors the QEMU image size. The installed
  # (nixos-anywhere) Hyper-V guest keeps whatever disk IT provisioned.
  virtualisation.diskSize = 20 * 1024;
  image.baseName = "hyperv-x86_64";

  # Serial console for the Hyper-V COM port and for the QEMU boot smoke.
  boot.kernelParams = [ "console=ttyS0,115200n8" ];

  # Extra initrd modules, unused on Hyper-V: they let the CI smoke boot
  # this image under QEMU (virtio-blk system disk), as tests/qemu-smoke.py
  # attaches it. The make-disk-image builder VM has its own virtio initrd
  # and does not need them.
  boot.initrd.availableKernelModules = [
    "virtio_pci"
    "virtio_blk"
    "virtio_scsi"
  ];
}
