{
  description = "NixOS VMs";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
  inputs.disko = {
    url = "github:nix-community/disko/0c6ee81232d47064f46f9d83a3dde70a2ac56d2c";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  inputs.nix-vscode-extensions = {
    url = "github:nix-community/nix-vscode-extensions/8689236c7e2da35d2fa4d69cc5db50220f745477";
    flake = false;
  };

  outputs =
    {
      nixpkgs,
      disko,
      nix-vscode-extensions,
      ...
    }:
    let
      guestArgs = {
        nixpkgsPath = nixpkgs.outPath;
        specialArgs = {
          vscodeCatalog = nix-vscode-extensions.outPath;
          # Keep the disko input in the guest store so the shipped flake can
          # evaluate the Hyper-V configuration without a network fetch.
          diskoSource = disko.outPath;
        };
      };
      qemu = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (
        system: import ./qemu (guestArgs // { inherit system; })
      );
      unkernel = import ./unkernel guestArgs;
      # Installed by nixos-anywhere. The disko layout replaces the Ubuntu disk
      # with the GPT/ESP layout the department asked for.
      hyperv = import (nixpkgs.outPath + "/nixos/lib/eval-config.nix") {
        system = "x86_64-linux";
        inherit (guestArgs) specialArgs;
        modules = [
          disko.nixosModules.disko
          ./hyperv/disko.nix
          ./hyperv/system.nix
        ];
      };
      # Prebuilt Hyper-V template: the same hyperv system as above (without
      # disko — make-disk-image writes its own GPT/ESP layout), assembled
      # into a disk image and converted to VHDX for Gen2 import.
      hypervImageConfig = import (nixpkgs.outPath + "/nixos/lib/eval-config.nix") {
        system = "x86_64-linux";
        inherit (guestArgs) specialArgs;
        modules = [ ./hyperv/system-image.nix ];
      };
      hypervImage = import ./hyperv/make-vhdx.nix {
        inherit (hypervImageConfig) config pkgs;
        rebuildSource = import ./rebuild/source.nix nixpkgs.lib;
      };
      # Preload-bundled Hyper-V template for IT: the same system-image
      # configuration plus the offline lab image service, mirroring
      # qemu-image-preload below. The plain hyperv-image above is unchanged.
      hypervPreloadImageConfig = import (nixpkgs.outPath + "/nixos/lib/eval-config.nix") {
        system = "x86_64-linux";
        inherit (guestArgs) specialArgs;
        modules = [ ./hyperv/system-image-preload.nix ];
      };
      hypervPreloadImage = import ./hyperv/make-vhdx.nix {
        inherit (hypervPreloadImageConfig) config pkgs;
        rebuildSource = import ./rebuild/source.nix nixpkgs.lib;
      };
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
          hyperv-image = hypervImage;
          hyperv-image-preload = hypervPreloadImage;
          lab-bundle = import ./preload { inherit (qemu.x86_64-linux.system) pkgs; };
          qemu-image-preload =
            (import ./qemu (
              guestArgs
              // {
                system = "x86_64-linux";
                extraModules = [ ./preload/qemu.nix ];
              }
            )).image;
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
        hyperv = hyperv;
        # The pilot guest keeps the department-assigned static address; the
        # shared Hyper-V configuration assumes DHCP.
        hyperv-pilot = hyperv.extendModules {
          modules = [ ./hyperv/pilot.nix ];
        };
        unkernel = unkernel.system;
      };

      nixosModules = {
        student = import ./student;
        student-rebuild = import ./student/rebuild.nix;
      };

      checks.aarch64-linux.unkernel-config = unkernel.system.pkgs.writeText "unkernel-config.json" (
        builtins.toJSON unkernelConfig
      );
    };
}
