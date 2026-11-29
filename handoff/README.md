# Maintainer session helpers

These are diagnostic snapshots from the Linux lab validation session on
2026-11-29. They contain host-specific repository, Nix store and `/tmp` paths;
review those paths before using them on another machine. They are not part of
the student bundle. Current evidence and active-instance details are in
[progress.md](../progress.md).

| Helper | Purpose / validation status |
| --- | --- |
| `lab-build-arm.sh` | Temporary ARM binfmt registration and Nix build; completed successfully and removed its handler |
| `lab-nixos-probe.mjs` | Separate-disk NixOS boot, readiness and clean shutdown; passed on the earlier built image |
| `lab-container-smoke.sh` | Guest ARM containers, networking and BuildKit; passed |
| `lab-observe-check.py` | Run in the guest project; ingest/search by default, or search an existing marker passed as its argument; both modes passed |
| `lab-stack-check.py` | Guest application, outage and service recovery checks passed; `--capture` and `--restart-check` now pass across the final image update and clean restart |
| `vscode-probe/` | Actual desktop Remote-SSH editing/terminal test extension. A real session now passes with a warm, pre-installed VS Code server (remote edit, integrated terminal and Compose, reconnection after restart); fresh-disk first connection and Python language tooling remain pending. Reports are atomic and carry `startedAt`; filesystem operations and polling have deadlines |

Python checks run from `/home/student/lab` and read that instance's `.env`.
The stack check creates records, restarts services and appends a source comment.
Use a dedicated test instance. The editor probe also edits the project and
writes a terminal marker. Do not attach a running instance's disk to a second
guest.

For a normal-window diagnostic, set `UNKERNEL_LAB_VSCODE_AUTORUN=1`, provide a
unique `UNKERNEL_LAB_VSCODE_REPORT` path and omit `--extensionTestsPath` when
starting the isolated editor with `--extensionDevelopmentPath`. The probe can
also be installed as a normal extension in the profile's extensions directory,
which is how the passing sessions ran it. Set `UNKERNEL_LAB_VSCODE_CLOSE=1` to
close that test window after a result. The normal
test-runner mode and `UNKERNEL_LAB_VSCODE_RECONNECT=1` are still available.
Set `UNKERNEL_LAB_VSCODE_COMPOSE=1` to require the four-service
`docker compose ps` assertion in the integrated terminal; without it the
terminal check only proves a real guest command ran. A started/stage-only
report is not a pass; require `passed: true` plus each asserted observation.
This probe does not yet assert Python language-server features. On the current
emulated guest expect the client's 60 s remote-extension-host warning and
roughly 90 s filesystem readiness, so allow several minutes and use a warm
guest server. Evidence is recorded in [progress.md](../progress.md) and
[VALIDATION.md](../nix-config/lab/VALIDATION.md).

Images, credentials, instance state and raw logs are not included here.
