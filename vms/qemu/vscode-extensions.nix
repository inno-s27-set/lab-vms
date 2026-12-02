{ lib, pkgs, ... }:
let
  catalog = builtins.fetchTarball {
    url = "https://codeload.github.com/nix-community/nix-vscode-extensions/tar.gz/8689236c7e2da35d2fa4d69cc5db50220f745477";
    sha256 = "sha256-CUX4GPVZY9+mthzh8zTDwh4KWMYNCa5QZF/E0zzyxls=";
  };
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
  nixpkgs.overlays = [ (import (catalog + "/nix/overlay.nix")) ];

  environment.systemPackages = [
    (pkgs.writeShellApplication {
      name = "lab-install-extensions";
      text = ''
        if [ "$#" -gt 1 ]; then
          echo "Usage: lab-install-extensions [path-to-code-server]" >&2
          exit 1
        fi

        if [ "$#" -eq 1 ]; then
          server_cli=$1
        else
          # The integrated terminal exposes the CLI from its matching server's bin/remote-cli.
          # Invoke code-server directly so the pack dependency flag reaches the server installer.
          remote_cli=$(type -P code || true)
          case "$remote_cli" in
            */bin/remote-cli/code) server_cli="''${remote_cli%/remote-cli/code}/code-server" ;;
            *)
              echo "Run lab-install-extensions in the VS Code Remote-SSH terminal or pass the matching code-server path." >&2
              exit 1
              ;;
          esac
        fi
        if [ ! -x "$server_cli" ] || [ -d "$server_cli" ]; then
          echo "Cannot execute VS Code Server CLI at $server_cli." >&2
          exit 1
        fi
        exec "$server_cli" --do-not-include-pack-dependencies ${installArgs}
      '';
    })
  ];
}
