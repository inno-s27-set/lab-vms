import markdown from "@eslint/markdown";
import sentencesPerLine from "eslint-plugin-sentences-per-line";

// Maintainer-host Markdown linting only (see package.json). The guest image
// and its VS Code preload do not include ESLint.
export default [
  {
    ignores: [
      "**/.scratch/**",
      "**/.venv/**",
      "tools/sentences-per-line/**",
      // Backlog.md task files are CLI-managed (see AGENTS.md): never
      // lint or --fix them directly. The Markdown recommended
      // `no-missing-atx-heading-space` rule also rewrites `#1`
      // acceptance-criteria references to `# 1`.
      "backlog/**",
      // Untracked maintainer scratch notes, not lab documentation.
      "TODO.md",
    ],
  },
  ...markdown.configs.recommended,
  {
    // These docs render on GitHub (GFM), not CommonMark. Without this,
    // tables parse as paragraphs and `no-split-sentence` reports every
    // table row (128 pipe-line messages repo-wide) with no possible fix.
    files: ["**/*.md"],
    language: "markdown/gfm",
  },
  {
    ...sentencesPerLine.configs.recommended,
    files: ["**/*.md"],
    rules: {
      // Merge, don't replace: this object would otherwise drop the
      // recommended `one` rule (split multi-sentence lines).
      ...sentencesPerLine.configs.recommended.rules,
      // Join wrapped prose sentences back onto one line; complements
      // the recommended `one` rule, which splits multi-sentence lines.
      "sentences-per-line/no-split-sentence": "error",
    },
  },
];
