if builtins.pathExists ./vscode-catalog then
  ./vscode-catalog
else
  builtins.fetchTarball {
    url = "https://codeload.github.com/nix-community/nix-vscode-extensions/tar.gz/8689236c7e2da35d2fa4d69cc5db50220f745477";
    sha256 = "sha256-CUX4GPVZY9+mthzh8zTDwh4KWMYNCa5QZF/E0zzyxls=";
  }
