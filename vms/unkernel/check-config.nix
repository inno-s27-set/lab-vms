{ nixpkgsPath ? import ./nix/pinned-nixpkgs.nix }:

import ./nix/check-config.nix {
  lab = import ./default.nix { inherit nixpkgsPath; };
  nodeCloneFirst = true;
}
