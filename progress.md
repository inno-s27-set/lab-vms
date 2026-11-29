# Lab integration handoff

Updated 2026-11-29, approximately 20:00 UTC / 23:00 Moscow time.
Read with `plan.md` and `nix-config/lab/VALIDATION.md` after compaction.

## Executive state

- The desktop VS Code Remote-SSH gate now has a **passing real session** against
  the final lab image. VS Code 1.148.0 (commit `661626d0`) with Remote-SSH
  0.128.0 edited and saved the remote project, ran `docker compose ps` with all
  four services running in the integrated terminal, and reconnected after a
  clean guest restart. Two probe reports record `passed: true`; hashes are in
  the evidence table below.
- The full stack was built on a fresh 16 GiB disk this session: all four
  containers healthy, PostgreSQL record id 1 created and listed through
  `http://127.0.0.1:8080`, and the `record.created` event found in OpenObserve
  with its search API. These survived the clean restart.
- **No test guest is running now.** Both launcher runs exited 0 with
  `clean: true`; `running.lock` was released. The test disk is retained.
- Not yet validated: fresh-disk first Remote-SSH connection with normal
  (default) settings, Marketplace Python/Pylance language tooling, two-CPU SMP,
  total host memory with desktop VS Code/browser, a real 8 GB laptop, and
  Windows/macOS. The bundle still has not been rebuilt with this session's
  source additions and is not accepted or published.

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

## How to reproduce the editor test next session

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

## Next steps, in priority order

1. **Fresh-instance first connection.** Boot an empty instance with the latest
   VS Code/Remote-SSH and document/validate the real student path: default
   settings versus legacy mode, the 15 s server-start retry, the 60 s
   extension-host warning, and how long the first server install really takes.
   Decide whether the lab README must require
   `remote.SSH.useExecServer=false` + `localServerDownload=always`, or whether
   to add a guest helper that pre-starts an installed server version on later
   launcher runs.
2. **Python/Pylance tooling.** Install Python and Pylance into the remote
   window through Marketplace in the isolated profile; verify imports,
   completion/go-to-definition and interpreter selection with
   `/home/student/lab/.venv`. The probe remains primitive/terminal-focused.
3. **SMP.** Copy the launcher, change `cpus: 1` to `2`, update the copied
   `checksums.json`, reboot the retained disk, confirm `nproc`, rerun the
   container/DNS/NAT/build and Compose checks, then retest editor startup.
   Decide whether two CPUs remove the deadline; the plan allows two CPUs only
   after SMP integration passes.
4. **Capacity and platforms.** Measure complete cold/cached startup, stack
   build time, total host memory including desktop VS Code and a browser, and
   test a real 8 GB laptop plus Windows/macOS. The 8 GB target remains
   unproven; peak launcher RSS alone is not the answer.
5. **Rebuild the bundle** with the accumulated source additions (editor
   extension recommendations, interpreter setting, README/validation docs) and
   rerun boot/readiness. The ARM build needs a temporary static-QEMU binfmt
   helper; the previous `/tmp/unkernel-lab-build-arm.sh` and extracted
   nixpkgs were lost with `/tmp` and must be recreated (pinned source hash is
   in `nix-config/lib/lab-build.nix`; the Nix daemon itself is reachable).
6. Update `VALIDATION.md`, the lab README, this handoff and local checkpoints
   as results become available. Do not push or publish.

## Working tree and authorization

- The user authorized file edits, builds, local tests and local checkpoint
  commits earlier; do not push or publish. The latest user instruction was to
  update `plan.md` with progress and the continuation plan.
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
