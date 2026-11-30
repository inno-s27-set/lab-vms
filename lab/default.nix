# Standalone lab build with an immutable NixOS input. No sibling checkout
# or personal flake inputs are required.
{
  nixpkgsPath ? import ./nix/pinned-nixpkgs.nix,
}:
let
  system = import (nixpkgsPath + "/nixos/lib/eval-config.nix") {
    system = "aarch64-linux";
    modules = [ ./nix/configuration.nix ];
  };
  outputs = import ./nix/bundle.nix {
    pkgs = system.pkgs;
    nixosConfig = system.config;
    inherit nixpkgsPath;
  };
in
outputs // { inherit system; }
