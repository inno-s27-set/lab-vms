// Prettier owns general formatting (tables, lists, emphasis, code
// fences, JSON/YAML) for maintainer docs and configs; @eslint/markdown
// linting cannot do this. ESLint owns prose line breaks: the
// sentences-per-line rules split multi-sentence lines and join wrapped
// sentences, so proseWrap must stay "preserve". "never" would join
// one-sentence-per-line paragraphs back into multi-sentence lines and
// "always" would rewrap long sentences across lines; both fight the
// ESLint rules. Run `pnpm run format:md:fix` (ESLint --fix, then
// Prettier) to apply both. VS Code format-on-save for Markdown
// (.vscode/settings.json) mirrors this: ESLint fix-all plus Prettier
// formatting; both orders converge on probed samples.
export default {
  proseWrap: "preserve",
};
