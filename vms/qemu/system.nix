{ modulesPath, pkgs, ... }:
let
  inherit (pkgs.stdenv.hostPlatform) isAarch64;
  console = if isAarch64 then "ttyAMA0" else "ttyS0";
in
{
  imports = [
    ./configuration.nix
    ../rebuild/guest.nix
    (modulesPath + "/virtualisation/disk-image.nix")
  ];

  virtualisation.diskSize = 20 * 1024;
  image.baseName = "qemu-${pkgs.stdenv.hostPlatform.parsed.cpu.name}";
  boot.kernelParams = [ "console=${console},115200n8" ];
  boot.initrd.availableKernelModules = [
    "virtio_pci"
    "virtio_blk"
    "virtio_scsi"
    "sd_mod"
  ];
}
