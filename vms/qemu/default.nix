{
  nixpkgsPath,
  system,
  specialArgs ? { },
}:
let
  guest = import (nixpkgsPath + "/nixos/lib/eval-config.nix") {
    inherit specialArgs system;
    modules = [ ./system.nix ];
  };
  inherit (guest) config pkgs;
  inherit (pkgs) lib;
in
{
  system = guest;
  image = import (nixpkgsPath + "/nixos/lib/make-disk-image.nix") {
    inherit lib config pkgs;
    inherit (config.virtualisation) diskSize;
    inherit (config.image) baseName;
    format = "qcow2-compressed";
    partitionTableType = "efi";
    copyChannel = false;
    contents = [
      {
        source = import ../rebuild/source.nix lib;
        target = "/etc/nixos";
        mode = "Du=rwx,Dgo=rx,Fu=rw,Fgo=r";
      }
      config.system.build.labVscodePreload
    ];
  };
}
