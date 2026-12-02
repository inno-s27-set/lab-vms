let
  lock = builtins.fromJSON (builtins.readFile ./flake.lock);
  inherit (lock.nodes.${lock.nodes.${lock.root}.inputs.nixpkgs}) locked;
in
# Keep direct Nix imports on the flake's input without requiring flakes.
builtins.fetchTarball {
  url = "https://codeload.github.com/${locked.owner}/${locked.repo}/tar.gz/${locked.rev}";
  sha256 = locked.narHash;
}
