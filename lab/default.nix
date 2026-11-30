# Standalone lab build with an immutable NixOS input. No sibling checkout
# or personal flake inputs are required.
{
  nixpkgsPath ? builtins.fetchTarball {
    url = "https://releases.nixos.org/nixos/26.05/nixos-26.05.15358.2ced669bc364/nixexprs.tar.xz";
    sha256 = "sha256-N/7kyclnRCYhFkDm/wd54JuWTAH+oj8iScl8jb9OcU4=";
  },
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
