// Manual-run shim: re-export the generated config through the
// local .vscode/eslint package (a devShell-created symlink to the
// Nix-generated config carrying this repo's mdFormat excludes).
// VS Code normally bypasses this file via
// eslint.options.overrideConfigFile (see .vscode/settings.json);
// this shim serves ESLint runs from the repo root. CLI/treefmt
// runs use the generated config from the course flake's
// md-format module directly.
export { default } from "./.vscode/eslint/eslint.config.mjs";
