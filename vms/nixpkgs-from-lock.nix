let
  lock = builtins.fromJSON (builtins.readFile ./flake.lock);
  inherit (lock.nodes.${lock.nodes.${lock.root}.inputs.nixpkgs}) locked;
in
# Resolve the locked nixpkgs source for direct imports.
builtins.fetchTarball {
  url = "https://codeload.github.com/${locked.owner}/${locked.repo}/tar.gz/${locked.rev}";
  sha256 = locked.narHash;
}
