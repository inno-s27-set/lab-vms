{
  description = "Lab VM maintainer-host tooling";

  # Root flake for maintainer-host tooling; nothing here is shipped
  # in a guest image. The VM images keep their own pinned flake in
  # vms/ (see vms/flake.nix). The nixpkgs input tracks the same
  # branch as vms/flake.nix, and flake.lock pins the same revision,
  # so tools used here come from the nixpkgs the guests are built
  # with.
  #
  # Markdown tooling comes from the shared course flake (the
  # md-format input, pinned in flake.lock), whose treefmt module
  # registers the Markdown pipeline. md-format's
  # nixpkgs/flake-parts/treefmt-nix inputs follow ours, keeping one
  # nixpkgs pin. The devShell symlinks the pinned node_modules from
  # the course flake so the VS Code ESLint extension finds the same
  # tools for diagnostics; `nix fmt` itself needs no install step.
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    md-format = {
      url = "github:inno-s27-set/course";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.treefmt-nix.follows = "treefmt-nix";
    };
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      imports = [
        inputs.treefmt-nix.flakeModule
        inputs.md-format.flakeModules.default
      ];

      # The shared ESLint -> Prettier -> ESLint Markdown pipeline and
      # pinned Prettier for other types. mdFormat.excludes feeds both
      # treefmt's global excludes and the generated ESLint config's
      # ignores: checked-in fixture copies and shipped guest/probe
      # code keep their own style, Backlog.md files are CLI-managed,
      # and generated/vendored trees are never rewritten.
      mdFormat = {
        enable = true;
        excludes = [
          ".direnv/**"
          "fixtures/**"
          "backlog/**"
          "TODO.md"
          "tests/editor-probe/**"
          "vms/unkernel/launcher/**"
        ];
      };

      perSystem =
        { config, pkgs, ... }:
        let
          mdTools = inputs.md-format.packages.${pkgs.stdenv.hostPlatform.system}.md-tools;
        in
        {
          treefmt = {
            programs = {
              nixfmt.enable = true;
              # Ruff formatting only, on purpose: `ruff check --fix` is
              # a lint gate, not a formatter, and the tree still has
              # pre-existing lint findings (import sorting, EXE001,
              # PLW1510, ...) that `nix fmt` should not silently rewrite
              # or fail on. Enable programs.ruff-check here once those
              # are settled.
              ruff-format.enable = true;
              # Two-space indent matches the existing shell scripts;
              # shfmt's default is tabs. No --simplify: formatting only,
              # no rewriting of shell constructs.
              shfmt = {
                enable = true;
                indent_size = 2;
              };
              taplo.enable = true;
            };
          };

          devShells.default = pkgs.mkShellNoCC {
            packages = [
              # treefmt wrapper: `nix fmt` parity in the shell and the
              # binary vscode-treefmt-nix expects on PATH for
              # format-on-save.
              config.treefmt.build.wrapper
              # Lint-only Markdown entry point (see mdFormat above).
              config.packages.md-lint
              # Pinned ESLint/Prettier binaries plus the node_modules
              # tree the ESLint extension resolves through the symlink
              # created in shellHook.
              mdTools
              pkgs.nodejs_26
            ];
            shellHook = ''
              if [ -L node_modules ]; then
                if [ "$(readlink node_modules)" != "${mdTools}/node_modules" ]; then
                  rm node_modules
                  ln -s ${mdTools}/node_modules node_modules
                fi
              elif [ ! -e node_modules ]; then
                ln -s ${mdTools}/node_modules node_modules
              else
                echo "lab-vms devShell: node_modules exists and is not a symlink;" >&2
                echo "  leaving it alone (remove it to use the pinned Nix tools)." >&2
              fi
            '';
          };
        };
    };
}
