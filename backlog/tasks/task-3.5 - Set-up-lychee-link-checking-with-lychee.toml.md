---
id: TASK-3.5
title: Set up lychee link checking with lychee.toml
status: Done
assignee:
  - '@lead'
created_date: '2026-12-12 08:46'
updated_date: '2026-12-12 08:49'
labels:
  - ci
milestone: m-1
dependencies: []
references:
  - lychee.toml
  - .github/workflows/ci.yml
  - flake.nix
  - testing.md
modified_files:
  - lychee.toml
  - .github/workflows/ci.yml
  - flake.nix
  - testing.md
parent_task_id: TASK-3
priority: medium
ordinal: 33000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
tests/check_docs.py checks only relative Markdown links and anchors offline, in the CI source job; the lychee tool itself is not adopted (see the local TODO.md lychee item). Maintainer docs carry many external links that no gate currently verifies, so a dead external URL ships until someone clicks it. Probes on 2026-12-12: lychee 0.24.2 with anchor fragments passes the living docs offline and online (137 successful, 0 errors; the only timeout was a nixcademy link in the untracked TODO.md, which is skipped). Backlog notes fail online only on dated GitHub Actions artifact URLs that return 404 unauthenticated, so backlog/ is excluded rather than rewritten (dated notes are historical evidence).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 A root lychee.toml makes plain lychee runs check Markdown links and heading anchors (include_fragments anchor-only), and its exclude_path keeps .direnv and similar generated/vendored trees (.git, .scratch, .venv, node_modules, __pycache__, .ruff_cache, .vscode), backlog/, result and TODO.md out of the input set even with --hidden --no-ignore
- [x] #2 Anchors are really checked: valid duplicate-heading, code-span, punctuation and unicode anchors pass, while missing anchors, duplicate-heading overflow and missing target files fail, on synthetic cases and repo-wide
- [x] #3 The pinned lychee from the root flake nixpkgs input is available in the devShell (nix develop) and the CI source job runs lychee over the tree; external links are checked by default and --offline works for a fast local run
- [x] #4 tests/check_docs.py stays in the tree and in CI until the retirement subtask, so anchor coverage is not dropped before lychee parity is proven on a hosted run
- [x] #5 python3 tests/check_docs.py ., lychee --offline, a repo-wide online lychee run over the living docs, nix fmt and the vms flake evaluation all pass, with results recorded by date and scope
- [x] #6 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Write root lychee.toml: include_fragments anchor-only, extensions md, exclude_path for .direnv/.scratch/.git/.venv/node_modules/__pycache__/.ruff_cache/.vscode at any depth plus backlog/, result and TODO.md, exclude_all_private, detailed format, no_progress. Keep offline off by default so external links are checked; --offline remains the fast local variant. 2. Add pkgs.lychee to the root devShell (same pinned nixpkgs input) and a source-job CI step running lychee via nix develop, keeping the check_docs.py step. 3. Document the two link checks in testing.md (source-job description). 4. Validate: lychee --dump-inputs with --hidden --no-ignore leaks no excluded paths, offline and online repo runs pass, synthetic anchor cases match the recorded expectations, check_docs.py passes, nix fmt clean, vms flake eval passes. 5. Record dated notes with decisions, rejected alternatives (retiring check_docs.py now, offline-only config, excluding backlog via URL regex, accepting 403/timeouts globally, caching) and evidence; commit locally, no push.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-12 Moscow: lychee adopted alongside check_docs.py (TASK-3.5). Root lychee.toml (lychee 0.24.2 from the root flake pinned nixpkgs) sets format=detailed, no_progress=true, include_fragments=anchor-only, extensions=[md], offline=false explicitly, exclude_all_private=true, and exclude_path for .direnv/.git/.scratch/.venv/node_modules/__pycache__/.ruff_cache/.vscode at any depth plus backlog/, result/ and TODO.md. The devShell gains pkgs.lychee. The CI source job gains a Check links with lychee step (nix develop --no-write-lock-file path:. --command lychee ., GITHUB_TOKEN from github.token only to raise the GitHub API rate limit for github.com links; workflow permissions stay contents:read). The check_docs.py step is retained. testing.md (Qualify the GitHub Actions runners) documents both checks and the local commands.

Decisions and tradeoffs. (1) Anchors: include_fragments=anchor-only is required; without it fragments are not checked at all (probe: bad anchors pass by default and fail with anchor-only). Synthetic comparison with check_docs.py: lychee matches GitHub heading slugs where check_docs.py deviates: underscore headings (check_docs strips _), punctuation spacing (check_docs collapses whitespace runs, so the single-hyphen form passes there while GitHub uses the double-hyphen form lychee expects), and percent-encoded unicode anchors (check_docs compares the raw encoded string). Recorded deviations in the other direction: lychee fragment matching is case-lenient (#Top-Heading and #TOP-HEADING pass lychee but fail check_docs.py and GitHub), and lychee ignores links inside code fences by default (include_verbatim=false) where the check_docs regex scans them. Lychee also catches reference-style links and autolinks that check_docs.py misses. Both checkers pass the current corpus repo-wide, so no existing link depends on either deviation. (2) Exclusions: exclude_path matches input paths at any depth and holds even with --hidden --no-ignore (dump-inputs probe leaves only living docs); it stops scanning files under those paths, not link targets pointing into them (a link to an existing .direnv file still resolves). backlog/ is excluded by path, not by URL regex for artifact links: the 2026-12-12 online probe of backlog/ (47 links, 41 unique) failed only on 3 dated GitHub Actions artifact URLs returning 404 unauthenticated, dated notes must not be rewritten to chase link rot (AGENTS.md evidence discipline), and future notes will keep adding auth-only URLs. TODO.md is excluded at maintainer direction: it is untracked local scratch, absent from CI checkouts, and its nixcademy link timed out repeatedly on 2026-12-12 (curl HEAD and GET both timed out at 30s connection timeout; lychee requests time out at 20s with retries). fixtures/ is deliberately NOT excluded wholesale: the only tracked fixture Markdown is the lab README (1 link, passes online) and its generated .venv/.scratch trees are covered by the any-depth patterns; excluding fixtures/ would drop that student-facing link with no observed failure (its mdFormat exclusion is a formatting concern, kept separate). (3) Online by default: the living-docs probe passed with strict default accept codes, so no 403/429 acceptance and no URL excludes were needed beyond lychee built-in example-domain excludes; exclude_all_private keeps localhost/lab URLs for students out of CI fetching. Rejected: offline=true in lychee.toml (lychee would become a slower check_docs clone and external links, the adoption motive, would never be verified; --offline remains the documented fast local variant); accepting 403/429 or accept_timeouts globally (no observed need on the probe date; masks real rot; revisit only on a recorded hosted failure naming the host); cache=true (CI runners are ephemeral and a local cache can mask fresh rot inside max_cache_age; revisit if online runs become slow); lychee default extensions md+html+txt+css+xml (tracked documentation is Markdown only, restricting keeps input parity with check_docs.py). (4) Staged retirement: removing check_docs.py in this change was rejected because the parity deviations above are only locally proven and hosted lychee behaviour (runner network, GitHub rate limits) is unproven until a pushed run; TASK-3.6 tracks retirement gated on a green hosted source run. (5) CI via nix develop rather than nix shell --inputs-from: it exercises the exact devShell maintainers use and guarantees the same binary; the shell env cost is mostly already paid by the treefmt check step in the same job store.

Validation on this tree, 2026-12-12 Europe/Moscow, x86_64 host, lychee 0.24.2: lychee --dump-inputs . and the same with --hidden --no-ignore list identical 10 files (AGENTS.md, README.md, testing.md, fixtures/lab-observability/README.md, and 6 vms Markdown files) with no excluded path leaking; lychee --offline . passes (135 total, 126 successful, 9 excluded external, 0 errors); plain lychee . online passes (135 successful, 0 errors, 0 timeouts); the exact CI command nix develop --no-write-lock-file path:. --command lychee . passes with the same counts and nix develop --command lychee --version prints lychee 0.24.2; python3 tests/check_docs.py . passes; nix fmt reports 0 changed; nix build --no-link --no-write-lock-file .#checks.x86_64-linux.treefmt passes; nix flake check --no-build --all-systems --no-write-lock-file path:./vms passes; Ruby YAML parse plus structural assertions on .github/workflows/ci.yml pass (lychee step present with the pinned command and token env, check_docs step retained); actionlint 1.7.12 from the pinned nixpkgs reports only the two pre-existing SC2016 infos in the untouched build script and no new findings. Synthetic probe with the final config: valid anchors (code-span heading, punctuation double-hyphen, duplicate headings #same and #same-1, self anchor, directory link) pass 8/8 offline under --hidden --no-ignore while .direnv/backlog/TODO.md inputs stay excluded; missing anchor, duplicate overflow (#same-2) and missing target file fail with exit 2 and per-file fragment errors. NOT run: no hosted CI run (push or release needs new authorization), so hosted network and rate-limit behaviour remains pending under TASK-3.6; the untracked TODO.md was left untouched for the maintainer to close its lychee checkbox. Session note: backlog and nix commands in this sandbox needed TMPDIR/XDG_CACHE_HOME under .scratch/ because home and the default tempdir were read-only; all counts above are from the workspace tree itself.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Added root lychee.toml (lychee 0.24.2 from the pinned nixpkgs input) checking Markdown links plus heading anchors (include_fragments=anchor-only) and external links by default, with exclude_path keeping .direnv/.git/.scratch/.venv/node_modules/__pycache__/.ruff_cache/.vscode at any depth, backlog/, result/ and TODO.md out of the scanned inputs even under --hidden --no-ignore. Added pkgs.lychee to the root devShell and a Check links with lychee step (nix develop --command lychee .) to the CI source job, retaining tests/check_docs.py until TASK-3.6 retires it after a green hosted run; testing.md documents both checks. Verified locally 2026-12-12: offline and online lychee runs pass (135 links, 61 unique, 0 errors), dump-inputs leaks no excluded paths, synthetic anchor cases pass/fail as expected, check_docs.py, nix fmt, treefmt check build, vms flake check and CI YAML/actionlint (only pre-existing SC2016 infos) all pass. Follow-up: hosted source-job proof is pending a pushed run (not authorized here) and gates TASK-3.6; recorded deviations are lychee fragment case-leniency and code-fence links being unchecked, versus check_docs.py slug bugs lychee fixes.
<!-- SECTION:FINAL_SUMMARY:END -->
