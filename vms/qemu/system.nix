{ modulesPath, ... }:
{
  imports = [
    ./configuration.nix
    ../pinned-rebuild.nix
    (modulesPath + "/virtualisation/disk-image.nix")
  ];

  nixpkgs.hostPlatform = "x86_64-linux";
  virtualisation.diskSize = 20 * 1024;
  image.baseName = "classroom-nixos";
  boot.kernelParams = [ "console=ttyS0,115200n8" ];
  boot.initrd.availableKernelModules = [
    "virtio_pci"
    "virtio_blk"
    "virtio_scsi"
    "sd_mod"
  ];
}
