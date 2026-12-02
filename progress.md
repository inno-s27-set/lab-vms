# Lab integration handoff

Updated 2026-12-02 Moscow. Earlier evidence retains its original timestamps.
Read [the active plan](plan.md), [the continuation handoff](handoff.md) and
[classroom validation](vms/qemu/VALIDATION.md) first.

## Executive state

- **Shared nixpkgs pin (2026-12-02 Moscow).** QEMU and clone-first Node
  Unkernel share `nixos-26.11` at `3fa8acbc070d`. All flake outputs
  evaluated on x86-64. The packaged starters reproduced their image system
  derivations through the guest's Nix search path, and an edit changed
  both derivations. Node's `system.stateVersion` is still `26.05`. The
  archived Go 26.05 pin is now under its own source directory, and the
  archived system and root image derivations matched their baselines.
  The VS Code 1.148.0 preload built with all five pinned extensions. Both
  QCOW2 builds were started under `.scratch/shared-nixpkgs/`. Disk integrity
  and fresh-guest checks are pending. Node image realization needs an ARM64
  builder before its guest rebuild and rollback trial.
  [QEMU validation](vms/qemu/VALIDATION.md#shared-nixpkgs-pin-on-2026-12-02-moscow) ·
  [Node validation](vms/unkernel/VALIDATION.md#shared-nixpkgs-pin-on-2026-12-02-moscow)
- **Initial VM build flake (2026-12-02 Moscow).** The flake locked the then-current
  QEMU and Node Unkernel nixpkgs sources and exported the standard QCOW2,
  preloaded QCOW2 and ARM64 root image. The all-systems flake evaluation
  passed. All three image derivations and both guest system derivations
  matched the direct Nix builds. The standard QEMU package resolved to the
  previously boot-tested QCOW2, which passed `qemu-img check`. The exported
  student modules evaluated together for a department configuration, and
  the archived Go assertions passed. [VM build commands](vms/README.md#vm-build-flake)
- **ARM64 editor log review (2026-12-02 Moscow).** The first two timeouts
  on the recovered copy preceded Pylance client startup. The extension-host
  connection recovered after all three timeouts. The separate Remote Agent
  Host stopped retrying, and the Python probe passed afterward. The recovered
  profile logged an existing workspace lock. Compare fresh profiles with
  Python and Pylance disabled and enabled on the clone-first image.
  [Timeout timeline](vms/unkernel/VALIDATION.md#timeout-timeline-reviewed-on-2026-12-02-moscow)
- **Student NixOS rebuilds (2026-12-02 Moscow).** The updated standard QEMU
  QCOW2 built and passed its integrity check. A fresh four-vCPU, 4096 MiB
  KVM overlay reached pinned SSH in 29.3 s. The student edited
  `/etc/nixos/configuration.nix` with `sudoedit`, activated the edit with
  `nixos-rebuild test`, selected the new generation with `switch`, and
  booted it. Rollback booted the original generation. Student sudo, pinned
  SSH, the Git checkout, the edited source and a rootless Compose test
  volume survived both reboots. The clone powered off cleanly and the
  overlay passed `qemu-img check`. A temporary IPv4 DNS relay enabled the
  guest to fetch the build inputs from the signed Nix cache.
  [QEMU evidence](vms/qemu/VALIDATION.md#student-rebuild-configuration-on-2026-12-02-moscow)
- **Rebuild source checks (2026-12-02 Moscow).** Both QEMU variants, Node
  Unkernel, the archived Go configuration and the department student admin
  module evaluated. The packaged QEMU and Node starters matched their
  image system derivations, and the marker edit changed both derivations.
  The archived Go system and root image derivations matched their baseline.
  The updated preloaded QEMU boot and the ARM64 image build and guest trial
  remain open. [Continuation](handoff.md#continue-student-nixos-rebuild-validation)
- **Repository layout (2026-12-02 Moscow).** QEMU and Node Unkernel now
  live under `vms/` with the shared student profile and department
  instructions. The Roomette launcher and bundled exercise moved to
  `archive/roomette/`; its runtime is the sole submodule. The three retired
  checkouts and their local Git history are preserved under
  `.scratch/retired-checkouts.C0eXKb/`. Standard and preloaded QEMU image
  derivations and the Node and Roomette guest image derivations match the
  previous layout. Both ARM64 configuration checks passed. Node baseline
  and clone-first fixture staging passed checksums, offline npm installation
  and instance tests. The archived launcher tests and QEMU seed generator
  also passed. These were source and packaging checks. See the target
  validation files for boot evidence.
  [Course VMs](vms/README.md) · [Roomette archive](archive/roomette/README.md)
- **Public HTTPS Git clone smoke test (2026-12-01 Moscow).** The student
  account shallow-cloned `octocat/Hello-World` inside both fresh four-vCPU
  guests. QEMU's default DNS failed, then the temporary IPv4 relay enabled
  the clone in 1.605 s. The pinned ARM64 Node Unkernel prototype cloned
  with default networking in 3.184 s. Both checkouts passed Git integrity
  checks and matched the upstream commit and each other's README hash.
  Both guests powered off cleanly.
  [QEMU validation](vms/qemu/VALIDATION.md#public-https-git-clone-on-2026-12-01-moscow) ·
  [Node Unkernel validation](vms/unkernel/VALIDATION.md#public-https-git-clone-on-2026-12-01-moscow)
- **Clone-first source layout (2026-12-01 Moscow).** The classroom QEMU image
  imports a reusable NixOS student profile and owns UEFI, NoCloud, access
  policy and the optional VS Code preload.
  The image no longer references the exercise or installs `lab-init`.
  `exercises/observability/` is standalone Git repository source. Its setup
  creates private credentials, keeps them on reruns, and syncs the locked
  Python environment. Compose publishes VM loopback ports 8080 and 5080.
  The local Git clone, setup rerun, Compose render, lock check and four app
  unit tests passed. The shared profile evaluated with an existing VM
  configuration, and the optional preload image evaluated. The standard
  clone-first QCOW2 built and passed `qemu-img check`. Its GC root is
  `.scratch/classroom-image-clone-first`.
  [Shared profile](vms/student.nix) ·
  [Exercise](exercises/observability/README.md) ·
  [Validation](vms/qemu/VALIDATION.md#clone-first-classroom-image-on-2026-12-01-moscow)
- **Four-vCPU clone-first QEMU run (2026-12-01 Moscow).** The fresh 4-GiB
  overlay reached pinned SSH in 19.9 s. The empty workspace, rootless
  Docker and all 735 running closure paths passed. The default resolver
  failed and a temporary IPv4 relay enabled public Git, registry and
  package access. The exercise cloned from the VS Code terminal and
  downloaded its locked dependencies. After several diagnostic windows
  exhausted guest memory, one isolated desktop window started the stack in
  249.4 s with partial image layers cached. Records and events survived
  Compose down/up. Both exercises and all three forwarded endpoints were
  verified through the same desktop connection. A corrected probe in one
  isolated window resolved the psycopg definition in the checkout's
  `.venv` and returned 95 completions including `AsyncClient`. After a
  reboot, pinned SSH, both checkouts, the PostgreSQL record and its
  OpenObserve event survived. The second service needed a manual
  Compose start. The guest powered off cleanly and its overlay passed
  `qemu-img check`.
  [Validation](vms/qemu/VALIDATION.md#clone-first-classroom-image-on-2026-12-01-moscow)
- **Read-only QEMU file import (2026-12-01 Moscow).** A fresh 4-vCPU
  clone imported a host fixture through VirtioFS on Linux. The file hash
  matched, writes from guest root were rejected, and the clone powered
  off with a clean overlay check.
  [Validation](vms/qemu/VALIDATION.md#optional-virtiofs-import-on-2026-12-01-moscow)
- **Course VM targets (2026-12-01 Moscow).** Local QEMU/KVM, local Node
  Unkernel and department-provided VMs each target four guest vCPUs with
  four host CPU threads available. The classroom image and managed NixOS
  guests share the course profile. All targets use the same Git-based
  exercise and VS Code Remote-SSH workflow. The Roomette launcher and
  prior retained guests stay archived.
  [Course plan](plan.md) · [Shared access instructions](vms/README.md)
- **Four-vCPU QEMU baseline (2026-12-01 Moscow).** A fresh overlay of the
  earlier 26.11 beta image booted with QEMU constrained to four host CPU
  threads. Pinned SSH took 33.2 s. The guest reported vCPUs `0-3` and
  rootless Docker, powered off cleanly and passed the QCOW2 integrity check.
  [Validation](vms/qemu/VALIDATION.md#four-vcpu-qemu-baseline-on-2026-12-01-moscow)
- **Four-vCPU Node Unkernel trial (2026-12-01 Moscow).** The pinned Node
  bundle booted on a new data disk in 22.9 s. Pinned SSH confirmed four
  online ARM64 vCPUs, affinity to each, a healthy systemd and Docker
  reporting four CPUs. The standalone observability exercise cloned from a
  local Git bundle and installed its locked ARM64 dependencies. Compose
  rendering and four application unit tests passed. Cold Compose reached
  all four services and both health endpoints in 6 min 29 s. The first
  event delivery timed out, and a warm retry saved a searchable event.
  Desktop Remote-SSH editing and its Compose terminal check passed. A
  second exercise served port 8181, and the record and event survived a
  Compose down/up cycle. The ARM64 Python probe selected the exercise's
  `.venv` and imported its dependencies, then timed out waiting for
  definition lookup. The interrupted launcher left a stale lock and no
  clean-shutdown report. The trial used the archived image's bundled
  example and system Docker daemon.
  [Validation](vms/unkernel/VALIDATION.md#four-vcpu-node-unkernel-trial--2026-12-01-moscow)
- **Clean restart of the recovered Node trial (2026-12-01 Moscow).**
  Journal recovery ran on a separate copy of the earlier test disk. The
  copy powered off cleanly and returned to launcher readiness in 74.5 s.
  Pinned SSH, the Git checkout and source hash, the PostgreSQL record, and
  the matching OpenObserve event survived. The second exercise served again
  after a manual start. The desktop reconnect repeatedly lost transport.
  The launcher later exited with a stale lock. A separate recovered copy
  reached readiness in 40.8 s. One isolated desktop window forwarded all
  three endpoints and each returned HTTP 200. The same window resolved
  the psycopg definition in the checkout's `.venv` and returned 95
  completions. The renderer still logged extension-host timeouts and
  reconnects. The recovered copy powered off cleanly and released its lock.
  [Validation](vms/unkernel/VALIDATION.md#desktop-forwarding-on-a-separate-recovered-copy)
- **Clone-first Node image configuration (2026-12-01 Moscow).** The opt-in
  image provisions SSH and a persistent student home. The launcher
  keeps the pinned Node runtime, data seed and four-vCPU configuration.
  Both Nix variants passed the configuration checks, and the staged
  launcher passed its checksum checks with an archived image fixture. The
  x86-64 daemon requires an ARM64 builder to realize the new image.
  [Validation](vms/unkernel/VALIDATION.md#clone-first-node-image-source-on-2026-12-01-moscow)
- **Full Compose exercise on NixOS 26.11 beta (2026-12-01 Moscow).** A fresh
  standard 2-vCPU, 4-GiB KVM clone built and started the four-service stack
  in 207.5 s using a temporary IPv4 relay to the host resolver. Default QEMU
  DNS failed and direct Cloudflare DNS timed out. PostgreSQL writes,
  OpenObserve event search and service recovery passed. The services came
  back automatically after reboot, with both endpoints healthy in 27.8 s
  and data preserved. [Classroom validation](vms/qemu/VALIDATION.md#full-compose-exercise-on-nixos-2611-beta-on-2026-12-01-moscow)
- **Local image retirement (2026-12-01 Moscow).** Removing seven test QCOW2
  overlays freed 7.26 GiB. Nix garbage collection then removed 69 store paths
  and freed another 8.7 GiB. The retired images were the original 26.05 image,
  the 26.11 beta before VSIX bundling and the first-boot preload image. The
  superseded `lab-bundle-rebuilt` and `lab-bundle-go-validated` outputs shared
  their root images with retained Unkernel outputs. The two current classroom
  templates and the 26.05 hostname baseline remain available.
  [Image paths and evidence](vms/qemu/VALIDATION.md#resume-and-verify)
- **Build-time VS Code preload (2026-12-01 Moscow).** The optional QEMU image
  now ships the installed server, bootstrap and five pinned extensions. A
  fresh 2-vCPU, 4-GiB KVM clone reached authenticated SSH in 22.0 s, matching
  the standard image. VS Code 1.148.0 reused the matching profile with zero
  downloads and passed language checks in 15.7 s after workspace provisioning.
  The template uses 3.79 GiB of host disk space, about 740 MiB more than the
  first-boot preload template. [Build-time benchmark](vms/qemu/VALIDATION.md#build-time-vs-code-preload-on-2026-12-01-moscow)
- **Earlier first-boot VS Code preload (2026-12-01 Moscow).** Fresh
  2-vCPU, 4-GiB KVM clones were ready before the desktop timer started. The
  preloaded image passed language checks in 23.2 s using VS Code 1.148.0
  Stable and Remote-SSH 0.128.0 with zero server or bootstrap downloads. The
  standard image took 122.7 s with desktop download and the course extension
  install. First boot to authenticated SSH took 57.6 s and 26.5 s,
  respectively. VS Code 1.141.0 downloaded its own server on a preloaded clone
  and passed in 93.9 s with the same course extensions. The preloaded QCOW2
  adds 240.9 MiB, two provisioning reruns preserved the student profile, and
  all 744 running closure paths verified.
  [Benchmark evidence](vms/qemu/VALIDATION.md#first-connection-after-it-provisioning-on-2026-12-01-moscow)
- **Catalog-pinned VS Code extensions (2026-12-01 Moscow).** The new image
  at `.scratch/classroom-image-26.11-beta-vscode/` ships 71.44 MiB of VSIX
  archives from `nix-vscode-extensions`. On a fresh 2-vCPU, 4-GiB KVM clone
  with outbound networking blocked, `lab-install-extensions` installed
  all five from the Remote-SSH terminal in 73.102 s. After reload, Python
  completion, definition lookup and Markdown lint passed. The matching
  VS Code Server and SSH bootstrap were staged for the test.
  [Classroom validation](vms/qemu/VALIDATION.md#catalog-pinned-vs-code-extensions-on-2026-12-01-moscow)
- **Classroom NixOS 26.11 beta (2026-12-01 Moscow).** The classroom build used its own
  `26.11beta598.8ffbc60b79e3` pin, selected Linux 7.3.6 and used 26.11 state
  defaults for fresh clones. The original beta image passed disk checks,
  and a fresh 2-vCPU, 4-GiB KVM clone passed NoCloud, SSH,
  rootless Docker build and reboot checks, Compose rendering and all four app
  unit tests. A second clone passed recursive verification of the running NixOS
  system closure. Both clones powered off cleanly.
  [Classroom validation](vms/qemu/VALIDATION.md#nixos-2611-beta-on-2026-11-30-and-2026-12-01-moscow)
- **Local classroom 26.05 QEMU validation (2026-11-30).** The original image
  exposed a hostname reset on reboot. The rebuilt image at
  `.scratch/classroom-image-hostname/classroom-nixos.qcow2` lets NoCloud own
  the hostname and passed `qemu-img check`. Two fresh x86-64 clones with
  2 vCPUs and 4 GiB each passed SSH isolation, privilege and rootless Docker
  checks. Clone B retained the assigned hostname and rotated SSH access
  across a reboot. The first image's SSH jail enforced an nftables ban.
- **Compose, desktop and persistence.** Clone A built the pinned stack from
  scratch in 222 s using a temporary IPv4 DNS relay to the host resolver.
  The full API, database and OpenObserve exercise passed. Desktop VS Code
  saved a remote edit, checked Python and Markdown language features,
  listed all four services in the integrated terminal and forwarded both
  HTTP ports. After reboot, pinned SSH returned in 31 s and the auto-started
  stack was healthy in 32 s. Records, events, images, source and editor
  server persisted. Explicit desktop reconnection reused the guest server
  and served both forwarded endpoints. All four application tests passed,
  both systemd managers reported zero failed units, and both test pairs were
  powered off cleanly.
  [Classroom validation](vms/qemu/VALIDATION.md)
- **Offline editor preload pilot (2026-11-30).** One fresh NixOS 26.05 QEMU
  clone with outbound guest networking blocked opened from desktop VS Code
  1.148.0 using a staged server, SSH bootstrap and five hash-verified VSIX files.
  Python and Markdown checks passed within 30 s. The archives total
  311.95 MiB per VM, including 71.44 MiB for the extensions. The clone
  powered off cleanly. Target-platform concurrency and editor updates are
  still pending. [Classroom validation](vms/qemu/VALIDATION.md#offline-desktop-preload-pilot-on-2026-11-30)

## Open work

Boot-test the updated preloaded classroom image and verify classroom Git,
registry, Python package and Nix cache access on additional supported host
networks. On Node Unkernel, investigate the remote
extension-host timeouts and build and test the clone-first image on
an ARM64-capable builder. Host capacity and Windows/macOS validation remain
open. Choose the course Git host and provide exercise URLs after authorized
publication.

Confirm the department's platform, provisioning and network with IT.
Confirm a Linux release supported through the course term, then validate the
clone-first workflow and first-use resource demand on four-vCPU department
VMs. See [plan.md](plan.md).

## Archived evidence — Unkernel laptop prototype

- **Go Unkernel three-CPU trial (2026-11-30 UTC).** The local Go checkpoint
  `0656b85` adds one kernel instance per guest CPU with shared memory,
  atomic operations and interrupt wakeups. The lab launcher accepts
  `--cpus 3` and defaults to one CPU. A fresh Linux x86-64 run reached
  readiness in 64.4 s. SSH confirmed online CPUs `0-2`, affinity to each
  CPU and zero failed units. A three-job Python workload took 9.655 s on
  CPU 0 and 5.631 s spread across all three CPUs in SMP mode. A one-CPU
  native smoke test took 1.486 s for the same jobs. The three-CPU cold
  Compose run reached all four services and both host health endpoints in
  18 min 53.554 s plus HTTP checks, followed by clean poweroff. SMP
  interprets ARM64 user code. See [validation evidence](archive/roomette/VALIDATION.md)
  for the network interrupt fix and test conditions.
- **Fresh standalone Go bundle validated on Linux (2026-11-30 UTC).** Built
  `4phm34nvixkr66zrbapm2zx4a0y5i88z-unkernel-nixos-lab` from `lab/default.nix`,
  prepared its native Go runner and booted a new dedicated disk under
  `.scratch/lab-go-standalone bundle/instances/fresh lab/`. One CPU, 3072 MiB,
  pinned runtime/workload and full disk flushes. GC root
  `.scratch/gcroots/lab-bundle-go-standalone` protects the output. Temporary ARM
  binfmt handler removed. Fresh readiness 19.6 s; clean cold Compose
  pull/build/start 193.209 s without an editor/browser. All-four healthy and
  real database/event/outage/independent-service recovery checks pass.
- **Fresh desktop Python features pass after setup.** VS Code 1.148.0 /
  Remote-SSH 0.128.0 defaults installed their own ARM64 server. Actual
  edit/save/integrated-terminal/Compose checks complete about 119 s after
  GUI launch. Documented `.venv` creation 8.216 s; signed Marketplace install
  207.813 s. Python probe passes in 326.063 s including installation: correct
  interpreter, ARM64 native imports, Psycopg definition into `.venv`, 95-item
  completion including `AsyncClient`. The user reported an invalid-interpreter
  notification also seen in the test window. Runnable Python and discovery were
  correct; explicit selection of the recommended `.venv` through the documented
  picker cleared the warning. Exact initial warning cause is not established.
  Two premature hover failures are preserved; initialized requests pass in
  3.243/5.248/0.251 s and a test-window screenshot shows a real inferred-type
  tooltip. About seven minutes from GUI launch to the initial language pass;
  no immediate or uniformly fast first-use claim.
- **Fresh rebuilt persistence passes.** First shutdown clean, exit 0, disk
  flushed and lock released. Cached launcher readiness 24.9 s; OpenObserve/app
  host health 32.605/36.016 s. Records, events, images, edited source, Nix
  registration contents/mtime and credential/private-key/known-hosts hashes
  survive. No failed units after restart. Explicit editor reconnect passes in
  about 56 s from GUI launch; its new Python report passes in 115.800 s after
  remote activation, about 180 s from GUI launch. Post-initialization hover
  passes in 21.036 s (3.791/12.333/4.531 s per request); the premature reconnect
  hover failure is preserved. An unchanged-session warm repeat takes
  0.224/0.364/0.142 s. No extension reinstall or server overrides. The second
  guest run and isolated editor remain open for the user's manual inspection;
  the current standard launcher has no experimental timeout.
- **Qualified desktop memory evidence.** 221 complete samples, 442.559 s,
  06:07:54–06:15:16 UTC, launcher/Go/editor/Chrome and children: peak simultaneous
  6,807,392 KiB RSS / 5,367,834 KiB PSS (6.49 / 5.12 GiB). Subsequent samples
  lack the browser and are excluded. Covers initial desktop server/extension
  setup/indexing with the already built stack; excludes cold guest/build.
  Real 8 GB, Windows and macOS tests remain unavailable. No bundle accepted,
  pushed or published. Current evidence and hashes are under
  `.scratch/evidence/go-standalone-*`, with editor/Python/hover/browser reports
  named `*-go-standalone*`; see `lab/VALIDATION.md` for conditions.
- **Final documentation repack verified.** The retired Nix output was
  `/nix/store/7hmkim4r6dl3js4wfn67p4q8kx5i260p-unkernel-nixos-lab`. The prepared
  writable copy is `.scratch/lab-go-validated bundle/`. Every checksum verified.
  Its `README.md` and `VALIDATION.md` differ from the tested prepared bundle.
  All executable, source and image inputs match. Root SHA-256
  `e0ecebfba6b5e1bb1ea2334ec8bb32aaf9964af3a71a33cdb4f3caa3feaf46a4`,
  native runner SHA-256
  `8727234aa20dd13a80f3dfdafc40be2ab3e48b44519206d7776580b8a6be8533`.
  The second temporary ARM handler was removed. Final evidence report
  `.scratch/evidence/go-standalone-final-report.json` asserts ten passing
  reports, stack/boot/persistence logs and the clean first shutdown. The trial
  used the original tested writable copy.
- **Source checks and staging.** Seven launcher tests, Go runtime tests, six
  merged Nix checks, Compose validation, Python lock and four application tests
  pass; final whitespace checks pass. No workload/runtime/CPU change was made.
  Root and personal-config indexes changed externally while tests ran, including
  staging the user `.vscode/settings.json`; staging and `TODO.md` were preserved.
  The user subsequently requested local commits in both repositories. Personal
  configuration cleanup is checkpoint `2cf7941`; the root checkpoint records
  the standalone source, validation and that new `nix-config` pointer, including
  the user's already staged VS Code setting. `TODO.md` and the externally moved
  `unkernel` pointer remain outside these checkpoints. Nothing is pushed.
  Remaining work is capacity/target-host validation and its records/checkpoints,
  not fresh bundle boot, stack persistence or Python feature functionality.

## Earlier executive state — historical

The fresh standalone evidence above supersedes the pending-build, editor and
active-process statements below. These describe earlier sessions and artifacts.

- **Source relocation and Go launcher (2026-11-30 Moscow).** The lab is now
  owned by root `lab/`, including its standalone pinned `default.nix`, NixOS
  module, minimal boot compatibility and image/bundle derivation. The personal
  flake's lab exports and former lab files are removed. Personal hosts,
  Home Manager and browser emulator remain in `nix-config`. Existing historical
  checkpoints below retain their original repository meaning.
- **Current runtime choice:** the user requested Go Unkernel and confirmed
  keeping one guest CPU. The new launcher uses the clean `go-unkernel`
  `9dbf0440bcf699a2609bb5c070e976868c987286` input, 3072 MiB memory and full
  disk flushes. Node provides instance identity/locking and launches a native
  Go child. The child injects a temporary guest session for authenticated
  provisioning, host-key readiness and clean poweroff. This supersedes older
  statements below that the student launcher still uses two-CPU Node Unkernel.
  Historical Node evidence is not validation of the new packaged launcher.


- **Go runtime experiment passes stack, persistence and Python tooling checks.** At the user's
  request, `go-unkernel` `9dbf044` ran the existing lab image on a new dedicated
  disk: provisioned readiness 20.291 s, fresh Compose build/pulls and HTTP
  health 210.459 s. Real database/event/outage/service-recovery checks pass;
  both shutdowns are clean. Cached readiness is 22.099 s, application health
  43.097 s; records/events/images/source/Nix registration and SSH identity
  survive. Final poweroff completed at 22:22:35 UTC, exit 0.
  This is an experimental one-CPU runtime, not a change to the two-CPU student
  launcher. See the experiment section below and `handoff/go-unkernel/`.
  A later editor trial restarted that dedicated disk: actual Remote-SSH
  edit/save/terminal, Python interpreter/imports, definition, completion and
  hover pass. Initial hover was visibly slow while Pylance indexed; see the
  editor section below. The Go editor trial is currently running.
- **The primary Node test guest is stopped.** The primary fresh-instance launcher received
  normal SIGINT, powered off cleanly, exited 0, flushed disks and released its
  lock at 21:59:02 UTC. `last-run.json` has `clean: true`, duration 2749.992 s,
  peak launcher RSS 3,567,251,456 B. All memory captures were flushed; the
  isolated editor was closed. Both persistent test disks are retained.
- **Two CPUs are validated and adopted.** Retained-disk ARM64 containers,
  DNS/NAT, BuildKit, full Compose/API/event/recovery, editor terminal and
  persistence checks pass. Ready 68.8 s, then 58.5 s after clean restart. The
  rebuilt two-CPU bundle is `k2ydn227pbdlissa04avi6f2bnkv4v3s-unkernel-nixos-lab`,
  protected by `.scratch/gcroots/lab-bundle-two-cpu`; earlier roots remain.
- **Fresh default Remote-SSH passes.** New rebuilt disk ready in 41.5 s, systemd
  and Docker assertions pass, newly provisioned editor settings present. VS Code
  1.148.0 / Remote-SSH 0.128.0 installed its own server without prewarming or
  legacy overrides and completed actual edit/save/terminal checks in about
  4 min 20 s. One fixed-60-second warning and automatic reconnections occurred.
- **Marketplace installation completed; Python language features remain open.**
  Python 2026.10.0 ARM64, Pylance 2026.4.1 and the Debugpy/Python Environments
  dependencies installed in about 13 min 50 s under concurrent Docker load.
  Native uv environment imports pass. The probe's earlier 10-minute install
  timeout is a preserved failure; no interpreter/completion/definition report
  has passed. Loaded reconnects and their leftover diagnostic hosts confounded
  later measurements. Do not infer tooling success from installation.
- **Fresh Compose eventually passed all-four healthy, exit 0.** Host duration
  29 min 42 s includes extension installation, diagnostic reconnects and a
  temporary live source typo. The user requested repairing `Fiel` to `Field`;
  only that typo was restored and the app recovered. This is not a pristine
  cold-build benchmark. This fresh disk has not run the complete API/event/
  recovery script or established its own restart baseline yet.
- **Partial total memory evidence exists.** A 1296.2 s capture of launcher,
  desktop editor, browser and children peaked at 6,085,884 KiB RSS (5.80 GiB),
  4,790,553 KiB PSS (4.57 GiB). Guest MemAvailable was about 1.6 GiB while
  load reached 13.39 on two CPUs; no failed units. CPU contention was observed,
  memory exhaustion was not established. All captures are conditioned and
  incomplete for capacity acceptance. Real 8 GB, Windows and macOS tests are
  explicitly unavailable here.
- No bundle is accepted or published. The current bundle predates later
  README/validation edits. Remaining work is only in `plan.md`.

## Standalone lab and Go launcher — 2026-11-30

Moved the lab and its required Nix build support into root `lab/`. The only
personal-config edits are removal of the old lab tree, its host/build/package
files and four lab output bindings. Personal machines, Home Manager and the
browser emulator remain in `nix-config`; no upstream runtime source changed.
The minimal Unkernel boot module is now lab-owned. Main build entry point:
`nix build --file lab/default.nix bundle`; native runtime preparation and
writable-bundle instructions are in `lab/maintainer/README.md`.

The user chose clean pinned Go Unkernel `9dbf044` with one guest CPU and 3 GiB.
The Node wrapper retains identity, instance locks, disk validation and host-key
pinning; a native Go child supplies the guest and private provisioning/poweroff
channel. No npm runtime is needed. Former ignored Node packages/tarball were
preserved under `.scratch/lab-source-before-go/` rather than shipped with the
new source. Generated runtime executables, image, manifests and checksums stay
ignored under `lab/`. Existing retained disks and GC roots are untouched.

Validation on Linux x86_64 / Go 1.27.3 uses the existing protected `k2ydn227…`
root image and a new dedicated disk in `.scratch/go-lab-migration fixed/`:

- Fresh provisioned readiness 10.1 s; pinned SSH, ARM64, one CPU, systemd,
  persistent Docker root and no failed units pass.
- Fresh ARM64 Compose pull/build, native Python dependencies and all-four
  healthy pass. Real create/list/events, logging outage/recovery and separate
  Caddy/app recovery checks pass. Concurrent launch is refused.
- A single Ctrl+C powers off normally, exit 0, disk flushed and lock released.
  Cached readiness is 20.0 s. Real records/events/images/edited source/Nix
  registration and mtime survive; credentials, login key and pinned host key
  match. Both host HTTP health endpoints pass. A second clean stop follows.
- Seven Node tests, two Go lifecycle/initramfs tests, all six merged Nix
  checks, Compose validation, Python lock and four mocked application tests
  pass. Source syntax and whitespace checks pass.

Raw logs and per-observation report: `.scratch/evidence/go-lab-relocation-*`.
Console and persistent data remain in the dedicated test instance. The first
isolated attempt booted without a wrapper because its injected initramfs
omitted a parent directory; that test disk was force-stopped and retained at
`.scratch/go-lab-migration instance/` with `clean: false`. Explicit parent
entries and a regression check fix the bug. Sandbox network denial and an
intermediate checksum mismatch are also preserved failures, not successful
boots.

The extracted NixOS module evaluates but has not been rebuilt/boot-tested.
The new packaged launcher still needs fresh desktop editor, total-memory,
8 GB and Windows/macOS acceptance. No bundle is accepted, pushed or published.
Changes remain uncommitted; prior checkpoint hashes below describe history.
User `.vscode/` and `TODO.md` remain untouched. Remaining work is in `plan.md`.

## Go runtime experiment — 2026-11-30 Moscow / Nov 29 UTC

### Desktop extensions on the Go VM — Nov 29, 22:31–22:44 UTC

The user requested checking VS Code extensions after connecting to the VM.
Restarted only the dedicated Go `instance/stack.ext4` disk, with the same
one-CPU/3 GiB runtime, image, Compose workload and SSH identity. The primary
Node disk remained stopped. Used the isolated VS Code 1.148.0 client,
Remote-SSH 0.128.0 and a new `user-data-go-extensions` profile with default
Remote-SSH server settings. Guest VS Code Server was installed normally.

- Actual source edit/save and integrated-terminal four-service assertion pass:
  `.scratch/evidence/editor-go-extensions.json`, `passed: true`. Client launch
  22:31:18 UTC, probe activation 22:33:32, complete 22:34:30. Its 58.471 s
  duration and 0.684 s filesystem figure begin at late probe activation.
  Initial pty-host response/heartbeat warnings occurred; terminal later passed.
- Created the documented root `.venv` with locked uv dependencies. An extra
  environment initially created under `app/` was moved outside the source mount,
  then outside the workspace to `/home/student/.maintainer-unused-venv`;
  retained data was not deleted. No clean startup/capacity benchmark is claimed.
- Marketplace Python 2026.10.0 linux-arm64, Pylance 2026.4.1, Debugpy
  2026.6.0 linux-arm64 and Python Environments 1.44.0 linux-arm64 installed
  with signatures enabled. Pack request 22:34:23, complete after 212.275 s.
  Python and Pylance signature verification took 95.788/100.434 s.
- Remote Python probe `passed: true`, 320.745 s overall: automatically selected
  `/home/student/lab/.venv/bin/python`, imported FastAPI/HTTPX/Psycopg/Pydantic
  native dependencies, resolved `psycopg.AsyncConnection` into
  `.venv/lib/python3.13/site-packages/psycopg/connection_async.py`, and found
  `AsyncClient` among 95 completion items. Report
  `.scratch/evidence/python-go-extensions.json`, SHA-256
  `3aabf7d4c27dcb0dc78cb02a719995545699c40c2979167b2d5cb6f15436680a`.
- The user then reported hover stuck at **Loading…**, later confirming it
  finally displayed. This is a real readiness limitation despite the earlier
  feature assertions. Pylance logged a 178.138 s semantic-token operation and
  repeated long parsing/indexing tasks. At 22:42, Pylance RSS was about 1.3 GiB,
  guest MemAvailable 963 MiB, CPU pressure avg10 99.98%, memory pressure avg10
  0.00%. CPU contention was observed; memory exhaustion was not established.
- Added a separate hover probe without restarting the window. At 22:43,
  it returned nonempty signatures/docs for `database` in 2.272 s,
  `httpx.AsyncClient` in 19.712 s, and `psycopg.AsyncConnection` in 1.314 s.
  Effective hover enabled (`on`), configured delay 300 ms; full report
  `.scratch/evidence/hover-go-extensions.json`, `passed: true`, 23.466 s.
  This proves responses, not uniformly fast interaction. The user separately
  confirmed the visible tooltip. Probe sources are now in `handoff/python-probe/`.
- Repeated all three hover requests at 22:44:40 without changing settings or
  restarting Pylance: `database` 0.099 s, `AsyncClient` 0.245 s,
  `AsyncConnection` 0.091 s. `.scratch/evidence/hover-go-warm.json` has
  `passed: true`. This confirms responsive cached requests on this host;
  the initial long readiness interval remains a usability limitation.

The Go test VM and isolated editor remain open for the user's manual checks.
Student user timer `lab-editor-safe-stop.timer` is scheduled for Nov 30
01:20 UTC / 04:20 Moscow to create the normal stop marker before the hard
runner deadline. It requires the student's user manager to remain active;
the remote window currently keeps login sessions open. To cancel it within
this guest, use `systemctl --user stop lab-editor-safe-stop.timer`; arrange
normal shutdown before the runner deadline if doing so. Root scheduling was
unavailable (`sudo` required a password); no credentials or host settings changed.
Console `.scratch/go-experiment/vscode-console.log`; the runner has a three-hour
deadline starting about 22:30:49 UTC. Request normal shutdown using the stop
marker documented in `handoff/go-unkernel/README.md` before that deadline;
timeout cancellation is not a clean shutdown. Never attach this disk elsewhere
while running. The standard Node lab's language-tooling gate remains open,
as do 8 GB/platform/capacity gates; debugging was activated but no debug session
was tested. No student runtime change or acceptance is implied.

### Earlier stack and persistence trial

The user explicitly requested trying `adrianliechti/go-unkernel` and permitted
editing that repository if necessary. The root submodule, now `roomette/`, was
at `9dbf0440bcf699a2609bb5c070e976868c987286`; no runtime source edits were
necessary. An extra clone created before that clarification remains at
`.scratch/go-unkernel/` and was not used for these builds.

Conditions: Linux x86_64, Intel i7-1165G7, 31.0 GiB host RAM, Go 1.27.3,
native translation enabled, one guest CPU, 3 GiB guest memory, full disk
flushes. The read-only root is the existing `k2ydn227…` bundle's ARM64 image.
The Go and npm kernel binaries are identical: SHA-256
`820bc1d4e6d38f09b4e258de42278f5e02d3bb4ab694961163f8dffc9e4e9f12`.
The new sparse 16 GiB experiment disk uses the Go bundle's embedded data
template, rather than the lab's 64 MiB seed. No retained lab disk was opened.

| Observation | Evidence / limit |
| --- | --- |
| Minimal ARM64 guest | `hello from Linux 7.3.4+ aarch64`, poweroff, exit 0; process duration 0.410 s, peak RSS 165,760 KiB. Excludes compilation |
| Upstream guest tests | `TestKernelPoweroff`, `TestCancelGuest`, `TestGuestNetwork` pass. Networking requires host socket access; its sandbox-denied attempt is not a runtime failure |
| NixOS smoke | PID 1 systemd, system state `running`, no failed units, `/data` = ext4 `/dev/wdb`, Docker `aarch64 overlay2 /data/lab/docker`, clean shutdown; total 17.568 s, peak process RSS 1,055,468 KiB |
| Fresh provisioned readiness | `lab-provision`, `lab-ready`, authenticated SSH and one-CPU/ARM64/Docker assertions pass; marker at 20.291 s from process start |
| Fresh Compose and HTTP | Unchanged four services and pins, crun adapter including BuildKit; pulls/build/startup and application health marker at 210.459 s (190.168 s after readiness). Host 8080 `/health` and 5080 `/healthz` both return HTTP 200 |
| Application integration | `handoff/lab-stack-check.py` exits 0: create/list, searchable application event, logging outage preserving database success, delivery warning, recovery, independent Caddy/app restarts and saved persistence baseline |
| First clean stop | Guest systemd poweroff, kernel `reboot: Power down`, nil runtime error and process exit 0. Complete run 333.827 s; peak Go-process RSS 3,176,692 KiB (3.03 GiB), excluding desktop editor/browser and other host processes |
| Cached restart and persistence | Same disk, no rebuild of the existing app image: readiness 22.099 s; all-four Compose startup and HTTP health 43.097 s. `lab-stack-check.py --restart-check` exits 0, preserving records, events, image IDs, source hash and Nix registration contents/mtime. The host-key helper accepts the same pinned SSH identity. No failed systemd units |
| Final clean stop | Kernel poweroff, nil runtime error, saved probe exit 0, ownership guard and lock released; 96.004 s complete run, peak Go-process RSS 1,890,504 KiB (1.80 GiB). Guest stopped at 22:22:35 UTC. gvproxy logs listener-closed errors as its host forwards close during teardown; these occur after successful poweroff, not as guest service failures |

Raw evidence: `.scratch/go-experiment/{nixos-third,nixos-stack}.{log,json}`,
`nixos-restart.{log,json}`, `stack-check.log` and `restart-check.log`.
Completed `report.json` has `passed: true`, per-observation assertions and
SHA-256 hashes for the fresh run, integration, restart and persistence logs;
both runner exits and released disk locks were checked before writing it.
Dedicated populated disk:
`.scratch/go-experiment/instance/stack.ext4`; generated credentials and SSH
config live under `provisioning/`. Keep these private and out of git. The
repeatable source probe and reproduction steps are in
[`handoff/go-unkernel/README.md`](handoff/go-unkernel/README.md).

Go's host has no vsock device; `kwbox tty serve` intentionally sleeps without
one. Its active systemd service does not demonstrate control transport support.
The experimental boot wrapper injects a temporary unit under `/run/systemd/system`
to provision/run checks and request shutdown, then executes NixOS's original
`/sbin/init`. Host access uses the Go network's loopback forwards. This bypasses
the Node SDK's exec/PTY API, so the student launcher cannot simply swap imports.

Two earlier probe mistakes are preserved failures: injecting a real
`/etc/systemd/system` directory blocked NixOS's generated symlink and froze
systemd; then the pre-NixOS wrapper lacked busybox-qualified commands. The
corrected wrapper uses `/run/systemd/system` and the base initramfs busybox.
Separate failed disks `instance/data.ext4` and `instance/nixos2.ext4` remain
retained; neither was reused for the successful smoke/stack runs.

These timings are observations on this host, not a controlled Node/Go speedup
measurement: CPU count, data seed, control transport and network path differ.
Desktop Remote-SSH/Python tooling, total-host memory, 8 GB usability,
Windows/macOS and cgroup enforcement have not been tested with Go. The agreed
student runtime and all acceptance gates in `plan.md` remain unchanged.

## Archived Unkernel artifacts and evidence

| Path | Role at the time |
| --- | --- |
| `handoff.md` | Exact resume commands, failure caveats, build/shutdown/editor procedures, hashes and next steps |
| `handoff/rebuild-smp-20261129.md` | Archived predecessor: pinned QEMU/Nix/source paths and rebuild provenance |
| `.scratch/lab-bundle-two-cpu/instances/fresh-default/` | Primary continuation disk, stopped, ~3.6 GiB allocated; installed server, extensions, .venv, images and four-service stack |
| `.scratch/lab-bundle/instances/integration/` | Earlier populated disk, stopped; passing SMP/API/event/persistence baseline |
| `.scratch/gcroots/{lab-bundle,lab-bundle-two-cpu}` | Protect the retained `ms6q…` and `k2yd…` bundles |
| `.scratch/evidence/editor-smp-retry.json` | Warm legacy SMP/Compose editor pass, filesystem 86.711 s, complete 147.058 s |
| `.scratch/evidence/editor-fresh-default.json` | Fresh default edit/terminal pass; probe activation is late, so its 0.198 s filesystem figure is not first-connection duration |
| `.scratch/evidence/editor-fresh-python.json` | Lighter default reconnect edit/terminal pass, 50.620 s; not a Python-language assertion |
| `.scratch/evidence/editor-fresh-tooling-stack.json` | Failed terminal probe launched before app/Caddy became available; rerun rather than fabricating a terminal marker |
| `.scratch/evidence/python-first-install-timeout.json` | Preserved 600.166 s Marketplace diagnostic timeout; installation later completed |
| `.scratch/evidence/fresh-compose-build.json` | Confounded 1782.054 s command duration, final exit 0, 21:27:25–21:57:07 UTC |
| `.scratch/evidence/fresh-default-last-run.json` | Clean final shutdown, launcher RSS (not total memory) |
| `.scratch/logs/fresh-*-memory.{csv,json}` | Three flushed captures; inspect nonzero group/process coverage and diagnostic-session overlap |
| `handoff/lab-memory-sample.mjs` | Maintained explicit-PID RSS/PSS sampler, per-sample CSV flushes, signal summary; host process namespace required |
| `.scratch/python-probe/` | Unvalidated draft remote Python/API probe; do not promote to passing evidence until language assertions pass |

The UI probe now supports `UNKERNEL_LAB_VSCODE_FILESYSTEM_TIMEOUT_MS`; its
installed copy is synchronized. This changes diagnostic waits, not VS Code's
fixed deadlines. Six launcher tests, six merged configuration checks, helper/
launcher syntax and whitespace checks pass. Source launcher/README now use two
CPUs; the adapter, pins and workload are unchanged.

Local source checkpoint: `nix-config` `c798aff`; the parent checkpoint carries
the current handoff, records, sampler/probe and source gitlink. The external
Unkernel pointer change and user `.vscode/` / `TODO.md` files are excluded.
Nothing was pushed or published.

The earlier session ended at the user's request. The later request authorized
the isolated Go runtime experiment above; it does not authorize adopting that
runtime for the student bundle. User-created `.vscode/` and `TODO.md` are
preserved.

## Why the previous `/tmp` state is gone and where test state lives now

This session's command sandbox mounts a **private, per-command `/tmp` tmpfs**
and exposes `/` and `$HOME` read-only apart from the workspace. Everything the
previous session left in `/tmp` was therefore no longer reachable (the final
Nix store outputs did survive). All current artifacts live in the untracked
workspace directory `.scratch/`:

| Path | Meaning |
| --- | --- |
| `.scratch/gcroots/lab-bundle` | GC-root symlink protecting `/nix/store/ms6qjsjnn5djcgy1x0qc9c8mylm2ymz8-unkernel-nixos-lab` |
| `.scratch/lab-bundle/` | Writable bundle wrapper: `launcher.mjs` and `lib.mjs` copied (hash-checked), other bundle files symlinked to the store; `node_modules` installed |
| `.scratch/lab-bundle/instances/integration/` | Retained populated test instance: 16 GiB sparse `data.ext4` (3.6 GiB allocated), SSH identity, generated credentials, `ssh_config`, `console.log`, `last-run.json` |
| `.scratch/vscode-client/` | Extracted VS Code 1.148.0 linux-x64 client used for the passing sessions |
| `.scratch/vscode/user-data4/` | Working profile settings: `remote.SSH.configFile`, `remote.SSH.useExecServer=false`, `remote.SSH.localServerDownload=always`, trace log level, telemetry off |
| `.scratch/vscode/user-data6…11/` | Earlier isolated attempt profiles (safe to delete) |
| `.scratch/vscode/extensions/` | Remote-SSH 0.128.0 plus `lab-maintainer.unkernel-lab-editor-probe-0.0.1` (installed copy of `handoff/vscode-probe`) |
| `.scratch/evidence/` | Passing probe JSON, client logs, window screenshot, pre-restart state, checksums |
| `.scratch/logs/` | `launcher-1.log`, `launcher-2.log`, `code-probe3.log`, `code-reconnect-probe.log`, earlier diagnostics |

Host disk was nearly full at session start. `nix-collect-garbage` removed 3075
unreachable store paths and freed 17.7 GiB; the final bundle was protected by
the GC root first. `/` now has about 20 GiB free. The root `.gitignore`
containing `.scratch` currently shows as untracked and was **not** created or
committed by this session; preserve it.

The Nix daemon is reachable from the sandbox (GC and `nix store delete`
worked without approval). No Nix build was attempted this session.

## Passing editor evidence

Probe helper: `handoff/vscode-probe/tests.cjs` (modified this session; the
installed copy in the profile extensions directory must be refreshed after
editing). It now supports `UNKERNEL_LAB_VSCODE_COMPOSE=1` for the four-service
assertion; without it the terminal check only proves terminal execution, and
the terminal polling deadline is 180 s. The probe writes atomic reports to
`UNKERNEL_LAB_VSCODE_REPORT`.

| Evidence | Value |
| --- | --- |
| First pass report | `.scratch/evidence/editor-probe-pass-20261129T1940Z.json` (sha256 `f86d7889…3e9146f`) |
| First pass client log | `.scratch/evidence/editor-probe-pass-client.log` (sha256 `9d87afa4…735cc1`) |
| Reconnect report | `.scratch/evidence/editor-reconnect-pass-20261129T1955Z.json` (sha256 `4a43e56f…e5350`) |
| Reconnect client log | `.scratch/evidence/editor-reconnect-pass-client.log` (sha256 `91ef7a3b…47cd6`) |
| Editor window screenshot | `.scratch/evidence/editor-window-pass.png` (remote explorer, remote `main.py`, remote bash terminal, `SSH: unkernel-lab`) |
| Guest edit | `/home/student/lab/app/main.py` contains two `# actual VS Code Remote-SSH edit probe` markers; sha256 `3fa2a8bacf1a5198b0aaaf9725ea4eb7be2fcfa3767de033a13ab0e8c15c0e86` before and after restart |
| Terminal proof | Guest `/home/student/lab/.editor-terminal-probe` = `editor-terminal-ok aarch64 compose-ok`, produced by the integrated terminal after the probe deleted it |

First pass: `filesystemReadySeconds=92.313`, complete at `210.229` s.
Reconnect pass: `filesystemReadySeconds=91.328`, `reconnect: true`, complete at
`199.046` s. Both required the probe's own 180 s filesystem-wait loop; the
client also recovered after the 60 s remote-extension-host deadline described
below.

## Root cause findings for the editor timeout

1. VS Code core hardcodes a **60 s** deadline for the remote extension host's
   ready message (`The remote extension host took longer than 60s to send its
   ready message.` in `workbench.desktop.main.js`). The emulated ARM64 guest
   starts that process far more slowly: server log timestamps show 48–67 s
   until a new extension host even reads its environment, then extension
   scanning/initialisation continues. The window we observed recovered by
   reconnecting and then became usable, which is how the probes ultimately
   passed. This is not a configurable timeout.
2. The Remote-SSH **legacy installer waits 15 s** for `Extension host agent
   listening on`. A cold server takes roughly 16–35 s to listen under
   emulation, so the first resolve can fail with `The VS Code Server failed to
   start`. The server keeps starting; the extension's next resolve finds the
   running server (its log line and `detect existing installation`) and
   succeeds. This retry behaviour was observed (`resolveAttempts: 2,
   retries: 1, outcome: success`).
3. The default **exec-server mode is worse here**: after resolve it downloads
   the full ~232 MiB `server-linux-arm64` *inside the guest* through the
   emulated network (~200 KiB/s observed) while the 60 s extension-host clock
   is running, so a first connection fails and only a much later reconnect can
   work. It also resolved "Stable" to a newer server (1.148.0) than the then
   installed desktop client (1.141.0), a version mismatch. The passing run
   used `remote.SSH.useExecServer=false`, `remote.SSH.localServerDownload=
   always`, a pre-downloaded 1.148.0 ARM64 server, and a pre-started guest
   server.
4. The legacy installer's `/delay-shutdown` check can block when the server is
   busy with several extension hosts; resolve then retries every ~60 s. Killing
   stale extension hosts left only the server, after which resolve returned in
   12.7 s.

## Measured results this session

- Fresh-disk readiness (with pulls only, before the stack was built): 47.5 s.
- Populated-disk readiness after clean restart, including Docker and four
  services resuming: **70.6 s**.
- Clean shutdowns: both launcher runs exited 0 and reported `clean: true`,
  both ext4 devices unmounted.
- Peak launcher RSS: 3,579,047,936 B (3.33 GiB) in the long first session;
  1,831,088,128 B (1.71 GiB) in the restart/reconnect session. These exclude
  desktop VS Code, the browser and their children; they are not an 8 GB
  result.
- Guest `/data` usage: 2.1 GiB of 15 GiB; host `data.ext4` allocation 3.6 GiB.
- Warm Remote-SSH resolve: 12.7 s after a clean server start; 36.7 s after
  reboot with the server warming concurrently with app startup.
- Editor probe figures above.
- Compose build (fresh disk, 1 CPU) took roughly 5–6 minutes to reach
  containers, then several minutes for app health; the app image build runs
  `pip install uv` and `uv sync` under ARM emulation.
- `docker compose ps` after restart showed all four services `running`;
  host `http://127.0.0.1:8080/health` returned 200 and
  `http://127.0.0.1:5080/healthz` returned 200.

## Archived Unkernel editor reproduction

1. Restart the retained instance in a persistent background job:
   `cd .scratch/lab-bundle && node launcher.mjs --instance
   "$PWD/instances/integration" > ../logs/launcher-3.log 2>&1`.
   Wait for `Lab ready` (expect roughly 60–75 s with the populated disk).
2. Warm the guest server (the extension cannot meet its own 15 s start wait):
   run a `bash -s` script over the generated `ssh_config` that starts
   `~/.vscode-server/bin/661626d0e72f97806550790a98fb87116c9db825/bin/code-server`
   with `--start-server --server-data-dir ~/.vscode-server --host=127.0.0.1
   --accept-server-license-terms --enable-remote-auto-shutdown --port=0
   --telemetry-level off --connection-token-file
   ~/.vscode-server/.661626d0….token`, write its PID to `.<commit>.pid`,
   wait for `Extension host agent listening on`, then start probing. The
   working script is in the shell history/logs; keep the server running.
3. Launch the isolated client in a separate persistent job with a writable
   `HOME`/`XDG_*`/`XDG_RUNTIME_DIR`, `--no-sandbox --disable-gpu
   --disable-dev-shm-usage`, `--user-data-dir .scratch/vscode/user-data12`,
   `--extensions-dir .scratch/vscode/extensions`, and the remote folder URI.
   Set `UNKERNEL_LAB_VSCODE_AUTORUN=1`,
   `UNKERNEL_LAB_VSCODE_COMPOSE=1`,
   `UNKERNEL_LAB_VSCODE_REPORT=$PWD/.scratch/editor-report-new.json`, add
   `UNKERNEL_LAB_VSCODE_RECONNECT=1` for the post-restart check. The client
   can exit 0 while its window lives; keep the job alive with a sleep.
4. Expect: resolve tens of seconds, a 60 s extension-host warning that the
   window recovers from, filesystem ready after ~90 s, terminal marker after
   up to ~180 s, complete after ~200 s. Treat a started/stage-only report as
   not passed.
5. Clean shutdown: the student user cannot call `systemctl poweroff` over SSH
   (polkit denies it), and the launcher's control transport is not reachable
   from a separate sandbox. The reliable maintainer workaround used was a
   privileged helper container:
   `docker run --rm --privileged --pid=host --network none -v /run:/run
   -v /nix/store:/nix/store:ro --entrypoint
   /run/current-system/systemd/bin/systemctl unkernel-lab-app:latest poweroff
   --no-block`.
   This is test infrastructure, not the student path (Ctrl+C in the launcher).
   Wait for `Guest powered off; disk writes flushed.` and launcher exit 0.

## Historical working tree and authorization

- The user authorized file edits, builds, local tests and local checkpoint
  commits earlier; do not push or publish. The latest user instruction was to
  move completed progress into this handoff and leave only the remaining work
  in `plan.md`.
- Checkpoints created this session: `nix-config` `7416c28` (desktop editor and
  restart evidence) and the parent commit carrying this handoff
  (`docs(lab): checkpoint desktop editor pass and continuation plan`). Both are
  local only.
- The root `.gitignore` containing `.scratch` is untracked and was not created
  or modified by this session; preserve it.
- `unkernel` HEAD changed externally before this session (gitlink from
  `b9db512` to `73856e9`, worktree clean). Do not include that pointer in a lab
  checkpoint without reviewing its owner's intent.
- The 8 GB capacity, real Windows/macOS, SMP and a fresh-disk first
  connection remain open. Do not infer acceptance from these Linux results.

## Historical implementation status (moved from plan.md, 2026-11-29)

- Added an isolated lab host, independently pinned NixOS build, and
  bundle/root package outputs. Existing emulator and personal host source was
  preserved.
- Added persistent-storage checks, Docker/OCI adaptation, SSH provisioning, a
  Node launcher, the four-service Compose example, and student/maintainer docs.
- NixOS assertions and complete system/bundle derivation evaluation pass. Six
  merged-configuration checks, six launcher tests, four application tests,
  Compose validation and Python lock checks pass.
- Corrected inherited boot configuration: disabled the personal emulator
  session in the lab and replaced its unconditional Nix registration script
  with the lab's persistent, guarded registration. Boot readiness passes; the
  existing browser emulator module is unchanged.
- The exact standard OpenObserve OSS ARM64 image runs in a separate Unkernel
  base-guest probe: health, ingestion and search succeed. The sparse data seed
  also grows to 16 GiB and preserves a marker across clean base-guest restarts.
- Nix daemon access now works through approved execution outside the sandbox.
  The first build reported an ARM64/x86_64 platform mismatch. A static QEMU
  interpreter from the pinned source now runs through a temporary ARM64 binfmt
  handler, authorized through the host authentication dialog. Custom ARM64
  derivations and the full image/bundle build completed successfully. The
  helper removed its temporary handler. Full NixOS boot, service readiness and
  clean shutdown pass. The real launcher works in a path with spaces, SSH
  student access passes, and concurrent-disk/occupied-port attempts fail
  safely.
- ARM64 containers, bridge/NAT, service DNS, published ports and image builds
  pass in the full guest. Embedded BuildKit required the same crun adapter as
  normal containers; this is now configured and checked. OpenObserve's real
  container passes health, ingest and search on persistent ext4 storage.
- Full Compose startup, real PostgreSQL create/list, application event
  delivery, logging outage/recovery and independent Caddy/app restarts pass.
  Corrected an overly short health probe and moved HTTP client setup out of
  the event deadline. The final image boots and preserves the full stack
  through an image update and another clean restart, including edited source
  and guarded Nix registration contents/mtime. Populated launcher startup
  takes 60.9–62.5 s; one run's launcher peak RSS was about 2.01 GiB, excluding
  desktop applications.
- Added normal Marketplace extension instructions, Python/Pylance
  recommendations and an editor interpreter setting. The guest's locked ARM64
  Python environment passes native imports (78.14 s in one run). Keep that
  environment at the project root so the app's reload watcher does not scan its
  packages. These source additions were not yet in a rebuilt bundle at the
  time.
- Later on 2026-11-29, a real desktop Remote-SSH session passed against the
  final image (see the evidence above): VS Code 1.148.0 edited and saved the
  remote project, ran `docker compose ps`, and reconnected after a clean
  restart. The client's fixed 60 s remote-extension-host deadline, the legacy
  installer's 15 s server-start wait and the slow exec-server download were
  diagnosed; the passing run used legacy mode, local server download, a
  pre-installed ARM64 server and a pre-started guest server. A fresh-disk first
  connection and Marketplace Python/Pylance installation were not yet
  validated.
- Host environment note: this session's command sandbox has a private,
  ephemeral `/tmp` and a read-only home, so test artifacts moved to the
  untracked `.scratch/` workspace. The final bundle is protected by a GC root;
  a full `nix-collect-garbage` freed 17.7 GiB on the nearly full root
  filesystem.

## Reference: original design brief (moved from plan.md)

The brief the implementation started from, kept for provenance. Remaining work
is tracked in [`plan.md`](plan.md); its References section applies to both
files.

### Agreed scope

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

### Proposed student experience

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

### Existing foundations and constraints

Several of these are now resolved; see the historical status above.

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

### Implementation sequence

Items 1–6 are complete and evidenced above; documentation item 7 continues as
remaining work in `plan.md`.

1. Establish a reproducible lab build (isolated lab host, pinned runtime and
   image inputs, bundle with runtime/kernel/root image, maintainer ARM build
   docs, student launcher path).
2. Boot systemd with networking and persistent storage (stage 2 as PID 1,
   guest IPv4 via Unkernel's direct Node socket backend, Nix store database,
   persistent ext4 data image, persisted home/SSH keys/Docker data, Docker
   bound to the data mount, clean shutdown and repeatable restart).
3. Integrate Docker Engine and Compose (systemd-managed Docker, student socket
   access, ported Debian runtime adaptations, bridge networking/DNS/NAT/port
   publishing, data root on ext4, tested resource settings, an ARM64 container,
   service-name communication, an outbound pull/build and published ports).
4. Add SSH and desktop VS Code access (OpenSSH plus ARM64 VS Code Server
   libraries, per-instance student key injected through the control transport,
   per-guest host keys on the data disk, loopback-only forwards with 2222 to
   guest SSH, separate SSH config/known-hosts, a validated real Remote-SSH
   session).
5. Create the minimal Compose example (Caddy HTTP reverse proxy, uv-based
   FastAPI with lockfile and health/create/list endpoints, PostgreSQL with named
   volume and health check, pinned OSS ARM64 OpenObserve, bounded non-fatal
   event delivery, instance-local credentials in an ignored env file, log
   rotation and memory budgets, portable Compose file).
6. Package the cross-platform Node launcher (pinned Unkernel dependency, no POSIX
   shell requirement, bundle-relative paths including spaces, writable data
   outside immutable assets, concurrency and port checks, CPU count only after
   SMP passes, readiness after systemd/storage/Docker/SSH, Ctrl+C shutdown with
   explicit forced fallback, fresh-instance workflow separate from persistent
   disks).
7. Document and distribute (student and maintainer instructions, packaged
   runtime/image with checksums and licenses, measured startup/memory/disk and
   tested hosts; artifacts prepared locally, publishing authorized separately).

### Validation and acceptance criteria (original list)

The open subset is tracked in `plan.md`.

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

### Decision gates (original list)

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
