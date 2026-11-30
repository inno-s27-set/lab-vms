{
  nixpkgsPath ? import ./pinned-nixpkgs.nix,
  vscodePreload ? null,
}:
let
  system = import (nixpkgsPath + "/nixos/lib/eval-config.nix") {
    system = "x86_64-linux";
    modules = [
      ./configuration.nix
      {
        virtualisation.diskSize = 20 * 1024;
        image.modules.qemu-efi = {
          image.baseName = "classroom-nixos";
          boot.kernelParams = [ "console=ttyS0,115200n8" ];
          boot.initrd.availableKernelModules = [
            "virtio_pci"
            "virtio_blk"
            "virtio_scsi"
            "sd_mod"
          ];
        };
      }
    ]
    ++ (if vscodePreload == null then [ ] else [ (import ./vscode-preload.nix vscodePreload) ]);
  };
in
{
  inherit system;
  image = system.config.system.build.images.qemu-efi;
}
