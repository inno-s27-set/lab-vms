{
  modulesPath,
  ...
}:
{
  imports = [
    ./system.nix
    (modulesPath + "/virtualisation/disk-image.nix")
  ];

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
