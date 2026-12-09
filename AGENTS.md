# AGENTS.md

Guidance for AI coding agents in this checkout.

## Active lab workflow

The course targets local x86-64 QEMU/KVM, local ARM64 Unkernel, and department-provided VMs.
Assume at least four host CPU threads and configure four vCPUs per guest.
Read [plan.md](plan.md) for the objective and shared checklist, the current status in [progress.md](progress.md), the tracked tasks in Backlog (`backlog task list`), and the relevant maintainer instructions before working on a target.
Inspect the source before claiming behavior.

Use the [QEMU/KVM instructions](vms/qemu/README.md) for the QEMU image.
It imports `vms/student.nix` and shares the VM flake's nixpkgs input with Unkernel.
Use dedicated test disks for the [four-vCPU Unkernel instructions](vms/unkernel/README.md), an official ARM64 path equal to QEMU ARM64.
Preserve retained runtime pins, disks and GC roots.
Keep host file sharing disabled on course VMs.
Students clone the course repositories inside the guest and work from its persistent disk.

## What this repository is

`gh/set` is the local NixOS course lab repository.
It has no remote.

| Path            | Role                                                                                                                                                |
| --------------- | --------------------------------------------------------------------------------------------------------------------------------------------------- |
| `plan.md`       | Objective, shared acceptance checklist and index to remaining-work tasks tracked in Backlog                                                         |
| `progress.md`   | Current status and links to validation evidence                                                                                                     |
| `backlog/`      | Remaining-work tasks and milestone m-0, managed only through the `backlog` CLI                                                                      |
| `testing.md`    | How to reproduce the checks and qualify the CI runners                                                                                              |
| `tests/`        | Reproducible VM, CI, workload and editor checks, including the `editor-probe/` extension                                                            |
| `tools/`        | Maintainer measurements that are not pass/fail checks                                                                                               |
| `vms/`          | Shared SSH instructions, NixOS student profile and department provisioning                                                                          |
| `vms/qemu/`     | QEMU/KVM image, provisioning, instructions and validation                                                                                           |
| `vms/unkernel/` | ARM64 image, four-vCPU Node launcher staging and validation                                                                                         |
| `fixtures/`     | Checked-in copy of the example observability lab repository used by the VM and editor checks; students clone the matching lab repository separately |

## Commands

Run quick source checks from the umbrella repository:

```sh
# Evaluate the VM flake outputs and both guest architectures
nix --extra-experimental-features 'nix-command flakes' flake check \
  --no-build --all-systems path:./vms

# Render the example lab Compose stack (needs a host Docker Compose CLI)
(cd fixtures/lab-observability && POSTGRES_PASSWORD=validation-only \
  ZO_ROOT_USER_EMAIL=validation@lab.invalid \
  ZO_ROOT_USER_PASSWORD=validation-only docker compose config --quiet)

# Application lockfile and mocked-database tests in the lab dev shell
(cd fixtures/lab-observability &&
  nix --extra-experimental-features 'nix-command flakes' develop path:. --command sh -ec '
    cd app
    uv lock --check
    uv run --locked python -m unittest discover -s tests -v
  ')
```

Use the [QEMU build and boot instructions](vms/qemu/README.md) and [testing runbook](testing.md) to build the image and boot separate test clones.
Each clone uses its own QCOW2 overlay and NoCloud seed.
Forward SSH on host loopback, clone each exercise inside the VM, and open its checkout through desktop VS Code Remote-SSH.

## Hard rules

- **Guest architecture.**
  Verify images and native extensions on each target, including x86-64 for the QEMU guest and ARM64 for Unkernel.
- **Pinned inputs.**
  The NixOS revision, Docker images and Python lock are pinned deliberately.
  Change pins and their hashes together, then rerun the relevant checks.
  Preserve the Unkernel kernel and base initramfs pins.
  Do not build from `vendor/` trees.
- **Container runtime.**
  Test the QEMU guest's rootless Docker.
  Preserve the Unkernel lab's crun adapter (`DOCKER_BUILDKIT_RUNC_COMMAND`), which its Docker Engine and embedded BuildKit require.
  Verify resource-limit enforcement before claiming it.
- **Data safety.**
  Instance directories are persistent user data: never delete, reset, reformat, or start one concurrently in two guests. `.scratch/` holds the retained integration instance and a GC root protecting the built bundle; keep both until the task explicitly permits cleanup, and protect the bundle before any garbage collection.
  Do not attach an experimental guest to an existing student disk.
  Never run `git clean -x` in the repository: it deletes `.scratch/` along with ignored lab assets.
- **No generated artifacts in git.**
  Keep generated assets, instances and logs under the ignored `.scratch/` directory.
  The maintainer probe edits the project and writes a marker, so use a dedicated test instance only.
- **Secrets.**
  Never print, commit, or share `instance.json`, `id_ed25519`, generated `.env` files, or decrypted sops values.
  Instance credentials are generated per instance.
  Review staged files for secrets.
- **Evidence discipline.**
  An SSH command alone is not editor validation.
  A probe report that is started or stage-only is not a pass; require `passed: true` with each asserted observation.
  Linux results do not establish Windows/macOS support or 8 GB laptop usability.
  Record unavailable tests explicitly instead of inferring success, and investigate failed systemd units rather than suppressing them.
- **Authorization.**
  Local edits, builds, tests, and local checkpoint commits are allowed.
  Never push, publish, release the bundle, or declare the student bundle accepted without new authorization.
  Ask before destructive actions against retained data or before changing the agreed workload/runtime.

## Evidence and documentation

- Keep remaining work in Backlog: when work lands, check the task's acceptance criteria, write its final summary linking the evidence, and record the outcome in `progress.md` and, when it is acceptance evidence, in the target's `VALIDATION.md`.
  Keep `plan.md` to the objective, shared checklist and task index, and preserve its section headings for existing links.
- Record measurements with date, conditions, and units.
  Distinguish launcher Node RSS from total host memory, and launcher readiness from editor/service readiness.
- Keep student instructions limited to validated steps.
  Record pending editor, 8 GB, and Windows/macOS work in target validation, `progress.md` and an open Backlog task.
- Separate documents by preparer and handover stage: maintainer docs describe preparing, provisioning per-instance access, validating and handing images over to students and IT; student docs cover validated use, in-guest rebuild, and fork-and-Actions image customization; IT receives a handover/reference, not task instructions.
  A student's fork-built image is booted locally; a department VM's template stays maintainer/IT-controlled.
- `testing.md` documents the maintainer tools.
  Keep the installed VS Code probe extension copy in sync after editing `tests/editor-probe/`.
- **Living docs mirror the config; dated docs do not.**
  When a change alters packages, extensions, pins or versions, ports, shell settings, `stateVersion`, or guest counts, search the living docs (`README.md`, `vms/README.md`, `vms/department.md`, `vms/qemu/README.md`, `vms/qemu/MAINTAINER.md`, `vms/unkernel/README.md`, `testing.md`, `plan.md`) for the old name or value and update or link it in the same change.
  Verify values against the source module (for example `vms/student.nix`, `vms/student-shell.nix`, `vms/vscode/extensions.nix`, `vms/vscode/preload.nix`), not against another document.
  Dated `VALIDATION.md` and `progress.md` entries are historical evidence: do not rewrite them to match a newer config; add a new dated entry instead.
- **Inventories are lists, not prose enumerations.**
  At a document's entry point, present three or more shipped tools, extensions or settings as a bulleted list, or as a table when comparing guests or images, rather than as a comma-separated list inside a sentence.
  Write "includes" for a curated selection, and list every item only when the list is meant to be exhaustive.
  State an inventory, count or pin once per audience and link to it from other documents instead of repeating it.
  Keep narrative steps and causal explanations in prose.
- **Format after editing.**
  Run `nix fmt` at the repository root after any edit.
  The root flake (`flake.nix`, treefmt-nix via flake-parts) runs every formatter in one pass and is the single source of truth for formatter scope and exclusions; see its comments before changing either.
  It needs the pnpm workspace installed first (`pnpm install --frozen-lockfile` and `pnpm run build:md-tools`), because ESLint and Prettier run pinned from `node_modules`, not from nixpkgs.
  The devShell provides Node 26 and pnpm directly from nixpkgs.
  The `packageManager` pin in `package.json` matches the nixpkgs pnpm version at the pinned nixpkgs revision.
  For Markdown the pipeline order is ESLint sentences-per-line fix, then Prettier, then ESLint check; `pnpm run format:md:fix` remains the Markdown-only equivalent and is what CI and editor-on-save use.
  Run `python3 tests/check_docs.py .` after any Markdown edit.
  Prose is one sentence per line; Prettier with `proseWrap: "preserve"` owns tables, lists and emphasis (see `prettier.config.mjs`).

## Git

- Lab source changes belong to the root repository.
- Match the existing conventional style: `docs(lab): ...`, `chore(lab): ...`, and `feat(lab): ...`.
- Write a detailed commit body that explains what changed, why it changed, and the reasoning behind significant decisions.
  Include relevant tradeoffs and validation results.
- End each Codex-assisted commit message with the `Harness` and `Model` trailers.
  Use the model and reasoning effort from the active session for `Model`.

  ```text
  Harness: Codex
  Model: gpt-6.2-sol-high
  ```

- Review `git status` before checkpointing.

## Host environment notes

The command sandbox may expose a private ephemeral `/tmp` and a mostly read-only home.
Keep test artifacts, logs, instances, and GC roots under the workspace (`.scratch/` is already ignored).
Some Nix daemon operations ask the host user for approval; if an operation is denied, report it instead of bypassing the sandbox.
Do not start replacement servers for the DSH GUI or modify the user's profile without being asked.

<!-- BACKLOG.MD GUIDELINES START -->
<!-- backlog.md-instructions-version: 1.53.0 -->

<CRITICAL_INSTRUCTION>

## Backlog.md Workflow

This project uses Backlog.md for task and project management.

**At the beginning of each conversation in this project, run `backlog instructions overview` before answering or taking action. Re-read it only if you have not read it yet in the current conversation.**

Use the overview to decide whether to search, read, create, or update Backlog tasks.

Before task lifecycle actions, read the matching detailed guide:

- `backlog instructions task-creation` before creating or splitting tasks
- `backlog instructions task-execution` before planning, changing status or assignee, adding a plan or implementation notes, or implementing task work
- `backlog instructions task-finalization` before checking acceptance criteria, writing final summaries, or moving tasks to terminal statuses

Use `backlog <command> --help` before running unfamiliar commands.
Help shows options, fields, and examples.

Do not edit Backlog task, draft, document, decision, or milestone markdown files directly.
Use the `backlog` CLI so metadata, relationships, and history stay consistent.

</CRITICAL_INSTRUCTION>
<!-- BACKLOG.MD GUIDELINES END -->
