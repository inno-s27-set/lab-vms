import mdFormat from "inno-md-format/eslint";

// Editor diagnostics via the devShell node_modules symlink (see
// flake.nix). CLI/treefmt runs use the generated config from the
// course flake's md-format module instead; keep the ignores in sync
// with mdFormat.excludes there. Backlog.md task files are CLI-managed
// (see AGENTS.md): never lint or --fix them directly.
export default [
  {
    ignores: [
      "**/.scratch/**",
      "**/.venv/**",
      ".direnv/**",
      "backlog/**",
      "TODO.md",
      "fixtures/**",
      "tests/editor-probe/**",
      "vms/unkernel/launcher/**",
    ],
  },
  ...mdFormat,
];
