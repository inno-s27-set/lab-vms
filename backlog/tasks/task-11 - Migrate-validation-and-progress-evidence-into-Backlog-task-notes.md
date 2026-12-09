---
id: TASK-11
title: Migrate validation and progress evidence into Backlog task notes
status: Done
assignee:
  - '@lead'
created_date: '2026-12-09 22:56'
updated_date: '2026-12-09 23:12'
labels:
  - docs
milestone: m-0
dependencies:
  - TASK-10
ordinal: 24000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The dated evidence currently lives in three per-target VALIDATION.md logs plus the cross-target progress.md digest. The goal is Backlog as the single system of record: each entry becomes an implementation note on the task whose acceptance criteria it supports (headed with the AC numbers it evidences, checked only where it fully satisfies a criterion), orphan history with no open AC lands in this task's notes, and duplicate digest copies are dropped once the canonical entry is migrated. TODO.md is explicitly out of scope and untouched.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Every heading section of the three VALIDATION.md files and every progress.md paragraph is inventoried and classified (destination task note, this task's orphan-history notes, or duplicate of a migrated canonical entry) with the mapping recorded in this task's notes/final summary
- [x] #2 AC-relevant dated entries are appended as implementation notes on the owning m-1 task, wording preserved verbatim apart from link-target retargeting to surviving files or plain TASK-N references
- [x] #3 AC boxes are checked only where a migrated entry fully satisfies the criterion; partial or local-only evidence is labelled as such in the note heading
- [x] #4 progress.md and the three VALIDATION.md files are deleted and no living-document markdown link points at them; python3 tests/check_docs.py . and backlog doctor pass
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Inventory every VALIDATION.md section and progress.md paragraph; classify each to an owning m-1 task's ACs (implementation notes), TASK-11 orphan-history notes, or duplicate-of-migrated-canonical with rationale.
2. Append migrated entries verbatim (link targets only retargeted) via backlog task edit --append-notes, headed with supported AC numbers and partial/local labelling.
3. Check only ACs fully satisfied by migrated evidence.
4. Delete progress.md and the three VALIDATION.md files; retarget living-doc links (README/testing/vms/AGENTS interim) so check_docs passes.
5. Verify backlog doctor + check_docs + nix fmt, grep inventory, check ACs, final summary, Done, checkpoint commit.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Migrated orphan-history archive (added 2026-12-10 by TASK-11): dated entries with no single open acceptance criterion, moved verbatim (link targets retargeted only) from the retired VALIDATION.md logs and progress.md synthesis paragraphs. AC-relevant entries live in the owning m-1 task's implementation notes; TASK-11's final summary holds the full source-to-destination inventory.

### Migrated evidence: vms/qemu/VALIDATION.md introduction — supports orphan history; target description as recorded 2026-12

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

## QEMU/KVM VM validation

The current target is x86-64 QEMU/KVM with UEFI, four vCPUs, 4096 MiB RAM and a 20 GiB virtual disk.
The department hypervisor remains open.
Acceptance plan (TASK-6)

### Migrated evidence: Preload-only image on 2026-12-02 Moscow — supports orphan history (no single open AC); retired recipe, five-extension era

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The standard image and the runtime `lab-install-extensions` path were retired.
The `qemu` package at the time of this run included the shared preload through `vms/student.nix`.
QEMU and department guests use the same extension set.
The ARM64 preload derivation resolves the ARM64 server and CLI archives; it was inspected on x86-64 but not built or booted without an ARM64 builder.

The image built as `.scratch/preload-only/qemu` with SHA-256 `29f3241f837d56bfde7909cbd9cd63824d13edc7d8db280738755090ad038ad8` (4,999,741,440 bytes; 20 GiB virtual capacity). `qemu-img check` found no errors.
A fresh four-vCPU, 4096 MiB KVM overlay with a separate NoCloud seed reached pinned SSH in **57 s**.
The student profile was owned by `student:users` with mode `0700`, listed all five course extensions, and the pinned CLI reported `code 1.148.0 (commit 661626d0e72f97806550790a98fb87116c9db825)`. `lab-vscode-preload` was active and `systemctl is-system-running --wait` reported `running` with no failed units.

Renaming `.vscode-server` and restarting `lab-vscode-preload` re-seeded the profile with five extensions and student ownership, covering the first-boot path used by Unkernel and department guests.
After a clean poweroff the overlay passed `qemu-img check`.
Evidence is in `.scratch/preload-only/qemu-smoke.sh` and `.scratch/preload-only/qemu-test.Qyp0TL/`.

#### Python hovers on a fresh four-vCPU clone

On 2026-12-02 Moscow, desktop VS Code 1.148.0 and Remote-SSH 0.128.0 connected to a fresh x86-64 overlay of the preload-only image with four vCPUs and 4096 MiB RAM.
The observability checkout matched the exercise source tree and setup populated its locked `.venv` through the temporary IPv4 DNS relay.
Python 2026.10.0 and Pylance 2026.4.1 came from the guest preload.

The hover report passed **7.511 s after probe activation** and **12.2 s after desktop launch**.
The hover provider returned signatures for `database` in **5.975 s**, `httpx.AsyncClient` in **0.611 s**, and `psycopg.AsyncConnection` in **0.020 s**.
The mouse tooltip displayed all three signatures.
A second isolated profile with a Python-specific `editor.hover.enabled` value of `off` produced `passed: false` and reported the disabled setting.
The exercise source remained clean, both systemd managers had zero failed units, and the overlay passed `qemu-img check` after poweroff.
Reports and screenshots are in `.scratch/qemu-hover.7mDqy5/`.
[Hover check](../../testing.md#python-hover)

### Migrated evidence: Guest flake on 2026-12-02 Moscow — supports orphan history; source-reproduction baseline

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The all-systems flake check passed offline with substituters disabled.
The standard and preloaded image recipes both reference the same VM flake and lock for `/etc/nixos`.
Offline evaluation from the packaged tree reproduced both system derivations and picked up a marker edit to `configuration.nix`.
Both configurations enable `nix-command` and `flakes` and reference the locked nixpkgs and catalog sources.

The VS Code 1.148.0 preload built with x86-64 server and bootstrap binaries.
Its profile contains Python 2026.10.0, Pylance 2026.4.1, markdownlint 0.63.1, Debugpy 2026.6.0, and Python Environments 1.44.0.
Build and source checks are in `.scratch/guest-flake-validation/`.

### Migrated evidence: Packaged images and guest rebuild on 2026-12-02 Moscow — supports orphan history; retired standard/preloaded image pair

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The standard and preloaded images built from the shared pin as `.scratch/shared-nixpkgs/qemu` (SHA-256 `2192c3a97fc89e22bbe9cbeff871479a6ce1eb0a9312188b1684de47ffa4287a`, 2.9 GiB) and `.scratch/shared-nixpkgs/qemu-vscode` (SHA-256 `e8e522e0996b2d1d250c295772c12ab51f1c3551f092337c043df0bc2539fb3f`, 3.8 GiB).
Both templates passed `qemu-img check`.

Two fresh four-vCPU, 4096 MiB KVM overlays with separate NoCloud seeds reached pinned SSH in **51.7 s** (standard) and **22.7 s** (preloaded) on this host.
In both guests, `/etc/nixos/flake.nix` and `flake.lock` matched the source, `nix flake archive --offline` resolved the locked nixpkgs and catalog sources from the guest store, and the packaged configuration toplevel matched `/run/booted-system`.
The preloaded guest's writable `~/.vscode-server` profile contained the pinned VS Code 1.148.0 server, bootstrap and all five course extensions.

On the standard guest, the student cloned the exercise, created a rootless Compose volume and added a `configuration.nix` marker with `sudoedit`. `nixos-rebuild test --flake /etc/nixos#classroom` activated it while generation 1 stayed selected; `switch` created generation 2.
The test build fetched 11 cache paths through the temporary IPv4 relay because the default guest resolver failed; switch and rollback downloaded nothing.
Generation 2 booted after restart. `switch --rollback` returned to generation 1, removed the marker, and survived another restart.
Both restarts preserved pinned SSH, the source edit, the exercise revision and the Docker volume, and both systemd managers reported zero failed units.
The overlays passed `qemu-img check` after clean shutdown.

Evidence is in `.scratch/guest-flake-validation/qemu-smoke.log`, `.scratch/guest-flake-validation/qemu-vscode-smoke.log`, `.scratch/qemu-student-rebuild.pDQAE1/` and `.scratch/qemu-student-rebuild.ZdHR76/`.

### Migrated evidence: Shared nixpkgs pin on 2026-12-02 Moscow — supports orphan history; pin provenance

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

Both QEMU configurations evaluated against `nixos-26.11` revision `3fa8acbc070d` with the same system derivation.
The packaged rebuild starter reproduced that derivation, and a marker edit changed it.
The VS Code 1.148.0 preload derivation built with all five pinned extensions.

Both images were later realized, checked with `qemu-img check` and booted on fresh overlays in the section above.
Their links and build logs are under `.scratch/shared-nixpkgs/`.
[Rebuild guide](../../vms/README.md#verify-guest-rebuilds)

### Migrated evidence: Student rebuild configuration on 2026-12-02 Moscow — supports orphan history; predecessor seeding evidence; current evidence is in TASK-5.1 notes

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The previous standard image, at `.scratch/classroom-image-student-rebuild`, passed `qemu-img check` and used 2.85 GiB on the host.
That image and its GC root were retired on 2026-12-02; the then-current standard image was `.scratch/shared-nixpkgs/qemu`.
A fresh four-vCPU, 4096 MiB KVM overlay with its own NoCloud seed reached pinned SSH in **29.3 s**.
The student cloned the exercise from a local Git bundle and used `sudoedit` to edit `/etc/nixos/configuration.nix`.
The guest's default resolver failed for `cache.nixos.org`.
A temporary IPv4 relay allowed the rebuild to fetch 11 signed cache paths, totaling 1.8 MiB downloaded.

`nixos-rebuild test` activated the marker with generation 1 still selected. `switch` selected generation 2, which booted after restart.
Rollback booted generation 1 and removed the runtime marker.
Both restarts preserved pinned SSH, student sudo, the source edit, the exercise revision and a rootless BusyBox Compose volume marker.
Both systemd managers reported zero failed units.
The guest powered off cleanly and the overlay passed `qemu-img check`.

Evidence is in `.scratch/qemu-student-rebuild.hQucq8/` and `.scratch/rebuild-validation/qemu-smoke-final.log`.
The full observability workload and desktop checks used the prior clone-first image below.

### Migrated evidence: Clone-first classroom image on 2026-12-01 Moscow — supports orphan history; predecessor image

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

- The standard QCOW2 passed `qemu-img check` and the fresh four-vCPU, 4096 MiB KVM overlay reached pinned SSH in **19.9 s**, with host affinity to CPU threads 0–3.
  The student home started without an exercise and Docker started with an empty image cache.
  Rootless Docker, Compose 5.7.1 and all 735 running closure paths passed.
- The default QEMU resolver failed on this host.
  A temporary IPv4 relay enabled Git, registry and PyPI access.
  A separate fresh clone used the relay to shallow-clone GitHub's public `octocat/Hello-World` repository in **1.605 s** and passed `git fsck --full`.
  Its revision and README hash matched the Unkernel checkout.
- Desktop VS Code 1.148.0 with Remote-SSH 0.128.0 cloned the observability exercise from a local Git bundle in the integrated terminal.
  Setup preserved its private credentials on rerun, and the lock check, Compose render and four app unit tests passed.
  Several concurrent diagnostic windows exhausted guest memory and the kernel killed rootless Docker.
  After a reboot, one isolated VS Code window started the four services and reached both health endpoints in **249.4 s** with partial registry layers cached.
  The images reported `linux/amd64`.
- The PostgreSQL record and matching OpenObserve event survived Compose down/up.
  One desktop connection forwarded ports 8080 and 5080 for observability and port 8181 for the second Git exercise.
  On the prepared checkout, the language probe passed in **7.7 s from activation**.
  It selected `.venv/bin/python`, imported the locked dependencies, resolved `psycopg.AsyncConnection` into that environment, returned 95 completions including `AsyncClient`, and detected and cleared Markdown MD001.
- After reboot, pinned SSH, both Git checkouts, the record, event and container image IDs persisted.
  The first stack's endpoints were healthy **26.7 s** after the reboot check began, and the second exercise served again after a manual Compose start.
  Both systemd managers reported zero failed units.
  The guest powered off cleanly and its overlay passed `qemu-img check`.

The GC root was `.scratch/classroom-image-clone-first`; it was retired on 2026-12-02.
The current preload-only image is under `.scratch/preload-only/`; the older standard and preloaded templates remain under `.scratch/shared-nixpkgs/` for historical evidence.
The passing forwarding and language reports, DNS and memory diagnostics, and final overlay check are in `.scratch/course-clone-first.rIyRIq/guest/`.
The public Git smoke logs are in `.scratch/git-clone-smoke.C81CK5/qemu/`.
[Reproduction](../../testing.md#repeat-the-qemu-exercise-checks)

### Migrated evidence: Build-time VS Code preload on 2026-12-01 Moscow — supports orphan history; superseded preload approach

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

On earlier fresh x86-64 KVM clones with 2 vCPUs, 4 GiB RAM and restricted guest networking, the standard and build-time preload each reached pinned SSH in **22.0 s**.
With the workspace and locked virtual environment prepared, VS Code 1.148.0 and Remote-SSH 0.128.0 reused the installed server, bootstrap and five extensions without downloads.
Python and Markdown checks passed **15.7 s from desktop launch**.
Profile contents matched the build output, a canary survived reboot, and both overlays passed `qemu-img check` after clean shutdown.
The preload template used **3.79 GiB** on the host.
Evidence is in `.scratch/classroom-baked-benchmark.6FsZx1/`.
Retest the current four-vCPU build and the managed desktop version with fresh overlays.
[Preload checks](../../vms/qemu/MAINTAINER.md#vs-code-server-preload)

### Migrated evidence: Per-VM provisioning baseline on 2026-11-30 — supports orphan history; provisioning baseline

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

Two fresh x86-64 UEFI KVM clones with 2 vCPUs and 4096 MiB RAM accepted only their assigned student keys and generated distinct host identities.
The second clone kept its NoCloud-assigned hostname, rotated login key and pinned host identity after reboot.
The revoked key stayed rejected.
A separate Fail2ban check confirmed that the ban blocked a correct key from the banned source address until the admin unbanned it.
Evidence is in `.scratch/classroom-hostname-smoke/` and `.scratch/classroom-smoke/`.
Repeat the access checks with the current student sudo policy on the department platform.
Department pilot (TASK-9)

### Migrated evidence: Historical VirtioFS experiment on 2026-12-01 Moscow — supports orphan history; retired experiment; supported workflow is Git clones in the guest

Source: `vms/qemu/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The supported workflow uses Git clones inside the guest.
[Student file workflow](../../vms/README.md#get-the-exercise-files)

On a fresh four-vCPU, 4096 MiB KVM overlay, QEMU 8.2.2 used shared memfd guest memory and a `vhost-user-fs-pci` device.
Virtiofsd 1.14.0 served a fixture through a private Unix socket with `--readonly`.
The student copied the fixture from the `ro,nosuid,nodev,noexec` mount and verified its SHA-256.
A guest root write was rejected.
The guest powered off cleanly and the overlay passed `qemu-img check`.
Logs and the host-specific boot command are in `.scratch/classroom-virtiofs.aV1Ff5/`.

### Migrated evidence: vms/unkernel/VALIDATION.md introduction — supports orphan history; target description as recorded 2026-12

Source: `vms/unkernel/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

## Unkernel validation

See the course plan (TASK-8) for the ARM64 QEMU pilot and the [testing runbook](../../testing.md#unkernel-reference) for repeating the Unkernel checks.

### Migrated evidence: Preload integration on 2026-12-02 Moscow — supports orphan history; superseded five-extension era

Source: `vms/unkernel/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The ARM64 configuration imports the shared `vms/vscode/default.nix` module.
The all-systems flake check passed, and the Unkernel configuration assertions include the `lab-vscode-preload` unit ordering before SSH and after `home.mount`.
`nix build --dry-run` for `packages.aarch64-linux.node-unkernel` resolves the ARM64 `server-linux-arm64`, `cli-linux-arm64`, preload profile and `lab-seed-vscode` derivations.
The preload profile derivation reports `aarch64-linux` and references the ARM64 archives.

The seed path was exercised on the x86-64 QEMU guest by deleting the baked profile and restarting the unit; it restored five extensions and student ownership.
Image realization, first boot and the extension check on ARM64 remain pending on an ARM64-capable builder.
Source evidence is in `.scratch/preload-only/qemu-test.Qyp0TL/seed-check.log`.

### Migrated evidence: Guest flake on 2026-12-02 Moscow — supports orphan history; source-reproduction baseline

Source: `vms/unkernel/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The all-systems flake check passed on x86-64.
The ARM64 image recipe references the shared VM flake and lock for `/etc/nixos`.
An offline source check confirmed that the packaged `node-unkernel` configuration reproduces the host system derivation, enables `nix-command` and `flakes`, and changes the derivation when `configuration.nix` is edited.
Both locked inputs are referenced by the system.

Image realization and in-guest checks are pending on an ARM64-capable builder.
Source evidence is in `.scratch/guest-flake-validation/source-check.log`.

### Migrated evidence: Shared nixpkgs pin on 2026-12-02 Moscow — supports orphan history; pin provenance

Source: `vms/unkernel/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The clone-first ARM64 configuration passed the all-systems flake check on x86-64 against `nixos-26.11` revision `3fa8acbc070d`.
The evaluated release and `system.stateVersion` both read `26.11`.
It uses the launcher's kernel and base initramfs.
The packaged starter reproduced the image system derivation, and a marker edit changed it.
Configuration checks confirmed that the clone-first image omits the bundled exercise and configures the crun adapter for Docker and embedded BuildKit.
Earlier staging checks used the retained root image as a fixture and passed checksum verification, offline npm installation and six instance tests.

An earlier build attempt reached the ARM64 `check-sshd-config` derivation, which the x86-64 daemon rejected with a platform mismatch.
Image realization, a fresh boot, rebuild and rollback, and Compose with the current image are pending.
Verify Docker resource limit enforcement before treating the Compose budgets as enforced limits.
[Build and staging](../../vms/unkernel/README.md#build-the-clone-first-unkernel-image)

### Migrated evidence: Timeout timeline reviewed on 2026-12-02 Moscow — supports orphan history; context for TASK-3.2 AC #6; diagnostic timeline

Source: `vms/unkernel/VALIDATION.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

| Time on recovered copy (Moscow) | Observation                                                                |
| ------------------------------- | -------------------------------------------------------------------------- |
| 20:53:07                        | Extension-host keepalive timeout after 22.939 s without received data      |
| 20:53:43                        | Extension-host timeout with 94 unacknowledged messages                     |
| 20:54:14                        | Pylance activated                                                          |
| 20:54:34                        | Extension-host timeout with 28 unacknowledged messages                     |
| 20:54:55                        | Pylance client started, then logged an 8.628 s parse of `builtins.pyi`     |
| 20:56:51                        | The separate Remote Agent Host gave up after ten retries                   |
| About 20:57:09                  | Python probe passed, and all three forwarded endpoints responded afterward |

The extension-host connection recovered after each timeout.
The extension host logged an existing workspace lock on the recovered profile.
The cause of the stalls and their behavior on a fresh clone-first image remain open.
The Python hover provider and visible tooltip checks are pending on ARM64.
[Next diagnostics](../../testing.md#repeat-the-arm64-editor-diagnostics)

### Migrated evidence: Per-target status snapshot 2026-12-06 to 2026-12-08 (progress.md table) — supports orphan history; snapshot superseded by the open m-1 tasks; open-checks column duplicates them

Source: `progress.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

| Target                    | Latest evidence                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 | Open checks                                                                                                                                                                                                                                                                                          |
| ------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| QEMU/KVM                  | On 2026-12-07 Moscow, the downloaded x86-64 image passed cold Compose, rebuild and rollback, and desktop Remote-SSH course checks. Public GitHub clone and fetch passed on a separate clone with a temporary Git address override after the default resolver failed. Git evidence                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     | Repeat outbound Git, registry, PyPI and Nix cache access on other host networks and run the revised hosted workflow.                                                                                                                                                                                 |
| QEMU/HVF on Apple Silicon | On 2026-12-06 Moscow, the downloaded ARM64 candidate booted in QEMU TCG on x86-64 Linux with four guest vCPUs. NoCloud student SSH, rootless Docker, and a student-home test file survived reboot. A fresh VS Code 1.148.0 desktop profile reused the preloaded server and passed the remote edit and integrated terminal probe. Boot evidence · Editor evidence                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          | Verify rebuild and rollback, test a different desktop version, and run the course checks with HVF on physical Apple Silicon. Plan (TASK-8)                                                                                                                         |
| Unkernel                  | On 2026-12-06 Moscow, the hosted clone-first ARM64 image booted with four vCPUs on x86-64 Linux and passed the desktop VS Code 1.148.0 Remote-SSH edit and terminal probe. The observability Compose retry started with zero cached images and reached both guest HTTP health endpoints in **7 min 21.103 s** with four native ARM64 images. The first PostgreSQL record and its OpenObserve event survived a clean guest restart. Editor validation · Compose timings                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        | Keep Unkernel as a reference during the QEMU pilot. Rebuild and rollback, Compose down/up persistence, Docker limit enforcement, editor language and forwarding checks, and laptop memory and platform checks remain open for the clone-first image. [Unkernel notes](../../testing.md#unkernel-reference) |
| Department VMs            | On 2026-12-08 Moscow, the Hyper-V pilot guest was reinstalled at 10.93.26.233: Gen2 UEFI with Secure Boot disabled, 2 vCPU, 3.7 GiB RAM and a 60 GiB GPT disk. nixos-anywhere installed the disko GPT/ESP layout, the Hyper-V initrd modules, KVP/heartbeat and the pilot's static networking. The installed NixOS 26.11 booted twice with `eth0` at 10.93.26.233, zero failed units, student and lab-admin key access, passwordless sudo, refused root login, rootless Docker and Compose 5.7.1, and accepted a `nixos-rebuild test --flake .#hyperv-pilot`. On the same guest, the checked-in observability exercise pulled and built four images and reached healthy in **110 s**; record 1 and its OpenObserve event survived Compose down/up and a reboot. The isolated VS Code 1.148.0 Remote-SSH course probe passed in **15.5 s** with preload reuse, the remote edit, all four terminal services, Python hover/completion/definition, Markdown lint and both forwards. The smoke runner still stops at the 2-vCPU count. [Platform and provisioning](../../vms/department.md#platform) · [Hyper-V instructions](../../vms/hyperv/README.md) · Pilot checks | Raise the pilot to 4 vCPU and 4 GiB, repeat the timings, and measure concurrent first-use load. Per-VM key rotation, desktop/server/extension upgrades, the guest mount check and the student-shell check remain open.                                                                               |

### Migrated evidence: Shared pin, packaged source, preload pins (progress.md synthesis) — supports orphan history; source-check synthesis, 2026-12-05

Source: `progress.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

Both local image recipes share the [nixpkgs lock](../../vms/flake.lock) at `3fa8acbc070d` and set `system.stateVersion = "26.11"`.
The all-systems flake check passed without building the images.
The local image recipes enable flakes and package the shared VM flake in `/etc/nixos`.
The extension catalog is locked at `8689236c7e2d`, and the shared preload pins VS Code 1.148.0 for x86-64 and ARM64.
Offline source checks showed that the packaged flake reproduces both system derivations and picks up edits to `configuration.nix`.
The preload-only QEMU image built and passed `qemu-img check` and a fresh-clone extension check; the standard image and runtime installer were retired.
The hosted ARM64 image includes the preload.
The remote server CLI listed all five course extensions before and after the first desktop connection to the ARM64 guest in QEMU TCG.
The course editor features still need validation on ARM64.
[VM build flake](../../vms/README.md#build-an-image)

### Migrated evidence: Image package and artifact naming (progress.md) — supports orphan history; naming as of 2026-12-05

Source: `progress.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The `qemu-image` package is available for x86-64 with guest configuration `qemu`, and for ARM64 with `qemu-aarch64`.
The disks are named `qemu-x86_64.qcow2` and `qemu-aarch64.qcow2`.
The ARM64 `unkernel-image` uses the `unkernel` configuration, with `unkernel-aarch64` as its hosted artifact name.
On 2026-12-05, the local image recipes switched to taking the locked nixpkgs path from the VM flake, and the Unkernel configuration assertions moved into the flake's checks.
The offline all-systems flake check passed with image builds disabled.

### Migrated evidence: Rebuild helper sources and department imports (progress.md) — supports orphan history; source-check synthesis

Source: `progress.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The offline all-systems check also passed after moving the shared helpers into `vms/rebuild/` and `vms/vscode/`.
Both image derivations reference the packaged source, which reproduces both checkout system derivations and picks up an edit to `configuration.nix`.
The department's direct module imports evaluated with the locked VS Code preload.
These were source checks with image builds disabled.
[Rebuild source list](../../vms/rebuild/source.nix)

### Migrated evidence: Seeded student configuration repository, source checks (progress.md) — supports orphan history; current guest evidence in TASK-5.1 notes; 2026-12-06 source checks

Source: `progress.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The QEMU and Unkernel configurations now include first-boot seeding of a student-owned Git repository at `~/nixos-config` from the packaged flake.
On 2026-12-06 Moscow, the all-systems flake check passed with builds disabled.
The seed script created a clean baseline commit in a test home.
The Git checkout reproduced all three system derivations, picked up a staged module, and kept local edits and commits when the script ran again.
Source-check evidence is in `.scratch/nixos-config-validation.blGGQa/check.log`.
On 2026-12-07 Moscow, the first boot of the current configuration on an x86-64 KVM clone seeded a clean, student-owned repository and recognized a newly staged NixOS module in offline flake evaluation.
The student's commit and the observability checkout survived reboot.
Activation from the checkout, rollback and first boot from a newly assembled image remain open.
x86-64 guest evidence [Student workflow](../../vms/README.md#change-the-nixos-configuration) · [Rebuild check](../../vms/README.md#verify-guest-rebuilds)

### Migrated evidence: Retired Go prototype (progress.md) — supports orphan history; prototype removed; artifacts retained under .scratch/

Source: `progress.md` (retired 2026-12-10 by TASK-11). Wording preserved; link targets retargeted only.

The retired Go prototype and its maintainer probes were removed from the checkout.
Local build artifacts and test evidence are retained under `.scratch/`.

### Migration inventory (source → destination, 2026-12-10)

- `vms/qemu/VALIDATION.md` introduction -> TASK-11 (orphan history; target description as recorded 2026-12)
- `vms/qemu/VALIDATION.md` § CI preload check on 2026-12-07 Moscow -> TASK-3.1 (AC #2; partial — local x86-64 run; five-extension profile at the time, four-extension revalidation pending)
- `vms/qemu/VALIDATION.md` § Compose persistence and rebuild on 2026-12-07 Moscow -> TASK-3.1 (AC #5, #6; partial — local x86-64 run)
- `vms/qemu/VALIDATION.md` § Desktop VS Code and Compose on 2026-12-07 Moscow -> TASK-3.1 (AC #4; partial — local x86-64 run; five-extension profile and Markdown lint at the time)
- `vms/qemu/VALIDATION.md` § Hosted student shell checks on 2026-12-07 Moscow -> TASK-5.5 (AC #2; partial — hosted CI shell gate passed; local corrected-offline-image run with the Dec 8 plugins open)
- `vms/qemu/VALIDATION.md` § Student shell build attempts on 2026-12-07 Moscow -> TASK-5.5 (AC #1, #2; partial — build attempts and fixes before the corrected artifacts)
- `vms/qemu/VALIDATION.md` § CI QEMU smoke runner on 2026-12-07 Moscow -> TASK-3.1 (AC #1; partial — local exercises of the smoke runner)
- `vms/qemu/VALIDATION.md` § Hosted QEMU smoke checks on 2026-12-07 Moscow -> TASK-3.1 (AC #1, #8; partial — hosted smoke passed in the later run; full revised workflow still pending)
- `vms/qemu/VALIDATION.md` § Automated SSH smoke checks on 2026-12-07 Moscow -> TASK-5.1 (AC #2; partial — downloaded x86-64 image)
- `vms/qemu/VALIDATION.md` § x86-64 Git on 2026-12-07 Moscow -> TASK-6 (AC #1, #5; partial — this host only, via temporary Git address override after the default resolver failed)
- `vms/qemu/VALIDATION.md` § x86-64 Git on 2026-12-07 Moscow / ### Student configuration repository -> TASK-5.1 (AC #8; partial — seeded clean student-owned repo and staged module recognised; activation/switch/rollback open)
- `vms/qemu/VALIDATION.md` § Downloaded ARM64 artifact boot on 2026-12-06 Moscow -> TASK-8.3 (AC #2; partial — TCG on x86-64 Linux)
- `vms/qemu/VALIDATION.md` § ARM64 desktop Remote-SSH on 2026-12-06 Moscow -> TASK-8.2 (AC #1, #2, #3; partial — TCG on x86-64 Linux with a fresh five-extension-era profile; HVF/Mac open)
- `vms/qemu/VALIDATION.md` § Release artifact download on 2026-12-05 Moscow -> TASK-8.4 (AC #3; partial — maintainer download passed; student-account AC #1/#2 open)
- `vms/qemu/VALIDATION.md` § Hosted build without KVM on ARM64 on 2026-12-05 Moscow -> TASK-8.1 (context for AC #3; hosted ARM64 build succeeded without KVM; offline qualification AC #1/#2 open)
- `vms/qemu/VALIDATION.md` § GitHub Actions build on 2026-12-05 Moscow -> TASK-8.4 (AC #3; partial — hosted build and artifact context)
- `vms/qemu/VALIDATION.md` § Offline disk assembly prototype on 2026-12-05 Moscow -> TASK-8.1 (AC #1, #2; partial — prototype disk only; student rebuild/rollback qualification open)
- `vms/qemu/VALIDATION.md` § Observability toolchain on 2026-12-03 Moscow -> TASK-4 (context for AC #4; partial — local fixture run on this host; course Git URL pending)
- `vms/qemu/VALIDATION.md` § QCOW2 compression trial on 2026-12-03 Moscow -> TASK-7 (baseline for AC #1; AC #3 (recording — check deferred to the TASK-12 criteria rewrite); baseline measurements, 2026-12-03)
- `vms/qemu/VALIDATION.md` § Preload-only image on 2026-12-02 Moscow -> TASK-11 (orphan history (no single open AC); retired recipe, five-extension era)
- `vms/qemu/VALIDATION.md` § Guest flake on 2026-12-02 Moscow -> TASK-11 (orphan history; source-reproduction baseline)
- `vms/qemu/VALIDATION.md` § Packaged images and guest rebuild on 2026-12-02 Moscow -> TASK-11 (orphan history; retired standard/preloaded image pair)
- `vms/qemu/VALIDATION.md` § Shared nixpkgs pin on 2026-12-02 Moscow -> TASK-11 (orphan history; pin provenance)
- `vms/qemu/VALIDATION.md` § Student rebuild configuration on 2026-12-02 Moscow -> TASK-11 (orphan history; predecessor seeding evidence; current evidence is in TASK-5.1 notes)
- `vms/qemu/VALIDATION.md` § Clone-first classroom image on 2026-12-01 Moscow -> TASK-11 (orphan history; predecessor image)
- `vms/qemu/VALIDATION.md` § Build-time VS Code preload on 2026-12-01 Moscow -> TASK-11 (orphan history; superseded preload approach)
- `vms/qemu/VALIDATION.md` § Per-VM provisioning baseline on 2026-11-30 -> TASK-11 (orphan history; provisioning baseline)
- `vms/qemu/VALIDATION.md` § Historical VirtioFS experiment on 2026-12-01 Moscow -> TASK-11 (orphan history; retired experiment; supported workflow is Git clones in the guest)
- `vms/unkernel/VALIDATION.md` introduction -> TASK-11 (orphan history; target description as recorded 2026-12)
- `vms/unkernel/VALIDATION.md` § CI editor trial on 2026-12-07 Moscow -> TASK-3.2 (AC #2, #3, #4, #5; partial — local trial on the downloaded image; hosted job open, first hover timed out)
- `vms/unkernel/VALIDATION.md` § Corrected student-shell image on 2026-12-07 Moscow -> TASK-5.6 (AC #1; partial — image checksums verified; runtime shell check AC #2 open)
- `vms/unkernel/VALIDATION.md` § Automated SSH smoke checks on 2026-12-07 Moscow -> TASK-5.3 (AC #2; partial — SSH across restart on the retained launcher)
- `vms/unkernel/VALIDATION.md` § Downloaded clone-first artifact on 2026-12-06 Moscow -> TASK-5.3 (AC #2, #3; partial — desktop probe on the downloaded clone-first image)
- `vms/unkernel/VALIDATION.md` § Observability Compose check on 2026-12-06 Moscow -> TASK-5.3 (AC #2, #4; partial — cold Compose in 7 min 21.103 s and restart persistence; down/up persistence open)
- `vms/unkernel/VALIDATION.md` § Preload integration on 2026-12-02 Moscow -> TASK-11 (orphan history; superseded five-extension era)
- `vms/unkernel/VALIDATION.md` § Guest flake on 2026-12-02 Moscow -> TASK-11 (orphan history; source-reproduction baseline)
- `vms/unkernel/VALIDATION.md` § Shared nixpkgs pin on 2026-12-02 Moscow -> TASK-11 (orphan history; pin provenance)
- `vms/unkernel/VALIDATION.md` § Four-vCPU Unkernel trial on 2026-12-01 Moscow -> TASK-5.3 (AC #1, #2, #4; partial — early trial, clean restart and forwarding on dedicated disk copies)
- `vms/unkernel/VALIDATION.md` § Four-vCPU Unkernel trial on 2026-12-01 Moscow / ### Timeout timeline reviewed on 2026-12-02 Moscow -> TASK-11 (orphan history; context for TASK-3.2 AC #6; diagnostic timeline)
- `vms/hyperv/VALIDATION.md` introduction -> TASK-9.2 (context for AC #2; pilot state as recorded 2026-12-08: 2 vCPU / 3.7 GiB, below the 4 vCPU / 4 GiB baseline)
- `vms/hyperv/VALIDATION.md` § Compose and Remote-SSH on 2026-12-08 Moscow -> TASK-9.2 (AC #4; partial — below-baseline 2 vCPU / 3.7 GiB pilot; AC #2 baseline open)
- `vms/hyperv/VALIDATION.md` § Zsh plugins on 2026-12-08 Moscow -> TASK-5.7 (AC #4; partial — temporary test generation only; persistent deployment AC #1-#3 open)
- `progress.md` block 0 (# Course lab status...) -> DROP: file title; replaced by migration provenance headings
- `progress.md` block 1 (Updated 2026-12-09 Moscow. See the remaining work (plan.md), its tracke...) -> DROP: header pointers/date; superseded by Backlog board and this migration
- `progress.md` block 2 (On 2026-12-09 Moscow, markdownlint was removed from the guest preload (f...) -> TASK-3.1 (AC #2, #4; fresh-guest revalidation pending)
- `progress.md` block 3 (## QEMU CI checks on 2026-12-07 Moscow...) -> DROP: section heading; its paragraphs are mapped individually
- `progress.md` block 4 (For manual image builds and release builds, both QEMU jobs are configure...) -> TASK-3.1 (context for AC #1; configuration as of 2026-12-07, not a result)
- `progress.md` block 5 (Local workflow lint, shell and probe syntax, Compose rendering, the Pyth...) -> DROP: digest of the CI preload / Compose persistence / desktop entries migrated to TASK-3.1
- `progress.md` block 6 (The x86-64 KVM integration run on the verified image from CI run `478446...) -> DROP: digest duplicate of Compose persistence and rebuild entry migrated to TASK-3.1
- `progress.md` block 7 (The desktop probe now loads from the checkout so VS Code activates it in...) -> DROP: digest duplicate of Desktop VS Code and Compose entry migrated to TASK-3.1; unique probe-loading sentence preserved as a separate short note
- `progress.md` block 8 (## Unkernel CI editor check on 2026-12-07 Moscow...) -> DROP: section heading; its paragraphs are mapped individually
- `progress.md` block 9 (The ARM64 Unkernel image job now stages the pinned four-vCPU launcher fr...) -> DROP: digest duplicate of the Unkernel CI editor trial and clone-first entries migrated to TASK-3.2/TASK-5.3; unique runner sentence preserved as a separate short note
- `progress.md` block 10 (| Target                    | Latest evidence                           ...) -> TASK-11 (orphan history; snapshot superseded by the open m-1 tasks; open-checks column duplicates them)
- `progress.md` block 11 (## Department pilot Compose and editor checks on 2026-12-08 Moscow...) -> DROP: section heading; its paragraphs duplicate the Hyper-V entry migrated to TASK-9.2
- `progress.md` block 12 (The Hyper-V pilot guest at 10.93.26.233 passed the Compose and editor ch...) -> DROP: digest duplicate of Compose and Remote-SSH entry migrated to TASK-9.2 (fingerprint and 2-vCPU smoke stop verified present there)
- `progress.md` block 13 (The checked-in observability exercise built and started all four service...) -> DROP: digest duplicate of Compose and Remote-SSH entry migrated to TASK-9.2 (110 s / 20 s / 15.5 s verified present there)
- `progress.md` block 14 (## Student shell on 2026-12-07 Moscow...) -> DROP: section heading; its paragraphs are mapped individually
- `progress.md` block 15 (The shared module configures Zsh and Starship for QEMU, Unkernel and dep...) -> TASK-5 (parent context for AC #2; source checks 2026-12-07; runtime checks per subtask)
- `progress.md` block 16 (The first x86-64 offline QCOW2 passed `qemu-img check` and a fresh four-...) -> TASK-5.5 (AC #1, #2; partial — failure that motivated the .zshrc seeding fix)
- `progress.md` block 17 (The current module seeds a comment-only `.zshrc` to skip the wizard. An ...) -> TASK-5.5 (AC #1, #2; partial — isolated systemd creation-only test, 2026-12-07)
- `progress.md` block 18 (On 2026-12-07 Moscow, the hosted run at `227c1d9` passed the student she...) -> DROP: digest duplicate of Hosted student shell checks entry migrated to TASK-5.5
- `progress.md` block 19 (On 2026-12-08 Moscow, the shared shell module gained autosuggestions, sy...) -> TASK-5 (parent context for AC #2; QEMU boot checks and Unkernel/pilot runtime checks pending at the time)
- `progress.md` block 20 (At 17:35 MSK on 2026-12-07, the x86-64 retry had installed the closure a...) -> DROP: digest duplicate of Student shell build attempts entry migrated to TASK-5.5
- `progress.md` block 21 (The image-build workflow now requires a boot and SSH smoke pass before e...) -> DROP: digest duplicate of CI QEMU smoke runner / Hosted QEMU smoke checks entries migrated to TASK-3.1
- `progress.md` block 22 (On 2026-12-07 Moscow, the first hosted run passed x86-64 KVM boot, SSH a...) -> DROP: digest duplicate of Hosted QEMU smoke checks entry migrated to TASK-3.1 (efi-virtio ROM failure verified present there)
- `progress.md` block 23 (The hosted workflow validated disk integrity for the KVM recipe on x86-6...) -> DROP: digest duplicate of Offline disk assembly prototype entry migrated to TASK-8.1
- `progress.md` block 24 (The workflow builds on published releases and on manual dispatch, and up...) -> DROP: digest duplicate of Release artifact download / GitHub Actions build entries migrated to TASK-8.4
- `progress.md` block 25 (Both local image recipes share the nixpkgs lock (vms/flake.lock) at `3f...) -> TASK-11 (orphan history; source-check synthesis, 2026-12-05)
- `progress.md` block 26 (The `qemu-image` package is available for x86-64 with guest configuratio...) -> TASK-11 (orphan history; naming as of 2026-12-05)
- `progress.md` block 27 (The offline all-systems check also passed after moving the shared helper...) -> TASK-11 (orphan history; source-check synthesis)
- `progress.md` block 28 (The QEMU and Unkernel configurations now include first-boot seeding of a...) -> TASK-11 (orphan history; current guest evidence in TASK-5.1 notes; 2026-12-06 source checks)
- `progress.md` block 29 (The QEMU flake now builds a 1.63 GiB zlib-compressed QCOW2 with a 20 GiB...) -> DROP: digest duplicate of QCOW2 compression trial entry migrated to TASK-7
- `progress.md` block 30 (The retired Go prototype and its maintainer probes were removed from the...) -> TASK-11 (orphan history; prototype removed; artifacts retained under .scratch/)
- `progress.md` block 31 (Students clone course repositories inside the guest, with host file shar...) -> TASK-5.4 (AC #1; partial — source review only; guest findmnt check on the pilot still open)
- `progress.md` block 32 (The standalone observability checkout provides a Python 3.13 development...) -> DROP: digest duplicate of Observability toolchain entry migrated to TASK-4; unique uv-pin assertion sentence preserved as a separate short note
- `progress.md` block 33 (On 2026-12-07 Moscow, the observability app switched to a uv builder and...) -> TASK-4 (context for AC #4; guest run on course targets still needed at the time)
- `progress.md` block 34 (On 2026-12-08 Moscow, the fixture pinned `required-version` to `==0.13.1...) -> TASK-4 (context for AC #4; predates no guest re-run; earlier guest runs were not repeated)
- `progress.md` preserved sentence (Desktop probe loading fix (progress.md digest sentence)) -> TASK-3.1 (context for AC #4)
- `progress.md` preserved sentence (Runner clean-shutdown change (progress.md digest sentence)) -> TASK-3.2 (AC #5 configuration)
- `progress.md` preserved sentence (Fixture uv pin assertion (progress.md synthesis)) -> TASK-4 (context for AC #4)

2026-12-10 verification: 60 migrated entries appended (21 orphan history here, 39 on owning m-1 tasks) plus 18 destination introductions, 6 cross-reference pointers, 3 preserved digest sentences, and the full inventory above. No m-1 acceptance criteria were checked during the migration: every migrated entry is partial or local against criteria that require hosted/full runs, and the recording-worded criteria (TASK-5.3 #6, TASK-5.5 #3, TASK-5.6 #3, TASK-7 #3, TASK-8.5 #4) are deferred to TASK-12, which rewrites their text from VALIDATION.md/progress.md to task notes and checks them there. progress.md and the three VALIDATION.md files are deleted; grep over living docs (excluding backlog/ and the untouched untracked TODO.md) finds no VALIDATION.md/progress.md mentions; python3 tests/check_docs.py . passes; nix fmt reported 0 changed; backlog doctor clean. Two inventory excerpt links in these notes were repaired via --notes after the append (link targets only).
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
All dated evidence from the three VALIDATION.md logs and progress.md now lives in Backlog task implementation notes: 60 entries appended verbatim apart from link-target retargeting, headed with the acceptance criteria they support and partial/local labelling. AC-relevant entries sit on their owning m-1 tasks (TASK-3.1, 3.2, 4, 5.1, 5.3, 5.4, 5.5, 5.6, 5.7, 6, 7, 8.1, 8.2, 8.3, 8.4, 9.2); orphan history and the progress status-table snapshot are archived in TASK-11 notes; duplicate digest paragraphs were dropped only where the canonical entry was migrated, with four progress-only details preserved as their own entries. No acceptance criteria were checked (all evidence is partial against hosted/full-run criteria; recording-worded criteria are deferred to the TASK-12 rewrite). progress.md and all VALIDATION.md files are deleted and living docs link only to surviving files or TASK references. Verified with backlog doctor, check_docs (pass), nix fmt (0 changed), and a clean grep. TODO.md untouched.
<!-- SECTION:FINAL_SUMMARY:END -->
