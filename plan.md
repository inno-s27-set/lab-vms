# Unkernel NixOS lab prototype — remaining work

## Objective

Deliver a reproducible Linux development lab that students run locally on
Windows, macOS, or Linux through Node.js. The guest runs NixOS with systemd,
Docker Engine and Docker Compose. Students connect desktop VS Code through
Remote-SSH and use a minimal web application through local HTTP.

Completed work, measurements and validation evidence are recorded in
[the progress handoff](progress.md) and
[detailed validation evidence](lab/VALIDATION.md). This file lists
only what remains. Committing, pushing, and publishing are separate actions;
create local checkpoints only.

## Remaining work

### 1. Capacity and host platforms

- Measure complete cold and cached workflows through usable Python tooling and
  browser interaction, including total host memory across launcher/Go, desktop
  VS Code, browser and their children. Keep every selected process group covered
  throughout the claimed interval; stage timings and partial captures in
  `progress.md` do not establish complete-workflow capacity.
- Assess first-use and post-restart Python responsiveness on the target laptop.
  Feature checks pass after initialization, but the measured indexing interval
  and initial multi-second hovers remain performance limitations. Compare the
  one-CPU default and SMP with the full editor and browser workflow. Present
  measurements and options before changing workload, runtime or CPU count.
- Test a real 8 GB laptop and record whether the guest, VS Code and the browser
  stay usable. Present measurements and options before changing the agreed
  workload or runtime.
- Perform real Windows and macOS checks. Record unavailable host tests
  explicitly rather than inferring support from Linux results.

### 2. Update records and keep checkpoints local

- Record results in [validation evidence](lab/VALIDATION.md), the lab
  README and [the progress handoff](progress.md).
- Create local checkpoints only. Do not push, publish or accept the student
  bundle.
- Preserve externally staged changes and user files when preparing checkpoints;
  review the root and personal-config indexes separately.
- For future image/bundle builds, review `.scratch/build/arm-build.sh`, preserve
  the existing GC roots, and verify removal of its temporary ARM handler.

## Acceptance criteria still open

1. The guest, VS Code and the browser remain usable on an 8 GB laptop, with
   cold startup, cached startup, build time and total host memory measured.
2. Real Windows and macOS runs validate the documented launch, editor and
   persistence workflow before cross-platform support is claimed.

## Constraints that still apply

- Minimum host: a laptop with 8 GB RAM. The 3 GiB guest is a provisional
  allocation, not a verified capacity claim.
- Containers run inside the guest with ordinary bridge networking,
  service-name DNS, bind mounts and named volumes; the example needs no
  Unkernel-specific Compose edits.
- The launcher forwards only guest SSH, Caddy HTTP and OpenObserve HTTP on host
  loopback. No domains, certificates or host trust-store changes.
- Projects, Docker images, database contents and guest SSH identity persist
  across clean shutdowns and restarts. Never delete student data during a
  normal launch or recovery attempt.
- Preserve the existing Unkernel source changes (including the externally
  changed `unkernel` gitlink) and existing persistent data images; use separate
  prototype artifacts and test disks.

## Decision gates

- If measured memory or CPU performance misses the 8 GB laptop target, present
  the measurements and options before changing the agreed workload or runtime.
- If the stack cannot fit the default kernel's memory range, investigate a
  supported memory64 build and its actual kernel limits. Do not assume that
  increasing a launcher setting is sufficient.

## References

- [Docker bridge support, Unkernel PR #59](https://github.com/pithings/unkernel/pull/59)
- [Inspected runtime release](https://github.com/pithings/unkernel/releases/tag/v0.2.0-261128-df6d726)
- [Windows host-mount fix, Unkernel PR #70](https://github.com/pithings/unkernel/pull/70)
- [VS Code Linux remote prerequisites](https://code.visualstudio.com/docs/remote/linux)
- [NixOS VS Code Server integration](https://github.com/nix-community/nixos-vscode-server)
- [uv Docker integration](https://docs.astral.sh/uv/guides/integration/docker/)
- [OpenObserve setup](https://openobserve.ai/docs/getting-started/)
- [OpenObserve memory and performance settings](https://openobserve.ai/docs/administration/deployment/performance/)
