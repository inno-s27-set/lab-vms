{
  description = "NixOS course VMs";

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
      qemuVscode = import ./qemu (
        guestArgs
        // {
          vscodePreload = {
            version = "1.148.0";
            commit = "661626d0e72f97806550790a98fb87116c9db825";
            channel = "stable";
            serverSha256 = "4d1e2a075a35c177e583625196c7ce18271fe18a6f138f6bec5ad76b4cb4ec9e";
            bootstrapSha256 = "a3ea5f932f6b4b20e880649e2cdce21eb6025278a95afe8e6cee5ca70a2eba51";
          };
        }
      );
      node = import ./unkernel guestArgs;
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
        classroom-vscode = qemuVscode.system;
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
