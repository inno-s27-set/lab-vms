{
  description = "NixOS course VMs";

  inputs = {
    qemu-nixpkgs = {
      url = "https://releases.nixos.org/nixos/26.11/nixos-26.11beta598.8ffbc60b79e3/nixexprs.tar.xz";
      flake = false;
    };
    unkernel-nixpkgs = {
      url = "https://releases.nixos.org/nixos/26.05/nixos-26.05.15358.2ced669bc364/nixexprs.tar.xz";
      flake = false;
    };
  };

  outputs =
    { qemu-nixpkgs, unkernel-nixpkgs, ... }:
    let
      qemu = import ./qemu { nixpkgsPath = qemu-nixpkgs.outPath; };
      qemuVscode = import ./qemu {
        nixpkgsPath = qemu-nixpkgs.outPath;
        vscodePreload = import ./qemu/vscode-preload-pin.nix;
      };
      node = import ./unkernel { nixpkgsPath = unkernel-nixpkgs.outPath; };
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
