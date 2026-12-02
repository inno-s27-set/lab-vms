# Archived Unkernel validation

These results cover the archived Roomette Go prototype.
[Current four-vCPU Node validation](../../vms/unkernel/VALIDATION.md)

## Three-CPU Go trial — 2026-11-30 UTC

Linux x86-64 host with 8 logical CPUs and 31 GiB RAM, Go 1.27.3, 3072 MiB
guest, full disk flushes, the existing hash-verified root image, and a
fresh dedicated data disk.
The launcher selected three CPUs with `--cpus 3`. SMP uses the bundled
kernel's ARM64 interpreter. The one-CPU mode uses native translation.

- Boot reached launcher readiness in **64.4 s**. Pinned SSH reported ARM64,
  systemd PID 1, CPUs `0-2` online, successful affinity to each CPU, zero
  failed units, persistent ext4 storage and Docker reporting three CPUs.
- Three concurrent Python jobs each summed the squares of 300,000 integers.
  All jobs pinned to CPU 0 took **9.655 s**. Spreading them over CPUs 0–2
  took **5.631 s**. This single comparison measures parallel execution in
  SMP mode, with Docker idle and no editor or browser.
- A fresh default-mode smoke test from the newly prepared bundle reached
  readiness in **18.5 s**. The same three Python jobs ran in **1.486 s**
  with one guest CPU and native translation. That smoke test ended with a
  clean poweroff. The startup and CPU workload checks used separate runs.
- Cold `docker compose up --build -d --wait` completed in **18 min 53.554 s**.
  BuildKit ran the app image's pinned dependency steps, PostgreSQL and the
  app passed their health checks, and all four services were running. Both
  host HTTP forwards returned healthy responses. The earlier one-CPU cold
  Compose run on this host took 193.209 s under separate run conditions.
  The three-CPU cold run ended with a clean poweroff and disk flush.
  The queued cached trial was canceled during boot at the user's request.
- Two earlier attempts stalled at systemd startup. A host trace showed CPU 0
  repeatedly raising the receive interrupt before NAPI could drain the queue.
  Coalescing each receive batch into one interrupt fixed the boot stall. Both
  failed test disks were retained after forced stops.

Logs are under `.scratch/go-smp/` with the prefix `three-cpu-retry`; the
diagnostic boot is in `debug-launcher.log`.

## Fresh standalone Go bundle — 2026-11-30 UTC

Linux x86_64 / Go 1.27.3, host RAM 32,542,824 KiB, one emulated ARM64 CPU,
3072 MiB guest memory, full disk flushes, unchanged pinned four-service workload.
Bundle `4phm34nvixkr66zrbapm2zx4a0y5i88z-unkernel-nixos-lab` was built from
`lab/default.nix` with independently verified pinned nixpkgs. Its GC root is
`.scratch/gcroots/lab-bundle-go-standalone` in the umbrella checkout. The
temporary ARM handler was removed. A writable copy and new instance both use
paths with spaces: `.scratch/lab-go-standalone bundle/instances/fresh lab/`.
Native preparation and launcher checksum verification pass. Root image SHA-256:
`e0ecebfba6b5e1bb1ea2334ec8bb32aaf9964af3a71a33cdb4f3caa3feaf46a4`.

- Fresh provisioned readiness **19.6 s**. ARM64, one CPU, systemd PID 1, no
  failed units, persistent ext4 storage, Docker root, Nix registration and
  freshly provisioned editor settings pass.
- Clean cold Compose pull/build/start **193.209 s**, exit 0, all four services
  healthy. No editor or browser was running during that command. Real database
  create/list, searchable events, logging outage with successful writes and a
  warning, logging recovery and independent Caddy/app restarts pass.
- Documented root `.venv` creation **8.216 s**. First desktop VS Code 1.148.0 /
  Remote-SSH 0.128.0 connection used default server settings and downloaded its
  own ARM64 server. GUI launch 06:07:35 UTC; actual edit/save/terminal and
  four-service assertions complete at 06:09:34 (**about 119 s**). The probe's
  0.465 s filesystem time starts after late activation. Temporary extension-host
  unresponsiveness and terminal startup errors occurred before the passing check.
- Python 2026.10.0 ARM64, Pylance 2026.4.1 and their Debugpy/Environments
  dependencies installed through Marketplace with successful signatures in
  **207.813 s**. The Python probe passes after **326.063 s**, including install:
  `/home/student/lab/.venv/bin/python`, native imports, Psycopg definition into
  `.venv`, and completion including `AsyncClient` among 95 items. This is about
  seven minutes after GUI launch, not immediate language readiness.
- A visible invalid-interpreter notification occurred although the Python API
  and environment-discovery logs resolved the correct runnable Python 3.13.18
  environment. The documented interpreter picker showed the recommended `.venv`;
  explicit selection cleared the warning. No interpreter path or runtime
  workaround was applied. The exact initial warning cause is not established.
- Two premature hover checks returned empty results before installation / before
  Pylance activation; both failures are retained. After initialization, real
  signatures/docs for `database`, `AsyncClient`, `AsyncConnection` returned in
  **3.243 / 5.248 / 0.251 s**, `passed: true`. A screenshot confined to the
  test editor also shows a rendered inferred-type tooltip. This proves working
  tooling after setup, not uniformly responsive first use.
- The actual desktop browser saved and displayed a new record. The second tab
  reached OpenObserve's login page; authenticated OpenObserve UI use was not
  asserted. Event ingestion/search were checked through the real service API.
- The first shutdown is clean, exit 0, disk flushed and lock released. Cached
  launcher readiness **24.9 s**; host OpenObserve/application health at
  **32.605 / 36.016 s** from launch. Real records/events, images, edited source,
  Nix registration contents/mtime and credential/login-key/guest-key hashes
  survive. No failed systemd units after restart.
- Explicit desktop reconnection passes the saved edit, integrated terminal and
  Compose assertions in about **56 s** from GUI launch. A new Python report
  passes in **115.800 s** from remote probe activation, about **180 s** from
  GUI launch: interpreter, native imports, definition and completion. An early
  reconnect hover fails before Pylance activation and is retained; the later
  hover report passes in **21.036 s**, with requests **3.791/12.333/4.531 s**.
  Reconnection therefore preserves functioning tooling, with noticeable initial
  analysis latency. No extension reinstall or server-setting override was used.
  An unchanged-session warm repeat passes in **0.791 s** overall, with requests
  **0.224/0.364/0.142 s**. Cached hover is responsive on this host.
- Combined host-process-tree capture has **221 complete samples over 442.559 s**
  (06:07:54–06:15:16 UTC), including Go, Node, desktop VS Code, Chrome and their
  children: simultaneous peak **6,807,392 KiB RSS / 5,367,834 KiB PSS**
  (6.49 / 5.12 GiB). Later samples have no browser and are excluded. This covers
  initial desktop setup/indexing with the running stack, excludes cold boot/build,
  and was taken on the 31 GiB host with unrelated workloads. A separate partial
  cold-build launcher/Go capture peaks at 3,295,520 KiB RSS / 3,267,074 KiB PSS.
  Neither is complete cold-workflow capacity evidence or an 8 GB usability result.

Raw evidence: umbrella `.scratch/evidence/{go-standalone-*,editor-go-standalone*,
python-go-standalone.json,hover-go-standalone*,browser-go-standalone*}` and
`.scratch/logs/go-standalone-*`. Real 8 GB, Windows and macOS tests remain
untested. Preserve the measured image and runner for reproduction.

## Standalone Go source checks — 2026-11-30

- The pinned nixpkgs source hash was independently rechecked and matches
  `default.nix`. All six merged module/derivation checks pass through a dummy
  store. The configuration excludes Home Manager, personal users and the
  browser emulator's transport; Docker/BuildKit still share the crun adapter.
- Seven Node tests and two Go lifecycle/initramfs tests pass. Launcher/helper
  syntax, guest shell syntax and whitespace checks pass. Compose validation,
  Python lock validation and all four mocked-database application tests pass.
- Linux x86_64 / Go 1.27.3: the native runtime was built from clean upstream
  revision `9dbf0440bcf699a2609bb5c070e976868c987286`, with embedded kernel
  SHA-256 `820bc1d4e6d38f09b4e258de42278f5e02d3bb4ab694961163f8dffc9e4e9f12`.
  New dedicated instance `.scratch/go-lab-migration fixed/`, path with spaces,
  one guest CPU, 3072 MiB, full disk flushes and embedded 16 GiB data seed.
  Provisioned readiness in 10.1 s; pinned SSH authentication, ARM64, `nproc=1`,
  systemd PID 1, no failed units and persistent Docker root pass.
- Fresh ARM64 Compose pull/build and all-four healthy pass, including native
  Python dependencies, application HTTP and OpenObserve health. Real database
  create/list, searchable events, logging outage preserving successful writes,
  logging recovery and independent Caddy/app restarts pass. Concurrent launch
  of the same instance is refused. A single Ctrl+C powers off cleanly, exits 0,
  flushes the disk and releases its lock.
- Cached restart readiness is 20.0 s. Real records/events, Docker image IDs,
  edited source, the Nix registration marker and its mtime survive; the source
  test marker remains, credentials/private login key/known-hosts are unchanged,
  and both host HTTP health endpoints pass. Evidence is under umbrella
  `.scratch/evidence/go-lab-relocation-*`; the completed report records each
  assertion and hashes its logs. These are launcher/stack checks, not editor
  or host-capacity measurements. Node RSS now excludes the Go runtime child.
- Earlier attempts are preserved failures: a sandbox-denied loopback listener,
  a checksum mismatch after source formatting, and a missing initramfs parent
  directory. The last caused the first test guest to boot without its session
  wrapper; that isolated disk was force-stopped and retained separately as
  `.scratch/go-lab-migration instance/`, with `clean: false`. The wrapper now
  supplies explicit parent directories and has a regression check. No retained
  integration or earlier Go-experiment disk was attached or changed.

These source and stack checks used a separate run from the desktop and
memory measurements above.

## Reproduce an archived run

Use the [Roomette maintainer instructions](maintainer/README.md) for the
standalone bundle. The earlier [isolated Go experiment](../../handoff/go-unkernel/README.md)
ran on a separate disk with the original Node image and its own provisioning
wrapper. The raw experiment reports remain under `.scratch/go-experiment/`.

The archived image uses the same crun wrapper for Docker and embedded
BuildKit through `DOCKER_BUILDKIT_RUNC_COMMAND`. Keep the adapter in sync
with the pinned Engine. Verify cgroup CPU, memory and I/O enforcement
before using Compose limits as capacity assumptions.
