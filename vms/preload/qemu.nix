{ lib, pkgs, ... }:
{
  imports = [ ./service.nix ];

  # A distinct baseName gives the bundled variant its own
  # qemu-x86_64-preload.qcow2 file name, matching the CI artifact name
  # (the matrix expects file = artifact.format). Without it the image
  # would be named qemu-x86_64.qcow2 like the plain qemu-image.
  image.baseName = lib.mkForce "qemu-${pkgs.stdenv.hostPlatform.parsed.cpu.name}-preload";
}
