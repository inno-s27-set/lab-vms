{
  nixpkgsPath ? import ./nix/nixpkgs-from-lock.nix,
  specialArgs ? { },
}:

let
  lab = import ./nix/build-image.nix {
    inherit nixpkgsPath specialArgs;
    modules = [ ./nix/node.nix ];
    configurationFiles = import ../rebuild-config.nix lab.system.pkgs.lib;
  };
in
lab
