{ config, pkgs, ... }:
let
  # Use a stable store name when this same source is imported again in the guest.
  nixpkgsSource = builtins.path {
    path = pkgs.path;
    name = "source";
  };
in
{
  imports = [ ./student-rebuild.nix ];

  nix.channel.enable = false;
  nix.nixPath = [
    "nixpkgs=${nixpkgsSource}"
    "nixos-config=/etc/nixos/configuration.nix"
  ];
  # Keep the pin in scope when sudo drops the login environment.
  nix.settings.nix-path = config.nix.nixPath;
}
