{
  description = "NixOS course VMs";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";

  outputs =
    { nixpkgs, ... }:
    let
      nixpkgsPath = nixpkgs.outPath;
      qemu = import ./qemu { inherit nixpkgsPath; };
      qemuVscode = import ./qemu {
        inherit nixpkgsPath;
        vscodePreload = import ./qemu/vscode-preload-pin.nix;
      };
      node = import ./unkernel { inherit nixpkgsPath; };
      nodeConfig = import ./unkernel/nix/check-config.nix {
        lab = node;
        nodeCloneFirst = true;
      };
    in
    {
      packages.x86_64-linux = {
        qemu = qemu.image;
        qemu-vscode = qemuVscode.image;
      };
      packages.aarch64-linux.node-unkernel = node.image;

      nixosConfigurations = {
        classroom = qemu.system;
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
