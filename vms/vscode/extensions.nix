{
  lib,
  pkgs,
  vscodeCatalog,
  ...
}:
let
  marketplace = pkgs.nix-vscode-extensions.vscode-marketplace-release;
  extensions = [
    marketplace.ms-python.python
    marketplace.ms-python.vscode-pylance
    marketplace.ms-python.debugpy
    marketplace.ms-python.vscode-python-envs
    marketplace.davidanson.vscode-markdownlint
  ];
  # Use the original archives so VS Code handles installation metadata and compatibility.
  installArgs = lib.escapeShellArgs (
    lib.concatMap (extension: [
      "--install-extension"
      "${extension.passthru.vsix}"
    ]) extensions
  );
in
{
  nixpkgs.overlays = [ (import (vscodeCatalog + "/nix/overlay.nix")) ];

  # Build-time helper used by the pinned preload. Students never run this.
  system.build.labVscodeExtensions = pkgs.writeShellApplication {
    name = "lab-install-extensions";
    text = ''
      if [ "$#" -ne 1 ]; then
        echo "Usage: lab-install-extensions path-to-code-server" >&2
        exit 1
      fi

      server_cli=$1
      if [ ! -x "$server_cli" ] || [ -d "$server_cli" ]; then
        echo "Cannot execute VS Code Server CLI at $server_cli." >&2
        exit 1
      fi
      exec "$server_cli" --do-not-include-pack-dependencies ${installArgs}
    '';
  };
}
