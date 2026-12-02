> Historical archive: paths and commands below describe the earlier Node lab.
> See [Node Unkernel](../vms/unkernel/README.md) for current source and
> the [Roomette runbook](../archive/roomette/maintainer/README.md) for Go builds.
> The rebuilt `rzgq1x9y…` output and its GC root were retired on 2026-12-01
> Moscow. The retained `lab-bundle-two-cpu` output has the same root image.

# Handoff — lab rebuild and two-CPU validation

Written 2026-11-29 ~23:40 Moscow (20:40 UTC), at the request of the user, to
hand the remaining `plan.md` work to another session. Read `AGENTS.md`,
`plan.md`, `progress.md`, `nix-config/lab/VALIDATION.md` and this file before
acting. `progress.md` still describes the state at ~20:00 UTC and does not
include this session's work; this file takes precedence for the artifacts and
results below until those documents are updated.

## State at handoff

- **No guest is running.** The retained integration instance was booted with
  two CPUs, reached `Lab ready`, was cleanly powered off, and its lock was
  released. `last-run.json` reports `clean: true`.
- **The bundle rebuild succeeded.** A new bundle was built from tracked source
  with the pinned nixpkgs source and the accumulated editor/doc changes:
  `/nix/store/rzgq1x9ylyq7w88wjcr9bm6fhzvqqxip-unkernel-nixos-lab`.
  It is protected by `.scratch/gcroots/lab-bundle-rebuilt`, has a writable
  wrapper at `.scratch/lab-bundle-rebuilt` with `npm ci --offline` already run,
  and all entries in its `checksums.json` verify.
- **Two-CPU SMP is partially validated.** The guest reports `nproc=2`,
  `/sys/devices/system/cpu/online=0-1`, Docker reports `NCPU=2`, no failed
  systemd units, and all four Compose services were running after the boot.
  Ready in **63.7 s** on the populated disk and clean shutdown in a **158.5 s**
  launcher session. What was *not* run under two CPUs: the container
  pull/run/image-build smoke test, the full stack persistence/restart check,
  and a fresh editor probe. The plan therefore still says one guest CPU.
- **The rebuilt bundle has not been booted.** The tested image on the retained
  disk is still the old `ms6q…` bundle. The new image contains the `.vscode`
  recommendations/interpreter setting and updated README/VALIDATION and must
  pass boot/readiness/Compose/editor checks before it is called accepted.
- **Not started this session:** fresh-disk first Remote-SSH connection with
  default settings, Marketplace Python/Pylance tooling, cold/cached capacity
  measurements with desktop VS Code and a browser, real Windows/macOS checks,
  a real 8 GB laptop. These remain open exactly as in `plan.md`.
- **No source or repository-documentation edits and no commits.** Both
  repositories are clean (`git status` empty in the root and `nix-config`);
  this new `handoff.md` is the only new root file and is untracked. The tracked
  root `.gitignore` contains `.scratch`; preserve it. No push or publish was
  done, and none is authorized.

## Rebuild evidence and reproduction

The temporary ARM build is reproducible with the saved helper:

```sh
# From a shell with DSH danger-full-access approval (the workspace sandbox
# mounts / read-only, nosuid, NoNewPrivs, and cannot pkexec by itself):
pkexec /bin/bash "$PWD/.scratch/build/arm-build.sh"
```

The helper (`.scratch/build/arm-build.sh`, a hardened copy of
`handoff/lab-build-arm.sh`):

1. verifies root, the static QEMU, the root Nix CLI and the pinned source;
2. registers `/proc/sys/fs/binfmt_misc/unkernel-lab-arm64` with the ARM64
   ELF magic/mask and `F` (fix-binary) flag, using
   `/nix/store/wgff5amcgv1c1626ip9baz1fwszdlm8a-qemu-user-static-x86_64-unknown-linux-musl-10.2.4/bin/qemu-aarch64`;
3. checks execution with an ARM64 bash (`binfmt-arm64-ok`);
4. runs:

   ```sh
   /nix/store/adc7nrf7in0r4p520fr9jcfbl4bkh82s-determinate-nix-3.21.8/bin/nix \
     build --file lib/lab-build.nix bundle \
     --arg nixpkgsPath /nix/store/5xagzmc16k91566swbcq7a3a4dra730l-source \
     --extra-platforms aarch64-linux --print-build-logs \
     --out-link .scratch/build/result-20261129T202319Z
   ```

5. removes the handler in an exit trap (it printed
   `Removed temporary lab ARM handler.`; the pre-existing `python3.12` handler
   was left untouched).

Key facts:

- The handler was *only* required because the root client ignores
  `--extra-platforms` for an untrusted user. Registering binfmt alone is not
  enough; the build must run as root/trusted. `pkexec` fails inside the DSH
  sandbox (`nosuid`, `NoNewPrivs`) but works when the bash tool runs the
  command with `sandbox_permissions: danger-full-access` (that worked in this
  session).
- `binfmt_misc` was already mounted and enabled on the host; no permanent host
  configuration was changed.
- The pinned `sha256-N/7kyclnRCYhFkDm/wd54JuWTAH+oj8iScl8jb9OcU4=` is the
  **NAR hash of the extracted source**, not the `.tar.xz` file hash. A direct
  `sha256sum` of the downloaded tarball therefore does not match. Confirm it
  with `nix hash path .scratch/build/source`; materialise the canonical store
  path with
  `nix-store --add-fixed --recursive sha256 .scratch/build/source`
  (this produced `/nix/store/5xagzmc16k91566swbcq7a3a4dra730l-source`).
  `builtins.fetchTarball` alone returned a lazy Git-cache path that did not
  exist on disk.
- Source provenance: `.scratch/dl/nixexprs-26.05.15358.2ced669bc364.tar.xz`
  (40,238,868 B) was downloaded from the URL in `lib/lab-build.nix`, extracted
  with `--strip-components=1` to `.scratch/build/source`, and has
  `.version=26.05`, `.git-revision=2ced669bc364aaadc953d5891c0d3edb6f521a00`
  and the matching extracted NAR hash.
- Build started 2026-11-29 20:23:19 UTC and finished at ~20:32 UTC (about nine
  minutes). Log:
  `.scratch/build/build-20261129T202319Z.log` (25,733 B,
  sha256 `c1bee9b35b001dbb75da030e7cfc770f8affd19ae9aebafaa6ae9cdb17702eff`;
  root-owned `nobody:nogroup`, readable). The build plan was 19 local
  derivations + 112 fetched paths. The image was rebuilt
  (`/nix/store/y6kd6s8c9ycm75pnbaf0h7y6m337zw0b-ext4-fs.img`, 2,157,969,408 B)
  because the source-path-based derivations differ from the previous build's.
- The new bundle contains `example/.vscode/{extensions.json,settings.json}`
  and differs from the tested `ms6q…` bundle in `root.ext4`,
  `data.kwsparse.gz`, `README.md`, `VALIDATION.md`, `checksums.json`, and the
  new `.vscode` directory. `sha256sum -c` over every `checksums.json` entry
  passed.
- **Interesting reproducibility datum:** the new output path `rzgq1x9y…`
  already existed as a root-owned GC root before this build completed, so the
  same bundle derivation had been realised in an earlier attempt and this
  clean rebuild reproduced it exactly. Do not assume the *tested* image
  (`ms6q…`) and the rebuilt image are interchangeable; they were built with
  different intermediate paths, and the new image has not booted yet.
- Disk: `/` had ~44 GiB free after the rebuild and SMP run (`df -h /`). Protect
  both GC roots before any `nix-collect-garbage`; do not run `git clean -x`.

## Two-CPU SMP run details

- Wrapper: `.scratch/lab-bundle-smp` — symlinks to the tested `ms6q…` bundle
  except a writable `launcher.mjs` with `cpus: 2` and a matching console line,
  a writable `checksums.json` whose **`"launcher.mjs"`** entry was updated to
  `sha256 ff877b5959a108391352ddbf8c2743bd4d9d9e26472f785fe16b63f4a7d83996`
  (use `jq '.["launcher.mjs"] = $h'`, not a nested `.launcher.mjs` path), and a
  `node_modules` symlink to the original wrapper's modules.
- Command:
  `.scratch/lab-bundle-smp` → `node launcher.mjs --instance
  ../lab-bundle/instances/integration`
  (kept in a background job; log `.scratch/logs/smp-launcher.log`).
- Measured on the populated retained disk:
  - `Lab ready in 63.7s` (previous one-CPU populated-disk numbers were
    60.9–70.6 s in different runs; this is not a controlled comparison).
  - `nproc=2`, two `/proc/cpuinfo` processors, `online=0-1`, `uname -m`
    `aarch64`.
  - `docker info` `NCPU=2`; `systemctl --failed --no-legend` empty.
  - `docker compose ps`: `app`, `caddy`, `openobserve`, `postgres` all
    `running`.
  - Clean shutdown via the documented privileged helper container:
    `ssh -F <instance>/ssh_config unkernel-lab 'docker run --rm --privileged
    --pid=host --network none -v /run:/run -v /nix/store:/nix/store:ro
    --entrypoint /run/current-system/systemd/bin/systemctl
    unkernel-lab-app:latest poweroff --no-block'`; launcher exited 0 and
    wrote `Guest powered off; disk writes flushed.`
  - `last-run.json`: duration 158.508348592 s, launcher peak RSS
    1,639,010,304 B (1.53 GiB), `clean: true`. Excludes desktop VS Code and
    browser; not a capacity result.
- The custom memory sampler (`.scratch/tools/mem-sample.mjs`) was running
  during this boot but was killed after shutdown without flushing its CSV
  (`.scratch/logs/smp-mem.csv` was never written; the summary file is empty).
  For the next run, pass a duration that will elapse, or send SIGTERM directly
  to the `node mem-sample.mjs` PID rather than killing the shell job. The
  sampler supports pattern groups and explicit `pid:<n>` roots, and excludes
  its own ancestors so shell command lines do not match.
- The source launcher is **still one CPU**:
  `nix-config/lab/launcher.mjs:108` console message and `:110` `cpus: 1`.
  Only the wrapper has the two-CPU change. Adoption is a separate decision
  requiring the unfinished checks above and, if adopted, a source edit plus a
  bundle rebuild (the image should be cached, but the bundle derivation and
  checksums must be regenerated and the wrapper/GC root refreshed).

## Artifacts added or changed this session (all under the ignored `.scratch/`)

| Path | Meaning |
| --- | --- |
| `.scratch/build/arm-build.sh` | Root-only ARM binfmt + Nix bundle build helper; always removes its handler |
| `.scratch/build/root-probe.sh` | Read-only elevated-context/binfmt probe |
| `.scratch/build/build-20261129T202319Z.log` | Full rebuild log (success, `BUILT …rzgq…`) |
| `.scratch/build/result-20261129T202319Z` | Out-link to the rebuilt bundle |
| `.scratch/build/source/` | Extracted pinned nixpkgs (486 MB); can be deleted after the store path is confirmed |
| `.scratch/dl/nixexprs-26.05.15358.2ced669bc364.tar.xz` | Downloaded pinned release tarball |
| `.scratch/nix-cache/` | Writable Nix cache used to fetch the tarball (home is read-only in the sandbox) |
| `.scratch/gcroots/lab-bundle` | GC root → tested `ms6q…` bundle (pre-existing) |
| `.scratch/gcroots/lab-bundle-rebuilt` | New indirect GC root → `rzgq1x9y…` bundle |
| `.scratch/lab-bundle/` | Pre-existing writable wrapper for the tested bundle and retained instance |
| `.scratch/lab-bundle-smp/` | Two-CPU launcher wrapper described above |
| `.scratch/lab-bundle-rebuilt/` | Writable wrapper for the rebuilt bundle; `npm ci --offline --ignore-scripts` passed; symlinks except copied `launcher.mjs`/`lib.mjs` |
| `.scratch/logs/smp-launcher.log` | Two-CPU boot/ready/shutdown console |
| `.scratch/logs/smp-mem*.{csv,json}` | Empty/incomplete sampler output; see above |
| `.scratch/tools/mem-sample.mjs` | Process-tree RSS + host memory CSV sampler |
| `.scratch/python-probe/` | Draft **remote** probe extension (not yet installed or run): waits for Python/Pylance, asserts `.venv` interpreter, imports, `psycopg.AsyncConnection` go-to-definition and `httpx.` completion; triggered by `/home/student/lab/.run-python-probe`, report `/home/student/lab/.python-probe-report.json` |
| `.scratch/evidence/`, `.scratch/vscode*`, `.scratch/runtime*` | Pre-existing editor evidence/client/profiles from the earlier session |

The existing `handoff/` directory and `handoff/vscode-probe` were not changed
this session. The installed copy of the UI probe in
`.scratch/vscode/extensions/lab-maintainer.unkernel-lab-editor-probe-0.0.1`
still matches `handoff/vscode-probe/`; keep them in sync if either is edited.

## Environment and safety notes

- Host: x86_64, 8 CPUs, 31 GiB RAM;
  Determinate Nix 3.21.8 (Nix 2.34.8) daemon reachable; `pkexec` works only via
  DSH danger-full-access; root context sees binfmt `enabled` with a
  `python3.12` handler. Static QEMU 10.2.4 works.
- Network from the host works. Nix cache fetches were fast; the NixOS release
  tarball downloaded at ~0.3 MB/s. The VS Code 1.148.0 client is at
  `.scratch/vscode-client`; Remote-SSH 0.128.0 and the UI probe are in
  `.scratch/vscode/extensions`; `.scratch/fetch-vscode-1.148.sh` re-downloads
  the client/server but first deletes any tarballs/parts in `.scratch` — review
  it before running.
- The retained guest disk contains a pre-installed ARM64 VS Code server for
  commit `661626d0…`, so the earlier warm-server editor recipe still works.
  The 242 MB server tarball was **not** retained; a fresh disk must either let
  the client download it (with `remote.SSH.localServerDownload=always`) or
  re-download it on the host. The passing editor evidence used
  `remote.SSH.useExecServer=false` and `localServerDownload=always`.
- Retained data: `.scratch/lab-bundle/instances/integration/data.ext4` (16 GiB
  sparse, ~3.6 GiB allocated) plus `instance.json`, `id_ed25519`,
  `known_hosts`, `ssh_config`. Never start it in two guests; never delete or
  format it; back it up before risky experiments. A student cannot
  `systemctl poweroff` over SSH (polkit); use the privileged helper container
  above and wait for `Guest powered off`.
- Privacy: the host display is `DISPLAY=:1` and is the user's live desktop.
  A full-screen screenshot taken during a window smoke test showed personal
  content and was deleted. Do not take root-screen screenshots; capture only
  the VS Code window (or rely on probe reports) and never commit screenshots of
  the desktop.
- Editor launch under this sandbox needs a writable HOME/XDG and the AppImage
  flags: `DISPLAY=:1`, `HOME=$PWD/.scratch/home`,
  `XDG_CONFIG_HOME=…/.config`, `XDG_CACHE_HOME=…/.cache`,
  `XDG_RUNTIME_DIR=…/.scratch/runtimeN`, `--no-sandbox --disable-gpu
  --disable-dev-shm-usage --user-data-dir … --extensions-dir …` and the
  `vscode-remote://ssh-remote+unkernel-lab/home/student/lab` URI.
  `code --version` hung in the sandbox; use the full window launch.

## Next steps, in order

1. **Finish SMP validation on the retained disk** (do not assume two CPUs yet):
   boot `.scratch/lab-bundle-smp` with the retained instance, run
   `handoff/lab-container-smoke.sh` as the student (ARM containers,
   default-bridge DNS/NAT, user-bridge service DNS, published port, BuildKit
   `RUN`/`COPY`), run
   `lab-stack-check.py --restart-check` in `/home/student/lab` (copy
   `handoff/lab-stack-check.py` there first or feed it on stdin with that
   working directory; it verifies the prior persistence baseline: records,
   events, image IDs, source hash and Nix registration), then redo the editor
   probe with the warm server and
   record `filesystemReadySeconds` and completion. Cleanly shut down. If every
   check passes, adopt two CPUs in `nix-config/lab/launcher.mjs` and the lab
   README, rebuild the bundle with `.scratch/build/arm-build.sh`, install the
   new wrapper and GC root, and rerun boot/readiness. If any check fails, keep
   one CPU and record the measured tradeoff (this is the explicit plan gate).
2. **Exercise the rebuilt bundle.** Boot `.scratch/lab-bundle-rebuilt` on a
   fresh instance (or the retained disk only after backing it up; a fresh disk
   is safer), verify boot/systemd/services/Docker, run the Compose build and
   all four services, and repeat the editor check. This is the plan's
   rebuilt-bundle gate; the new `.vscode` recommendations/interpreter setting
   are in `/etc/lab/example` and are copied to a fresh `/home/student/lab` on
   first provision. Expect the stack build to take roughly 5–6 minutes under
   one or two CPUs.
3. **Fresh-disk first Remote-SSH connection.** Use the rebuilt wrapper and a
   new instance directory. First test the **default** profile (only
   `remote.SSH.configFile`, telemetry/update off; no `useExecServer` or
   `localServerDownload` overrides) and record: resolve attempts/retries, the
   client's fixed 60 s remote-extension-host warning, whether exec-server mode
   downloads the ARM64 server inside the guest and how long it takes, and
   whether the window ever becomes usable. Then test the **documented** profile
   (`remote.SSH.useExecServer=false`, `remote.SSH.localServerDownload=always`)
   on a clean fresh instance, without a manually pre-started server, and time
   the first server install and first usable filesystem. Decide whether the
   student README must require those two settings or whether a guest helper
   should pre-start/pre-install a server; update the README and VALIDATION with
   the decision and the measured times. An SSH command alone is not evidence.
4. **Python/Pylance tooling.** In the guest project run the README's
   `UV_PROJECT_ENVIRONMENT=/home/student/lab/.venv uv sync --project app
   --locked --no-python-downloads` and verify `.venv/bin/python` imports. Install
   `ms-python.python` and `ms-python.vscode-pylance` into the remote window
   (Marketplace; UI `workbench.extensions.installExtension` or the remote CLI),
   copy `.scratch/python-probe` into the guest's
   `~/.vscode-server/extensions/lab-maintainer.unkernel-lab-python-probe-0.0.1/`,
   create `/home/student/lab/.run-python-probe`, open the remote window, and
   collect `/home/student/lab/.python-probe-report.json`. The draft assumes
   Pylance/provider responses within 4 minutes and uses positions
   `main.py:19:30` (definition of `psycopg.AsyncConnection`) and
   `main.py:35:21` (completion after `httpx.`); adjust if the Pylance API or
   positions differ, and if the probe validates, move it into `handoff/` and
   sync the installed copy.
5. **Capacity and host platforms.** Measure complete cold startup (fresh disk
   through stack build and services), cached startup (populated disk), stack
   build time, and total host memory including desktop VS Code, a browser and
   their children. `last-run.json` is only launcher RSS. The host browser
   (`firefox`/`google-chrome`) may need a writable profile and sandbox flags;
   a headless-browser number is not a usability result. A real 8 GB laptop and
   real Windows/macOS tests are unavailable here — record them explicitly as
   unavailable rather than inferring support.
6. **Records and checkpoints.** Update `nix-config/lab/VALIDATION.md`, the lab
   README (validated steps only; CPU count; editor prerequisites if adopted),
   `plan.md` (remove completed items and keep only the genuinely open gates),
   and `progress.md` (current state, this session's measurements, the rebuild
   helper and reproduction). Then create local checkpoints inside
   `nix-config` first and the root second; review the external `unkernel`
   gitlink and do not fold unrelated changes in. Do not push, publish, release
   or declare the student bundle accepted.

## Quick state checks for the next session

```sh
cd /path/to/course-lab
readlink -f .scratch/gcroots/lab-bundle .scratch/gcroots/lab-bundle-rebuilt
ls .scratch/lab-bundle/instances/integration   # must have no running.lock
git status --short                             # both repos were clean at handoff
nix-store --gc --print-roots | grep -E 'unkernel|lab-bundle'
df -h /
```

If the rebuilt bundle or either wrapper is missing, re-read this file before
rebuilding or cleaning anything. Both bundles are needed by existing evidence;
protect them first.
