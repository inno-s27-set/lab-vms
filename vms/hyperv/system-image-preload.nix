{ lib, ... }:
{
  imports = [
    ./system-image.nix
    ../preload/service.nix
  ];

  # A distinct baseName gives the bundled variant its own raw image,
  # wrapper derivation and hyperv-preload-x86_64.vhdx file name (see
  # make-vhdx.nix), so IT can tell the offline-first template from the
  # plain hyperv-x86_64 one. Like qemu-image-preload, this is a package
  # variant only: the nixosConfigurations.hyperv guest that an in-guest
  # rebuild selects does not include the lab images service.
  image.baseName = lib.mkForce "hyperv-preload-x86_64";
}
