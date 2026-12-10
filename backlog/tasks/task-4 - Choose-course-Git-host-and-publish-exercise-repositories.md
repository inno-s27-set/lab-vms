---
id: TASK-4
title: Choose course Git host and publish exercise repositories
status: To Do
assignee: []
created_date: '2026-12-09 22:33'
updated_date: '2026-12-10 12:12'
labels:
  - exercises
milestone: m-1
dependencies: []
references:
  - fixtures/lab-observability/README.md
ordinal: 2000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Students clone exercises from course Git URLs inside the guest; the URL and student-account access are still pending (see implementation notes). Publishing requires separate authorization, so this task must not publish before that is given.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Course Git host is chosen and publishing is authorized
- [ ] #2 Each exercise repository is published once on that host
- [ ] #3 Git URLs are provided in the validated student instructions
- [ ] #4 Student accounts can clone each exercise from inside each VM target (local QEMU x86-64, Apple Silicon ARM64 and department VM)
- [ ] #5 Dated implementation notes explain the main decisions and tradeoffs (including alternatives rejected and why) and the validation evidence behind them; anything not run is recorded explicitly, not inferred
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated evidence (added 2026-12-10 by TASK-11): dated entries moved from the retired VALIDATION.md/progress.md logs. Wording is preserved verbatim apart from link targets (surviving files relinked; links to retired files reduced to plain text or a TASK reference). Each heading names the acceptance criteria the entry supports; 'partial' entries do not by themselves satisfy a criterion.

### Migrated evidence: Observability toolchain on 2026-12-03 Moscow — supports context for AC #4; partial — local fixture run on this host; course Git URL pending

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

A fresh x86-64 KVM clone of the trial image booted with four vCPUs, 4096 MiB RAM, its own NoCloud seed and a dedicated overlay.
The guest used the temporary IPv4 DNS relay to reach the package and image registries.
From a standalone Git clone, `nix develop` provided Python 3.13.18 and uv 0.9.13.
Setup ran twice, `uv lock --check` passed, and all four app unit tests passed.
Rootless Docker built the app image and its `uv --version` reported 0.9.13. `docker compose up --build -d --wait` brought all four services to healthy.
Compose stopped before guest shutdown, and `qemu-img check` passed on the overlay.

On the x86-64 Linux host, a source-only rebuild reused seven filesystem layers and the cached `uv sync` step.
Guest logs are in `.scratch/observability-toolchain.BxMwHa/`.

A second fresh clone tested the `0.13.*` series from `pyproject.toml` under the same conditions.
The dev shell used nixpkgs uv 0.13.10.
Setup ran twice, the lock check passed, and all four app unit tests passed.
Rootless Docker installed uv 0.13.12 and built the app with the locked dependencies.
All four Compose services reached healthy.
Compose stopped before guest shutdown, and `qemu-img check` passed on the overlay.
On the host, both patch releases passed `uv lock --check`, and a source-only rebuild again reused seven filesystem layers and the cached `uv sync` step.
Guest logs are in `.scratch/observability-toolchain.yRBoVx/`.

### Migrated evidence: Uv builder and non-root runtime 2026-12-07 (progress.md) — supports context for AC #4; guest run on course targets still needed at the time

Source: `progress.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

On 2026-12-07 Moscow, the observability app switched to a uv builder and a non-root runtime.
The venv stays at `/opt/venv` so the Compose source mount at `/app` can support live reload.
On x86-64 Linux, Docker built the image with uv 0.13.13.
The runtime imported the native dependencies as a non-root user without uv installed, and a source-only rebuild reused the dependency layer.
The lock check and four app tests passed in the exercise dev shell.
An isolated host Compose run passed HTTP health checks, reloaded an edit to `main.py`, and saved and read a PostgreSQL record through Caddy.
OpenObserve accepted the app's event.
The app log is in `.scratch/observability-multistage.agmPYi/app.log`.
The new image still needs a guest run on the course targets.
[App Dockerfile](../../fixtures/lab-observability/app/Dockerfile)

### Migrated evidence: Exact uv pin ==0.13.10, 2026-12-08 (progress.md) — supports context for AC #4; predates no guest re-run; earlier guest runs were not repeated

Source: `progress.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

On 2026-12-08 Moscow, the fixture pinned `required-version` to `==0.13.10`, the locked nixpkgs uv.
The shell assertion evaluated, shell uv 0.13.10 passed `uv lock --check` and the four app tests, and a local Docker image build installed uv 0.13.10 and ran the locked sync.
The QEMU and Unkernel guest runs above predate the pin and were not repeated.

### Migrated evidence: Fixture uv pin assertion (progress.md synthesis) — supports context for AC #4

Source: `progress.md` digest sentence preserved during the 2026-12-10 migration (TASK-11).

The fixture flake fails evaluation if the pyproject uv pin and the locked nixpkgs uv differ (progress.md synthesis of the 2026-12-05 pinning).
<!-- SECTION:NOTES:END -->
