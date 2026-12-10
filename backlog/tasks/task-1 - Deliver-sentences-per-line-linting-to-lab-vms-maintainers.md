---
id: TASK-1
title: Deliver sentences-per-line linting to lab-vms maintainers
status: In Progress
assignee: []
created_date: '2026-12-09 18:52'
updated_date: '2026-12-10 17:26'
labels: []
dependencies: []
ordinal: 1000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Maintainers authoring lab-vms docs on the host need ESLint and markdownlint sentence-per-line diagnostics in VS Code and terminal, plus a CI gate on changed Markdown. Scope is maintainer host and CI only: no guest image, VS Code preload, or student.nix changes, and no bulk migration of legacy docs. The fork (github.com/inno-s27-set/sentences-per-line) is unpublished with gitignored lib/ and workspace: dependencies between its packages, so lab-vms must consume it via a pinned submodule included in lab-vms's own pnpm workspace.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Submodule tools/sentences-per-line pinned to fork 9089079 and included in lab-vms pnpm workspace; fresh clone can install and build plugins from the committed lockfile
- [ ] #2 VS Code authoring setup committed (.vscode settings/extensions, eslint.config.mjs, .markdownlint.json) yields sentences-per-line diagnostics for Markdown on the maintainer host after the documented one-time setup
- [x] #3 CLI lint commands detect violations and --fix corrects split/wrapped sentences on a test copy, verified by running them
- [x] #4 CI source job lints Markdown changed in the PR (submodule-aware) without failing on legacy unmigrated docs
- [x] #5 No guest changes: student.nix, VS Code preload, and vscode smoke expectations untouched
- [ ] #6 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Inspect fork core exports, plugin rule names, and compatible tool versions. 2. Add tools/sentences-per-line submodule at 9089079. 3. Add lab-vms pnpm-workspace.yaml including the submodule packages, root package.json with workspace devDeps and lint/build scripts, eslint.config.mjs (spread recommended + no-split-sentence, ignoring .scratch and the submodule), .markdownlint.json (sentences-per-line rule only), .vscode settings/extensions, .gitignore node_modules. 4. Install via nix-supplied nodejs_24/pnpm, build fork with tsc -b --force-equivalent fresh build, verify ESLint and markdownlint detect and fix violations on copies in .scratch. 5. Update tests/check_docs.py to skip the submodule dir. 6. CI source job: checkout submodules, install+build via nix shell, lint only Markdown changed vs base ref. 7. Run source checks (check_docs, flake check no-build if touched - not expected), review git status/diff, finalize task. No guest files touched, no legacy doc migration.

8. User decision 2026-12-09: ESLint only, no markdownlint anywhere. Remove markdownlint from maintainer setup (root devDeps, lint:md script, CI changed-files step, .vscode recommendations/settings, .markdownlint.json/.markdownlintignore; narrow pnpm workspace to fork core + ESLint plugin; build core then plugin only) and from the guest (drop davidanson.vscode-markdownlint from vms/vscode/extensions.nix, MD001 block from tests/editor-probe/course.cjs, expected-extension set and markdown observation from tests/vscode_smoke.py, fixture recommendation, and five->four extension counts in current-state docs). Dated VALIDATION/progress evidence entries keep describing the old five-extension profile as history.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Implemented: submodule tools/sentences-per-line at 9089079; lab-vms root pnpm workspace (packages: tools/sentences-per-line/packages/*) with package.json (eslint 10.16.0, @eslint/markdown ^9, markdownlint-cli ^0.50.0 = markdownlint 0.42, typescript 5.9.3, @types/node 26.6.5, workspace plugins), pnpm-lock.yaml, eslint.config.mjs (recommended + no-split-sentence merged rules; ignores .scratch/.venv/submodule), .markdownlint.json (default:false + rule), .markdownlintignore, .vscode settings (markdownlint.customRules -> node_modules lib) + extensions (vscode-eslint), .gitignore node_modules, CI source job (submodules+fetch-depth 0, corepack pnpm@10.32.1 via nix nodejs_24, lint changed .md only), check_docs.py skips sentences-per-line dir. Verification: pnpm install + build:md-tools exit 0; frozen lockfile ok; test file: eslint reported one+no-split-sentence, --fix produced one-sentence-per-line, eslint+markdownlint clean after; markdownlint detected original violations; full-repo lint runs exclude submodule/.scratch/.venv (legacy docs still fail as expected, not migrated); CI step simulated end-to-end locally (fail on violation, pass after fix) including exact corepack commands under nix nodejs_24; YAML valid; check_docs passes. Residual: VS Code GUI smoke not run in this environment (extension-host loading of the TS core export needs maintainer confirmation on first open); GitHub Actions run pending first PR. Guest files untouched (git diff empty for student.nix, vms/vscode, vscode_smoke.py). Uncommitted working tree; pre-existing untracked TODO.md untouched.

2026-12-09 follow-up: eslint.config.mjs now overrides language to markdown/gfm after markdown.configs.recommended (which defaults to commonmark). Verified live: repo-wide sentence violations 2297 -> 2169, pipe-line/table messages 128 -> 0, AGENTS.md no-split 27 -> 17; sample table left alone, heading/code exempt, hyphenated wrap still reported-but-unfixed (safe boundary works). Also confirmed remaining autofix hazards: splitting list items and blockquotes drops indent/> marker (lazy continuation, ugly/fragile source), and no-split does not report wrapped sentences inside lists/blockquotes at all. Restored README.md colon dropped by an earlier trial fix (README now clean vs HEAD). No bulk migration done; changed-files CI gate unchanged.

2026-12-09 ESLint-only decision implemented (supersedes the markdownlint half of the original scope and AC #5 guest-untouched criterion, per explicit user instruction): root lockfile contains 0 markdownlint references; pnpm install --frozen-lockfile --ignore-scripts passes; clean rebuild (rm core+plugin lib/, pnpm run build:md-tools) passes; sample lint reports one+no-split-sentence, --fix joins/splits to a clean one-sentence-per-line root paragraph and leaves the GFM table alone, re-lint exit 0. Guest: node --check editor-probe OK, py_compile vscode_smoke OK, check_docs passes, nix flake check --no-build --all-systems path:./vms passes (workspace XDG cache). NOT done: rebuilding/booting images or a desktop probe run against the four-extension preload - revalidation pending, recorded in progress.md 2026-12-09 note. AC #2 (VS Code GUI diagnostics) remains open, now ESLint-extension only.

2026-12-09 Prettier formatting added (maintainer host/CI only): upstream prettier 3.10.2 exact-pinned root devDependency; prettier.config.mjs sets proseWrap preserve because ESLint sentences-per-line owns prose line breaks (verified empirically: never joins one-sentence-per-line paragraphs, always rewraps long sentences, both fight the ESLint rules); .prettierignore mirrors ESLint ignores plus lockfiles, fixtures, and shipped launcher/editor-probe code. Scripts: format (prettier --write .), format:md, format:md:check, format:md:fix (eslint --fix, then prettier --write, then eslint check; order verified convergent on samples). Fork Prettier plugin intentionally unused: split-only, cannot join wrapped sentences. CI changed-Markdown step now also runs prettier --check. VS Code: esbenp.prettier-vscode recommended, per-language defaultFormatter for markdown/json/jsonc/yaml/javascript/typescript, no formatOnSave. No bulk migration: 9 of 15 maintainer Markdown files are Prettier-dirty and migrate as touched; only setup files formatted now (package.json/eslint.config.mjs tabs to spaces). AGENTS.md deliberately untouched (55 pre-existing violations incl. Backlog block). Verified: frozen install + build:md-tools pass, CI commands fail before/pass after pipeline on probe sample, prettier --check . lists exactly the 9 legacy files. Local install used a scratch pnpm store because the sandbox home is read-only; committed lockfile diff is prettier-only (+10 lines).

2026-12-09 Editor on-save wiring (maintainer VS Code, .vscode/settings.json): eslint.validate explicitly includes markdown (extension probes markdown by default in 3.x, but explicit is version-robust) so sentence-per-line diagnostics show in the editor; [markdown] enables Prettier formatOnSave plus language-scoped editor.codeActionsOnSave source.fixAll.eslint explicit (the extension's documented equivalent of eslint --fix), with codeActionsOnSaveTimeout 5000. Native VS Code hooks chosen over prettier-eslint: its README describes a JavaScript formatter inferring Prettier options from ESLint stylistic rules (prettier then eslint --fix by default, prettierLast option exists) distributed as a library/CLI that the VS Code Prettier extension would not invoke on save; format:md:fix already provides that pipeline in the terminal. Caveats: ESLint-first order is verified with the pinned fork (9089079), whose fixers drop list/blockquote prefixes (lazy continuations) that the Prettier pass then repairs; VS Code's fixAll-vs-format ordering is VS Code-defined and NOT GUI-verified in this headless session, so with the pinned fork a format-first save could leave lazy prefixes for format:md:fix to repair. During the session the submodule working tree gained uncommitted fork edits (continuation-prefix fix in one.ts, no-split-sentence changes; lib rebuilt 23:24) that were not staged or touched here; probes against that working tree converged in both orders, but the submodule pin bump is a separate change once the fork commits. AC #2 (VS Code GUI diagnostics) remains open pending maintainer smoke: open a Markdown file with violations, confirm squiggles, save, and confirm fixes plus formatting applied.

2026-12-10 .vscode/eslint editor package (mirrors course 93ae766; lab-vms md-format pin bumped 6e855f7 -> 93ae766): devShell shellHook now symlinks the generated ESLint config (md-eslint-config package from the shared md-format module), Prettier config and node_modules into .vscode/eslint/ instead of a root node_modules symlink; .vscode/settings.json points vscode-eslint there via eslint.nodePath + eslint.options.overrideConfigFile; root eslint.config.mjs/prettier.config.mjs are thin shims re-exporting through the symlink, so the generated config carrying mdFormat.excludes is the single source for ignores (previous hand-duplicated ignore list deleted). mdFormat.excludes gains the .vscode/eslint/*.mjs symlink paths (formatters must not write through store symlinks) plus **/.scratch/** and **/.venv/** to preserve the previous editor ignore coverage; root .gitignore returns to the node_modules/ directory pattern, leaving the root free for a real install (course rationale). Tradeoff: diagnostics still require a devShell/direnv run first (unchanged from the root-symlink setup), and the symlink helper only replaces existing symlinks and warns otherwise. Validation: nix develop inside lab-vms creates the three symlinks and no root node_modules; a probe file reports sentences-per-line/one via both the .vscode config and the root shim while a .scratch probe stays ignored; nix fmt reports 0 changed; check_docs.py passes; full nix flake check on a clean copy passes including the treefmt check (in-place treefmt-check derivation evaluation is blocked by a pre-existing socket in the retained .scratch instance, untouched). AC #2 GUI smoke remains open: no real VS Code window was exercised here; CLI/devShell equivalents verified only.
<!-- SECTION:NOTES:END -->

## Comments

<!-- COMMENTS:BEGIN -->
created: 2026-12-09 19:01
---
AC #2 (VS Code GUI diagnostics) intentionally left unchecked: CLI equivalents verified, but extension-host loading in a real VS Code window was not exercised here. Maintainer: after one-time setup, open a Markdown file with violations and confirm squiggles (Output > markdownlint / ESLint) before ticking AC #2.
---
<!-- COMMENTS:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Delivered maintainer-host sentences-per-line linting in lab-vms via pinned submodule + pnpm workspace (no guest changes): VS Code-targeted configs, CLI lint/fix scripts, changed-files CI gate, check_docs submodule skip. Verified install/build/fix/CI-simulation locally; legacy docs intentionally unmigrated (full lint still reports their violations). Remaining: maintainer VS Code GUI smoke (AC #2) and first GitHub PR run.
<!-- SECTION:FINAL_SUMMARY:END -->
