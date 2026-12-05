{
  nixpkgsPath ? import ./nixpkgs-from-lock.nix,
  specialArgs ? { },
}:
let
  system = import (nixpkgsPath + "/nixos/lib/eval-config.nix") {
    inherit specialArgs;
    system = "x86_64-linux";
    modules = [ ./system.nix ];
  };
  inherit (system) config pkgs;
  inherit (pkgs) lib;
in
{
  inherit system;
  image = import (nixpkgsPath + "/nixos/lib/make-disk-image.nix") {
    inherit lib config pkgs;
    inherit (config.virtualisation) diskSize;
    inherit (config.image) baseName;
    format = "qcow2-compressed";
    partitionTableType = "efi";
    copyChannel = false;
    contents = [
      {
        source = import ../rebuild-config.nix lib;
        target = "/etc/nixos";
        mode = "Du=rwx,Dgo=rx,Fu=rw,Fgo=r";
      }
      config.system.build.labVscodePreload
    ];
  };
}
