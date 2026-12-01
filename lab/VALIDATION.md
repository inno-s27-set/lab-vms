# Local Unkernel validation

The current local laptop target is four-vCPU Node Unkernel. The Roomette
measurements below cover the older Go Unkernel prototype. Track the
remaining acceptance work in [the course plan](../plan.md).

## Public HTTPS Git clone on 2026-12-01 Moscow

The pinned Node Unkernel prototype used Node.js 25.9.0, the
`unkernel@0.2.0-261128-df6d726` package, the archived root image, and a fresh
data disk. Pinned SSH confirmed ARM64 and four online vCPUs with 3072 MiB
configured. From the student SSH session, Git 2.54.0 cloned the public
repository by HTTPS with default networking in **3.184 s**.

```sh
git clone --depth 1 https://github.com/octocat/Hello-World.git ~/git-clone-smoke
```

The shallow checkout had a clean working tree and passed `git fsck --full`.
Its HEAD matched the upstream `7fd1a60b01f91b314f59955a4e4d4e80d8edf11d`,
and its README SHA-256 matched the QEMU checkout. The launcher flushed the
disk, recorded `clean: true` and released its lock.
Evidence is in `.scratch/git-clone-smoke.C81CK5/unkernel/`.

## Four-vCPU Node Unkernel trial — 2026-12-01 Moscow

- On a Linux x86-64 host with eight logical CPUs and 31 GiB RAM, Node.js
  25.9.0 booted the archived `k2ydn227…` root image and npm package
  `unkernel@0.2.0-261128-df6d726`. The launcher selected four vCPUs and
  3072 MiB on a fresh 16 GiB data disk with disk flushes enabled.
  Launcher readiness took **22.9 s**. Pinned SSH verified an ARM64 guest
  with CPUs `0-3` online, successful affinity to each CPU, no failed
  systemd units and a mounted ext4 data disk. Docker 29.9.3 reported
  four CPUs and the guest provided Compose 5.6.1.
- Cloned the standalone observability exercise from a local Git bundle into
  `~/observability`. Setup downloaded the locked dependencies on ARM64.
  The private credentials file, Compose render and all four application unit
  tests passed. The archived prototype image also provisioned its own
  bundled example and used its existing system Docker daemon and crun adapter.
- From an empty image cache, one `docker compose up --build -d --wait` run
  took **6 min 29.082 s** while the host fetched QEMU build inputs.
  All four images reported `linux/arm64`, and both
  guest loopback health endpoints responded. The first record was saved in
  PostgreSQL. Its OpenObserve delivery timed out and the stream was absent
  from search at that point. A retry on the warm stack saved a second record
  and found its matching `record.created` event.
- Desktop VS Code 1.148.0 with Remote-SSH 0.128.0 opened the standalone
  checkout. The UI probe saved a remote Python edit and verified all four
  services through the integrated terminal. This took about **249 s** from
  desktop launch, including server setup, and **46.411 s** from probe activation.
- A second Git checkout served HTTP on guest loopback port 8181 alongside
  the first exercise. Both the database record and its matching
  OpenObserve event survived `docker compose down` and `docker compose up -d --wait`.
- A separate editor probe installed Python and Pylance from Marketplace,
  selected the checkout's `.venv` and passed native imports. Definition
  lookup timed out after 240 s. The report ended with `passed: false` after
  652.273 s from activation, before the completion check.
- At handoff the trial launcher had exited with a stale instance lock
  and no clean-shutdown report. The recovery trials below continued the
  restart, persistence and desktop forwarding checks.

Evidence is in `.scratch/unkernel-four-cpu.yfa44lrd/`.
[Reproduction](../handoff.md#reproduce-the-four-vcpu-node-unkernel-trial)

### Clean restart on the recovered maintainer copy

On 2026-12-01 Moscow, the earlier trial's stopped test disk was copied to
`.scratch/unkernel-four-cpu-recovery.UNJTpC/`. A preen check replayed
the journal and cleared one orphan on the copy. The earlier disk and lock
were retained. The copy used 3072 MiB, four vCPUs, and host threads 4–7
while the classroom guest used threads 0–3.

- The first recovered launch reached readiness in **147.9 s**. The checkout
  and source hash matched the earlier run. Record 2 and its OpenObserve
  event were searchable. The second Compose exercise served port 8181
  after a manual start.
- The first copied-disk run powered off cleanly and released its lock.
  The restart reached launcher readiness in **74.5 s**. Pinned SSH confirmed
  a new boot ID, ARM64 CPUs `0–3`, zero failed units, the same checkout and
  source hash, and the same SSH host key. Record 2 and its matching event
  survived the restart. The second exercise served again after a manual start.
- The recovered desktop session authenticated but repeatedly lost its
  Remote-SSH transport. The diagnostic profile used a longer SSH setup
  timeout and disabled Remote-SSH's local server. VS Code reported three
  port mappings. The HTTP checks timed out and the launcher exited with
  its lock still present.

Evidence includes `fsck.log`, `first-clean-last-run.json`,
`clean-restart.log`, and `clean-restart-persistence.log`.

### Desktop forwarding on a separate recovered copy

The stopped disk above was copied to
`.scratch/unkernel-four-cpu-editor.X3ey19/` on 2026-12-01 Moscow. An
ext4 preen check on the new copy replayed the journal and cleared an
orphan-file entry. The four-vCPU, 3072 MiB launcher ran on host threads
4–7 and reached readiness in **40.8 s**. Pinned SSH, the persisted record
and event, and the second service after a manual Compose start passed.

One isolated VS Code 1.148.0 window with Remote-SSH 0.128.0 reused the
installed ARM64 server and used a 120 s SSH setup timeout with the local
server disabled. The three loopback forwards returned HTTP 200 with
the expected bodies for the app on 8080, OpenObserve on 5080 and the second
exercise on 8181. During startup the renderer reported extension-host
keepalive and unacknowledged-message timeouts, followed by reconnects.
A simultaneous pinned SSH session delivered all 11 heartbeat lines in
55 s.

The language probe passed **206.4 s after activation**, about **295 s**
after desktop launch with the server and extensions already installed.
It selected the checkout's `.venv`, imported the native dependencies,
resolved `psycopg.AsyncConnection` into the checkout's `.venv`, and
returned 95 completions including `AsyncClient`. The Pylance log records
slow startup and parsing during the trial. The cause of the recurring
desktop timeouts remains open.

All three forwards passed again after the language report. The launcher
flushed the disk and released the instance lock with `clean: true`.
A read-only ext4 check passed after shutdown. Peak launcher RSS was
**2.99 GiB**, including its worker. Total host memory with the editor and
browser remains unmeasured.

Evidence includes `forwarded-http.json`, `python-report.json`,
`python-language-server.log`, `ssh-heartbeat.log`, `guest-editor-state.log`,
`clean-shutdown.json`, `final-fsck.log` and the isolated desktop logs.

## Clone-first Node image source on 2026-12-01 Moscow

- The opt-in ARM64 image drops the packaged example and provisions the
  student home and SSH key on persistent storage. The launcher uses the
  original Node tarball and kernel, with four vCPUs and a loopback SSH
  listener. Exercise port forwarding goes through VS Code.
- Both Nix configurations passed the seven merged configuration checks.
  The clone-first check confirmed the Node control service, absence of
  `/etc/lab/example`, and the crun adapter for Docker and embedded BuildKit.
  The staged launcher passed JavaScript syntax and checksum verification,
  offline npm installation, and six instance tests with the archived
  image used as a staging fixture.
- Nix rejected an image build on the x86-64 host at the ARM64
  `check-sshd-config` derivation with a platform mismatch. The host daemon
  had no ARM64 builder or emulation platform configured. Image realization,
  a fresh empty-home boot and the clone-first Compose trial remain open.
  [Build and staging procedure](../handoff.md#build-the-clone-first-node-unkernel-image)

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
  clean poweroff. The full one-CPU comparison is deferred to the next session.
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
unavailable here. Documentation-only repacks must retain this measured image
and runner; their output paths and hash comparisons belong in the umbrella
progress record. No student bundle is accepted or published.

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

These results do not establish editor readiness, total host memory, an 8 GB
laptop result or Windows/macOS support for the new packaged launcher. Old npm
installation and SMP results below belong to historical Node bundles.

## Historical integration evidence

| Check | Evidence / limit |
| --- | --- |
| Experimental Go host | User-authorized trial on Nov 30 Moscow: `go-unkernel` `9dbf044` / Go 1.27.3 / Linux x86_64, existing `k2ydn227…` root image, separate fresh 16 GiB disk, one guest CPU and 3 GiB memory. Kernel SHA-256 matches the npm bundle exactly. Provisioned `lab-ready` at 20.291 s; unchanged Compose pulls/build/startup plus application health at 210.459 s. SSH and host HTTP forwards pass. Real API/database/events/outage/recovery checks pass, followed by clean poweroff. Peak Go-process RSS 3,176,692 KiB (3.03 GiB), excluding desktop processes. No vsock host device: temporary boot-injected systemd probe replaces the Node exec/PTY provisioning path; active `lab-control` sleeps without vsock. Embedded Go data seed differs from the lab seed. This is not a controlled speedup benchmark, a student runtime change, editor evidence or an 8 GB result. Detailed evidence and helper source are in the umbrella checkout's `progress.md` and `handoff/go-unkernel/` |
| Experimental Go restart | Same dedicated disk, cached provisioned readiness 22.099 s, application health 43.097 s. `lab-stack-check.py --restart-check` passes records, events, image IDs, edited source and Nix registration contents/mtime; SSH identity unchanged, no failed units. Second clean poweroff and probe exit 0 at 22:22:35 UTC. Peak Go-process RSS 1,890,504 KiB (1.80 GiB); no desktop/editor capacity claim. Both experiment runs are stopped and the disk is retained |
| Pinned NixOS input | Release `26.05.15358.2ced669bc364`; extracted source SHA-256 verified against the pin now in `default.nix` |
| Experimental Go desktop extensions | Nov 29, 22:31–22:45 UTC / Nov 30 Moscow: restarted only the dedicated Go disk, same one-CPU/3 GiB guest and four-service workload. Isolated VS Code 1.148.0 / Remote-SSH 0.128.0 with default server settings installed its own ARM64 server; real source edit/save and integrated-terminal four-service assertion pass. Python 2026.10.0 ARM64, Pylance 2026.4.1 and Debugpy/Environments dependencies installed through Marketplace with signatures in 212.275 s. Remote probe `passed: true` after 320.745 s: automatic `/home/student/lab/.venv/bin/python`, native imports, definition into Psycopg's `.venv` source and completion including `AsyncClient` (95 items). User initially saw hover stuck at Loading during long Pylance analysis/indexing, then confirmed it displayed. A separate hover probe returned signatures/docs in 2.272/19.712/1.314 s; repeated requests after initialization took 0.099/0.245/0.091 s. Both hover reports pass. Guest CPU pressure avg10 reached 99.98%; memory pressure avg10 was zero, MemAvailable 963 MiB. This proves features after initialization, not responsive first use, Node-lab tooling, debugging, 8 GB capacity or other platforms. Raw reports and detailed conditions in umbrella `progress.md`; maintained probes in `handoff/python-probe/`. Go editor VM was left running for manual checks; the earlier two stack runs had stopped cleanly |
| NixOS evaluation | No failed assertions; complete ARM64 system and bundle derivations evaluate against that exact source, using a dummy store |
| Image and bundle build | ARM64 build succeeded on the x86_64 maintainer host using temporary static-QEMU binfmt; root image is 2.1 GiB apparent / about 1.5 GiB allocated. The handler was removed on successful exit |
| Full NixOS first boot | Built bundle in pinned Unkernel, one CPU, 3072 MiB: PID 1 systemd, no failed units, DHCP address/default route, ext4 data disk expanded to 16 GiB, `/home` bind, store registration, SSH provisioning and lab readiness pass |
| Docker daemon | ARM64 Docker 29.9.3 starts in the full NixOS guest; crun 1.27.1 selected, overlay2 root `/data/lab/docker`, student in Docker group; Compose 5.6.1 / Buildx 0.31.1 |
| Actual launcher and SSH | Offline local npm install, writable path with spaces, fresh instance ready in 43.5 s, generated SSH config authenticates student and permits Docker access; duplicate instance lock and occupied host port both rejected |
| Container integration | Busybox 1.37.0 ARM64 pull/run, default bridge DNS/outbound HTTP, user bridge service-name DNS, published guest port, BuildKit `RUN`/`COPY`, and execution of the built image pass |
| Two-CPU SMP integration | 2026-11-29 UTC / Nov 30 Moscow: retained dedicated disk, 3072 MiB, two CPUs. `nproc=2`, no failed units; ARM64 pull/run, default-bridge DNS/NAT, user-bridge DNS, published port and BuildKit `RUN`/`COPY` pass. Full database/event, logging outage/recovery and independent Caddy/app restart checks pass. A clean restart preserves records, events, image IDs, edited source and Nix registration contents/mtime. Launcher ready in 68.8 s, then 58.5 s on restart; application health follows later. Two CPUs adopted and rebuilt; fresh boot/default editor/Compose checks pass as recorded below; full rebuilt-instance persistence and Python feature checks remain pending |
| Two-CPU desktop editor | VS Code 1.148.0 / Remote-SSH 0.128.0, legacy mode, host download and pre-installed/pre-started server. First attempt raced server startup and failed. Retry passed persisted edit, integrated terminal and all four services: filesystem 86.711 s, complete 147.058 s. No fixed-60-second warning found in this retry's renderer log; this does not establish that SMP removes that deadline. Host file-watcher `ENOSPC` warnings occurred. Report `.scratch/evidence/editor-smp-retry.json`, SHA-256 `c03d97d1fff9473bf0380e7d115cc8c350b5f21941b4eb2187fe28cbe6133b67` in the umbrella checkout |
| Rebuilt two-CPU bundle | Bundle `k2ydn227pbdlissa04avi6f2bnkv4v3s-unkernel-nixos-lab`, built 2026-11-29 21:10–21:13 UTC from the verified pinned nixpkgs. Cached root image, new bundle derivation, temporary ARM handler removed. GC root registered, offline npm install and all checksums pass. Fresh disk ready in 41.5 s; assertions confirm systemd PID 1, two CPUs, ARM64, no failed units, Docker persistent data root and new `.vscode` files |
| Fresh default Remote-SSH | Same bundle on a new disk, no pre-installed/pre-started guest server. VS Code 1.148.0 / Remote-SSH 0.128.0 with no `useExecServer` or `localServerDownload` overrides. First actual GUI launch 21:18:32 UTC; CLI resolve 21.280 s, one resolver attempt; full 242,595,409 B ARM64 server downloaded in the guest, then unpacked and started. Server setup started 21:18:58.122, listening at 21:21:23.498 (145.376 s). Source access/edit at 21:22:29.8, integrated-terminal ARM64 command passed at 21:22:51.6 (about 4 min 20 s from GUI launch). One fixed-60-second warning and automatic reconnections occurred. Probe `passed: true`, SHA-256 `24f4dac0da1e31feedbf2ab3cf0268415c41833f4c7c81c2974bfa2802b7a2e2`. Probe's 0.198 s filesystem time starts after its late activation; it is not first-connection duration. Compose/Python tooling checks on this fresh instance are separate. Keep Remote-SSH defaults; this run did not require a guest warm-server helper |
| Fresh rebuilt Compose | All four services reached healthy state after the cold `docker compose up --build -d --wait --wait-timeout 900` on 2026-11-29, exit 0. Host timer 1782.054 s (29 min 42 s), 21:27:25–21:57:07 UTC. This is a confounded workflow duration: Marketplace installation overlapped, diagnostic editor reconnects left additional extension hosts temporarily, and a live `Fiel`/`Field` source typo prevented app startup until the user requested its repair. It is not a pristine cold-build benchmark. Docker's log reports base extraction 109.7 s, `pip install uv` 181.5 s, locked sync 17.8 s and image export 16.9 s. Real PostgreSQL/event/recovery/persistence tests on this new disk were not run before handoff |
| Fresh guest Python and Marketplace | README's uv sync 16.213 s, native imports 62.728 s. Remote window used VS Code's Marketplace install command, signatures verified; Python 2026.10.0 linux-arm64, Pylance 2026.4.1, Debugpy 2026.6.0 linux-arm64 and Python Environments 1.44.0 linux-arm64 installed successfully at 21:41:01 UTC, about 829.9 s after command start. Four signature checks took 295–320 s under concurrent Docker load. The maintainer probe timed out at 600.166 s before installation finished (`passed: false`), preserved as `.scratch/evidence/python-first-install-timeout.json`. Interpreter selection/completion/definition have not passed. Later loaded reconnects were slow; the four-service UI probe also failed after being started while the source typo kept the app/caddy unavailable. Installation alone does not close the language-tooling gate |
| Longer desktop memory capture | `.scratch/logs/fresh-tooling-stack-memory.{csv,json}`: 1296.2 s, peak simultaneous 6,085,884 KiB RSS (5.80 GiB), 4,790,553 KiB PSS (4.57 GiB), launcher/editor/browser trees and children on the 31 GiB host. Overlaps Marketplace, cold Docker build and diagnostic reconnects. Guest sample: MemAvailable 1,675,892 KiB, load 13.39 on two CPUs, no failed units; after old extension-host exit MemAvailable 2,307,696 KiB. CPU contention observed; memory exhaustion not established. Three captures and interruption/closed-process coverage must be reviewed before any capacity claim; neither a pristine full workflow nor an 8 GB result |
| Desktop memory interval | Two-CPU populated guest, desktop VS Code and separate Chrome profile with app/OpenObserve tabs on the 31 GiB Linux host. Six complete samples over 10.2 s before the test editor closed: simultaneous peak RSS 4,368,864 KiB (4.17 GiB), PSS 3,025,069 KiB (2.89 GiB), with all selected processes readable. Sum covers the launcher, editor, browser and their descendants; RSS double-counts shared pages, PSS apportions them. CSV `.scratch/logs/smp-desktop-memory.csv` in the umbrella checkout. This short interval excludes cold startup/build and Python/Pylance and is not an 8 GB usability result |
| OpenObserve container | Exact pinned OSS image passes health, JSON ingest and search inside Docker, with its database on a named ext4 volume; host forward 5080 also returns healthy |
| OpenObserve restart | Original ingested event and guest SSH identity survive clean shutdown and an image update |
| Full Compose startup | All four services reach readiness in the test project after correcting the app health probe; PostgreSQL initialization and application schema creation succeed |
| Application integration | Create/list against real PostgreSQL, event search, logging outage with HTTP success/warning, OpenObserve recovery and independent Caddy/app restarts pass; records and unrelated containers survive. Persistent source edit and restart baseline saved |
| Final image and full-stack persistence | Final image boots with the existing disk; saved PostgreSQL records, application events and Docker image IDs survive the update. A further clean restart of that same image preserves all of these plus the edited source hash and Nix registration contents/mtime; SSH identity remains pinned and no failed systemd units were reported after the image update |
| Cached populated startup | Final image ready in 60.9 s after update, 62.5 s on the next unchanged-image boot; four existing Compose services resume automatically. These launcher timings do not measure editor or application readiness |
| Launcher memory sample | Peak RSS 2,158,989,312 bytes (about 2.01 GiB) during the earlier final-image run with the stack and editor attempts; clean shutdown. A later 56-minute session with the full stack and desktop editor attempts peaked at 3,579,047,936 bytes (3.33 GiB), while the restart/reconnect run peaked at 1,831,088,128 bytes (1.71 GiB). All exclude desktop VS Code/browser and are not 8 GB usability results |
| Populated-disk restart | Existing final image and disk reported ready in 70.6 s after a clean shutdown, including Docker and all four Compose services resuming. Source hash and editor markers, PostgreSQL record id 1, its OpenObserve event, Docker images and all four services survived; clean halt exited 0 |
| Full NixOS shutdown | Readiness at 40.60 s; full probe 46.42 s, both ext4 devices unmounted, runtime exit `{code: 0, kind: "halt"}`. Node RSS at readiness 779,776,000 bytes; not peak/total host memory |
| Desktop VS Code Remote-SSH | Real VS Code 1.148.0 (commit `661626d0`) with Remote-SSH 0.128.0 opened `/home/student/lab` over the generated SSH config, edited and saved `app/main.py`, ran `docker compose ps` with all four services running in the integrated terminal, and wrote a probe report with `passed: true`. Remote filesystem ready after 92.3 s; probe complete after 210.2 s. The window first exceeded the client's fixed 60 s remote-extension-host ready deadline, then recovered by reconnecting. Test used `remote.SSH.useExecServer=false`, `remote.SSH.localServerDownload=always`, a pre-installed 1.148.0 ARM64 server and a pre-started guest server; the fresh-disk first connection is not yet validated |
| Editor restart/reconnect | After a clean guest shutdown and restart, a second probe asserted the persisted edit and passed (`filesystemReadySeconds` 91.3, `reconnect: true`, complete at 199.0 s) with the same four-service terminal check. Source hash and two edit markers were unchanged; PostgreSQL record id 1, its searchable OpenObserve `record.created` event, Docker images and all four services also survived. The populated-disk launcher reported ready in 70.6 s; clean halt exited 0; peak launcher RSS in this run 1,831,088,128 bytes |
| Merged configuration regression checks | Six pass: NixOS assertions, a single lab control transport, no personal emulator session, guarded persistent store registration, required storage ordering and the same adapter for Docker/BuildKit |
| Runtime installation | Local Unkernel tarball matches npm integrity; `npm ci --offline --ignore-scripts --no-audit --no-fund` succeeds |
| Launcher tests | Six tests pass: OpenSSH key parsing, instance locks and aliases, disk aliases, restart credentials, missing-key preservation, host-key pinning and SSH paths with spaces |
| Application tests | Four tests pass: commit before event delivery, log-delivery failure preserves success, invalid input does not write, commit failure is not reported as success. Database connections are mocked; these are not PostgreSQL integration tests |
| Python lock | `uv lock --check --offline` passes; Linux ARM64 and x86_64 wheel hashes verified from PyPI artifacts |
| Guest editor Python environment | Locked uv environment using Nix Python imports `pydantic_core`, `psycopg`, `fastapi` and `httpx` successfully on ARM64. One run without desktop editor startup took 78.14 s for these imports; this verifies native dependencies, not VS Code tooling |
| Compose | `docker compose config --quiet` passes with temporary validation environment values |
| Source checks | New Nix expressions parse/evaluate; new Nix files formatted; launcher syntax and guest ShellCheck pass |
| Data seed | Generated with the shipped sparse-template script. Pinned Unkernel grows its 64 MiB ext4 seed to a sparse 16 GiB device; a marker survives two clean worker-mode base-guest boots |
| Maintainer ARM emulator | Static QEMU 10.2.4 obtained from the pinned nixpkgs source starts and runs the pinned ARM64 Bash 5.3.9 through explicit invocation; this does not register binfmt or complete a Nix image build |

### Early OpenObserve compatibility gate

The standard OSS image `public.ecr.aws/zinclabs/openobserve:v1.2.0` was inspected
and its exact ARM64 layers were SHA-256 verified:

- Multi-platform index: `sha256:896361d533cac56ef346d940b1ddd6664e04d5f9606bd80b4a2e28069a33020e`
- ARM64 manifest: `sha256:0e75c705d0cc3fb01a5db76b31ae05f9ca1e85e773a3412dd034c8fded3ae56d`
- Runtime: `unkernel@0.2.0-261128-df6d726`, bundled kernel and base initramfs.

Its binary executed in an ARM64 Unkernel **base guest**, using the image's
libraries in a chroot, one CPU, and 3072 MiB configured guest memory. The
first service attempt on a 9p-mounted data directory failed on SQLite I/O.
Retesting with guest tmpfs for `/data` and guest proc/sys/dev mounts passed:

- `/openobserve --version`: `openobserve v1.2.0`, exit 0.
- `GET /healthz`: HTTP 200, `{"status":"ok"}`.
- JSON ingest into organization `default`, stream `lab`: HTTP 200, one
  successful record and zero failures.
- Search: HTTP 200 and the ingested `record.created` event returned.
- Guest poweroff: runtime exit `{code: 0, kind: "halt"}`.

In the ingest/search run, health was reached after approximately **19.7 s**;
Node process RSS sampled at health was **577,662,976 bytes** (about 551 MiB).
These are partial probe observations, not full-stack startup time, peak memory,
or proof of the 8 GB target. This probe used neither Docker nor NixOS nor
persistent ext4 for the OpenObserve database. Background optional downloads
reported unavailable network resources; local ingestion/search still worked.

The checked Compose memory settings are present in OpenObserve v1.2.0's
[configuration source](https://github.com/openobserve/openobserve/blob/v1.2.0/src/config/src/config.rs).
They bound selected application caches/memtables, not total RSS or enforced
container memory. Caddy 2.10.2, PostgreSQL 17.6, and Python 3.13.9-slim-bookworm
also have verified ARM64 manifests and pinned multi-platform index digests.

## Boot configuration corrections

Source evaluation exposed two inherited-module problems before a full boot:

- The lab enabled the browser emulator's terminal and its `home-manager-om`
  dependency. Both are now disabled in the lab; `lab-control` is its only
  enabled terminal transport. The browser emulator module is unchanged.
- Nix appended the emulator's ephemeral registration script to the lab's
  guarded script, causing an unconditional store import and profile update on
  every boot. The lab now replaces that script with `lib.mkForce`.

The first container build then exposed a separate runtime selection path:
Docker's embedded BuildKit used runc despite `default-runtime=lab-crun`, failing
on `bpf_prog_query(BPF_CGROUP_DEVICE)`. The pinned Engine source provides
`DOCKER_BUILDKIT_RUNC_COMMAND`; the Docker service now sets it to the same
adapter. A rebuilt image passes Dockerfile `RUN` and `COPY` and runs the result.
The configuration check keeps both runtime settings aligned. The hook is internal
to the pinned Engine and must be rechecked on upgrades.

The final merged configuration and complete system/bundle derivations evaluate
successfully after these changes. The first full NixOS boot and clean shutdown
also pass. Full-stack restart now preserves the guarded registration marker,
including its modification time. Run
`maintainer/check-config.nix` as documented in the source checks to detect these
regressions.

## Full-stack corrections

The first concurrent cold build/editor run exceeded the app health deadline:
the urllib-based check took 28.49 s to report a refused connection, while its
deadline was 5 s. The check now uses a smaller socket HTTP request, still
requiring `/health` HTTP 200, with a 30 s timeout and 120 s startup grace.
The test project reaches readiness with this configuration.

Record creation initially committed successfully but logged delivery timeout.
A controlled measurement separated HTTPX client setup (4.87 s) from actual
OpenObserve ingest (HTTP 200 in 0.52 s). The app now creates one client in its
lifespan, outside the per-event two-second deadline, and closes it on shutdown.
Actual record/event delivery then passes. All four app regression tests pass;
the commit-order test now exercises the real delivery function with a mocked
HTTP client. The final image build including these source changes succeeded;
the helper removed its temporary ARM handler. That final image now passes boot,
an image update preserving the existing stack, and a further clean restart.

## Blocked or pending

### Editor environment placement

Students can install Python/Pylance normally through VS Code's remote Extensions
panel. Nix-packaged extensions are optional for version pinning or prepackaging;
the guest still needs runtime libraries and ARM64-compatible native dependencies.
Source now includes extension recommendations and a default interpreter at
`/home/student/lab/.venv`; these additions were rebuilt into bundle `rzgq1x9y…`
on 2026-11-29 UTC; the subsequent two-CPU bundle passes fresh boot and default
editor/terminal checks. Existing projects
are preserved by provisioning and do not automatically receive new examples.

Keep the editor environment outside the container's `app/` bind mount. The
installed Uvicorn `StatReload.iter_py_files` recursively scans `*.py` there.
The earlier editor environment added 454 Python files to that scan. After moving
it to the project root, only two project Python files remain; the reload parent
used 0.28 CPU-seconds in a 10.01-second guest sample. There is no matching timed
before sample, and this does not establish the cause of the editor timeout.

The earlier resumed desktop attempts exceeded VS Code's fixed 60-second
remote extension-host ready-message deadline and produced no usable report.
The guest login shell separately took 5.105 s; server logs also reported shell
environment timeouts under editor startup load. Extension packaging has not
been shown to fix startup. A later session with a warm, pre-installed server
did exceed the same deadline, but the window reconnected and both the first
and post-restart probes then passed the editing, terminal and Compose
assertions recorded above. The remaining editor gaps are the fresh-disk first
connection, Marketplace Python/Pylance language tooling, and measuring total
host memory with the desktop editor.

The separate Go runtime trial now validates Python/Pylance interpreter,
completion, definition and hover through a real remote window (table above).
Initial hover could stay at Loading while Pylance indexed; repeated requests
after initialization took 0.09–0.25 s. Repeat these assertions on the standard
Node lab and assess initial readiness before closing that acceptance gate.

### Remaining acceptance gates

- **Build completed:** Nix daemon access works with approved execution
  outside the sandbox. The initial build reported `Reason: platform mismatch`.
  A retry using a temporary ARM64 binfmt handler and a privileged Nix client
  with `--extra-platforms aarch64-linux` successfully built the lab system,
  root image and bundle. The first boot probe passed with a separate persistent
  test disk. A writable bundle copy in a path with spaces is now being tested
  through the actual launcher.
- **Host architecture:** static QEMU 10.2.4 supplies the temporary ARM64 handler
  on this x86_64 host. Authentication through `pkexec` succeeded; passwordless
  sudo remains unavailable. The helper removed its handler after successful build.
  No permanent host configuration was changed. Host Docker is not a lab
  prerequisite; Docker validation belongs inside the Unkernel guest.
- **Resource limits:** Docker reports no memory/swap, CPU quota/shares/cpuset,
  or I/O limit support. Compose application budgets are not enforced container
  limits. Full-stack capacity must be measured.
- **Full Compose integration:** startup, real API/database/event flow and
  OpenObserve/Caddy/app recovery pass. The final image includes the health/client
  fixes and passes full guest restart with the saved project, records/events,
  image IDs, guarded Nix registration and SSH identity.
- **Desktop VS Code:** fresh default first connection now passes without a
  maintainer server-warm step, as recorded above. Keep defaults provisionally;
  loaded use with the complete stack and Python/Pylance still requires a clean
  language-feature and editor-terminal pass. Fixed 60 s warnings persist.
  The earlier legacy installer also has a 15 s start wait; old warm-server
  evidence does not establish a better fresh path. Marketplace installation
  completed, but its ten-minute diagnostic timeout and later reconnect failures
  are retained as failures. Stop stale diagnostic sessions before retesting;
  correlate connection IDs with the isolated client logs and never kill an
  unidentified user's extension host. `nixos-vscode-server` is not integrated:
  the image supplies nix-ld. The upstream module fixes downloaded binaries;
  enabling it alone does not pre-install the client-matching server.
- **Capacity:** partial process-tree RSS/PSS and cold workflow timing are now
  recorded, with concurrent installation, source editing and stale-session
  confounders. Clean cold/cached workflow timing, steady loaded usability and
  a real 8 GB laptop result remain open. Resource limits are still unverified.
- **Platforms:** actual Windows/macOS sessions and a real 8 GB laptop are
  unavailable on this Linux maintainer host and remain untested. Two-CPU
  integration now passes as recorded above; the source launcher defaults to two
  CPUs, with rebuilt-bundle validation still pending.
- **Distribution:** source and diagnostic checkpoints were committed locally;
  no archive was published and nothing was pushed.

The [maintainer acceptance procedure](maintainer/README.md) records how to
retest these gates if the user resumes Unkernel work. The partial checks above
leave the original acceptance criteria open.
