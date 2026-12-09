---
id: TASK-2
title: 'Add root flake with treefmt-nix formatting (ESLint, Prettier, Ruff, nixfmt)'
status: Done
assignee:
  - '@lead'
created_date: '2026-12-09 21:40'
updated_date: '2026-12-09 22:04'
labels:
  - tooling
  - formatting
dependencies: []
ordinal: 3000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Maintainers currently run separate host-pnpm (ESLint sentences-per-line + Prettier) and ad-hoc nixfmt/ruff steps with no single entry point, and no Python/shell/Nix formatter is configured at the repo root (root has no flake; the only flake is vms/flake.nix for VM images). Add a root flake using flake-parts + treefmt-nix so `nix fmt` at the repo root runs ESLint fix, Prettier, Ruff format, nixfmt and formatters for other in-scope file types together, preserving the established Markdown pipeline order (ESLint --fix, then Prettier, then ESLint check) and the existing scope exclusions (fixtures/, backlog/, TODO.md, tools/sentences-per-line submodule, tests/editor-probe/, vms/unkernel/launcher/, .scratch/). ESLint/Prettier pinned versions come from the root pnpm workspace (sentences-per-line is a local fork), so the tree enforces the same md pipeline as pnpm run format:md:fix. Scope is maintainer-host tooling only; the VM flake (vms/) and shipped guest code are unchanged in behavior.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 `nix fmt` from the repo root formats Markdown (ESLint --fix then Prettier then ESLint check), Nix (nixfmt), Python (ruff format), shell (shfmt) and other Prettier/TOML types in one run, in an order that preserves the sentences-per-line + Prettier convergence
- [x] #2 Formatter scope matches .prettierignore/eslint.config.mjs: fixtures/, backlog/, TODO.md, tools/sentences-per-line/, tests/editor-probe/, vms/unkernel/launcher/ and .scratch/ are not rewritten
- [x] #3 Missing node_modules (fresh clone) fails with a clear instruction to run pnpm install + build:md-tools instead of a stack trace
- [x] #4 Root flake evaluates and checks on x86_64-linux and aarch64-linux (nix flake check path:.); vms flake check --no-build still passes; python3 tests/check_docs.py . passes
- [x] #5 Living docs (AGENTS.md, README.md/testing.md as applicable) describe nix fmt instead of only the pnpm pipeline, with pnpm scripts kept working
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Research treefmt-nix program modules (nixfmt, ruff-format, prettier, shfmt, taplo) and treefmt ordering/excludes semantics; measure current drift with nixpkgs nixfmt/ruff/shfmt/prettier vs pinned pnpm tools.
2. Create root flake.nix with flake-parts (systems x86_64-linux, aarch64-linux) importing treefmt-nix.flakeModule; inputs nixpkgs pinned to same nixos-26.11 rev as vms/flake.lock, treefmt-nix and flake-parts following nixpkgs where applicable.
3. Configure treefmt: projectRootFile="flake.nix"; global excludes for .scratch/, fixtures/, backlog/, TODO.md, tools/sentences-per-line/, tests/editor-probe/, vms/unkernel/launcher/ (mirroring .prettierignore + eslint ignores); custom ESLint formatters wrapping the pinned pnpm-workspace eslint in ./node_modules (ESLint --fix before Prettier, ESLint check after), programs.nixfmt, programs.ruff-format, programs.prettier, programs.shfmt (indent 2 to match existing shell style), programs.taplo.
4. Generate root flake.lock; run nix fmt from root; review the full diff (token audit for Markdown, syntax checks for Python/shell); iterate until a second run is a no-op.
5. Verify: nix flake check at root (formatting check), vms flake check --no-build --all-systems still passes, python3 tests/check_docs.py, node --check on probe/launcher scripts if touched, pnpm pipeline still passes.
6. Update living docs (AGENTS.md formatting paragraph, README.md/testing.md where the pnpm-only pipeline is described) to document nix fmt; keep package.json scripts working for CI/editor-on-save.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Implemented in working tree 2026-12-10 (staged, uncommitted, awaiting maintainer review): root flake.nix + flake.lock (flake-parts + treefmt-nix; nixpkgs locked to the same rev as vms/flake.lock, 3fa8acb; flake-parts 63bf28d; treefmt-nix a6b1779). treefmt config: nixfmt, ruff-format, shfmt (indent 2, no simplify), taplo, plus two custom formatters wrapping the pinned pnpm-workspace tools via a writeShellScriptBin helper (nixpkgs nodejs_24 on PATH, executes node_modules/.bin shims): markdown = ESLint --fix then Prettier then ESLint --max-warnings 0 in one formatter (order independent of treefmt ordering, mirrors format:md:fix), prettier = pinned Prettier for non-Markdown types. Global excludes mirror .prettierignore/eslint ignores. treefmt flakeCheck disabled (flakeCheck=false): the sandbox check has no node_modules and cannot run the fork ESLint pipeline. Ruff check deliberately excluded: 15 pre-existing lint findings (I001 x7, EXE001 x4, PLW1510 x2, ISC004, UP017) would make nix fmt a lint gate and silently rewrite imports. Lock generated with rev-pinned URLs then URLs restored to branch/plain form because api.github.com was rate-limited (403); resulting lock verified with flake metadata --no-write-lock-file and flake lock (no changes).
Verification: nix fmt run 1 changed 17 files (2 nix, 9 py, 6 sh) plus pre-existing ruff-formatted tools/memory_sample.py left by a reset of commit 780e9f3 during the session (AST-identical, included); run 2 reported 0 changed; final run after AGENTS.md edit 0 changed. Exclude probes (dirty files planted in backlog/, fixtures/, tests/editor-probe/, vms/unkernel/launcher/, .scratch/) byte-identical after fmt (md5). In-scope probe tests/probe-format.md formatted correctly from a subdirectory via nix fmt -- probe-format.md (sentence split + join). Missing node_modules fails with corepack pnpm install/build:md-tools instructions (demonstrated, then restored). Python: AST dumps identical old vs new for all 10 changed .py files. Shell: bash -n passes all 6; diffs whitespace-only (indent 4-to-2 in guest-smoke/guest-rebuild, redirect spacing). Nix diffs whitespace-only in the 2 known-unformatted files. Gates: root nix flake check --no-build --all-systems passes (formatter + devShell both arches; devShell smoke: treefmt 2.6.0, node v24.22.3); vms flake check --no-build --all-systems passes; python3 tests/check_docs.py . passes; pnpm lint:md and format:md:check pass. Drift pre-check (nixpkgs tools from vms pin): nixfmt dirty only build-image.nix + configuration.nix; ruff format 9/11 py; shfmt -i 2 all 6 sh; nixpkgs prettier 3.10-vs-3.9 check clean but pinned pnpm prettier used anyway for parity.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Root flake with flake-parts + treefmt-nix: `nix fmt` now runs ESLint (pinned pnpm fork, fix+check), Prettier (pinned), nixfmt, Ruff format, shfmt and Taplo in one pass with .prettierignore-equivalent scope. First run reformatted 17 files (2 Nix, 9 Python, 6 shell; whitespace/format-only, AST/syntax audited); second run is a no-op. Verified on both linux arches plus vms flake check, check_docs and pnpm gates. Left staged/uncommitted for maintainer review; follow-ups if wanted: enable ruff-check after settling the 15 lint findings, and consider a CI host step running nix fmt + git diff --exit-code (the sandbox treefmt check cannot run the pnpm-fork pipeline, flakeCheck=false).
<!-- SECTION:FINAL_SUMMARY:END -->
