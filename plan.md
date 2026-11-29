# Unkernel NixOS lab prototype

## Objective

Provide a reproducible Linux development lab that students run locally on
Windows, macOS, or Linux through Node.js. The guest runs NixOS with systemd,
Docker Engine and Docker Compose. Students connect desktop VS Code through
Remote-SSH and use a minimal web application through local HTTP.

This is the design brief for the implementation requested subsequently.
Prototype source now lives in `nix-config`; see the implementation status below.
Committing, pushing, and publishing remain separate actions.

## Implementation status — 2026-11-29

- Added an isolated lab host, independently pinned NixOS build, and bundle/root
  package outputs. Existing emulator and personal host source was preserved.
- Added persistent-storage checks, Docker/OCI adaptation, SSH provisioning,
  a Node launcher, the four-service Compose example, and student/maintainer docs.
- NixOS assertions and complete system/bundle derivation evaluation pass.
  Six merged-configuration checks, six launcher tests, four application tests,
  Compose validation and Python lock checks pass.
- Corrected inherited boot configuration: disabled the personal emulator
  session in the lab and replaced its unconditional Nix registration script
  with the lab's persistent, guarded registration. Boot readiness passes;
  the existing browser emulator module is unchanged.
- The exact standard OpenObserve OSS ARM64 image runs in a separate Unkernel
  base-guest probe: health, ingestion and search succeed. The sparse data seed
  also grows to 16 GiB and preserves a marker across clean base-guest restarts.
- Nix daemon access now works through approved execution outside the sandbox.
  The first build reported an ARM64/x86_64 platform mismatch. A static QEMU
  interpreter from the pinned source now runs through a temporary ARM64 binfmt
  handler, authorized through the host authentication dialog. Custom ARM64
  derivations and the full image/bundle build completed successfully. The helper
  removed its temporary handler. Full NixOS boot, service readiness and clean
  shutdown pass. The real launcher works in a path with spaces, SSH student
  access passes, and concurrent-disk/occupied-port attempts fail safely.
- ARM64 containers, bridge/NAT, service DNS, published ports and image builds
  pass in the full guest. Embedded BuildKit required the same crun adapter as
  normal containers; this is now configured and checked. OpenObserve's real
  container passes health, ingest and search on persistent ext4 storage.
- Full Compose startup, real PostgreSQL create/list, application event delivery,
  logging outage/recovery and independent Caddy/app restarts pass. Corrected
  an overly short health probe and moved HTTP client setup out of the event
  deadline. The final image boots and preserves the full stack through an image
  update and another clean restart, including edited source and guarded Nix
  registration contents/mtime. Populated launcher startup takes 60.9–62.5 s;
  one run's launcher peak RSS was about 2.01 GiB, excluding desktop applications.
  VS Code integration, the 8 GB target,
  and real Windows/macOS tests remain pending. No student bundle is accepted
  or published yet.
- Added normal Marketplace extension instructions, Python/Pylance
  recommendations and an editor interpreter setting. The guest's locked ARM64
  Python environment passes native imports (78.14 s in one run). Keep that
  environment at the project root so the app's reload watcher does not scan its
  packages. These source additions are not yet in a rebuilt bundle; the latest
  desktop retry still encounters the remote extension-host startup deadline.
- Later on 2026-11-29, a real desktop Remote-SSH session passed against the
  final image. VS Code 1.148.0 (commit `661626d0`) with Remote-SSH 0.128.0
  edited and saved `/home/student/lab/app/main.py`, ran `docker compose ps`
  with all four services running in its integrated terminal, and reconnected
  after a clean guest shutdown/restart. Probe reports record `passed: true`;
  remote filesystem ready after 92.3 s (first) and 91.3 s (reconnect), complete
  after 210.2 s and 199.0 s.
- The client's fixed 60 s remote-extension-host ready deadline is exceeded on
  this emulated guest; the window recovers by reconnecting and the assertions
  then pass. The legacy server installer's 15 s start wait also expires before
  the ARM64 server listens, so a first resolve can report "The VS Code Server
  failed to start"; the extension's next resolve finds the running server.
  Default exec-server mode downloads the full ~232 MiB server inside the guest
  after resolve and missed the deadline on the slow guest network. The passing
  run used `remote.SSH.useExecServer=false`,
  `remote.SSH.localServerDownload=always`, a pre-installed 1.148.0
  `server-linux-arm64`, and a pre-started guest server. A fresh-disk first
  connection and Marketplace Python/Pylance installation are not yet validated.
- Populated-disk restart readiness was 70.6 s and the clean halt exited 0. The
  restart preserved PostgreSQL record id 1, a searchable OpenObserve
  `record.created` event, both source edits, Docker images and all four
  services. Peak launcher RSS was 1.71 GiB in the restart run (3.33 GiB in the
  longer earlier run); these exclude desktop VS Code and the browser and do not
  establish the 8 GB target. Guest `/data` used 2.1 GiB; the host data image
  allocated 3.6 GiB.
- Host environment note: this session's command sandbox has a private,
  ephemeral `/tmp` and a read-only home, so test artifacts moved to the
  untracked `.scratch/` workspace. The final bundle is protected by a GC root;
  a full `nix-collect-garbage` freed 17.7 GiB on the nearly full root
  filesystem.

See [build instructions](nix-config/lab/maintainer/README.md) and
[detailed validation evidence and remaining gates](nix-config/lab/VALIDATION.md).
For continuation details, see [the progress handoff](progress.md).

## Continuation plan — next session

1. Validate the normal student path on a fresh instance: default Remote-SSH
   settings, Marketplace Python/Pylance, first-connection retries and the time
   a real first server install takes. Then decide whether to require legacy
   mode in the student README or add a guest helper that pre-starts an
   installed server.
2. Run two-CPU SMP validation and retest editor startup; use two CPUs only if
   the integration checks pass, otherwise record the measured tradeoff.
3. Complete capacity measurement (cold/cached startup, build time, total host
   memory with desktop VS Code and a browser, a real 8 GB laptop) and perform
   actual Windows/macOS checks.
4. Rebuild the bundle with the accumulated source additions (extension
   recommendations, interpreter setting, docs) and rerun boot/readiness.
5. Record results in [validation evidence](nix-config/lab/VALIDATION.md) and
   this handoff; create local checkpoints only. No push or publication.

## Agreed scope

- Students may install Node.js, VS Code, and the Remote-SSH extension.
- Minimum host: a laptop with 8 GB RAM.
- Containers run inside the student's Unkernel guest.
- The example includes Caddy, PostgreSQL, a uv-based FastAPI application, and
  single-node OpenObserve OSS.
- OpenPanel is excluded from the initial prototype.
- Caddy serves local HTTP; no domains, certificates, or host trust-store changes.
- Compose files use ordinary bridge networking, service-name DNS, bind mounts,
  and named volumes. Students should not need Unkernel-specific Compose edits.
- Projects, Docker images, database contents, and guest SSH identity persist
  across clean shutdowns and restarts.
- Keep projects on the guest's Linux filesystem and edit through Remote-SSH.

## Proposed student experience

1. Download and extract a prepared lab bundle, then install its pinned Node
   dependency as documented. Students do not build NixOS or install host Docker.
2. Run one Node launcher. It boots the guest, attaches the persistent data disk,
   establishes local port forwards, and reports readiness.
3. Connect VS Code to a documented SSH host on `127.0.0.1:2222` and open the
   example project in the student's guest home directory.
4. Run `docker compose up --build -d` from the VS Code terminal.
5. Open `http://127.0.0.1:8080` for the application and
   `http://127.0.0.1:5080` for OpenObserve.
6. Edit the application, create records in PostgreSQL, and inspect example
   application logs in OpenObserve.
7. Shut down through the launcher. Restarting restores the same project and data.

The initial launcher forwards only guest SSH, Caddy HTTP, and OpenObserve HTTP.
PostgreSQL is accessible to the application through the Compose network.

## Existing foundations and constraints

- `nix-config/hosts/emulator/unkernel.nix` already supplies NixOS stage-2 boot
  compatibility and systemd integration. Repository notes record successful
  boots before a subsequent rename; the renamed configuration needs a fresh
  build and boot verification.
- `nix-config/pkgs/emulator.nix` pins an older runtime,
  `0.2.0-261124-c08e977`.
- Upstream PR #59 added Docker IPv4 bridge networking, NAT, and related
  netfilter support. It is included in the inspected published runtime
  `0.2.0-261128-df6d726`. Pin and verify a release containing that fix.
- The existing Debian Docker integration uses a `crun` wrapper to accommodate
  missing device-cgroup BPF and I/O-controller functionality. Bridge support
  does not remove the need to investigate these runtime requirements on NixOS.
- Docker storage must use a suitable filesystem outside the guest root's
  overlay. Plan an explicit Docker data directory on the persistent ext4 disk.
- Guest programs are ARM64 regardless of the student's physical CPU. Verify
  the exact images, Python dependencies, and native extensions on that guest.
- The default lowered WebAssembly kernel has a 4 GiB linear-memory ceiling.
  Start with a 3 GiB guest and measure total host memory, including Node, JIT,
  VS Code, and the browser. This is a provisional allocation, not a verified
  capacity claim for an 8 GB laptop.
- Unkernel emulates user-space CPU instructions. Startup, dependency installs,
  builds, and database queries need measurements with the actual example.
- The existing local Unkernel handoff describes a different, lightweight NixOS
  userspace image without systemd. Do not use it as evidence for the proposed
  full NixOS lab boot.

## Implementation sequence

### 1. Establish a reproducible lab build

- Implement in `nix-config`, with an explicit lab host and package output.
- Keep the existing browser emulator and the native host configurations working.
- Reuse audited Unkernel boot compatibility code where practical; keep lab
  services and student identity separate from personal Home Manager setup.
- Use a minimal headless NixOS system with Bash, Git, Docker CLI/Compose, SSH,
  required VS Code Server libraries, and basic diagnostic tools.
- Pin the Unkernel runtime and image inputs with hashes. Ship the matching
  runtime, bundled kernel/base initramfs, and generated NixOS root image.
- Produce a clean build from tracked source. Do not depend on manually repaired
  images or untracked artifacts in `unkernel-nixos/vendor`.
- Document the maintainer's ARM build requirements. Students receive artifacts
  and run the JavaScript launcher on their own host architecture.

### 2. Boot systemd with networking and persistent storage

- Boot real NixOS stage 2 with systemd as PID 1.
- Enable guest IPv4 networking through Unkernel's direct Node socket backend.
- Initialize the Nix store database when needed and verify subsequent boots
  preserve its consistency.
- Attach a separate persistent ext4 data image. Use a sparse initial capacity
  of 16 GiB, then adjust using measured image, build-cache, and data usage.
- Preserve the project home, SSH host keys, authorized keys, and Docker data.
- Make Docker depend on the data mount. Do not fall back silently to ephemeral
  root storage if that mount is unavailable.
- Verify clean shutdown and repeatable restart before adding the full stack.

### 3. Integrate Docker Engine and Compose

- Manage Docker through a systemd service and grant the student user local
  Docker socket access.
- Port only the necessary Debian runtime adaptations to declarative NixOS
  configuration, accounting for Nix store executable paths.
- Retain standard IPv4 bridge networking, embedded DNS, NAT, and port publishing.
- Configure the Docker data root on the persistent ext4 filesystem.
- Determine which cgroup and OCI resource settings the chosen runtime supports.
  Do not claim CPU or memory limits are enforced without testing them.
- First verify an ARM64 container, two containers communicating by service name,
  an outbound image pull/build, and published guest ports.

### 4. Add SSH and desktop VS Code access

- Enable OpenSSH and provide the runtime libraries needed by the ARM64 VS Code
  Server, using a verified NixOS compatibility approach.
- Generate a per-instance student key on the host and inject only its public
  key through the local guest control transport. Keep private keys out of the
  root image and Nix store.
- Generate SSH host keys per guest and persist them on its data disk.
- Bind launcher forwards to host loopback. Forward host port 2222 to guest SSH.
- Write a separate SSH configuration snippet and known-hosts file for the lab.
  Obtain the guest host key through the launcher control transport; retain
  normal SSH host-key verification.
- Validate a real VS Code Remote-SSH session: server installation, integrated
  terminal, file editing, Python tooling, and reconnection after restart.

### 5. Create the minimal Compose example

- Caddy: serve plain HTTP on guest port 80 and reverse-proxy the FastAPI service.
- FastAPI: use uv with a committed lockfile and a pinned Python base image.
  Provide health, create-record, and list-record endpoints backed by PostgreSQL.
- PostgreSQL: use a named volume, initialization that tolerates restarts, and a
  health check used by dependent services.
- OpenObserve: select and verify a pinned OSS ARM64 image. Begin with the
  standard image rather than assuming an optimized SIMD image is compatible.
- Send a small structured event from FastAPI to OpenObserve when a record is
  created. Logging delivery failure must not invalidate a successful database
  write. Bound delivery time and expose enough diagnostics to troubleshoot it.
- Generate instance-local demonstration credentials at setup time, keep them
  in an ignored environment file, and configure both producers and services
  from that file. Do not embed reusable credentials in the published image.
- Use bounded Docker log rotation and small development database settings.
  Set explicit OpenObserve memory/cache budgets supported by the selected
  version, and verify actual memory use under a small lab workload.
- Keep the Compose file portable to ordinary ARM64-capable Docker installations.

### 6. Package the cross-platform Node launcher

- Use Node APIs and a pinned Unkernel dependency; avoid POSIX-shell requirements
  in the student startup path.
- Resolve files relative to the extracted bundle, including paths with spaces.
- Store writable guest data and instance credentials outside immutable assets.
- Prevent concurrent guests from opening the same writable data image.
- Check required Node/WebAssembly support and report occupied local ports.
- Start with two guest CPUs only after SMP passes the integration checks;
  otherwise use one CPU and report the measured tradeoff.
- Report guest readiness after systemd, storage, Docker, and SSH are usable.
- Handle Ctrl+C by requesting guest shutdown and waiting for disk flushes.
  Make any forced-stop fallback explicit.
- Keep a fresh-instance workflow separate from the existing persistent disk.
  Never delete student data during a normal launch or recovery attempt.

### 7. Document and distribute

- Write short student instructions for startup, Remote-SSH, Compose, local URLs,
  clean shutdown, and recovery of an existing data image.
- Write maintainer instructions for reproducible builds and validation.
- Package the runtime and image with checksums and license notices.
- Describe measured startup time, peak memory, disk use, and tested host systems.
- Keep artifact preparation local. Committing, pushing, and publishing are
  separate actions requiring authorization.

## Validation and acceptance criteria

1. A clean build produces the lab bundle without personal secrets or local
   `vendor` dependencies.
2. The guest reports NixOS, systemd is PID 1, and required services are active.
   Investigate failed units rather than suppressing them for readiness.
3. Docker Compose starts all four services with ordinary bridge networking and
   service-name resolution, without guest-specific edits to the example.
4. Caddy forwards local HTTP to FastAPI. Creating and listing a record succeeds
   through `http://127.0.0.1:8080`.
5. The application event is ingested and searchable in OpenObserve through
   `http://127.0.0.1:5080`.
6. Desktop VS Code connects over SSH, edits the project, and runs Compose from
   its terminal. An SSH command alone is not sufficient evidence for this check.
7. A clean guest shutdown and restart preserve source edits, database records,
   OpenObserve data, Docker images, and SSH identity.
8. Stopping one service leaves unrelated services usable, and normal Compose
   restart operations recover it without resetting volumes.
9. Measure cold startup, cached startup, image build time, steady-state and peak
   total host memory. The guest, VS Code, and browser must remain usable on an
   8 GB laptop; adjust the prototype if that target is missed.
10. Verify Linux locally and perform real Windows and macOS checks before
    describing the bundle as validated across all three platforms. Record
    unavailable host tests explicitly.

## Decision gates

- Test OpenObserve's exact ARM64 image early. If CPU instructions or kernel
  features prevent startup, report the failing requirement before expanding
  the implementation.
- If the stack cannot fit the default kernel's memory range, investigate a
  supported memory64 build and its actual kernel limits. Do not assume that
  increasing a launcher setting is sufficient.
- If measured memory or CPU performance misses the 8 GB laptop target, present
  the measurements and options before changing the agreed workload or runtime.
- Preserve the existing Unkernel source changes and persistent data images.
  Use separate prototype artifacts and test disks.

## References

- [Docker bridge support, Unkernel PR #59](https://github.com/pithings/unkernel/pull/59)
- [Inspected runtime release](https://github.com/pithings/unkernel/releases/tag/v0.2.0-261128-df6d726)
- [Windows host-mount fix, Unkernel PR #70](https://github.com/pithings/unkernel/pull/70)
- [VS Code Linux remote prerequisites](https://code.visualstudio.com/docs/remote/linux)
- [NixOS VS Code Server integration](https://github.com/nix-community/nixos-vscode-server)
- [uv Docker integration](https://docs.astral.sh/uv/guides/integration/docker/)
- [OpenObserve setup](https://openobserve.ai/docs/getting-started/)
- [OpenObserve memory and performance settings](https://openobserve.ai/docs/administration/deployment/performance/)
