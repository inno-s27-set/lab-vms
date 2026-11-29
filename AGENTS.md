# AGENTS.md

Guidance for AI coding agents in this checkout. Read the closer guide when you
work inside a submodule: `nix-config/AGENTS.md`, `unkernel/AGENTS.md`, and
`unkernel-nixos/AGENTS.md` own their trees.

## What this repository is

`gh/set` is a local umbrella repository for the Unkernel NixOS lab prototype. It
has no remote. The root tree tracks only plans, the progress handoff, and
maintainer diagnostic helpers; prototype source and its history live in the
`nix-config` submodule, and the two Unkernel checkouts are upstream inputs.

| Path | Role |
| --- | --- |
| `plan.md` | Remaining work only, with open acceptance criteria and gates |
| `progress.md` | Current state, measurements, passing evidence, reproduction recipe, historical brief |
| `handoff/` | Host-specific maintainer probes and the VS Code editor probe; not part of the student bundle |
| `nix-config/` | Lab and personal NixOS source (its own git repository) |
| `nix-config/lab/` | Student launcher, guest provisioning, Compose example, docs |
| `nix-config/lab/VALIDATION.md` | Measured evidence and unmet acceptance gates |
| `unkernel/`, `unkernel-nixos/` | Upstream runtimes; treat as read-only unless a task explicitly targets them |

`nix-config/AGENTS.md` predates the lab and is partially stale: `flake.nix`
now tracks `nixos-26.05`, has more inputs, and exports
`nixosConfigurations.lab` plus `packages.aarch64-linux.{lab,lab-root}`. Trust
`flake.nix` and `nix-config/lab/` for lab work.

Start every lab task by reading `plan.md`, the "Executive state", evidence, and
"Open work" sections of `progress.md`, and the lab maintainer README
(`nix-config/lab/maintainer/README.md`). Then inspect the code before claiming
behavior.

## Commands

Run quick source checks from `nix-config`:

```sh
# Merged NixOS module and derivation evaluation (no build, no boot)
nix-instantiate --eval --strict --json lab/maintainer/check-config.nix

# Launcher tests (need ssh-keygen and ssh on the host)
(cd lab && npm test)

# Compose file validation (needs a host Docker Compose CLI)
(cd lab/example && POSTGRES_PASSWORD=validation-only \
  ZO_ROOT_USER_EMAIL=validation@lab.invalid \
  ZO_ROOT_USER_PASSWORD=validation-only docker compose config --quiet)

# Application lockfile and mocked-database tests
(cd lab/example/app && uv lock --check && uv sync --locked &&
  uv run python -m unittest discover -s tests -v)

# Format Nix files
nix fmt
```

Without Nix daemon access, the configuration check can use a dummy store and an
independently verified copy of the pinned nixpkgs:

```sh
nix-instantiate --store dummy:// --eval --strict --json \
  lab/maintainer/check-config.nix --arg nixpkgsPath /path/to/pinned-nixpkgs
```

Build the aarch64 image or bundle from `nix-config`:

```sh
nix build --file lib/lab-build.nix bundle
```

The bundle pins NixOS 26.05 revision `2ced669bc364`. An x86_64 host needs an ARM
builder or binfmt. `handoff/lab-build-arm.sh` is a snapshot of the temporary
static-QEMU handler used before: it needs root, hard-codes host store paths,
installs a temporary handler, builds, and removes the handler on exit. Review
and recreate it rather than assuming its paths still exist; never leave a
binfmt handler behind.

Run the lab from a writable copy of the bundle, not from the store:

```sh
npm ci --offline --ignore-scripts --no-audit --no-fund
node launcher.mjs            # or: node launcher.mjs --instance PATH
```

The launcher uses host loopback ports 2222, 8080, and 5080, two guest CPUs, and
3072 MiB of guest memory. Ctrl+C once requests a clean shutdown; wait for
"Guest powered off". The next Ctrl+C forces a stop and can damage the disk.
Students connect desktop VS Code through the generated `ssh_config` alias
`unkernel-lab` and open `/home/student/lab`.

## Hard rules

- **Guest architecture.** The guest is emulated ARM64. Verify images and native
  extensions on that guest; a host x86_64 result proves nothing.
- **Pinned inputs.** The Unkernel runtime (`0.2.0-261128-df6d726` npm tarball),
  kernel/base initramfs, NixOS revision, Docker images, and Python lock are
  pinned deliberately. Change pins and their hashes together, then rerun the
  relevant checks. Do not build from `vendor/` trees.
- **Runtime adapter.** Docker Engine and embedded BuildKit require the crun
  adapter (`DOCKER_BUILDKIT_RUNC_COMMAND`). Do not remove or "simplify" it, and
  do not claim cgroup CPU/memory limits are enforced without measuring them.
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
  evidence, in `nix-config/lab/VALIDATION.md`.
- Record measurements with date, conditions, and units. Distinguish launcher
  Node RSS from total host memory, and launcher readiness from editor/service
  readiness.
- Keep the student README (`nix-config/lab/README.md`) limited to validated
  steps; pending editor, 8 GB, and Windows/macOS work stays explicitly marked
  pending in `VALIDATION.md` and `progress.md`.
- `handoff/README.md` describes the probe helpers; their paths and findings are
  host-specific. Keep the installed VS Code probe extension copy in sync after
  editing `handoff/vscode-probe/`.

## Git

- The root and `nix-config` are separate repositories. Commit source changes
  inside `nix-config`, then update the root submodule pointer and docs as a
  deliberate separate step.
- Match the existing conventional style: `docs(lab): ...`, `chore(lab): ...`,
  `feat(lab): ...`, and `chore(unkernel): bump` for pointer-only updates.
- Do not fold unexplained submodule pointer changes or unrelated personal-host
  edits into a lab checkpoint; review `git status` in both repositories first.

## Host environment notes

The command sandbox may expose a private ephemeral `/tmp` and a mostly
read-only home. Keep test artifacts, logs, instances, and GC roots under the
workspace (`.scratch/` is already ignored). Some Nix daemon operations ask the
host user for approval; if an operation is denied, report it instead of
bypassing the sandbox. Do not start replacement servers for the DSH GUI or
modify the user's profile without being asked.
