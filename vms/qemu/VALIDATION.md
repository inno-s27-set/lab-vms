# Classroom VM validation

The current target is x86-64 QEMU/KVM with UEFI, four vCPUs, 4096 MiB RAM
and a 20 GiB virtual disk. The department hypervisor remains open.
[Acceptance plan](../../plan.md#local-qemu)

## Shared nixpkgs pin on 2026-12-02 Moscow

Both QEMU configurations evaluated against `nixos-26.11` revision
`3fa8acbc070d` with the same system derivation. The packaged rebuild
starter reproduced that derivation, and a marker edit changed it. The
VS Code 1.148.0 preload derivation built with all five pinned extensions.

The standard and preloaded image builds started under
`.scratch/shared-nixpkgs/`. Check the build logs and output links, then
verify both QCOW2 files and boot separate overlays for the acceptance checks.
[Continuation](../../handoff.md#continue-student-nixos-rebuild-validation)

## Student rebuild configuration on 2026-12-02 Moscow

The previous standard image, at `.scratch/classroom-image-student-rebuild`,
passed `qemu-img check` and used 2.85 GiB on the host. A fresh four-vCPU,
4096 MiB KVM overlay with its own NoCloud seed reached pinned SSH in
**29.3 s**. The student cloned the exercise from a local Git bundle and
used `sudoedit` to edit `/etc/nixos/configuration.nix`. The guest's default
resolver failed for `cache.nixos.org`. A temporary IPv4 relay allowed the
rebuild to fetch 11 signed cache paths, totaling 1.8 MiB downloaded.

`nixos-rebuild test` activated the marker with generation 1 still
selected. `switch` selected generation 2, which booted after restart.
Rollback booted generation 1 and removed the runtime marker. Both
restarts preserved pinned SSH, student sudo, the source edit, the
exercise revision and a rootless BusyBox Compose volume marker. Both
systemd managers reported zero failed units. The guest powered off
cleanly and the overlay passed `qemu-img check`.

Evidence is in `.scratch/qemu-student-rebuild.hQucq8/` and
`.scratch/rebuild-validation/qemu-smoke-final.log`. The full
observability workload and desktop checks used the prior clone-first
image below.

## Clone-first classroom image on 2026-12-01 Moscow

- The standard QCOW2 passed `qemu-img check` and the fresh four-vCPU,
  4096 MiB KVM overlay reached pinned SSH in **19.9 s**, with host affinity
  to CPU threads 0–3. The student home started without an exercise and
  Docker started with an empty image cache. Rootless Docker, Compose 5.7.1
  and all 735 running closure paths passed.
- The default QEMU resolver failed on this host. A temporary IPv4 relay
  enabled Git, registry and PyPI access. A separate fresh clone used the
  relay to shallow-clone GitHub's public `octocat/Hello-World` repository in
  **1.605 s** and passed `git fsck --full`. Its revision and README hash
  matched the Node Unkernel checkout.
- Desktop VS Code 1.148.0 with Remote-SSH 0.128.0 cloned the observability
  exercise from a local Git bundle in the integrated terminal. Setup
  preserved its private credentials on rerun, and the lock check, Compose
  render and four app unit tests passed. Several concurrent diagnostic
  windows exhausted guest memory and the kernel killed rootless Docker.
  After a reboot, one isolated VS Code window started the four services
  and reached both health endpoints in **249.4 s** with partial registry
  layers cached. The images reported `linux/amd64`.
- The PostgreSQL record and matching OpenObserve event survived Compose
  down/up. One desktop connection forwarded ports 8080 and 5080 for
  observability and port 8181 for the second Git exercise. On the prepared
  checkout, the language probe passed in **7.7 s from activation**. It
  selected `.venv/bin/python`, imported the locked dependencies, resolved
  `psycopg.AsyncConnection` into that environment, returned 95 completions
  including `AsyncClient`, and detected and cleared Markdown MD001.
- After reboot, pinned SSH, both Git checkouts, the record, event and
  container image IDs persisted. The first stack's endpoints were
  healthy **26.7 s** after the reboot check began, and the second exercise
  served again after a manual Compose start. Both systemd managers
  reported zero failed units. The guest powered off cleanly and its
  overlay passed `qemu-img check`.

The GC root is `.scratch/classroom-image-clone-first`. The passing
forwarding and language reports, DNS and memory diagnostics, and final
overlay check are in `.scratch/course-clone-first.rIyRIq/guest/`. The
public Git smoke logs are in `.scratch/git-clone-smoke.C81CK5/qemu/`.
[Reproduction](../../handoff.md#repeat-the-qemu-exercise-checks)

## Build-time VS Code preload on 2026-12-01 Moscow

On earlier fresh x86-64 KVM clones with 2 vCPUs, 4 GiB RAM and restricted
guest networking, the standard and build-time preload each reached pinned
SSH in **22.0 s**. With the workspace and locked virtual environment
prepared, VS Code 1.148.0 and Remote-SSH 0.128.0 reused the installed
server, bootstrap and five extensions without downloads. Python and
Markdown checks passed **15.7 s from desktop launch**. Profile contents
matched the build output, a canary survived reboot, and both overlays passed
`qemu-img check` after clean shutdown. The preload template used
**3.79 GiB** on the host. Evidence is in
`.scratch/classroom-baked-benchmark.6FsZx1/`. Retest the current
four-vCPU build and the managed desktop version with fresh overlays.
[Preload checks](README.md#optional-vs-code-server-preload)

## Per-VM provisioning baseline on 2026-11-30

Two fresh x86-64 UEFI KVM clones with 2 vCPUs and 4096 MiB RAM accepted
only their assigned student keys and generated distinct host identities.
The second clone kept its NoCloud-assigned hostname, rotated login key
and pinned host identity after reboot. The revoked key stayed rejected.
A separate Fail2ban check confirmed that the ban blocked a correct key
from the banned source address until the admin unbanned it. Evidence is
in `.scratch/classroom-hostname-smoke/` and `.scratch/classroom-smoke/`.
Repeat the access checks with the current student sudo policy on the
department platform. [Department pilot](../../plan.md#department-pilot)

## Optional VirtioFS import on 2026-12-01 Moscow

On a fresh four-vCPU, 4096 MiB KVM overlay, QEMU 8.2.2 used shared memfd
guest memory and a `vhost-user-fs-pci` device. Virtiofsd 1.14.0 served a
fixture through a private Unix socket with `--readonly`. The student
copied the fixture from the `ro,nosuid,nodev,noexec` mount and verified its
SHA-256. A guest root write was rejected. The guest powered off cleanly
and the overlay passed `qemu-img check`. Logs and the host-specific boot
command are in `.scratch/classroom-virtiofs.aV1Ff5/`.
