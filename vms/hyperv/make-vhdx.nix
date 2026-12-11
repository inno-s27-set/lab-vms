{
  config,
  pkgs,
  rebuildSource,
}:
let
  inherit (pkgs) lib;
  # Same GPT/ESP layout as the QEMU image (partitionTableType = "efi"),
  # with a 512M boot size to match the disko ESP in disko.nix. The disk
  # is built raw and converted to VHDX below: make-disk-image emits
  # qcow2/vdi/vpc/raw only, and VHDX is the template format Hyper-V
  # Gen2 guests are handed. The conversion preserves the partition
  # table bytes exactly; only the container changes.
  raw = import (pkgs.path + "/nixos/lib/make-disk-image.nix") {
    inherit lib config pkgs;
    inherit (config.virtualisation) diskSize;
    inherit (config.image) baseName;
    format = "raw";
    partitionTableType = "efi";
    bootSize = "512M";
    copyChannel = false;
    contents = [
      {
        source = rebuildSource;
        target = "/etc/nixos";
        mode = "Du=rwx,Dgo=rx,Fu=rw,Fgo=r";
      }
      config.system.build.labVscodePreload
    ];
  };
in
pkgs.runCommand "hyperv-x86_64-vhdx"
  {
    nativeBuildInputs = [ pkgs.qemu-utils ];
  }
  ''
    mkdir -p "$out"
    qemu-img convert -f raw -O vhdx \
      ${raw}/${config.image.baseName}.img "$out/hyperv-x86_64.vhdx"
    qemu-img info "$out/hyperv-x86_64.vhdx"
  ''
