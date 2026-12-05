{
  lib,
  ...
}:
{
  imports = [
    ./extensions.nix
    ./preload.nix
  ];

  # Direct imports resolve the catalog from the lock file. Flake consumers pass
  # the same locked source through specialArgs.
  _module.args.vscodeCatalog = lib.mkDefault (import ./catalog.nix);
}
