{
  description = "Python development shell for the observability exercise";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";

  outputs =
    { nixpkgs, ... }:
    let
      app = builtins.fromTOML (builtins.readFile ./app/pyproject.toml);
    in
    {
      devShells = nixpkgs.lib.genAttrs [ "aarch64-linux" "x86_64-linux" ] (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          uvSeries = pkgs.lib.versions.majorMinor pkgs.uv.version;
        in
        {
          default =
            assert pkgs.lib.assertMsg (
              app.tool.uv.required-version == "==${uvSeries}.*"
            ) "Set tool.uv.required-version in app/pyproject.toml to ==${uvSeries}.* to match nixpkgs.";
            pkgs.mkShellNoCC {
              packages = [
                pkgs.python313
                pkgs.uv
              ];
              UV_PYTHON = "${pkgs.python313}/bin/python3.13";
              UV_PYTHON_DOWNLOADS = "never";
            };
        }
      );
    };
}
