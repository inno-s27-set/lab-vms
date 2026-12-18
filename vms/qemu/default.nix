{
  nixpkgsPath,
  system,
  specialArgs ? { },
  extraModules ? [ ],
}:
let
  guest = import (nixpkgsPath + "/nixos/lib/eval-config.nix") {
    inherit specialArgs system;
    modules = [ ./system.nix ] ++ extraModules;
  };
  inherit (guest) config pkgs;
  inherit (pkgs) lib;
  rebuildSource = import ../rebuild/source.nix lib;
in
{
  system = guest;
  offlineImage = import ./offline-image.nix { inherit config pkgs rebuildSource; };
  image = import (nixpkgsPath + "/nixos/lib/make-disk-image.nix") {
    inherit lib config pkgs;
    inherit (config.virtualisation) diskSize;
    inherit (config.image) baseName;
    format = "qcow2-compressed";
    partitionTableType = "efi";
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
}
