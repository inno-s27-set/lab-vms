# Maintainer probes

Use these helpers on dedicated test guests. Several carry host-specific
paths from prototype runs. Review those paths and the target project before
running them. Keep generated identities, credentials and raw logs local.
[Current maintainer runs](../handoff.md)

| Helper | Use |
| --- | --- |
| [VS Code probe](vscode-probe/) | Save a remote edit and verify an integrated-terminal command or the four-service Compose stack |
| [Python and hover probes](python-probe/README.md) | Check interpreter selection, native imports, definitions, completion and hover in the archived workspace |
| [Memory sampler](lab-memory-sample.mjs) | Sample host process-tree RSS and PSS and available host memory |
| [Stack check](lab-stack-check.py), [event check](lab-observe-check.py) | Verify app writes, event search, service recovery and restart persistence from the archived guest project |
| [Container smoke test](lab-container-smoke.sh), [Node SDK probe](lab-nixos-probe.mjs), [ARM build helper](lab-build-arm.sh) | Legacy host-specific helpers for the archived image and runtime |
| [Go runtime experiment](go-unkernel/README.md) | Reproduce the separate Go runtime trial with a dedicated disk |

## Desktop Remote-SSH probe

The probe edits the project and writes a terminal marker. For an isolated
normal window, set `UNKERNEL_LAB_VSCODE_AUTORUN=1` and a unique
`UNKERNEL_LAB_VSCODE_REPORT` path. Load the probe with
`--extensionDevelopmentPath` or install it in the isolated profile's
extensions directory. Set `UNKERNEL_LAB_VSCODE_COMPOSE=1` to assert all four
services in the integrated terminal, `UNKERNEL_LAB_VSCODE_RECONNECT=1`
for the reconnect check, or `UNKERNEL_LAB_VSCODE_CLOSE=1` to close the window
after the report. `UNKERNEL_LAB_VSCODE_FILESYSTEM_TIMEOUT_MS` sets the
probe's filesystem deadline, which defaults to 180000 ms.

Require a fresh report with `passed: true` and each asserted observation.
For the clone-first checkout, use the workspace-specific language probe
described in the [maintainer handoff](../handoff.md#repeat-the-qemu-exercise-checks).

## Host memory sampling

In the host process namespace, identify the launcher, isolated editor and
browser PIDs. Replace the example PIDs below.

```sh
mkdir -p .scratch/logs
node handoff/lab-memory-sample.mjs .scratch/logs/desktop-memory.csv 120 \
  launcher=12345 editor=12346 browser=12347 > .scratch/logs/desktop-memory.json
```

The sampler includes descendants and deduplicates overlapping process trees.
RSS counts shared pages in each process, and PSS apportions them. PSS is
empty when a selected process cannot be read. Check that all three process
groups stayed present over the reported interval. Host available memory also
includes unrelated workloads. SIGINT and SIGTERM write the final summary.
