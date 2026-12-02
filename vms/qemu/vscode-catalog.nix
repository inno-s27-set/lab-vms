let
  lock = builtins.fromJSON (builtins.readFile ../flake.lock);
  inherit (lock.nodes.${lock.nodes.${lock.root}.inputs.nix-vscode-extensions}) locked;
in
# Direct Nix imports use the flake's catalog revision and hash.
builtins.fetchTarball {
  url = "https://codeload.github.com/${locked.owner}/${locked.repo}/tar.gz/${locked.rev}";
  sha256 = locked.narHash;
}
