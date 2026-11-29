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

### 1. Validate the normal student path on a fresh instance

- Boot an empty instance with the current VS Code and Remote-SSH release and
  record the real first connection: default settings versus the legacy settings
  used for the passing probe, how many server-start retries occur, whether the
  fixed 60 s remote-extension-host deadline appears, and how long the first
  server install actually takes.
- Install Python and Pylance from the Marketplace in that remote window and
  verify imports, completion/go-to-definition and interpreter selection with
  `/home/student/lab/.venv`.
- Decide whether the student README must require
  `remote.SSH.useExecServer=false` and `remote.SSH.localServerDownload=always`,
  or whether the lab ships a guest helper that pre-starts an installed server.
- Done when: a fresh disk reaches a usable remote window and working Python
  tooling using only documented student steps.

### 2. Two-CPU SMP validation

- Copy the launcher with `cpus: 2`, update the copied `checksums.json`, boot the
  retained disk, and confirm `nproc`, boot/readiness, container/DNS/NAT, image
  build and the full Compose stack still pass.
- Retest editor startup under two CPUs.
- Adopt two CPUs only if the integration checks pass; otherwise keep one CPU
  and record the measured tradeoff. Do not assume two CPUs remove the 60 s
  extension-host deadline without evidence.

### 3. Capacity and host platforms

- Measure complete cold and cached startup, stack build time, and total host
  memory including desktop VS Code, the browser and their children; peak
  launcher RSS alone is not a capacity result.
- Test a real 8 GB laptop and record whether the guest, VS Code and the browser
  stay usable. Present measurements and options before changing the agreed
  workload or runtime.
- Perform real Windows and macOS checks. Record unavailable host tests
  explicitly rather than inferring support from Linux results.

### 4. Rebuild the bundle with accumulated source additions

- Rebuild with the editor extension recommendations, interpreter setting and
  README/validation doc changes that are not yet in a bundle, then rerun boot,
  readiness, Compose and editor checks against the rebuilt bundle.
- The ARM build needs the temporary static-QEMU binfmt helper authorized
  through the host authentication dialog; the previous helper script and
  extracted nixpkgs from `/tmp` were lost and must be recreated (pinned source
  hash is in `nix-config/lib/lab-build.nix`). Remove the temporary handler
  afterwards.
- Keep the final bundle protected by a GC root while rebuilding.

### 5. Update records and keep checkpoints local

- Record results in [validation evidence](nix-config/lab/VALIDATION.md), the lab
  README and [the progress handoff](progress.md).
- Create local checkpoints only. Do not push, publish or accept the student
  bundle.

## Acceptance criteria still open

1. A clean rebuild produces the lab bundle from tracked source without personal
   secrets or local `vendor` dependencies, and the rebuilt image boots with
   systemd as PID 1 and the required services active.
2. Desktop VS Code reaches a usable remote window on a fresh disk with default
   settings and working Python/Pylance tooling; an SSH command alone is not
   evidence.
3. The guest, VS Code and the browser remain usable on an 8 GB laptop, with
   cold startup, cached startup, build time and total host memory measured.
4. Real Windows and macOS checks pass, or the unavailable tests are recorded
   explicitly.
5. The rebuilt bundle still survives clean shutdown and restart with source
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
