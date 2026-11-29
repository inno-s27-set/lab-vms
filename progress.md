# Lab integration handoff

Updated 2026-11-29, approximately 18:15 UTC / 21:15 Moscow time.
Read with `plan.md` and `nix-config/lab/VALIDATION.md` after compaction.

## Latest continuation: extension provisioning and editor diagnosis

- User resumed the plan, suggested `nix-vscode-extensions`, then asked whether
  Nix extension packaging is necessary. Normal VS Code Marketplace installation
  into **SSH: unkernel-lab** is the intended student path. Nix packaging is
  optional for pinning/prepackaging; neither extension repository was integrated.
  Guest runtime libraries and ARM64 native compatibility remain necessary.
- Added student instructions, `.vscode/extensions.json` recommendations for
  Python/Pylance, and a default interpreter at `${workspaceFolder}/.venv`.
  New files are not yet rebuilt into an image. They were copied to this test
  project only; provisioning intentionally preserves existing projects.
- Moved the test editor environment from `lab/app/.venv` to `lab/.venv` so
  Uvicorn's recursive reload scan excludes its 454 Python files. Two project
  Python files remain. The reload parent used 0.28 CPU-seconds over 10.01 s
  afterward; no matching before sample establishes causality for the timeout.
  Refreshed all 17 packages offline using `uv sync --reinstall` to repair script
  shebangs after relocation; `uvicorn` now points into `/home/student/lab/.venv`.
- Without desktop editor startup, native `pydantic_core` imported in 4.87 s,
  `psycopg` reached 39.05 s, and FastAPI/HTTPX completed at 78.14 s total.
  These are actual guest imports, not editor language-server acceptance.
- Both resumed VS Code attempts still hit the fixed 60-second remote
  extension-host ready-message deadline. First: `result-resume.json` absent.
  Normal-window attempt: `/tmp/unkernel-lab-vscode/result-normal-window.json`
  stopped at `remote-workspace`, with no successful assertions. The editor
  process exited 0 despite the failure; do not interpret that as success.
  Logs are under `user-data/logs/20261129T210230` and `20261129T211028`.
  The guest login shell separately took 5.105 s. Python is registered remotely;
  Pylance is still only a temporary installation directory.
- The probe can now optionally activate in a normal development window and
  write a report before full startup. Its operations/polling have deadlines;
  extra stage markers were added after the latest run and remain unvalidated.
  It still does not test Python language-server features. See `handoff/README.md`.
- Six merged Nix checks still pass; helper syntax, JSON and diff checks pass.
  Final guest check: all four services running, app/PostgreSQL healthy, no failed
  systemd units. Populated readiness this continuation: 45.2 s and 72.3 s.
  The earlier 45.2 s run halted cleanly with peak launcher RSS 1,829,158,912 bytes.
- Latest launcher: exec session **36617**, PID **2459059**, log
  `/tmp/unkernel-lab-launcher-editor-retry.log`. **Clean halt confirmed at
  18:15:08 UTC, exit 0; both ext4 devices unmounted. No test guest is running.**
  Last-run metrics: `clean: true`, peak launcher RSS 1,799,348,224 bytes.
  The isolated editor exited.
  Source checkpoint in `nix-config`: `5ce74c7`; this parent checkpoint records
  that pointer, documentation and probe refinements. No push or publication
  occurred. Preserve the unrelated `unkernel` gitlink change. Continue by diagnosing the remote
  extension-host handshake; packaging Python through Nix is not an established
  solution. Capacity/platform/SMP gates are unchanged.

## Scope and authorization

Continue the unfinished lab acceptance work. The user authorizes file edits,
builds, and now local checkpoint commits. Do not push or publish.
Source checkpoint in `nix-config`: `48a96d4` (boot, BuildKit, health and event
delivery fixes plus checks/evidence). The parent checkpoint records that pointer
with the plan and this handoff. Session-specific diagnostic helpers are now
also recorded under `handoff/`; see its README for validation limits.
Parent commits: `01f525e` (integration checkpoint), `6e6b6e9` (helpers).
Final-image restart validation is committed in `nix-config` as `0bbadf1`.
This parent checkpoint records that pointer, the updated handoff and editor-probe
refinements; those probe refinements still require an actual editor run.
The earlier session deferred VS Code work; it was resumed as recorded above.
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
- Final immutable image now boots with the existing disk. Image update retains
  saved PostgreSQL records, searchable application events and Docker image IDs;
  no failed systemd units, all four services running, app/database healthy.
  After `--capture`, a further clean restart of the same image passes
  `--restart-check`: records/events/images, edited source hash and Nix
  registration contents plus nanosecond mtime remain unchanged. SSH host-key
  verification continues to succeed. Populated launcher readiness: 60.9 s after
  update, 62.5 s on unchanged-image restart (not editor/application readiness).
- First final-image run cleanly halted, peak launcher RSS 2,158,989,312 bytes
  (about 2.01 GiB). Excludes desktop VS Code/browser; does not validate 8 GB.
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

## Processes and artifacts: resume here

- The latest guest is launcher exec session **56107**, last PID **2408505**.
  **Clean halt confirmed at 17:50:52 UTC, exit 0; no guest remains running.**
  Its last-run metrics report `clean: true`, peak RSS 1,826,213,888 bytes.
  Earlier launchers 76947 and 3693 both halted cleanly with exit 0. Dedicated disk:
  `/tmp/unkernel lab acceptance/instances/integration/data.ext4`.
  **Never attach that disk to another running guest.** Confirm `running.lock`
  and processes before launching. Latest SSH shell 13516 closes on shutdown.
- Isolated desktop editor was closed deliberately before guest shutdown;
  personal editor windows/settings were not changed.
- **Final source image build exec session 34965 completed with exit 0** and
  removed its temporary ARM handler. It includes the health/client fixes.
  `/tmp/unkernel-lab-bundle` now points to
  `/nix/store/ms6qjsjnn5djcgy1x0qc9c8mylm2ymz8-unkernel-nixos-lab`.
  The writable bundle now contains this final image, which passes boot and
  full-stack restart. Previous output:
  `/nix/store/6ldipaj2rydygjpfwspssslnajkd972k-unkernel-nixos-lab`.
  Final system drv: `ldhr3a67pbdizqi1xswl0fsm10lahk3d-nixos-system-unkernel-lab-26.05.15358.2ced669bc364.drv`.
  Final bundle drv: `kz5yyw5ri52kk0ybfvjq4alqk0201y71-unkernel-nixos-lab.drv`.
- Live project's Compose and app were patched to the corrected source while
  preserving the editor's appended comments. Do not copy a bundle over a
  running guest; always await copy completion before launching.
- Logs: `/tmp/unkernel-lab-nixos-probe.log`,
  `/tmp/unkernel-lab-container-smoke-fixed.log`,
  `/tmp/unkernel-lab-o2-persistence-check.log`,
  `/tmp/unkernel-lab-launcher-restart.log`,
  `/tmp/unkernel-lab-launcher-final.log`,
  `/tmp/unkernel-lab-launcher-persistence.log`,
  `/tmp/unkernel-lab-final-capture.log`,
  `/tmp/unkernel-lab-final-image-metrics.json`,
  `/tmp/unkernel-lab-compose-build.log` (initial health wait timed out).
  Guest `/tmp` is cleared at reboot. Latest guest persistence log printed
  `STACK PERSISTENCE PASSED: records, events, images, edited source and guarded
  Nix registration`, with exit 0. Actual saved baseline remains in the project.
  Host `/tmp/unkernel-lab-stack-persistence.log` is an earlier missing-helper
  attempt, NOT the successful evidence. Successful run was read through SSH
  terminal session 13516 and is recorded here/VALIDATION.md.

## Next steps

1. **Next session: VS Code.** User suggested
   https://github.com/nix-community/nixos-vscode-server . README and module read;
   no module was added. Current lab uses `programs.nix-ld` plus runtime libraries
   and `LD_LIBRARY_PATH`. Upstream auto-fix service patches the downloaded Node
   ELF or can use a chosen Nix Node package; optional FHS mode has tradeoffs.
   Inspect the actual patcher and pin source before integrating. Lab independent
   build has only pinned nixpkgs; adding an unpinned fetch is inappropriate.
2. Retry editor assertions, Python tooling and reconnection only when resumed.
   VS Code 1.141.0 / Remote-SSH 0.128.0 isolated profile/extensions:
   `/tmp/unkernel-lab-vscode`; generated SSH config under instance directory.
   No accepted editor/terminal run yet. Initial concurrent cold test timed out;
   cached default test connected management/extension host then reconnected and
   window closed before test report. Server logs showed ptyHost delays and an
   optional agent-host 503. Do not assume these diagnose the root cause.
3. Alternative `remote.SSH.useExecServer=false` started a separate legacy server
   installation under `~/.vscode-server/bin/<commit>`, stalled in guest wget.
   Set `remote.SSH.localServerDownload="always"`; next attempt waited for host
   download. Endpoint HEAD succeeds and reports **214 MiB** archive. No successful
   legacy startup yet. Existing complete cached server under
   `~/.vscode-server/cli/servers/Stable-2a59476c9bfcb90b3ddc372c36762471b7dfad1c/server`
   is 622 MiB. Legacy install directory had a 29 MiB partial archive; preserve or
   isolate it deliberately, do not treat it as completed. Test profile also has
   `chat.disableAIFeatures=true` and terminal persistent sessions disabled.
4. Guest `cd app && uv sync --locked --no-python-downloads` passed, using Nix
   Python 3.13.18 and ARM64 wheels, in persistent `app/.venv`. Native import check
   was interrupted while slowly importing Pydantic under editor load; it did not
   establish native-wheel failure or success. Python extension **2026.11.2026110601**
   installed from host-downloaded universal VSIX with pack dependencies excluded.
   Pylance **2026.4.101** transfer completed; installer was still at `Installing
   extensions...` before shutdown. Verify its status next session. Packages:
   `/tmp/unkernel-lab-python.vsix`, `/tmp/unkernel-lab-pylance.vsix` on host.
   Upstream Marketplace Python VSIX was gzip-encoded; host file was decompressed.
5. Probe refinements (not yet validated): bounded remote filesystem readiness,
   atomic reports with `startedAt` and optional `UNKERNEL_LAB_VSCODE_REPORT`,
   integrated terminal checks real four-service Compose plus ARM64 Python.
   Reconnect mode: `UNKERNEL_LAB_VSCODE_RECONNECT=1`. Existing `result.json`
   lacks timestamp and is stale (failed resource resolution); never treat it
   as current evidence. Use a unique report per new attempt. Host Code logs
   also report exhausted inotify watches; no host sysctl was changed. Avoid
   printing Remote-SSH connection tokens when inspecting logs.
6. `--capture` and `--restart-check` now pass. Re-upload the stack helper after
   each reboot because guest `/tmp` is ephemeral; saved baseline is persistent.
   New editor edits intentionally change source hash: capture only after
   verifying records/events/image IDs, then restart-check the new baseline.
7. Measure cold/cached complete startup/build, total host memory and disk.
   Current host is 32 GiB, not an 8 GB acceptance machine. Docker exposes only
   pids cgroup controller and reports missing memory/CPU/I/O limits.
8. Real Windows/macOS, real 8 GB capacity and separate SMP validation remain.
   Prototype is not an accepted/published bundle. Do not infer acceptance from
   the successful Linux partial gates.

## Working tree caution

At the end of this session, `unkernel` HEAD changed externally from the parent
gitlink `b9db512` to `73856e9`; its worktree is clean. This session did not edit,
checkout or commit Unkernel. Preserve that unrelated pointer change and do not
include it in a lab checkpoint without reviewing its owner's intent.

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
