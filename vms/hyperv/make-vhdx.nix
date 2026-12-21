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
    # No labVscodePreload contents entry: the preload (~0.9 GiB unpacked)
    # is already in the system closure via the lab-vscode-preload seed
    # service, which copies it from the store to the student home on
    # first boot (the path Unkernel and department installs use). Baking
    # a second copy into /home/student/.vscode-server duplicated that
    # data in the ext4 root; in this uncompressed VHDX that cost the
    # full ~0.9 GiB, unlike the qcow2-compressed QEMU image.
    contents = [
      {
        source = rebuildSource;
        target = "/etc/nixos";
        mode = "Du=rwx,Dgo=rx,Fu=rw,Fgo=r";
      }
    ];
  };
in
# The wrapper and file names follow config.image.baseName, so a variant
# configuration (system-image-preload.nix) produces its own .vhdx instead of
# colliding with the plain hyperv-x86_64 template.
pkgs.runCommand "${config.image.baseName}-vhdx"
  {
    nativeBuildInputs = [ pkgs.qemu-utils ];
  }
  ''
    mkdir -p "$out"
    qemu-img convert -f raw -O vhdx \
      ${raw}/${config.image.baseName}.img "$out/${config.image.baseName}.vhdx"
    qemu-img info "$out/${config.image.baseName}.vhdx"
  ''
