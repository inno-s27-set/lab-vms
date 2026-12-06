{
  description = "NixOS VMs";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
  inputs.nix-vscode-extensions = {
    url = "github:nix-community/nix-vscode-extensions/8689236c7e2da35d2fa4d69cc5db50220f745477";
    flake = false;
  };

  outputs =
    { nixpkgs, nix-vscode-extensions, ... }:
    let
      guestArgs = {
        nixpkgsPath = nixpkgs.outPath;
        specialArgs.vscodeCatalog = nix-vscode-extensions.outPath;
      };
      qemu = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (
        system: import ./qemu (guestArgs // { inherit system; })
      );
      unkernel = import ./unkernel guestArgs;
      unkernelConfig = import ./unkernel/nix/check-config.nix {
        lab = unkernel;
        cloneFirst = true;
      };
    in
    {
      packages = {
        x86_64-linux = {
          qemu-image = qemu.x86_64-linux.image;
          qemu-image-offline = qemu.x86_64-linux.offlineImage;
        };
        aarch64-linux = {
          qemu-image = qemu.aarch64-linux.image;
          qemu-image-offline = qemu.aarch64-linux.offlineImage;
          unkernel-image = unkernel.image;
        };
      };

      nixosConfigurations = {
        qemu = qemu.x86_64-linux.system;
        qemu-aarch64 = qemu.aarch64-linux.system;
        unkernel = unkernel.system;
      };

      nixosModules = {
        student = import ./student.nix;
        student-rebuild = import ./student-rebuild.nix;
      };

      checks.aarch64-linux.unkernel-config = unkernel.system.pkgs.writeText "unkernel-config.json" (
        builtins.toJSON unkernelConfig
      );
    };
}
