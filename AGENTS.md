# AGENTS.md

Guidance for AI coding agents in this checkout. Read the closer guide when you
work inside a submodule: `nix-config/AGENTS.md`, `unkernel/AGENTS.md`, and
`unkernel-nixos/AGENTS.md` own their trees.

## What this repository is

`gh/set` is a local umbrella repository for the Unkernel NixOS lab prototype. It
has no remote. The root tree owns the lab source, plans, progress handoff and maintainer
diagnostic helpers. `nix-config` holds personal NixOS configuration; the
Unkernel checkouts are upstream inputs.

| Path | Role |
| --- | --- |
| `plan.md` | Remaining work only, with open acceptance criteria and gates |
| `progress.md` | Current state, measurements, passing evidence, reproduction recipe, historical brief |
| `handoff/` | Host-specific maintainer probes and the VS Code editor probe; not part of the student bundle |
| `nix-config/` | Personal NixOS source (its own git repository) |
| `lab/` | Student launcher, guest provisioning, Compose example, docs |
| `lab/VALIDATION.md` | Measured evidence and unmet acceptance gates |
| `unkernel/`, `unkernel-nixos/` | Upstream runtimes; treat as read-only unless a task explicitly targets them |

The standalone lab build is `lab/default.nix`; its NixOS and bundle modules
live under `lab/nix/`. It does not import the personal flake or browser
emulator. `go-unkernel/` is the pinned native runtime input.

Start every lab task by reading `plan.md`, the "Executive state", evidence, and
"Open work" sections of `progress.md`, and the lab maintainer README
(`lab/maintainer/README.md`). Then inspect the code before claiming
behavior.

## Commands

Run quick source checks from the umbrella repository:

```sh
# Merged NixOS module and derivation evaluation (no build, no boot)
nix-instantiate --eval --strict --json lab/maintainer/check-config.nix --arg nixpkgsPath null

# Launcher tests (need ssh-keygen and ssh on the host)
(cd lab && npm test)

# Compose file validation (needs a host Docker Compose CLI)
(cd lab/example && POSTGRES_PASSWORD=validation-only \
  ZO_ROOT_USER_EMAIL=validation@lab.invalid \
  ZO_ROOT_USER_PASSWORD=validation-only docker compose config --quiet)

# Application lockfile and mocked-database tests
(cd lab/example/app && uv lock --check && uv sync --locked &&
  uv run python -m unittest discover -s tests -v)

# Parse the standalone build
nix-instantiate --parse lab/default.nix
```

Without Nix daemon access, the configuration check can use a dummy store and an
independently verified copy of the pinned nixpkgs:

```sh
nix-instantiate --store dummy:// --eval --strict --json \
  lab/maintainer/check-config.nix --arg nixpkgsPath /path/to/pinned-nixpkgs
```

Build the aarch64 image/source bundle from the umbrella repository:

```sh
nix build --file lab/default.nix bundle
```

The bundle pins NixOS 26.05 revision `2ced669bc364`. An x86_64 host needs an ARM
builder or binfmt. `handoff/lab-build-arm.sh` is a snapshot of the temporary
static-QEMU handler used before: it needs root, hard-codes host store paths,
installs a temporary handler, builds, and removes the handler on exit. Review
and recreate it rather than assuming its paths still exist; never leave a
binfmt handler behind.

Prepare the native Go executable in a writable bundle copy using
`node maintainer/prepare.mjs --runtime-source /path/to/go-unkernel`. Go 1.26+
and Git are maintainer prerequisites. Run the prepared bundle:

```sh
node launcher.mjs            # optional: --instance PATH --cpus COUNT
```

The launcher uses host loopback ports 2222, 8080, and 5080 and allocates
3072 MiB of guest memory. It defaults to one guest CPU. Ctrl+C once requests a
clean shutdown. Wait for "Guest powered off". The next Ctrl+C forces a stop
and can damage the disk.
Students connect desktop VS Code through the generated `ssh_config` alias
`unkernel-lab` and open `/home/student/lab`.

## Hard rules

- **Guest architecture.** The guest is emulated ARM64. Verify images and native
  extensions on that guest; a host x86_64 result proves nothing.
- **Pinned inputs.** Go Unkernel (`0656b85360b100c99e4052d833d17883c41d1ae7`),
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
  evidence, in `lab/VALIDATION.md`.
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
