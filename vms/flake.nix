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
      node = import ./unkernel guestArgs;
      nodeConfig = import ./unkernel/nix/check-config.nix {
        lab = node;
        nodeCloneFirst = true;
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
          node-unkernel-image = node.image;
        };
      };

      nixosConfigurations = {
        qemu = qemu.x86_64-linux.system;
        qemu-aarch64 = qemu.aarch64-linux.system;
        node-unkernel = node.system;
      };

      nixosModules = {
        student = import ./student.nix;
        student-rebuild = import ./student-rebuild.nix;
      };

      checks.aarch64-linux.node-unkernel-config = node.system.pkgs.writeText "node-unkernel-config.json" (
        builtins.toJSON nodeConfig
      );
    };
}
