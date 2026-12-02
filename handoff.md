# Current continuation — course VMs

Start with [the plan](plan.md) and [progress](progress.md). Use the
[classroom build and clone instructions](vms/qemu/README.md) for QEMU/KVM
and the [department handoff](vms/department.md) for IT-provisioned guests.
QEMU and department NixOS guests use the shared student profile. The
four-vCPU local Unkernel trial uses the Node runtime and a dedicated test
disk. Roomette and the retained prototype instances stay archived.
Students clone the [exercise](exercises/observability/README.md) inside
the VM on every target.

## Continue student NixOS rebuild validation

Review `git status` before checkpointing. `TODO.md` was already untracked.
Use only new test overlays and data disks. The retained templates and
instances were kept. The current VM flake uses one locked `nixos-26.11`
revision for QEMU and Node Unkernel. Use the build commands in each VM
README to obtain images for the shared revision.

Both local images install `/etc/nixos/configuration.nix` with its imports
and grant guest sudo to `student`. The QEMU starter imports
[`vms/qemu/system.nix`](vms/qemu/system.nix), which shares the UEFI, root
and ESP settings between image build and in-guest evaluation. The QEMU
image also ships the pinned editor catalog so an unchanged editor setup
can evaluate without fetching the catalog in the guest. Both local targets
set the pinned nixpkgs on the login search path and in `nix.conf` for sudo.
Keep the nixpkgs store name stable across repeated rebuilds.

For Node Unkernel, [`unkernel.nix`](vms/unkernel/nix/unkernel.nix) chooses
the persisted system profile at boot and falls back to the baked generation
if its `init` is unavailable. The registration service initializes a real
Nix generation and roots the baked init and closure for fallback. The
archived Go configuration leaves this option disabled. The Node package,
kernel and base initramfs still use the retained bundle.

1. Check the standard and preloaded builds for the shared pin under
   `.scratch/shared-nixpkgs/`. If an output link is absent, resume the
   corresponding build using the [QEMU instructions](vms/qemu/README.md#build-and-provision).
   Run `qemu-img check` on both templates. Pass `.scratch/shared-nixpkgs/qemu`
   to the smoke script below and use a separate overlay for the preload check.

   The earlier standard QEMU image at `.scratch/classroom-image-student-rebuild`
   passed the rebuild workflow on a fresh four-vCPU, 4096 MiB KVM overlay.
   See the [QEMU rebuild evidence](vms/qemu/VALIDATION.md#student-rebuild-configuration-on-2026-12-02-moscow).
   The updated preloaded variant still needs a fresh boot to check its
   packaged rebuild inputs. Use the [preloaded build command](vms/qemu/README.md#optional-vs-code-server-preload).

   To repeat the [shared rebuild check](vms/README.md#verify-guest-rebuilds)
   on this host, run `.scratch/rebuild-validation/qemu-smoke.sh` with Bash,
   an unused loopback SSH port and the desired image output directory.
   It creates a new overlay and seed and checks the Git revision and a
   rootless Compose volume across both reboots. It uses a temporary IPv4
   relay if default guest DNS cannot resolve the Nix cache.
2. Realize the [Node root image](vms/unkernel/README.md#build-the-clone-first-node-unkernel-image)
   with an ARM64-capable Nix builder. The x86-64 daemon returned a platform
   mismatch for ARM64 derivations. Stage the new root image with the pinned
   Node bundle and a fresh instance. Run the shared check using a clean
   launcher stop and relaunch of the same instance for each boot. Check
   profile initialization, fallback on a separate disposable instance,
   Docker with the crun adapter, SSH and data persistence.
3. Apply the [department provisioning instructions](vms/department.md)
   on the pilot guest when IT supplies it. Keep the department boot and
   network modules, the exact input pin and the VM's configuration on its
   persistent disk. Run the shared rebuild check on the actual platform.

Both QEMU variants and the Node, archived Go and department module checks
evaluated against the pinned inputs. The host-local expression
`.scratch/rebuild-validation/evaluate.nix` also checked the local Nix search
paths, the student sudo rule, and parity of the two QEMU system closures.
The companion `source-smoke.sh` passed. It evaluated the QEMU package and
the files produced by the ARM64 configuration package's build command.
The unedited starters matched their image system derivations. A marker
edit changed each derivation. The archived Go system and root image
derivations matched the pre-rebuild baseline. The outputs are in
`.scratch/rebuild-validation/source-smoke-final.log` and
`.scratch/rebuild-validation/arm-config-final.log`.

## Repeat the clone-first validation

The four-vCPU KVM clone in `.scratch/course-clone-first.rIyRIq/guest/`
powered off after its reboot and persistence checks. The image GC root
is `.scratch/classroom-image-clone-first`. The desktop forwarding report,
language report and overlay check are in the same guest directory.
[Validation evidence](vms/qemu/VALIDATION.md#clone-first-classroom-image-on-2026-12-01-moscow)

For a repeat, use a fresh overlay and NoCloud seed and follow the
[classroom boot procedure](vms/qemu/README.md#boot-a-local-qemu-clone).
Use one isolated VS Code window to run `python3 setup.py` and the Compose
exercise. The two local Git bundles are in the original suite directory.
The suite's `clone-language-probe-corrected.vsix` targets
`/home/student/observability`. Install it on the test guest after installing
the course extensions. Create `.run-python-probe` in the checkout, then
open or reload that folder in the remote window. Require `passed: true`,
a psycopg definition in the checkout's `.venv`, and completion including
`AsyncClient`. Reboot and check both checkouts and persisted data before
powering off and verifying the overlay.

The next network test uses another supported host network. Record DNS,
Git, registry and Python package access with QEMU's default resolver first.
If default DNS fails, retain the failing check and repeat with the
temporary IPv4 relay during clone, setup and image pulls.

The exercise bundles are local test inputs. Course Git hosting, student
repository access and the department pilot are open.

## Continue the local Node Unkernel trial

Use the [clone-first image and staging procedure](vms/unkernel/README.md#build-the-clone-first-node-unkernel-image)
or the [pinned four-vCPU baseline](vms/unkernel/README.md#reproduce-the-four-vcpu-node-unkernel-trial).

## Repeat the ARM64 editor diagnostics

The first recovered test at `.scratch/unkernel-four-cpu-recovery.UNJTpC/`
showed persistence across a clean restart. Its launcher later exited
with a stale lock. The earlier disks and locks are retained.

A separate recovered copy at `.scratch/unkernel-four-cpu-editor.X3ey19/`
passed desktop forwarding for all three endpoints, the Python definition
and completion checks, and clean shutdown. Its `editor-data` profile
used the existing ARM64 server, disabled Remote-SSH's local server and
set a 120 s SSH setup timeout. The client still logged extension-host
keepalive and unacknowledged-message timeouts during startup. A pinned
SSH heartbeat stayed responsive through the same session.
[Recovery and editor evidence](vms/unkernel/VALIDATION.md#desktop-forwarding-on-a-separate-recovered-copy)

The first two extension-host timeouts preceded Pylance client startup.
The recovered guest also logged an existing VS Code workspace lock. Compare
fresh editor profiles on dedicated clone-first test disks with Python and
Pylance disabled and enabled. Use one isolated desktop window at a time.
Collect timestamped renderer, extension-host and Pylance logs alongside a
timestamped pinned SSH heartbeat. [Timeout timeline](vms/unkernel/VALIDATION.md#timeout-timeline-reviewed-on-2026-12-02-moscow)
Match VS Code's reported port mappings against HTTP responses and require
a fresh guest language report with `passed: true`. After testing,
verify the launcher PID against its instance path, request one clean
interrupt and check for `clean: true` and release of `running.lock`.

## Earlier bundled-exercise trials

The NixOS 26.11 beta templates below are from the earlier bundled exercise
trials.

- Standard image with the five pinned VSIX archives at
  `.scratch/classroom-image-26.11-beta-vscode/classroom-nixos.qcow2`.
- Current optional preload image at
  `.scratch/classroom-image-26.11-beta-vscode-baked/classroom-nixos.qcow2`.
  The image build installs the matching server, bootstrap and five course
  extensions into the student's profile.
  [Build, pin refresh and test recipe](vms/qemu/README.md#optional-vs-code-server-preload)

The build-time trial uses `.scratch/classroom-baked-benchmark.6FsZx1/`.
Its `compare.sh` runner checks the installed profile against the Nix build
output and records boot and desktop timings. `build-on-tmpfs.nix` stages
temporary image files in the Nix sandbox's RAM-backed filesystem on this
host. Use a fresh suite and unused ports when repeating the trial.

The earlier first-boot benchmark measures desktop launch through a passing
language report after the workspace and locked virtual environment are provisioned.
Authenticated SSH readiness is a separate boot measurement. The first two
trials use the isolated VS Code 1.148.0 Stable desktop. The additional trial
uses `/usr/bin/code` (1.141.0 Stable). All use Remote-SSH 0.128.0 with Exec
Server enabled. The matching preload disables desktop downloads to prove
reuse. The standard image and mismatched desktop allow desktop downloads.

The earlier first-boot preload installed the matching server, bootstrap and
five course extensions as `student` before SSH started. That base and its
three overlays were retired on 2026-12-01 Moscow. The reports, timings,
standard-image overlay and runner scripts are under
`.scratch/classroom-ready-benchmark.MkLw9O/`. The runners use `boot.sh`,
`check-preload.sh` and `desktop.sh` from `.scratch/classroom-preload.p8vJap/`.
To repeat the first-boot trial, rebuild its historical template and copy the
runner scripts into a new suite. Use fresh directories, unused loopback ports,
new NoCloud seeds and keys, and private UEFI firmware variables. Run from the
repository root with host KVM, loopback SSH and desktop access. Retain the GC
roots for any backing images used by preserved overlays.

# Archived continuation — Go Unkernel CPU count

Updated 2026-11-30 UTC. The three-CPU results are in
[archive/roomette/VALIDATION.md](archive/roomette/VALIDATION.md). The trial used Go Unkernel checkpoint
`0656b85360b100c99e4052d833d17883c41d1ae7`.
The launcher defaults to one guest CPU and accepts `--cpus 3`. Both modes
use 3072 MiB of guest memory. The SMP kernel interprets ARM64 user code.
The single-CPU kernel uses Go Unkernel's native user-code translator.

The prepared Linux x64 test bundle is `.scratch/go-smp/prepared/lab/`. It
uses the existing protected NixOS root image. For a new test, run from the
umbrella checkout and select an unused instance path:

```sh
node .scratch/go-smp/prepared/lab/launcher.mjs --cpus 3 \
  --instance .scratch/go-smp/another-test-instance
```

The three-CPU test instance is `.scratch/go-smp/three-cpu-retry-instance/`.
The one-CPU comparison uses `.scratch/go-smp/single-baseline-instance/`.
Keep the failed boot disks and older retained instances and GC roots. The
launcher's ports are fixed. Check for an active owner before restarting
either test instance. Logs and the trial commands are under `.scratch/go-smp/`.
Use Ctrl+C once for clean shutdown and check `last-run.json`.

This attempt recorded a short one-CPU smoke test and a full three-CPU cold
Compose run. The one-CPU comparison was the next planned test at the time.
Three independent Python jobs demonstrated parallel execution within SMP mode.
The full editor/browser performance comparison and the 8 GB laptop and
Windows/macOS acceptance gates remain open.

# Archived continuation — standalone Go lab

Updated 2026-11-30 UTC. See the [Roomette runbook](archive/roomette/maintainer/README.md)
and [validation](archive/roomette/VALIDATION.md). This trial used pinned Go
Unkernel, one ARM64 guest CPU, 3072 MiB and full disk flushes.

## Test instance at the time of the run

The standalone Go guest and its isolated desktop editor were left running for
manual inspection at that handoff. This record does not establish their present
process state. The wrapper, instance and editor profile used were:

```text
.scratch/lab-go-standalone bundle/
.scratch/lab-go-standalone bundle/instances/fresh lab/
.scratch/vscode/user-data-go-standalone/
```

The first run shut down cleanly and released its lock; this is the second run
on that same dedicated disk. Its `last-run.json` describes the completed first
run, not the running session. Determine current ownership from `running.lock`
and verify the process before signalling it. One SIGINT to the Node launcher
requests normal poweroff; wait for `Guest powered off; disk writes flushed.`,
exit 0 and lock removal. Never reuse a PID from an earlier handoff.

SSH uses that instance's generated `ssh_config`, alias `unkernel-lab`. Host
network access outside the restricted sandbox is required. Never print
`instance.json`, `id_ed25519` or the guest `.env`.

## Latest evidence and next work

- Built `4phm34nvixkr66zrbapm2zx4a0y5i88z-unkernel-nixos-lab`, protected by
  `.scratch/gcroots/lab-bundle-go-standalone`. ARM handler removed. Fresh
  readiness 19.6 s; clean cold Compose pull/build/start 193.209 s. Full real
  database/event/outage/service recovery passes.
- The final documentation repack's Nix output
  `7hmkim4r6dl3js4wfn67p4q8kx5i260p-unkernel-nixos-lab` was retired on
  2026-12-01 Moscow. Its prepared copy is
  `.scratch/lab-go-validated bundle/`. Only README/validation text differs;
  every other checksum, including root image and native runner, matches the
  tested copy.
  `.scratch/evidence/go-standalone-final-report.json` records the comparisons
  and ten passing reports. Both temporary build handlers were removed.
- Fresh default desktop editor, interpreter/native imports/definition/completion
  and initialized hover pass. The invalid-interpreter warning reported by the
  user cleared after selecting the recommended project `.venv` through the
  documented interpreter picker. Initial discovery already resolved the correct
  executable; the exact initial warning cause is not established. No runtime
  workaround or hidden interpreter setting was applied. Failed premature hover
  reports remain in `.scratch/evidence/`.
- Clean restart preserves source, records, events, Docker images, Nix registration
  contents/mtime and credential/login-key/host-key hashes. Cached launcher
  readiness 24.9 s, service health 32.6–36.0 s. Explicit desktop reconnect and
  new Python/hover reports pass; initial analysis still takes minutes.
- Evidence prefixes: `.scratch/evidence/go-standalone-*`,
  `editor-go-standalone*`, `python-go-standalone*`, `hover-go-standalone*`,
  `browser-go-standalone*`; logs `.scratch/logs/go-standalone-*`. Require fresh
  `startedAt`, `passed: true` and every asserted observation. Early hover
  failures are expected diagnostic attempts before Pylance activation, not passes.
- Complete desktop memory coverage is only 06:07:54–06:15:16 UTC, 221 samples;
  exclude the later browser-absent rows. Peak simultaneous RSS/PSS 6.49/5.12 GiB.
  This excludes cold boot/build and does not establish 8 GB usability.
- Complete workflow/capacity and actual 8 GB, Windows and macOS tests were
  pending at handoff. A documentation-only final repack is recorded
  in `progress.md` after hash comparisons. Keep all disks and GC roots.
- The Git indexes changed externally during validation, including staging of
  the user `.vscode/settings.json`. The user then requested commits in both
  repositories. Personal cleanup is checkpoint `2cf7941`; the root checkpoint
  includes the standalone lab, records, new personal-config pointer and already
  staged VS Code setting. `TODO.md` and the external `unkernel` pointer change
  remain uncommitted. No push, publication or student-bundle acceptance is
  authorized.

The continuation below is archived Node-era procedure. Its process state,
source paths and pending-editor claims do not describe the current Go instance.

# Archived continuation — Node lab prototype

Updated 2026-11-30 Moscow / 2026-11-29 ~22:00 UTC. The user asked to record
important results/procedures and let another session continue. Read this file,
`AGENTS.md`, `plan.md`, the executive state of `progress.md`,
`archive/roomette/VALIDATION.md`, and `archive/roomette/maintainer/README.md` first.
The predecessor is preserved at `handoff/rebuild-smp-20261129.md`.

## Safe stopping state

**Later Go editor trial:** the primary Node guest below remains stopped, but
the separate Go experiment disk was restarted for desktop extension validation.
Python/Pylance interpreter, native imports, definition, completion and hover
pass; initial hover was slow during indexing. The Go VM and isolated editor
were left open for manual checks. See the current `progress.md` for active
paths, evidence and the runner deadline before starting another guest.

- **The guest is stopped cleanly.** The launcher received SIGINT (its normal
  Ctrl+C handler), printed `Guest powered off; disk writes flushed.`, exited 0,
  and released `running.lock`. Final `last-run.json`: `clean: true`, duration
  2749.992 s, peak launcher RSS 3,567,251,456 B. A copy is in
  `.scratch/evidence/fresh-default-last-run.json`.
- All sampler summaries were flushed. The isolated test editor was closed;
  the separate Chrome test process had already exited by cleanup. No personal
  VS Code profile was changed by the agent. Never reuse the old PIDs below.
- **Keep both persistent disks and all three bundle GC roots.** No instance was
  deleted, reset or attached concurrently. Do not run `git clean -x`.
- No push, publication, release or bundle acceptance is authorized. Local
  checkpoints are allowed. Preserve the external `unkernel` gitlink and user
  files `.vscode/` and `TODO.md`; they appeared during this session and were not
  created or edited by the agent.
- The Unkernel checkout advanced externally during this work. At final review,
  the root recorded `61519ce4…` and the checkout was `6bde669dbd8b6170c6be3c0eaf63a74d61855b38`.
  That pointer difference is preserved and excluded from the lab checkpoint;
  the lab still uses its pinned npm runtime, not this checkout.

## What passed

1. **Two-CPU SMP:** retained integration disk, old tested root image,
   `.scratch/lab-bundle-smp` wrapper. `nproc=2`, no failed systemd units, ARM64
   pull/run, default bridge DNS/NAT, user-bridge service DNS, published port and
   BuildKit `RUN`/`COPY` all passed. Full application/database/event,
   OpenObserve outage/recovery and independent Caddy/app restart checks passed.
   A new persistence baseline was created because the prior baseline named in
   the predecessor handoff was absent. Clean restart preserved records,
   events, image IDs, source hash and Nix registration contents/mtime. Ready
   68.8 s, then 58.5 s. Both runs clean. Source launcher now uses **two CPUs**.
2. **SMP editor:** VS Code 1.148.0 / Remote-SSH 0.128.0, legacy settings and
   warm server. First attempt raced server startup and failed; retry passed
   persisted edit, integrated terminal and four-service assertion. Filesystem
   86.711 s after probe activation, complete 147.058 s. No fixed-60-second
   warning in this retry; this does not prove SMP removes that deadline.
3. **Rebuild:** new two-CPU bundle
   `/nix/store/k2ydn227pbdlissa04avi6f2bnkv4v3s-unkernel-nixos-lab`.
   Only bundle derivation rebuilt, root image cached. Temporary ARM handler
   removed. Offline npm install, all checksums and GC-root registration pass.
4. **Fresh rebuilt boot:** new disk at the path below; readiness **41.5 s**.
   Assertions verify systemd PID 1, ARM64, two CPUs, no failed units, Docker
   persistent storage root and newly provisioned `.vscode` recommendations/
   interpreter settings.
5. **Fresh default first Remote-SSH connection:** no pre-installed/pre-started
   server and no legacy server-setting overrides. Actual editor launch
   21:18:32 UTC, initial CLI resolve 21.280 s, full ARM64 server setup
   21:18:58.122–21:21:23.498 (145.376 s), remote file/edit at 21:22:29.8,
   integrated terminal passed at 21:22:51.6: **about 4 min 20 s overall**.
   One fixed-60-second warning and automatic reconnects occurred. Probe passed.
   Its `filesystemReadySeconds=0.198` starts after late activation, not at GUI
   launch. A subsequent reconnect passed its lighter terminal check at 50.620 s.
6. **Python environment / Marketplace installation:** README's uv sync
   16.213 s, ARM64 native imports 62.728 s. Marketplace command was invoked
   from the actual remote extension host through
   `workbench.extensions.installExtension`, with signatures enabled. Python
   2026.10.0 linux-arm64, Pylance 2026.4.1, Debugpy 2026.6.0 linux-arm64 and
   Python Environments 1.44.0 linux-arm64 completed at **21:41:01 UTC**,
   **829.9 s (~13 min 50 s)** after command start. Four signature verifications
   took 295–320 s each while Docker extracted images. This is installation
   evidence, **not a language-feature pass**.
7. **Fresh Compose eventually healthy:** cold `docker compose up --build -d
   --wait --wait-timeout 900` exited 0 at 21:57:07 UTC, all four healthy.
   Host elapsed **1782.054 s (29 min 42 s)**. This includes concurrent
   Marketplace installation, extra diagnostic sessions and a temporary source
   error. Do not report it as a pristine cold-build benchmark.
8. Source checks: six launcher tests, six merged-configuration checks and Node
   syntax checks pass. No app source was changed in the repository.

## What failed / needs care

- The Python probe timed out after **600.166 s** waiting for the Marketplace
  install, before it eventually completed. The failed report is preserved at
  `.scratch/evidence/python-first-install-timeout.json`. **Interpreter
  selection, go-to-definition and completion have not passed.** The final guest
  `.python-probe-report.json` still contained this old failed report at handoff.
- A later UI four-service probe failed: its terminal assertion ran while the
  source typo kept the app unhealthy and Caddy unavailable. It sends the
  terminal command once and then polls the marker; fixing the app later cannot
  make that already-failed command count as a pass. Rerun the real probe.
- During manual interaction, `app/main.py` had `from pydantic import BaseModel,
  Fiel`. This caused a real ImportError and blocked app health. The user said
  **"fix typo"**; the agent restored only `Field`, preserving other edits.
  App reloaded and the stack became healthy. Do not overwrite the project with
  a fresh example. This editing interval confounds timing.
- Diagnostic reloads/reconnects left old remote extension hosts running while
  new ones started. This added load; do not interpret the loaded attempts as a
  clean single-window benchmark. Old host 1042 / Pylance child 1622 eventually
  exited; verified old diagnostic host 2137 was terminated after matching its
  connection ID `97af5b5c` to the closed isolated client log. Current-at-that-time
  host 2449 corresponded to `4b102f3d`; a later log mentioned PID 2804. **These
  PIDs are now obsolete because the guest has powered off. Never kill an
  unidentified extension host or reuse old PIDs.** Logs:
  `.scratch/logs/fresh-extension-host-ownership.log`,
  `.scratch/logs/fresh-diagnostic-cleanup.log`.
- Final new extension-host log had only startup/lock-acquired messages; its
  Python probe did not produce a new result. Fixed 60 s warnings, startup
  responsiveness and loaded language-tooling remain open.
- Host file watchers hit `ENOSPC` (`max_user_watches=65536`). Host settings and
  unrelated processes were left unchanged. Use only test-window screenshots;
  never capture the user's whole desktop.
- `.scratch/tools/reload-editor.sh` was an experimental xdotool diagnostic,
  followed too quickly by a full client restart. Do not rely on it. Prefer one
  clean session, an explicit probe retry command/watcher, or a genuine graceful
  close after completed reports. Avoid repeated abrupt client restarts while
  extension initialization is still running.

## Durable artifacts

| Path | Meaning |
| --- | --- |
| `.scratch/gcroots/lab-bundle` | Original tested `ms6qjsj…` bundle |
| `.scratch/gcroots/lab-bundle-two-cpu` | Current tested `k2ydn227…` bundle |
| `.scratch/lab-bundle-two-cpu/` | Writable current wrapper, installed dependency, all checksums verified |
| `.scratch/lab-bundle-two-cpu/instances/fresh-default/` | **Primary continuation instance**, stopped; 16 GiB sparse disk (~3.6 GiB allocated), installed server/extensions/.venv and Docker stack |
| `.scratch/lab-bundle/instances/integration/` | Earlier retained populated disk, stopped; use only for reproducing older SMP/persistence evidence |
| `.scratch/lab-bundle-smp/` | Old-image two-CPU diagnostic wrapper; not the current rebuilt bundle |
| `.scratch/vscode-client/` | Isolated VS Code 1.148.0 x64 client |
| `.scratch/vscode/extensions/` | Remote-SSH 0.128.0 and installed UI probe, synchronized with `handoff/vscode-probe/` |
| `.scratch/vscode/user-data-fresh-default/` | Current profile, points at primary instance's SSH config; **no** `useExecServer` / `localServerDownload` overrides |
| `.scratch/vscode/user-data12/` | Earlier SMP legacy profile pointing at integration disk |
| `.scratch/python-probe/` | Draft remote extension, not yet promoted into tracked helpers; `package.json`, `extension.cjs`, `tests.cjs` |
| `.scratch/python-probe.vsix` | Packaged draft; installed in guest as `lab-maintainer.unkernel-lab-python-probe-0.0.1` |
| `.scratch/tools/run-editor.sh` | Current profile/report launcher; short `.scratch/rt` socket directory |
| `.scratch/tools/warm-vscode.sh` | Earlier warm legacy server helper, unnecessary for passing fresh default connection |
| `.scratch/build/arm-build.sh` | Reviewed temporary QEMU/binfmt build helper; always removes its handler |
| `.scratch/logs/` / `.scratch/evidence/` | Raw logs, reports, timings and CSVs; no credentials should be copied into tracked docs |

The current bundle includes two CPUs and editor settings but **predates later
README/VALIDATION additions**. Repackage after finishing remaining checks.
The root image need not rebuild for documentation-only changes; verify inputs.
The earlier handoff archive contains the exact pinned QEMU/Nix/nixpkgs store
paths and NAR-hash verification recipe. Current bundle build log:
`.scratch/build/build-20261129T211009Z.log`, SHA-256
`baf0e4e4a70a069e89c66a614d201628e6cf4bab810f60361e603c860d870216`.

Source checkpoint: `nix-config` **`c798aff`**, local only. The parent checkpoint
carries this handoff, progress/plan updates, sampler/probe changes and the source
gitlink. Later README/validation content in that commit is not in `k2ydn227…`.
Unrelated user files and the external Unkernel pointer difference stay outside
the checkpoint. Nothing was pushed or published.

## Resume procedure

1. Confirm stopped disks, inspect git state and verify GC roots. Do not print
   `instance.json`, private keys or `.env`. Preserve the unrelated user files.
2. Start **only one** guest, from the current wrapper (command needs host
   loopback/network access outside the restricted sandbox):

   ```sh
   cd .scratch/lab-bundle-two-cpu
   node launcher.mjs --instance instances/fresh-default > ../logs/resume-launcher.log 2>&1
   ```

   Keep the execution session alive. Wait for `Lab ready`; inspect failed
   systemd units and `docker compose ps` through the generated config:

   ```sh
   ssh -F .scratch/lab-bundle-two-cpu/instances/fresh-default/ssh_config \
     unkernel-lab 'cd /home/student/lab; systemctl --failed --no-legend; docker compose ps'
   ```

3. **Do not reinstall the server or Marketplace pack.** They are on the disk.
   Start one isolated editor window, after stack health is confirmed:

   ```sh
   UNKERNEL_LAB_VSCODE_RECONNECT=1 UNKERNEL_LAB_VSCODE_COMPOSE=1 \
     UNKERNEL_LAB_VSCODE_FILESYSTEM_TIMEOUT_MS=600000 \
     bash .scratch/tools/run-editor.sh user-data-fresh-default editor-resume.json \
     > .scratch/logs/editor-resume-client.log 2>&1
   ```

   The script supplies writable HOME/XDG, DISPLAY=:1, runtime `.scratch/rt`,
   `--no-sandbox --disable-gpu --disable-dev-shm-usage`, autorun and the remote
   folder URI. An earlier longer runtime path exceeded Unix socket limits.
   Do not set `UNKERNEL_LAB_VSCODE_CLOSE=1` during joint Python validation: it
   could close the window when the UI probe completes before Python does.
   Desktop launch needs approved host execution; do not change the user's
   personal editor profile.
4. The guest trigger `/home/student/lab/.run-python-probe` was present at stop.
   The draft workspace extension runs once on activation. It skips Marketplace
   install when extensions are already present, then checks Python API active
   interpreter equals `/home/student/lab/.venv/bin/python`, native imports,
   definition of `psycopg.AsyncConnection` into `.venv` and completion of
   `httpx.AsyncClient`. Positions are derived from source text. Its report is
   `/home/student/lab/.python-probe-report.json`. Require a **new startedAt** and
   `passed: true`; the old report is a known timeout. A new trigger alone does
   not rerun an already activated extension: consider adding a guarded retry
   command/watcher and syncing/installing the revised helper once. Imports have
   a 120 s probe timeout, definitions/completion 240 s, activation 120 s.
   Preserve failed evidence before adapting diagnostic deadlines. Promote the
   helper into `handoff/` only after it validates actual features.
5. Keep defaults provisionally. Fresh default connection passed without
   prewarming. Loaded behavior still needs validation. Compare legacy mode only
   if a clean measured retry supports it; do not infer that a warm legacy
   session proves the fresh student path. `nixos-vscode-server` is not enabled;
   nix-ld/runtime libraries are supplied. That module fixes downloaded binaries
   and does not itself pre-install each client's matching server.
6. Run full application/event/recovery tests on **this fresh instance**, then
   establish its own baseline. It has not run `lab-stack-check.py` yet:

   ```sh
   ssh -F .scratch/lab-bundle-two-cpu/instances/fresh-default/ssh_config \
     unkernel-lab 'cd /home/student/lab; python3 -' < handoff/lab-stack-check.py
   ```

   The script creates retained test records, restarts services and appends a
   source comment. Use `--capture` after any intentional source changes before
   restarting; use `--restart-check` only after a real baseline exists. An SSH
   check alone is never editor evidence.
7. Measure a clean cached workflow, cold build and loaded steady use. Use the
   maintained `handoff/lab-memory-sample.mjs` with **current explicit host PIDs**;
   see `handoff/README.md`. It must see host `/proc`, not the sandbox's private
   PID namespace. Require all selected groups nonzero for claimed intervals.
   Do not repeatedly relaunch clients and create extra active extension hosts.
8. For clean shutdown, send Ctrl+C once in the launcher terminal, or SIGINT to
   its **verified current host PID** from this instance's `running.lock` using
   host execution. Wait for `Guest powered off`, launcher exit 0, `clean: true`
   and no lock. This session verified that path; the privileged helper container
   from older handoffs is unnecessary when host signalling is available.
   Never force-stop or delete a disk as routine recovery.
9. After clean restart, verify rebuilt-instance persistence and reconnect editor
   with Python tooling. Repackage latest docs with the build helper, register
   the new GC root, verify checksums and test the resulting bundle. Build helper:

   ```sh
   pkexec /bin/bash "$PWD/.scratch/build/arm-build.sh"
   ```

   Requires host authentication outside the sandbox; inspect its pinned paths
   first. Confirm `Removed temporary lab ARM handler.` afterwards. Do not modify
   permanent binfmt/host settings or remove existing GC roots.
10. Update `VALIDATION.md`, README, `progress.md` and remaining-only `plan.md`.
    Real 8 GB laptop, Windows and macOS tests are unavailable here. Present
    measured options before changing workload/runtime. User-created `TODO.md`
    suggests investigating go-unkernel; it was not tested and runtime was not
    changed. Local checkpoints only; no publication/acceptance.

## Capacity evidence and limitations

Host: x86_64 Linux, 8 CPUs, 32,542,824 KiB (~31 GiB) RAM. Guest: 3072 MiB, two
CPUs. No memory/CPU cgroup enforcement claim. Captures include descendants;
RSS repeats shared pages and PSS apportions them. All summaries were flushed.

| Capture under `.scratch/logs/` | Measured peak / context |
| --- | --- |
| `smp-desktop-memory.{csv,json}` | Six complete samples over 10.2 s, 4,368,864 KiB RSS / 3,025,069 KiB PSS; editor then closed |
| `fresh-workflow-memory.{csv,json}` | 310.1 s, first server/Python-env period; 4,538,264 KiB RSS / 3,188,713 KiB PSS |
| `fresh-tooling-stack-memory.{csv,json}` | 1296.2 s, concurrent extension install/build/reconnects; 6,085,884 KiB RSS / 4,790,553 KiB PSS (5.80 / 4.57 GiB) |
| `fresh-full-stack-memory.{csv,json}` | 594.8 s, subsequent loaded reconnect/health/cleanup period; 6,071,600 KiB RSS / 4,728,389 KiB PSS; inspect closed-process coverage |

Guest sample: MemAvailable 1,675,892 KiB and load 13.39 on two CPUs, no failed
units; later 2,307,696 KiB available after old extension host exited. CPU
contention was observed; memory exhaustion was not established. Browser tabs
were app/OpenObserve from the earlier test, and not a validated fresh browser
interaction sequence. No capture proves an 8 GB laptop is usable. The combined
cold command duration includes manual editing and stale diagnostic load.

## Key report SHA-256 values

- `editor-smp-retry.json`: `c03d97d1fff9473bf0380e7d115cc8c350b5f21941b4eb2187fe28cbe6133b67`
- `editor-fresh-default.json`: `24f4dac0da1e31feedbf2ab3cf0268415c41833f4c7c81c2974bfa2802b7a2e2`
- `editor-fresh-python.json` (lighter UI reconnect pass): `74fd9e9872f4f246dc09eedaca049c04c820375b3608a988ea936e72deef7808`
- `editor-fresh-tooling-stack.json` (failed): `7183483f01844b3d62b37666687a0e0f389f5b907218ef5466b4170c96bbde2b`
- `python-first-install-timeout.json` (failed): `4ff73f73d7a7a6e58cad72ea4c81db07d6be70448524a3876f0a457ac0128729`
- `fresh-compose-build.json`: `dd8c285e06ba187d11c8d7d682db0365edc682bbf6bee154bcd1ef6ba80be0d9`
- `fresh-tooling-stack-memory.csv`: `ef4f481ccdeeaa5304cb0a70815b95ac00846e5944665fdbbb3d30c91e54deb9`
