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
      qemu = import ./qemu guestArgs;
      node = import ./unkernel guestArgs;
      nodeConfig = import ./unkernel/nix/check-config.nix {
        lab = node;
        nodeCloneFirst = true;
      };
    in
    {
      packages.x86_64-linux.qemu-image = qemu.image;
      packages.aarch64-linux.node-unkernel-image = node.image;

      nixosConfigurations = {
        qemu = qemu.system;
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
