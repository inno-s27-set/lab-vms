# Maintainer probes

Use these helpers on dedicated test guests. Several carry host-specific
paths from prototype runs. Review those paths and the target project before
running them. Keep generated identities, credentials and raw logs local.
[Current maintainer runs](../handoff.md)

| Helper | Use |
| --- | --- |
| [VS Code probe](vscode-probe/) | Check Python hovers or verify a remote edit and an integrated-terminal command |
| [Memory sampler](lab-memory-sample.mjs) | Sample host process-tree RSS and PSS and available host memory |
| [Container smoke test](lab-container-smoke.sh) | Check ARM64 Docker pulls, networking and builds |
| [Node SDK probe](lab-nixos-probe.mjs) | Check boot and provisioning with the historical Node bundle |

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

`UNKERNEL_LAB_VSCODE_WORKSPACE` and `UNKERNEL_LAB_VSCODE_ARCH` select the
expected workspace and guest architecture. The defaults are
`/home/student/lab` and `aarch64`. `UNKERNEL_LAB_VSCODE_COURSE=1` checks
the running observability stack, Python hover/completion/definition,
Markdown diagnostics, and HTTP responses through the app and OpenObserve
port forwards. The QEMU CI runner loads this probe from the checkout with
`--extensionDevelopmentPath` in an isolated desktop profile.
[QEMU CI procedure](../handoff.md#run-the-optional-qemu-integration-checks)

Require a fresh report with `passed: true` and each asserted observation.
For the clone-first checkout, use the workspace-specific language probe
described in the [maintainer handoff](../handoff.md#repeat-the-qemu-exercise-checks).

### Python hover

Clone the observability exercise on the test guest and run its setup to
prepare the locked `.venv`. Use the preloaded Python and Pylance extensions.
Open the checkout as the workspace root in the isolated desktop profile.
For example, with `test_dir` set to the absolute path of the configured
profile's test directory and `ssh_alias` set to its Remote-SSH destination,
run this from the repository root.

```sh
UNKERNEL_LAB_VSCODE_AUTORUN=1 \
UNKERNEL_LAB_VSCODE_HOVER=1 \
UNKERNEL_LAB_VSCODE_REPORT="$test_dir/hover-01.json" \
  code --new-window --user-data-dir "$test_dir/editor-data" \
    --extensions-dir "$test_dir/editor-extensions" \
    --extensionDevelopmentPath="$PWD/handoff/vscode-probe" \
    --folder-uri "vscode-remote://ssh-remote+${ssh_alias}/home/student/observability"
```

Hover mode opens `app/main.py` and checks the effective hover setting and
provider output for `database`, `httpx.AsyncClient`, and
`psycopg.AsyncConnection`. Each symbol has up to 120 s to return matching
content. The host-side report records elapsed seconds and returned content
for each symbol. Require a fresh `startedAt`, `passed: true`, and three
passing entries in `hover.results`. Use a new report path for each run.
To check the visible tooltip, also hover over each symbol in the editor
and confirm that the tooltip replaces “Loading…” with the Python signature.
Hold the configured modifier if `editor.hover.enabled` is
`onKeyboardModifier`.

On a sandboxed host or a two-vCPU guest, the isolated profile may need
`"chat.disableAIFeatures": true` and a longer `remote.SSH.connectTimeout` to
keep Copilot startup from competing with Pylance. If the default runtime
directory is read-only, or the scratch path is too long for a Unix socket,
set `XDG_RUNTIME_DIR` to a short writable directory. These are host-only
settings: record them with the report. `tests/vscode_smoke.prepare_desktop`
accepts them in `desktop_settings`. The 2026-12-08 department pilot passed
with AI features disabled in **15.5 s**.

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
