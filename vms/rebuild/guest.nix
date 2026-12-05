{
  config,
  lib,
  pkgs,
  vscodeCatalog,
  ...
}:
let
  # Use a stable store name when this same source is imported again in the guest.
  nixpkgsSource = builtins.path {
    path = pkgs.path;
    name = "source";
  };
in
{
  imports = [
    ../configuration.nix
    ../student-rebuild.nix
  ];

  _module.args.vscodeCatalog = lib.mkDefault (import ../vscode/catalog.nix);
  # Locked flake inputs can resolve from the guest store on first use.
  system.extraDependencies = [ vscodeCatalog ];
  nix.channel.enable = false;
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nix.nixPath = [ "nixpkgs=${nixpkgsSource}" ];
  # Keep the nixpkgs search path in scope when sudo drops the login environment.
  nix.settings.nix-path = config.nix.nixPath;
}
