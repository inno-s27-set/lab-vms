# AGENTS.md

Guidance for AI coding agents in this checkout. Read any closer guide when
working inside the Roomette submodule.

## Active lab workflow

The course targets local x86-64 QEMU/KVM, local ARM64 Node Unkernel, and
department-provided VMs. Assume at least four host CPU threads and configure
four vCPUs per guest. Read [plan.md](plan.md), the executive
state and open work in [progress.md](progress.md), and the relevant maintainer
instructions before working on a target. Inspect the source before claiming
behavior.

Use the [QEMU/KVM instructions](vms/qemu/README.md) for the classroom image.
It imports `vms/student.nix` and shares the VM flake's nixpkgs input with
Node Unkernel.
Use dedicated test disks for the [four-vCPU Node Unkernel trial](vms/unkernel/README.md).
The earlier Roomette launcher lives under `archive/roomette/`. Preserve all
historical runtime pins, disks and GC roots. Exercises arrive through
student Git clones.

## What this repository is

`gh/set` is the local NixOS course lab repository. It has no remote.

| Path | Role |
| --- | --- |
| `plan.md` | Remaining work only, with open acceptance criteria and gates |
| `progress.md` | Current state, measurements, passing evidence, reproduction recipe, historical brief |
| `handoff.md` | Current QEMU and four-vCPU Node Unkernel continuation and historical procedures |
| `handoff/` | Host-specific maintainer probes and the VS Code editor probe; not part of the student bundle |
| `vms/` | Shared SSH instructions, NixOS student profile and department provisioning |
| `vms/qemu/` | QEMU/KVM image, provisioning, instructions and validation |
| `vms/unkernel/` | ARM64 image, four-vCPU Node launcher staging and validation |
| `exercises/` | Standalone exercise source, one directory per Git repository |
| `archive/roomette/` | Archived Go launcher, bundled exercise and validation |
| `roomette/` | Roomette runtime submodule used by the archive |

## Commands

Run quick source checks from the umbrella repository:

```sh
# Evaluate the VM flake outputs and both guest architectures
nix --extra-experimental-features 'nix-command flakes' flake check \
  --no-build --all-systems path:./vms

# Evaluate the archived Go guest configuration checks separately
nix-instantiate --eval --strict --json archive/roomette/maintainer/check-config.nix

# Render the classroom Compose workload (needs a host Docker Compose CLI)
(cd exercises/observability && POSTGRES_PASSWORD=validation-only \
  ZO_ROOT_USER_EMAIL=validation@lab.invalid \
  ZO_ROOT_USER_PASSWORD=validation-only docker compose config --quiet)

# Application lockfile and mocked-database tests
(cd exercises/observability/app && uv lock --check && uv sync --locked &&
  uv run python -m unittest discover -s tests -v)
```

Use the [classroom build and QEMU instructions](vms/qemu/README.md) and
[validation handoff](vms/qemu/VALIDATION.md) to build the image and boot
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
  existing student disk. Never run `git clean -x` in the repository: it
  deletes `.scratch/` along with ignored lab assets.
- **No generated artifacts in git.** `archive/roomette/.gitignore` excludes `assets/`,
  `instances/`, `node_modules/`, and logs; the root `.gitignore` excludes
  `.scratch/`. The maintainer probe edits the project and writes a marker, so
  use a dedicated test instance only.
- **Secrets.** Never print, commit, or share `instance.json`, `id_ed25519`,
  generated `.env` files, or decrypted sops values. Instance credentials are
  generated per instance. Review staged files for secrets.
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
  evidence, in the target's `VALIDATION.md`.
- Record measurements with date, conditions, and units. Distinguish launcher
  Node RSS from total host memory, and launcher readiness from editor/service
  readiness.
- Keep student instructions limited to validated steps. Record pending editor,
  8 GB, and Windows/macOS work in target validation and `progress.md`.
- `handoff/README.md` describes the probe helpers; their paths and findings are
  host-specific. Keep the installed VS Code probe extension copy in sync after
  editing `handoff/vscode-probe/`.

## Git

- Lab source changes belong to the root repository.
- Match the existing conventional style: `docs(lab): ...`, `chore(lab): ...`,
  `feat(lab): ...`, and `chore(roomette): bump` for pointer-only updates.
- Write a detailed commit body that explains what changed, why it changed, and
  the reasoning behind significant decisions. Include relevant tradeoffs and
  validation results.
- End each Codex-assisted commit message with the `Harness` and `Model` trailers.
  Use the model and reasoning effort from the active session for `Model`.

  ```text
  Harness: Codex
  Model: gpt-6.2-sol-high
  ```

- Review `git status` before checkpointing. Include a Roomette pointer change
  only when the task calls for one.

## Host environment notes

The command sandbox may expose a private ephemeral `/tmp` and a mostly
read-only home. Keep test artifacts, logs, instances, and GC roots under the
workspace (`.scratch/` is already ignored). Some Nix daemon operations ask the
host user for approval; if an operation is denied, report it instead of
bypassing the sandbox. Do not start replacement servers for the DSH GUI or
modify the user's profile without being asked.
