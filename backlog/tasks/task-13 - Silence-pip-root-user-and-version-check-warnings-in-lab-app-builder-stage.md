---
id: TASK-13
title: Silence pip root-user and version-check warnings in lab app builder stage
status: Done
assignee:
  - '@lead'
created_date: '2026-12-10 12:05'
updated_date: '2026-12-10 12:06'
labels:
  - ci
  - docker
milestone: m-1
dependencies: []
references:
  - >-
    https://github.com/inno-s27-set/lab-vms/actions/runs/48534643908/job/149111199470
modified_files:
  - fixtures/lab-observability/app/Dockerfile
type: chore
ordinal: 23000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The CI build of the observability lab app prints a pip warning about running as root, plus a pip release notice, while installing the pinned uv in the builder stage. The noise obscures real failures in CI logs and invites confusion about whether the shipped runtime runs pip as root. Investigate relevance against the multi-stage Dockerfile, then silence the warnings at the source while preserving the single-source uv version pin shared with the dev shell.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The builder-stage pip install in fixtures/lab-observability/app/Dockerfile suppresses the root-user warning and the pip release notice, with the intentional disposable-root rationale recorded in a comment
- [x] #2 The uv version installed in the builder still comes from tool.uv.required-version in app/pyproject.toml (==0.13.10), and the runtime stage still copies only /opt/venv from the builder and runs as the app user
- [x] #3 An uncached docker build of fixtures/lab-observability/app succeeds, installs uv 0.13.10, and its log contains neither the root-user warning nor the pip release notice
- [x] #4 nix fmt at the repository root is clean and docker compose config --quiet passes for fixtures/lab-observability
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Inspect the multi-stage Dockerfile and confirm which stage pip runs in, what ships to runtime, and which user the runtime runs as. 2. Add pip --root-user-action=ignore and --disable-pip-version-check to the builder-stage uv install, preserving the dynamic required-version read from pyproject.toml, with a comment recording the disposable-root rationale. 3. Verify with nix fmt, docker compose config, and an uncached docker build whose log is checked for uv 0.13.10 and absence of both notices. 4. Check acceptance criteria with that evidence, write the final summary, and mark Done.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-10 (Europe/Moscow): Investigated CI run 48534643908 job 149111199470. The warning is not relevant to the shipped runtime: pip runs only in the builder stage (no USER set, disposable layer in the digest-pinned python:3.13.9-slim-bookworm base) to install pinned uv for uv sync; the runtime stage starts fresh from base, copies only /opt/venv and main.py from the builder, and runs as USER app. The pip release notice is likewise cosmetic against a digest-pinned base. Fix in fixtures/lab-observability/app/Dockerfile: added --root-user-action=ignore and --disable-pip-version-check to the builder-stage pip install, plus a comment recording the disposable-root rationale. Kept the dynamic required-version read from app/pyproject.toml (==0.13.10, asserted by fixtures/lab-observability/flake.nix against nixpkgs pkgs.uv) instead of switching to COPY --from ghcr.io/astral-sh/uv, which would hard-code a second copy of the version in the Dockerfile and reintroduce drift risk. Verification: nix fmt at repo root reported 0 changed files; docker compose config --quiet passed with validation-only env; uncached docker build of fixtures/lab-observability/app succeeded (log in .scratch/docker-build-pip-warning.log), showing Successfully installed uv-0.13.10 with no root-user warning and no pip release notice. Full GitHub Actions workflow was not re-run; the next CI run is the confirmation. Change left in the working tree, uncommitted.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Silenced both pip notices in the observability lab app builder stage: the uv install in fixtures/lab-observability/app/Dockerfile now passes --root-user-action=ignore and --disable-pip-version-check, with a comment recording that builder-stage root is intentional and disposable (only /opt/venv reaches the runtime stage, which runs as app). The warning was never relevant to the shipped runtime; it only added noise to CI logs. The single-source uv pin is unchanged: the builder still reads tool.uv.required-version (==0.13.10) from app/pyproject.toml, as asserted by the fixture flake against nixpkgs. Verified 2026-12-10 (Europe/Moscow): nix fmt clean (0 changed, re-run after the Backlog edits), docker compose config --quiet passed, and an uncached docker build of the app succeeded installing uv-0.13.10 with neither notice in the log. Full GitHub Actions re-run not performed; next CI run confirms. Left uncommitted in the working tree.
<!-- SECTION:FINAL_SUMMARY:END -->
