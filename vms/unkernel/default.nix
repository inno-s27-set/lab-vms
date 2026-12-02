{ nixpkgsPath ? import ./nix/pinned-nixpkgs.nix }:

let
  lab = import ./nix/build-image.nix {
    inherit nixpkgsPath;
    modules = [ ./nix/node.nix ];
    configurationFiles = import ../rebuild-config.nix {
      inherit (lab.system) pkgs;
      module = "unkernel/nix/node.nix";
      files = [
        ./nix/configuration.nix
        ./nix/node.nix
        ./nix/unkernel.nix
        ./guest/crun.sh
        ./guest/provision-ssh.sh
      ];
    };
  };
in
lab
