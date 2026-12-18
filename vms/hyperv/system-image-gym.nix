{ lib, ... }:
{
  imports = [
    ./system-image.nix
    ../gym/service.nix
  ];

  # A distinct baseName gives the bundled variant its own raw image,
  # wrapper derivation and hyperv-gym-x86_64.vhdx file name (see
  # make-vhdx.nix), so IT can tell the offline-first template from the
  # plain hyperv-x86_64 one. Like qemu-image-gym, this is a package
  # variant only: the nixosConfigurations.hyperv guest that an in-guest
  # rebuild selects does not include the gym service.
  image.baseName = lib.mkForce "hyperv-gym-x86_64";
}
