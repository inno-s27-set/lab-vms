{
  description = "Lab VM maintainer formatting: treefmt-nix wrapper for ESLint, Prettier, Ruff, nixfmt and friends";

  # Root flake for maintainer-host formatting only. The VM images keep
  # their own pinned flake in vms/ (see vms/flake.nix); nothing here is
  # shipped in a guest image. The nixpkgs input tracks the same branch
  # as vms/flake.nix, and flake.lock pins the same revision, so the
  # formatters below come from the nixpkgs the guests are built with.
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
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "aarch64-linux"
        "x86_64-linux"
      ];

      imports = [ inputs.treefmt-nix.flakeModule ];

      perSystem =
        { config, pkgs, ... }:
        let
          # ESLint and Prettier are deliberately not taken from nixpkgs:
          # the Markdown pipeline is pinned by the root pnpm workspace
          # (pnpm-lock.yaml), and the sentences-per-line ESLint plugin
          # is a local fork in tools/sentences-per-line/ that nixpkgs
          # does not have. Both tools therefore run from
          # ./node_modules, exactly as `pnpm run format:md:fix` runs
          # them, with the interpreter pinned to the nixpkgs Node that
          # CI uses for the same workspace (see .github/workflows/ci.yml).
          # The devShell and CI provide pnpm directly from nixpkgs.
          # The nixpkgs revision is pinned (see the inputs above), which
          # fixes the pnpm version; the `packageManager` pin in
          # package.json matches it (12.9.0) and must be updated together
          # with the nixpkgs pin.
          # node_modules is a host checkout artifact, not a Nix input:
          # `nix fmt` runs on the host working tree, so a fresh clone
          # must run `pnpm install --frozen-lockfile` and
          # `pnpm run build:md-tools` first (the script below
          # says so when they are missing). For the same reason the
          # treefmt sandbox check is disabled below (flakeCheck).
          # node_modules/.bin/{eslint,prettier} are pnpm's shell shims,
          # not JS entry points, so they are executed directly with the
          # pinned Node first on PATH (the shims resolve the real entry
          # points through the pnpm layout themselves).
          nodeBin = "${pkgs.nodejs_26}/bin";
          mdPrettier = pkgs.writeShellScriptBin "lab-vms-md-prettier" ''
            # Two modes, selected by $1; the remaining arguments are the
            # files treefmt selected for this formatter.
            #
            # markdown: the format:md:fix pipeline from package.json —
            # ESLint --fix (sentences per line), then Prettier, then
            # ESLint --max-warnings 0 as the gate. The first ESLint pass
            # may exit non-zero for problems only Prettier's rewrapping
            # can settle, hence `|| true` before the gated final pass;
            # this mirrors format:md:fix exactly. Keeping all three
            # steps in one formatter makes the order independent of
            # treefmt's formatter ordering.
            #
            # prettier: pinned Prettier --write for every non-Markdown
            # type Prettier handles (JSON, YAML, JS/TS, CSS, ...).
            mode=$1
            shift

            root=''${PRJ_ROOT:-}
            if [ -z "$root" ] || [ ! -x "$root/node_modules/.bin/eslint" ]; then
              # Fall back to walking up from the current directory for
              # the workspace root (also covers invocation from a
              # subdirectory, where PRJ_ROOT may point at vms/).
              root=$PWD
              while [ ! -x "$root/node_modules/.bin/eslint" ]; do
                if [ "$root" = "/" ]; then
                  echo "lab-vms format: cannot find the pinned pnpm workspace (node_modules/.bin/eslint)." >&2
                  echo "Run from a lab-vms checkout after:" >&2
                  echo "  pnpm install --frozen-lockfile" >&2
                  echo "  pnpm run build:md-tools" >&2
                  exit 1
                fi
                root=$(dirname "$root")
              done
            fi
            if [ ! -e "$root/tools/sentences-per-line/packages/eslint-plugin-sentences-per-line/lib/index.js" ]; then
              echo "lab-vms format: the sentences-per-line ESLint plugin is not built." >&2
              echo "Run from the lab-vms root:" >&2
              echo "  pnpm install --frozen-lockfile" >&2
              echo "  pnpm run build:md-tools" >&2
              exit 1
            fi

            [ "$#" -eq 0 ] && exit 0
            export PATH="${nodeBin}:$PATH"
            eslint="$root/node_modules/.bin/eslint"
            prettier="$root/node_modules/.bin/prettier"

            case "$mode" in
              markdown)
                "$eslint" --fix --no-error-on-unmatched-pattern "$@" || true
                "$prettier" --write --ignore-path "$root/.prettierignore" "$@" || exit 1
                "$eslint" --max-warnings 0 --no-error-on-unmatched-pattern "$@"
                ;;
              prettier)
                "$prettier" --write --ignore-path "$root/.prettierignore" "$@"
                ;;
              *)
                echo "lab-vms format: unknown mode '$mode'" >&2
                exit 2
                ;;
            esac
          '';
        in
        {
          treefmt = {
            # Used to find the project root when treefmt runs from a
            # subdirectory of the checkout.
            projectRootFile = "flake.nix";

            # The treefmt sandbox check (flakeCheck, on by default in
            # treefmt-nix) cannot run here: it executes in a pure Nix
            # sandbox built from the flake source, which contains no
            # node_modules, so the pinned ESLint/Prettier pipeline
            # above cannot run at all. Formatting cleanliness is
            # therefore established on the host by a `nix fmt` run
            # followed by a no-op second run (see AGENTS.md).
            flakeCheck = false;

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

            settings = {
              # Mirrors .prettierignore and the ignores in
              # eslint.config.mjs, extended to every formatter:
              # checked-in fixture copies and shipped guest/probe code
              # keep their own style, Backlog.md files are CLI-managed,
              # and generated/vendored trees are never rewritten.
              global.excludes = [
                ".git/**"
                ".scratch/**"
                "result"
                "**/node_modules/**"
                "fixtures/**"
                "backlog/**"
                "TODO.md"
                "tools/sentences-per-line/**"
                "tests/editor-probe/**"
                "vms/unkernel/launcher/**"
                "pnpm-lock.yaml"
                "**/package-lock.json"
                "**/uv.lock"
              ];

              formatter = {
                # The ESLint-fix + Prettier + ESLint-check Markdown
                # pipeline. Disjoint from the prettier formatter below
                # by extension, so no cross-formatter ordering matters.
                markdown = {
                  command = "${mdPrettier}/bin/lab-vms-md-prettier";
                  options = [ "markdown" ];
                  includes = [ "*.md" ];
                };

                # Pinned Prettier for the remaining Prettier types
                # (same extension list as treefmt-nix's prettier
                # module, minus Markdown which is handled above).
                prettier = {
                  command = "${mdPrettier}/bin/lab-vms-md-prettier";
                  options = [ "prettier" ];
                  includes = [
                    "*.cjs"
                    "*.css"
                    "*.html"
                    "*.js"
                    "*.json"
                    "*.json5"
                    "*.jsx"
                    "*.mjs"
                    "*.scss"
                    "*.ts"
                    "*.tsx"
                    "*.vue"
                    "*.yaml"
                    "*.yml"
                  ];
                };
              };
            };
          };

          devShells.default = pkgs.mkShellNoCC {
            packages = [
              config.treefmt.build.wrapper
              pkgs.nodejs_26
              # pnpm directly from nixpkgs. The version comes from the
              # pinned nixpkgs revision and matches `packageManager`
              # in package.json.
              pkgs.pnpm
            ];
          };
        };
    };
}
