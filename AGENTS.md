# AGENTS.md

Guidance for AI coding agents in this checkout. Read the closer guide when you
work inside a submodule: `nix-config/AGENTS.md`, `unkernel/AGENTS.md`, and
`unkernel-nixos/AGENTS.md` own their trees.

## Active lab workflow

The course targets local x86-64 QEMU/KVM, local ARM64 Node Unkernel, and
department-provided VMs. Assume at least four host CPU threads and configure
four vCPUs per guest. Read [plan.md](plan.md), the executive
state and open work in [progress.md](progress.md), and the relevant maintainer
instructions before working on a target. Inspect the source before claiming
behavior.

Use [classroom-vm/](classroom-vm/README.md) for QEMU/KVM. The classroom image
uses the shared profile in `course-vm/` and its own nixpkgs pin. Use dedicated
test disks for the [four-vCPU Node Unkernel trial](lab/VALIDATION.md).
Roomette (formerly Go Unkernel) and its `lab/launcher.mjs` workflow remain
archived. Preserve all historical runtime pins, disks and GC roots.
Exercises arrive through student Git clones.

## What this repository is

`gh/set` is a local umbrella repository for NixOS lab prototypes. It has no
remote. The root tree owns the lab source, plans, handoffs and maintainer
diagnostic helpers. `nix-config` holds personal NixOS configuration.

| Path | Role |
| --- | --- |
| `plan.md` | Remaining work only, with open acceptance criteria and gates |
| `progress.md` | Current state, measurements, passing evidence, reproduction recipe, historical brief |
| `handoff.md` | Current QEMU and four-vCPU Node Unkernel continuation and historical procedures |
| `handoff/` | Host-specific maintainer probes and the VS Code editor probe; not part of the student bundle |
| `nix-config/` | Personal NixOS source (its own git repository) |
| `classroom-vm/` | Active QEMU/KVM image, provisioning, instructions and validation |
| `course-vm/` | Shared NixOS student profile for the classroom and managed VMs |
| `exercises/` | Standalone exercise source, one directory per Git repository |
| `lab/` | Laptop prototype, bundled exercise and nixpkgs pin |
| `lab/VALIDATION.md` | Current Node Unkernel trial and historical laptop evidence |
| `roomette/`, `unkernel/`, `unkernel-nixos/` | Preserved runtime checkouts |

## Commands

Run quick source checks from the umbrella repository:

```sh
# Parse the classroom build
nix-instantiate --parse classroom-vm/default.nix

# Render the classroom Compose workload (needs a host Docker Compose CLI)
(cd exercises/observability && POSTGRES_PASSWORD=validation-only \
  ZO_ROOT_USER_EMAIL=validation@lab.invalid \
  ZO_ROOT_USER_PASSWORD=validation-only docker compose config --quiet)

# Application lockfile and mocked-database tests
(cd exercises/observability/app && uv lock --check && uv sync --locked &&
  uv run python -m unittest discover -s tests -v)
```

Use the [classroom build and QEMU instructions](classroom-vm/README.md) and
[validation handoff](classroom-vm/VALIDATION.md) to build the image and boot
separate test clones. Each clone uses its own QCOW2 overlay and NoCloud seed.
Forward SSH on host loopback, clone each exercise inside the VM, and open its
checkout through desktop VS Code Remote-SSH.

## Hard rules

- **Guest architecture.** Verify images and native extensions on each target,
  including x86-64 for the classroom guest and ARM64 for Node Unkernel.
- **Pinned inputs.** The NixOS revision, Docker images and Python lock are
  pinned deliberately. Change pins and their hashes together, then rerun the
  relevant checks. Preserve the paused Go Unkernel and kernel/base initramfs
  pins. Do not build from `vendor/` trees.
- **Container runtime.** Test the classroom guest's rootless Docker. Preserve
  the Unkernel lab's crun adapter (`DOCKER_BUILDKIT_RUNC_COMMAND`), which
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
