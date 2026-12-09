# Unkernel validation

See the [course plan](../../plan.md#apple-silicon-image-and-release) for the ARM64 QEMU pilot and the [testing runbook](../../testing.md#unkernel-reference) for repeating the Unkernel checks.

## CI editor trial on 2026-12-07 Moscow

The new runner staged the pinned npm package and a new data disk on x86-64 Linux with an Intel i7-1165G7, Node.js 25.9.0 and VS Code 1.148.0 under Xvfb.
It used the downloaded ARM64 clone-first image and its embedded preload as the reference.
The guest had four vCPUs and 3072 MiB of RAM.
The cold launcher reached readiness in **61.5 s**.
Pinned SSH, the five-extension preload, the locked Python environment and cold startup of all four Compose services passed.

The container's native Python imports exceeded the original 30 s SSH command deadline.
On relaunch, the VS Code Server CLI also exceeded 30 s while Compose started.
Both guests shut down cleanly.
With the Unkernel command deadline raised to 180 s, the retry passed the preload and ARM64 imports, found the new PostgreSQL record and its OpenObserve event, and shut down cleanly.
Its editor-phase relaunch reached launcher readiness in **59.7 s** and passed pinned SSH with a changed boot ID.
The original supervisor exited during the editor phase.
A continuation checked the same running guest over pinned SSH and confirmed that PostgreSQL record 1 and its matching OpenObserve event survived relaunch.
It verified the writable server and all five extension versions, and Remote-SSH logged that it found the existing server installation.

The desktop saved its edit and saw all four Compose services from the integrated terminal.
The remote extension host missed its 60 s startup deadline.
Its guest log shows that the process started and acquired the workspace lock, with no Python or Pylance activation recorded.
The probe got no Python hover content within 120 s and reported `passed: false`.
The launcher logged that it flushed disk writes and released the lock.
The stopped data disk passed `e2fsck -fn` with one optional extent-tree optimization.

In a fresh isolated desktop profile with VS Code AI features disabled, the next launch reached readiness in **55.7 s**.
The retry confirmed the saved record and event, the preload, the remote edit and all four Compose services in the integrated terminal.
Python and Pylance activated.
The Python log recorded the language server starting **37 s** before the first hover deadline.
The request still timed out and the report recorded `passed: false`.
The launcher flushed the disk and released the lock.
The stopped disk passed `e2fsck -fn` again.
The hosted editor check remains pending.

The first report and desktop logs are under `.scratch/unkernel-vscode-aarch64.ovwr7sxd/`.
The persistence, shutdown and disk-check output is in `continue-editor.log` and `retry-editor.log` under `.scratch/unkernel-ci-inputs.GZygZU/`.
[Run the editor check](../../testing.md#run-the-unkernel-ci-editor-check)

## Corrected student-shell image on 2026-12-07 Moscow

The ARM64 artifact built from commit `227c1d9` passed the GitHub archive SHA-256, the image manifest and `e2fsck -fn`.
The root image is 3,599,122,432 bytes with SHA-256 `549c12966c1664bf0874a15aaa0b7bd858c717c3af9ff91288d72eab6acf8582`.
The image and verification log are in `.scratch/unkernel-shell-artifact.M1DEWc/`.
The interactive shell checks on a fresh Unkernel data disk are pending.
[GitHub Actions artifact](https://github.com/inno-s27-set/lab-vms/actions/runs/47844687687/artifacts/16069847952)

## Automated SSH smoke checks on 2026-12-07 Moscow

The shared runner passed on the downloaded ARM64 clone-first image with Node.js 25.9.0 on x86-64 Linux, four guest vCPUs and 3072 MiB of guest RAM.
The test used a dedicated data disk and the launcher's pinned SSH config.
The runner confirmed four online vCPUs, zero failed system units, the `lab-crun` default runtime and a working Compose CLI.
After a clean shutdown and relaunch, it observed a changed boot ID and the same commit in the test checkout.
The final shutdown reported clean and released the instance lock.
Logs are in `.scratch/vm-smoke-unkernel.7yqcrO/`.
[Smoke check procedure](../../testing.md#run-the-vm-smoke-checks)

## Downloaded clone-first artifact on 2026-12-06 Moscow

The `ubuntu-24.04-arm` job at commit `75a51a6` uploaded `node-unkernel-aarch64.ext4` under the artifact's previous name.
The local download passed the GitHub archive SHA-256, the image's `SHA256SUMS` check and `e2fsck -fn`.
The image is 3,705,438,208 bytes with SHA-256 `a338d344aeebbe16578155467cd9b249a5b96df0b0867dabecca2a4188d6eaa2`.
[GitHub Actions artifact](https://github.com/inno-s27-set/lab-vms/actions/runs/47658673553/artifacts/15991915999)

The retained bundle's Nix store target was missing on the test host.
The test recovered the launcher from `c798aff`, verified the npm tarball for `unkernel@0.2.0-261128-df6d726` against the archived SHA-256, and regenerated the blank `kwdata` seed with the archived recipe.
The existing staging script combined these inputs with the downloaded image.
The launch used Node.js 25.9.0 on x86-64 Linux with an Intel i7-1165G7, four guest vCPUs, 3072 MiB of RAM, a new 16 GiB data disk, and SSH bound to loopback.

The launcher reported readiness after **77.9 s**.
Pinned student SSH confirmed NixOS `26.11pre-git`, `aarch64`, online CPUs `0-3`, zero failed systemd units, and an empty exercise workspace. `/data` was ext4 on `/dev/wdb` and `/home` used a bind mount from `/data/lab/home`.
The guest had no host file mounts.
Docker 29.9.3 reported four ARM64 CPUs and `lab-crun` as its default runtime.
The Docker service also set the BuildKit crun command.

A fresh VS Code 1.148.0 desktop profile with Remote-SSH 0.128.0 found the bundled ARM64 server.
The bootstrap and server binaries had identical hashes and file metadata before and after connection, and the server CLI listed all five course extensions both times.
Remote-SSH used a 120 s connection timeout with its local server disabled.
The desktop probe reported `passed: true` about **117 s** after launch, including a saved Python edit and an integrated-terminal command that wrote `editor-terminal-ok aarch64`.
Pinned SSH confirmed both files on disk.
The remote extension host timed out twice and reconnected both times.
A separate SSH heartbeat delivered all six samples between the timeouts.

On restart, the launcher reported readiness after **25.3 s**.
The boot ID changed, and the same pinned SSH identity, editor edit, and terminal marker persisted.
Docker responded and zero systemd units failed after restart.
Both shutdowns reported `clean: true` and released the instance lock.
The first `/oldroot` unmount attempt returned `EBUSY` during both shutdowns.
Systemd retried, unmounted both ext4 disks, and powered off.
The stopped data disk passed `e2fsck -fn`, which reported one optional extent-tree optimization.

The run covered the pinned desktop and a small probe workspace.
Course extension features, port forwarding, Compose, Docker limit enforcement, guest rebuild and rollback, other desktop versions, 8 GB laptop usability, Windows, and macOS remain open.
Local evidence is in `.scratch/unkernel-artifact-47658673553.8J1E7K/`.

## Observability Compose check on 2026-12-06 Moscow

The downloaded clone-first ARM64 image ran on x86-64 Linux on an Intel i7-1165G7 with Node.js 25.9.0, four guest vCPUs, 3072 MiB RAM, and a new 16 GiB data disk.
The launcher reached readiness in **52.1 s**.
Pinned SSH confirmed Docker 29.9.3, Compose 5.7.1, the `lab-crun` runtime, and the BuildKit crun command.
A standalone Git bundle supplied the exercise tree from `b840706`.

The locked development shell, exercise setup, lock check, and four application tests passed in **4 min 1.733 s** with Python 3.13.18 and uv 0.13.10.
The guest timed `docker compose config --quiet` at **2.705 s**.
With an empty Docker image cache, the first `docker compose up --build -d` attempt failed in **4.683 s** during image pulls with `Rate exceeded`.
The launcher shut down cleanly and released the instance lock.

The same instance restarted in **26.2 s** and Docker listed zero cached images.
Compose config rendered in **2.809 s**.
The pinned image pulls, app build, and `docker compose up --build -d` took **436.891 s (7 min 16.891 s)** on the retry.
Both guest HTTP endpoints, `/health` on 8080 and `/healthz` on 5080, returned HTTP 200 by **441.103 s (7 min 21.103 s)** from the start of `up`.
The Compose timings exclude guest boot and exercise setup.

All four services were running on `linux/arm64` images.
Docker built the app with uv 0.13.13 and the locked dependencies.
The app saved and read back PostgreSQL record 1.
The guest shut down cleanly with the stack running, and the stopped data disk passed `e2fsck -fn` with optional extent-tree optimizations reported.

On the verification restart, the launcher reached readiness in **34.5 s**.
All services needed for both HTTP endpoints started automatically.
A corrected native import probe loaded the ARM64 `psycopg_binary` and `pydantic_core` extensions.
PostgreSQL still returned record 1, and OpenObserve search returned its matching `record.created` event saved from the cold startup.
No systemd units failed.
The final shutdown was clean, released the instance lock, and passed `e2fsck -fn` on the data disk.

Local evidence is in `.scratch/unkernel-compose.B1pcjN/`, including the first attempt in `compose.log`, the timed retry in `retry-compose.log`, and restart verification in `verify-compose.log`.

## Preload integration on 2026-12-02 Moscow

The ARM64 configuration imports the shared `vms/vscode/default.nix` module.
The all-systems flake check passed, and the Unkernel configuration assertions include the `lab-vscode-preload` unit ordering before SSH and after `home.mount`.
`nix build --dry-run` for `packages.aarch64-linux.node-unkernel` resolves the ARM64 `server-linux-arm64`, `cli-linux-arm64`, preload profile and `lab-seed-vscode` derivations.
The preload profile derivation reports `aarch64-linux` and references the ARM64 archives.

The seed path was exercised on the x86-64 QEMU guest by deleting the baked profile and restarting the unit; it restored five extensions and student ownership.
Image realization, first boot and the extension check on ARM64 remain pending on an ARM64-capable builder.
Source evidence is in `.scratch/preload-only/qemu-test.Qyp0TL/seed-check.log`.

## Guest flake on 2026-12-02 Moscow

The all-systems flake check passed on x86-64.
The ARM64 image recipe references the shared VM flake and lock for `/etc/nixos`.
An offline source check confirmed that the packaged `node-unkernel` configuration reproduces the host system derivation, enables `nix-command` and `flakes`, and changes the derivation when `configuration.nix` is edited.
Both locked inputs are referenced by the system.

Image realization and in-guest checks are pending on an ARM64-capable builder.
Source evidence is in `.scratch/guest-flake-validation/source-check.log`.

## Shared nixpkgs pin on 2026-12-02 Moscow

The clone-first ARM64 configuration passed the all-systems flake check on x86-64 against `nixos-26.11` revision `3fa8acbc070d`.
The evaluated release and `system.stateVersion` both read `26.11`.
It uses the launcher's kernel and base initramfs.
The packaged starter reproduced the image system derivation, and a marker edit changed it.
Configuration checks confirmed that the clone-first image omits the bundled exercise and configures the crun adapter for Docker and embedded BuildKit.
Earlier staging checks used the retained root image as a fixture and passed checksum verification, offline npm installation and six instance tests.

An earlier build attempt reached the ARM64 `check-sshd-config` derivation, which the x86-64 daemon rejected with a platform mismatch.
Image realization, a fresh boot, rebuild and rollback, and Compose with the current image are pending.
Verify Docker resource limit enforcement before treating the Compose budgets as enforced limits.
[Build and staging](README.md#build-the-clone-first-unkernel-image)

## Four-vCPU Unkernel trial on 2026-12-01 Moscow

- On a Linux x86-64 host with eight logical CPUs and 31 GiB RAM, Node.js 25.9.0 booted the retained `k2ydn227…` root image with `unkernel@0.2.0-261128-df6d726`, four vCPUs, 3072 MiB of guest memory and a fresh 16 GiB data disk with disk flushes enabled.
  Launcher readiness took **22.9 s**.
  Pinned SSH confirmed ARM64, affinity to CPUs 0–3, zero failed systemd units and persistent ext4 storage.
  Docker 29.9.3 reported four CPUs and the guest provided Compose 5.6.1.
- The prototype used its existing system Docker daemon and crun adapter and still contained its bundled example.
  The student cloned the standalone observability exercise into `~/observability` from a local Git bundle.
  The locked ARM64 setup, Compose render and four application tests passed.
  On a separate fresh prototype disk, a public HTTPS Git clone with default networking took **3.184 s** and passed `git fsck --full`.
- With an empty image cache, the first Compose build and both health endpoints took **6 min 29 s** while the host fetched QEMU build inputs.
  All four images reported `linux/arm64`.
  The app saved the first record but its OpenObserve event timed out.
  On the warm stack the next record produced a searchable `record.created` event.
  That record and event survived Compose down/up, and a second Git exercise served port 8181.
- VS Code 1.148.0 with Remote-SSH 0.128.0 saved a remote Python edit and verified all four services in the integrated terminal in about **249 s from desktop launch**, including server setup.
  A separate language probe selected the checkout's `.venv` and imported native dependencies, then failed at the 240 s definition lookup deadline.
  The interrupted launcher left a stale lock and no clean-shutdown report.

Evidence is in `.scratch/unkernel-four-cpu.yfa44lrd/` and `.scratch/git-clone-smoke.C81CK5/unkernel/`.
[Prototype reproduction](README.md#reproduce-the-four-vcpu-unkernel-trial)

### Clean restart on the recovered maintainer copy

Journal recovery ran on a copy of the stopped prototype test disk.
The copy reached launcher readiness in **147.9 s**, powered off cleanly, then reached readiness on restart in **74.5 s**.
Pinned SSH, the Git checkout and source hash, the record and the event survived.
The second exercise needed a manual Compose start.
The recovered desktop session lost transport repeatedly and its HTTP checks timed out despite reported port mappings.
The later launcher exit left a lock.

Evidence is in `.scratch/unkernel-four-cpu-recovery.UNJTpC/`, including `fsck.log`, `first-clean-last-run.json` and `clean-restart-persistence.log`.

### Desktop forwarding on a separate recovered copy

A second copy with four vCPUs, 3072 MiB RAM and host threads 4–7 reached launcher readiness in **40.8 s**.
One isolated VS Code 1.148.0 window with Remote-SSH 0.128.0 reused the ARM64 server with a 120 s SSH setup timeout and the Remote-SSH local server disabled.
It forwarded 8080, 5080 and 8181 and verified expected HTTP 200 responses.
Pinned SSH delivered all 11 heartbeat lines in 55 s during the extension-host stalls.

The language probe passed **206.4 s after activation**, about **295 s after desktop launch**.
It selected the checkout's `.venv`, imported native dependencies, resolved `psycopg.AsyncConnection` into the environment, and returned 95 completions including `AsyncClient`.
Forwarding passed again after the probe.
The launcher reported `clean: true`, released its lock and passed a read-only ext4 check on the stopped copy.
Peak launcher RSS including its worker reached **2.99 GiB**.
Total host memory with the desktop and browser, 8 GB laptop usability, and Windows and macOS remain untested.

The reports and logs are in `.scratch/unkernel-four-cpu-editor.X3ey19/`, including `forwarded-http.json`, `python-report.json`, `python-language-server.log`, `ssh-heartbeat.log`, and `clean-shutdown.json`.

### Timeout timeline reviewed on 2026-12-02 Moscow

| Time on recovered copy (Moscow) | Observation                                                                |
| ------------------------------- | -------------------------------------------------------------------------- |
| 20:53:07                        | Extension-host keepalive timeout after 22.939 s without received data      |
| 20:53:43                        | Extension-host timeout with 94 unacknowledged messages                     |
| 20:54:14                        | Pylance activated                                                          |
| 20:54:34                        | Extension-host timeout with 28 unacknowledged messages                     |
| 20:54:55                        | Pylance client started, then logged an 8.628 s parse of `builtins.pyi`     |
| 20:56:51                        | The separate Remote Agent Host gave up after ten retries                   |
| About 20:57:09                  | Python probe passed, and all three forwarded endpoints responded afterward |

The extension-host connection recovered after each timeout.
The extension host logged an existing workspace lock on the recovered profile.
The cause of the stalls and their behavior on a fresh clone-first image remain open.
The Python hover provider and visible tooltip checks are pending on ARM64.
[Next diagnostics](../../testing.md#repeat-the-arm64-editor-diagnostics)
