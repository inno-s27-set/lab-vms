{ nixpkgsPath ? import ./nix/nixpkgs-from-lock.nix }:

import ./nix/check-config.nix {
  lab = import ./default.nix { inherit nixpkgsPath; };
  nodeCloneFirst = true;
}
