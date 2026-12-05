{
  nixpkgsPath,
  specialArgs ? { },
}:

let
  lab = import ./nix/build-image.nix {
    inherit nixpkgsPath specialArgs;
    modules = [ ./nix/node.nix ];
    configurationFiles = import ../rebuild/source.nix lab.system.pkgs.lib;
  };
in
lab
