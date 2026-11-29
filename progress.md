# Lab integration handoff

Updated 2026-11-29, approximately 17:14 UTC / 20:14 Moscow time.
Read with `plan.md` and `nix-config/lab/VALIDATION.md` after compaction.

## Scope and authorization

Continue the unfinished lab acceptance work. The user authorizes file edits,
builds, and now local checkpoint commits. Do not push or publish.
Source checkpoint in `nix-config`: `48a96d4` (boot, BuildKit, health and event
delivery fixes plus checks/evidence). The parent checkpoint records that pointer
with the plan and this handoff. Session-specific diagnostic helpers are now
also recorded under `handoff/`; see its README for validation limits.
Architecture: host Node → Unkernel → NixOS/systemd → guest Docker/Compose →
Caddy, PostgreSQL, FastAPI, OpenObserve. Host Docker is not required.
Preserve existing Unkernel modifications and data images. All tests use
separate instances. No agents have been spawned.

## Completed and verified

- Full ARM64 NixOS system, ext4 image and bundle built on the x86_64 host.
  Temporary static-QEMU binfmt registration was removed after each completed
  build. No permanent host configuration changes were made.
- First full NixOS probe passed: PID 1 systemd, no failed units, DHCP/default
  route, expanded 16 GiB ext4 data disk, home bind mount, store registration,
  Docker, SSH and provisioning. Ready in 40.60 s; clean halt at 46.42 s,
  both ext4 devices unmounted. Readiness Node RSS: 779,776,000 bytes.
- Actual launcher works from `/tmp/unkernel lab acceptance` (spaces deliberate).
  Offline npm install, SSH student authentication/Docker access, duplicate-disk
  rejection and occupied-port rejection pass. First ready in 43.5 s; restart
  with updated image ready in 38.2 s. SSH identity survived the image update.
- ARM64 busybox pull/run, bridge NAT/outbound DNS/HTTP, service DNS, published
  guest port, BuildKit RUN/COPY and execution of the built image pass.
- Exact pinned OpenObserve container passes health, ingest and search on an
  ext4 named volume. Original event survives clean shutdown/image update.
  Host forwards 5080 and application 8080 health both pass.
- Full four-service Compose readiness passes with the corrected health probe.
- Full application integration passes: create/list in real PostgreSQL, search
  the delivered event, preserve HTTP success and warn during OpenObserve
  outage, recover delivery, restart Caddy and app independently, retain data
  and unrelated containers. Persistent source edit and restart baseline saved
  in `/home/student/lab/.acceptance-state.json`. Probe ended `STACK_EXIT=0`.
- Six merged Nix configuration checks, six launcher tests and four application
  tests pass. Updated commit-order test exercises actual delivery with a mock
  HTTP client. Compose configuration validates and both git diffs pass checks.

## Fixes included in the checkpoint

1. Disable inherited personal emulator terminal/home-manager services in lab.
2. Force the guarded store registration script instead of appending the
   inherited unconditional registration/profile commands.
3. Set Docker service `DOCKER_BUILDKIT_RUNC_COMMAND` to the existing crun
   adapter. Embedded BuildKit otherwise ignored default-runtime and failed on
   missing device-cgroup BPF. Verified the internal hook in exact pinned Engine
   source; recheck on upgrades. Regression check keeps both runtime paths equal.
4. Replace the urllib health process with a smaller socket HTTP check, still
   requiring `/health` status 200. Timeout 30 s, startup grace 120 s. Original
   five-second check took 28.49 s to report a refused connection under cold load.
5. Reuse an HTTPX client for the application lifespan. Measured per-request
   setup at 4.87 s versus successful ingest at 0.52 s; constructing it inside
   the two-second event deadline caused delivery failure. Deadline remains;
   client closes on application shutdown. Actual delivery/recovery now pass.

## Active processes and artifacts: resume here

- **Launcher exec session 76947**, PID last checked **2308375**. Read the
  instance's `running.lock` to confirm before signalling. Its dedicated disk
  is `/tmp/unkernel lab acceptance/instances/integration/data.ext4`.
  **Never attach that disk to another running guest.**
- **SSH shell exec session 60047** is connected as student, in
  `/home/student/lab`, with terminal echo disabled. Integration script completed.
- **Final source image build exec session 34965 completed with exit 0** and
  removed its temporary ARM handler. It includes the health/client fixes.
  `/tmp/unkernel-lab-bundle` now points to
  `/nix/store/ms6qjsjnn5djcgy1x0qc9c8mylm2ymz8-unkernel-nixos-lab`.
  This final image has not been booted yet. Previous output:
  `/nix/store/6ldipaj2rydygjpfwspssslnajkd972k-unkernel-nixos-lab`.
  Final system drv: `ldhr3a67pbdizqi1xswl0fsm10lahk3d-nixos-system-unkernel-lab-26.05.15358.2ced669bc364.drv`.
  Final bundle drv: `kz5yyw5ri52kk0ybfvjq4alqk0201y71-unkernel-nixos-lab.drv`.
- Live project's Compose and app were patched to the corrected source while
  preserving the editor's appended comments. The running guest still uses the
  previous immutable image. Do not copy a new bundle over a running guest.
- Logs: `/tmp/unkernel-lab-nixos-probe.log`,
  `/tmp/unkernel-lab-container-smoke-fixed.log`,
  `/tmp/unkernel-lab-o2-persistence-check.log`,
  `/tmp/unkernel-lab-launcher-restart.log`,
  `/tmp/unkernel-lab-compose-build.log` (initial health wait timed out).
  Inside guest: `/tmp/lab-compose-fixed.log`, `/tmp/lab-stack-check.log`,
  `/tmp/lab-event-bench.log`.

## Next steps

1. Final build is complete and temporary handler removed. Cleanly stop the
   active launcher with SIGINT to its confirmed PID; await clean exit. Copy
   completed bundle to the writable copy and **wait for copy completion**
   before launch. One earlier premature launch was safely rejected by hashes.
2. Boot the same instance with final image; verify existing records/events,
   images, edited project and SSH identity survive. Image changes intentionally
   update the Nix registration marker. Establish a new baseline after that
   intentional update, then cleanly restart the same image and compare marker
   contents/mtime as well as all persistent data.
3. `handoff/lab-stack-check.py` supports `--capture` (checks
   records/events/images, establishes baseline after intentional image/editor
   changes) and `--restart-check`. Guest copy is older: upload latest helper
   before these modes. The `handoff/` probes are committed diagnostic snapshots;
   some revised modes remain drafts. They are not shipped student files.
4. Retry actual VS Code sequentially with the now-cached server, then test
   Python extension tooling and reconnection. Isolated profile/extensions:
   `/tmp/unkernel-lab-vscode`; generated SSH config under instance directory.
   Initial VS Code 1.141.0 / Remote-SSH 0.128.0 run overlapped cold Compose build;
   eight-minute test bound expired. Server eventually installed and a source
   edit was observed, but no completed terminal/editor assertion report exists.
   Local draft probe now saves atomic stage reports and supports reconnect mode.
5. Measure cold/cached complete startup/build, total host memory and disk.
   Current host is 32 GiB, not an 8 GB acceptance machine. Docker exposes only
   pids cgroup controller and reports missing memory/CPU/I/O limits.
6. Real Windows/macOS, real 8 GB capacity and separate SMP validation remain.
   Prototype is not an accepted/published bundle. Do not infer acceptance from
   the successful Linux partial gates.

## Local build inputs and permissions

Nix daemon requires approved execution outside sandbox. Helper
`/tmp/unkernel-lab-build-arm.sh` uses pkexec host authentication (no password
read by agent), registers only its own static-QEMU ARM handler, enables
`aarch64-linux` for the privileged Nix client, and unregisters on exit/signals.
Inspect actual processes before manual handler cleanup.

Pinned extracted nixpkgs: `/tmp/unkernel-lab-nixpkgs`, verified hash
`sha256-N/7kyclnRCYhFkDm/wd54JuWTAH+oj8iScl8jb9OcU4=`, release
`26.05.15358.2ced669bc364`. Runtime: `unkernel@0.2.0-261128-df6d726`.
Static emulator: `/tmp/unkernel-lab-qemu/bin/qemu-aarch64`.
Exact Docker source: `/tmp/unkernel-lab-moby-src`.
App unit test environment: `/tmp/unkernel-lab-app-env/bin/python`.
Host disk last checked approximately 11 GiB free; avoid redundant image builds.
The user's separate original build is not ours to terminate.
