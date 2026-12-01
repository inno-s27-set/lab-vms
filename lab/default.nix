# Standalone lab build with an immutable NixOS input. The Node trial uses
# only the root image and pairs it with the archived runtime inputs.
{
  nixpkgsPath ? import ./nix/pinned-nixpkgs.nix,
  nodeCloneFirst ? false,
}:
let
  system = import (nixpkgsPath + "/nixos/lib/eval-config.nix") {
    system = "aarch64-linux";
    specialArgs = { inherit nodeCloneFirst; };
    modules = [ ./nix/configuration.nix ];
  };
  outputs = import ./nix/bundle.nix {
    pkgs = system.pkgs;
    nixosConfig = system.config;
    inherit nixpkgsPath;
  };
in
(if nodeCloneFirst then { inherit (outputs) image; } else outputs) // { inherit system; }
