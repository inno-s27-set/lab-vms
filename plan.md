# Unkernel NixOS lab prototype — remaining work

## Objective

Deliver a reproducible Linux development lab that students run locally on
Windows, macOS, or Linux through Node.js. The guest runs NixOS with systemd,
Docker Engine and Docker Compose. Students connect desktop VS Code through
Remote-SSH and use a minimal web application through local HTTP.

Completed work, measurements and validation evidence are recorded in
[the progress handoff](progress.md) and
[detailed validation evidence](nix-config/lab/VALIDATION.md). This file lists
only what remains. Committing, pushing, and publishing are separate actions;
create local checkpoints only.

## Remaining work

### 1. Finish fresh-instance Python tooling validation

- Verify completion/go-to-definition and interpreter selection with
  `/home/student/lab/.venv`.
- Rerun the language probe against the already installed Marketplace extensions
  on the retained fresh Node test disk. Its installation completed, but its
  diagnostic timed out before completion. The separate Go VM now passes
  interpreter/imports/definition/completion/hover; this does not close the Node
  gate. Include hover latency and post-indexing responsiveness in the next run.
- Retest a single editor window with Python/Pylance and all four services
  running. Follow [the current handoff](handoff.md) to avoid accumulating stale
  extension hosts. Keep Remote-SSH defaults provisionally: the fresh first
  connection passes, but loaded reconnect/tooling still needs validation.
- Done when: the freshly provisioned project has working Python tooling using
  only documented student steps, in the usable remote window already measured.

### 2. Capacity and host platforms

- Measure complete cold and cached startup, stack build time, and total host
  memory including desktop VS Code, the browser and their children; peak
  launcher RSS alone is not a capacity result. Existing cold timings and memory
  captures include simultaneous extension installation, diagnostic reconnects
  and a temporary source typo; collect clean runs before making capacity claims.
- Test a real 8 GB laptop and record whether the guest, VS Code and the browser
  stay usable. Present measurements and options before changing the agreed
  workload or runtime.
- Perform real Windows and macOS checks. Record unavailable host tests
  explicitly rather than inferring support from Linux results.

### 3. Validate the rebuilt bundle

- Run real API/database/event/recovery checks on the rebuilt bundle's retained
  fresh disk, establish its persistence baseline, then validate a clean restart
  and editor reconnection with Python tooling. Fresh boot, first default editor
  connection and eventual four-service Compose health already pass.
- Repackage the latest README/validation changes after remaining checks. The
  tested `k2ydn227…` bundle has the two-CPU launcher and editor settings, but not
  the later documentation additions. Preserve and verify the tested artifacts.
- Use the recreated `.scratch/build/arm-build.sh` for subsequent ARM builds.
  It needs host authentication, uses the verified pinned nixpkgs source, and
  removes its temporary static-QEMU binfmt handler afterwards.
- Keep the final bundle protected by a GC root while rebuilding.

### 4. Update records and keep checkpoints local

- Record results in [validation evidence](nix-config/lab/VALIDATION.md), the lab
  README and [the progress handoff](progress.md).
- Create local checkpoints only. Do not push, publish or accept the student
  bundle.

## Acceptance criteria still open

1. Desktop VS Code reaches a usable remote window on a fresh disk with default
   settings and working Python/Pylance tooling; an SSH command alone is not
   evidence.
2. The guest, VS Code and the browser remain usable on an 8 GB laptop, with
   cold startup, cached startup, build time and total host memory measured.
3. The rebuilt bundle still survives clean shutdown and restart with source
   edits, PostgreSQL records, OpenObserve data, Docker images and SSH identity
   preserved.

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
