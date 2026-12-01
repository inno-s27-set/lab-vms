# Maintainer session helpers

These are diagnostic snapshots from the Linux lab validation session on
2026-11-29. They contain host-specific repository, Nix store and `/tmp` paths;
review those paths before using them on another machine. They are not part of
the student bundle. Current evidence and active-instance details are in
[progress.md](../progress.md) and the current [continuation handoff](../handoff.md).

| Helper | Purpose / validation status |
| --- | --- |
| `lab-build-arm.sh` | Temporary ARM binfmt registration and Nix build; completed successfully and removed its handler |
| `lab-nixos-probe.mjs` | Historical Node SDK probe; uses its legacy bundle helpers and host paths. Passed on the earlier image; current Go setup is in `../lab/maintainer/README.md` |
| `prepare-unkernel-four-cpu.py` | Stages a fresh four-vCPU launcher from the protected two-vCPU Node bundle. Use [the archived image](../handoff.md#reproduce-the-four-vcpu-node-unkernel-trial) or [a clone-first root image](../handoff.md#build-the-clone-first-node-unkernel-image). |
| `lab-container-smoke.sh` | Guest ARM containers, networking and BuildKit; passed |
| `lab-observe-check.py` | Run in the guest project; ingest/search by default, or search an existing marker passed as its argument; both modes passed |
| `lab-stack-check.py` | Guest application, outage and service recovery checks passed; `--capture` and `--restart-check` now pass across the final image update and clean restart |
| `vscode-probe/` | Actual desktop Remote-SSH editing/terminal extension. Fresh standalone Go and post-restart saved-edit/Compose terminal checks pass. Reports are atomic and carry `startedAt`; filesystem operations and polling have deadlines |
| `lab-memory-sample.mjs` | Host process-tree RSS/PSS and host available-memory sampler. Uses explicit launcher/editor/browser PIDs, deduplicates overlapping trees, and flushes each CSV sample so interruption does not discard the run |
| `rebuild-smp-20261129.md` | Archived predecessor handoff: pinned source/QEMU paths, build-helper procedure, original rebuild and partial SMP results |
| `go-unkernel/` | Separate-disk Go runtime experiment, preparation/host-key helpers and reproduction instructions. Existing NixOS image, fresh four-service stack and API/event/recovery checks pass; no student runtime change |
| `python-probe/` | Python interpreter/native imports/definition/completion and hover pass on the fresh standalone Go bundle and after its clean restart. Initial analysis takes minutes; cached hovers become responsive. Premature pre-activation hover failures remain preserved |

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
For a first server installation, `UNKERNEL_LAB_VSCODE_FILESYSTEM_TIMEOUT_MS`
can extend the probe's filesystem wait from 180000 ms up to 3600000 ms. This
only controls the diagnostic probe; it does not change VS Code's deadlines.
This probe does not yet assert Python language-server features. On the current
emulated guest expect the client's 60 s remote-extension-host warning and
roughly 90 s filesystem readiness in the earlier warm-server tests. The fresh
Node default test installed its server without manual warming and passed in
about 4 min 20 s. The later fresh standalone Go test passes editing/Compose
terminal in about 119 s, Python features in about seven minutes including
Marketplace setup, and post-restart language checks in about three minutes.
Explicit `.venv` selection clears the observed interpreter warning. Evidence is in
[progress.md](../progress.md) and
[VALIDATION.md](../lab/VALIDATION.md).

Images, credentials, instance state and raw logs are not included here.

For a desktop memory sample, identify the main processes of the isolated test
launcher, VS Code profile and browser profile on the host, then run:

```sh
node handoff/lab-memory-sample.mjs .scratch/logs/desktop-memory.csv 120 \
  launcher=12345 editor=12346 browser=12347 > .scratch/logs/desktop-memory.json
```

Replace the example PIDs. The sampler must see the host's process namespace;
the command sandbox's private `/proc` cannot measure host desktop processes.
Each tree includes its children. RSS counts shared pages more than once; PSS
apportions them, and is empty if any selected process cannot be read. The total
deduplicates process IDs even if roots overlap. Check that every required group
has a nonzero process count throughout the interval used for a capacity claim;
an editor closing during a probe leaves later samples with zero editor processes.
Host available memory also reflects unrelated workloads. SIGINT/SIGTERM writes
the final summary and exits; the CSV already contains earlier samples. A short
sample on a larger host does not establish usability on an 8 GB laptop.
