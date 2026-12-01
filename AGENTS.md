# AGENTS.md

Guidance for AI coding agents in this checkout. Read the closer guide when you
work inside a submodule: `nix-config/AGENTS.md`, `unkernel/AGENTS.md`, and
`unkernel-nixos/AGENTS.md` own their trees.

## Active lab workflow

Use `classroom-vm/` and QEMU/KVM for local guest tests. The active guest is the
x86-64 classroom QCOW2 image. Read [plan.md](plan.md), the executive state and
open work in [progress.md](progress.md), and the [classroom maintainer
instructions](classroom-vm/README.md) before working on it. Inspect the relevant
source before claiming behavior.

Roomette (formerly Go Unkernel) and Unkernel work is postponed until the user
explicitly resumes it. Do not build or run either runtime, launch
`lab/launcher.mjs`, or restart a retained Unkernel instance. Preserve their
source, pins, disks and GC roots.
The older runbooks document prior tests. The classroom VM uses the shared
Compose exercise in `lab/example/` and its own nixpkgs pin in `classroom-vm/`.

## What this repository is

`gh/set` is a local umbrella repository for NixOS lab prototypes. It has no
remote. The root tree owns the lab source, plans, handoffs and maintainer
diagnostic helpers. `nix-config` holds personal NixOS configuration.

| Path | Role |
| --- | --- |
| `plan.md` | Remaining work only, with open acceptance criteria and gates |
| `progress.md` | Current state, measurements, passing evidence, reproduction recipe, historical brief |
| `handoff.md` | Current QEMU continuation and archived Unkernel procedures |
| `handoff/` | Host-specific maintainer probes and the VS Code editor probe; not part of the student bundle |
| `nix-config/` | Personal NixOS source (its own git repository) |
| `classroom-vm/` | Active QEMU/KVM image, provisioning, instructions and validation |
| `lab/` | Shared Compose exercise, plus the paused laptop bundle and its nixpkgs pin |
| `lab/VALIDATION.md` | Laptop prototype evidence and deferred acceptance gates |
| `roomette/`, `unkernel/`, `unkernel-nixos/` | Preserved runtime checkouts for the paused prototypes |

## Commands

Run quick source checks from the umbrella repository:

```sh
# Parse the classroom build
nix-instantiate --parse classroom-vm/default.nix

# Render the classroom Compose workload (needs a host Docker Compose CLI)
(cd lab/example && POSTGRES_PASSWORD=validation-only \
  ZO_ROOT_USER_EMAIL=validation@lab.invalid \
  ZO_ROOT_USER_PASSWORD=validation-only docker compose \
  -f compose.yaml -f ../../classroom-vm/compose.override.yaml config --quiet)

# Application lockfile and mocked-database tests
(cd lab/example/app && uv lock --check && uv sync --locked &&
  uv run python -m unittest discover -s tests -v)
```

Use the [classroom build and QEMU instructions](classroom-vm/README.md) and
[validation handoff](classroom-vm/VALIDATION.md) to build the image and boot
separate test clones. Each clone uses its own QCOW2 overlay and NoCloud seed.
Forward SSH on host loopback and open `/home/student/lab` through desktop
VS Code Remote-SSH.

## Hard rules

- **Guest architecture.** Verify images and native extensions inside the x86-64
  classroom guest. Historical ARM64 Unkernel evidence applies to that prototype.
- **Pinned inputs.** The NixOS revision, Docker images and Python lock are
  pinned deliberately. Change pins and their hashes together, then rerun the
  relevant checks. Preserve the paused Go Unkernel and kernel/base initramfs
  pins. Do not build from `vendor/` trees.
- **Container runtime.** Test the classroom guest's rootless Docker. Preserve
  the paused Unkernel lab's crun adapter (`DOCKER_BUILDKIT_RUNC_COMMAND`), which
  its Docker Engine and embedded BuildKit require. Verify resource-limit
  enforcement before claiming it.
- **Data safety.** Instance directories are persistent user data: never delete,
  reset, reformat, or start one concurrently in two guests. `.scratch/` holds
  the retained integration instance and a GC root protecting the built bundle;
  keep both until the task explicitly permits cleanup, and protect the bundle
  before any garbage collection. Do not attach an experimental guest to an
  existing student disk. Never run `git clean -x` in either repository: it
  deletes `.scratch/` along with ignored lab assets.
- **No generated artifacts in git.** `lab/.gitignore` excludes `assets/`,
  `instances/`, `node_modules/`, and logs; the root `.gitignore` excludes
  `.scratch/`. The maintainer probe edits the project and writes a marker, so
  use a dedicated test instance only.
- **Secrets.** Never print, commit, or share `instance.json`, `id_ed25519`,
  generated `.env` files, or decrypted sops values. Instance credentials are
  generated per instance; personal secrets remain sops-encrypted. Pre-commit
  `detect-secrets` is currently disabled in `nix-config`, so be deliberate
  about what you stage.
- **Evidence discipline.** An SSH command alone is not editor validation.
  A probe report that is started or stage-only is not a pass; require
  `passed: true` with each asserted observation. Linux results do not establish
  Windows/macOS support or 8 GB laptop usability. Record unavailable tests
  explicitly instead of inferring success, and investigate failed systemd
  units rather than suppressing them.
- **Authorization.** Local edits, builds, tests, and local checkpoint commits
  are allowed. Never push, publish, release the bundle, or declare the student
  bundle accepted without new authorization. Ask before destructive actions
  against retained data or before changing the agreed workload/runtime.

## Evidence and documentation

- Keep `plan.md` forward-looking: when work lands, remove it from the remaining
  list and record the outcome in `progress.md` and, when it is acceptance
  evidence, in `classroom-vm/VALIDATION.md`.
- Record measurements with date, conditions, and units. Distinguish launcher
  Node RSS from total host memory, and launcher readiness from editor/service
  readiness.
- Keep the student README (`lab/README.md`) limited to validated
  steps; pending editor, 8 GB, and Windows/macOS work stays explicitly marked
  pending in `VALIDATION.md` and `progress.md`.
- `handoff/README.md` describes the probe helpers; their paths and findings are
  host-specific. Keep the installed VS Code probe extension copy in sync after
  editing `handoff/vscode-probe/`.

## Git

- Lab source changes belong to the root repository. The root and `nix-config`
  are separate repositories; commit any personal-config cleanup there before
  deliberately updating its root submodule pointer. Do not put lab source back
  into the personal repository.
- Match the existing conventional style: `docs(lab): ...`, `chore(lab): ...`,
  `feat(lab): ...`, and `chore(unkernel): bump` for pointer-only updates.
- Write a detailed commit body that explains what changed, why it changed, and
  the reasoning behind significant decisions. Include relevant tradeoffs and
  validation results.
- End each Codex-assisted commit message with the `Harness` and `Model` trailers.
  Use the model and reasoning effort from the active session for `Model`.

  ```text
  Harness: Codex
  Model: gpt-6.2-sol-high
  ```

- Do not fold unexplained submodule pointer changes or unrelated personal-host
  edits into a lab checkpoint; review `git status` in both repositories first.

## Host environment notes

The command sandbox may expose a private ephemeral `/tmp` and a mostly
read-only home. Keep test artifacts, logs, instances, and GC roots under the
workspace (`.scratch/` is already ignored). Some Nix daemon operations ask the
host user for approval; if an operation is denied, report it instead of
bypassing the sandbox. Do not start replacement servers for the DSH GUI or
modify the user's profile without being asked.
