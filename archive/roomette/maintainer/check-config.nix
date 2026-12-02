{ nixpkgsPath ? import ((import ../nix/unkernel-source.nix) + "/nix/pinned-nixpkgs.nix") }:

import ((import ../nix/unkernel-source.nix) + "/nix/check-config.nix") {
  lab = import ../default.nix { inherit nixpkgsPath; };
  nodeCloneFirst = false;
}
