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
  # nixpkgs pin. `nix fmt` itself needs no install step. For editor
  # diagnostics the devShell runs the shared md-shell-hook script
  # from the md-format module, which maintains a local editor package
  # in .vscode/eslint whose config/node_modules symlinks point into
  # the Nix store, so the VS Code ESLint extension (eslint.nodePath
  # + overrideConfigFile, see .vscode/settings.json) finds the same
  # pinned tools. Keeping the symlinks in .vscode/eslint instead of
  # a root node_modules leaves the root free for a real install.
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
    backlog = {
      url = "github:MrLesk/Backlog.md/efc810f5d85a3159e15cd3949448e466cc57b944"; # 1.57.4 (post-BACK-895 main; the v1.57.4 tag predates the MCP removal)
      inputs.nixpkgs.follows = "nixpkgs";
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
      # and generated/vendored trees are never rewritten. The
      # .vscode/eslint symlinks the shared shellHook maintains are
      # excluded by the module's defaults, not here.
      mdFormat = {
        enable = true;
        excludes = [
          "**/.scratch/**"
          "**/.venv/**"
          ".direnv/**"
          "**/.local/**"
          "fixtures/**"
          "backlog/**"
          "TODO.md"
          "tests/editor-probe/**"
          "vms/unkernel/launcher/**"
        ];
      };

      perSystem =
        {
          system,
          config,
          pkgs,
          ...
        }:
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
              # Shared editor-package symlink script (see shellHook).
              config.packages.md-shell-hook
              # Pinned ESLint/Prettier binaries plus the node_modules
              # tree the ESLint extension resolves through the
              # .vscode/eslint symlink created in shellHook.
              mdTools
              pkgs.nodejs_26
              # Link checker for the docs tree (lychee.toml, TASK-3.5).
              # From the same pinned nixpkgs input as the guests, so
              # `nix develop --command lychee .` and the CI source job
              # run the identical binary.
              pkgs.lychee
              # Backlog.md CLI
              inputs.backlog.packages.${system}.backlog-md
            ];
            # Identical in every consumer repo; the script itself is
            # the md-shell-hook package from the shared md-format
            # module (course flake), so it only exists once these
            # pins are bumped past the course change that adds it.
            shellHook = "${config.packages.md-shell-hook}/bin/inno-md-format-shell-hook";
          };
        };
    };
}
