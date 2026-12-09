# Hyper-V pilot VM validation

The pilot guest runs NixOS 26.11 at 10.93.26.233 on Microsoft Hyper-V Gen2 UEFI firmware with Secure Boot disabled.
It has 2 vCPU and 3.7 GiB RAM, below the 4-vCPU, 4-GiB pilot baseline.
See the [platform notes](../department.md#platform) and [Hyper-V instructions](README.md).

## Compose and Remote-SSH on 2026-12-08 Moscow

The guest was reinstalled from Ubuntu with `nixos-anywhere`, replacing the previous host keys.
SSH now presents the ED25519 host key `SHA256:SyqN7NsTJcC7JB28D+RgzVLYQOdIxU+FzSFGrhQNiq4`; the student key `~/.ssh/set-uni` authenticates the `student` account.
The department smoke runner stopped at its four-vCPU expectation because the guest reports two online vCPUs.
Direct checks passed student SSH, x86-64, zero failed system units, rootless Docker and Compose 5.7.1.

The checked-in observability exercise was copied to `/home/student/observability`.
Its locked setup created the `.env` and the x86-64 virtual environment.
With no cached images, `docker compose up --build --wait` pulled and built the four services and reached all healthy in **110 s**. `docker compose down` followed by `up --wait` took **20 s**.
The app imported psycopg 3.2.3 and pydantic-core as x86-64 binaries.
Record 1 and its matching `record.created` event were found after the down/up cycle and again after a reboot.
The checkout, `.env`, `.venv` and both named Docker volumes survived.
Student SSH returned in about 30 s after `systemctl reboot`, the boot ID changed, and all four containers restarted automatically.

The writable VS Code 1.148.0 preload, its commit `661626d0e72f97806550790a98fb87116c9db825`, and the five pinned extension versions matched the built profile.
The server bootstrap and `node` SHA-256 values were identical before and after the editor run.
An isolated desktop profile with Remote-SSH 0.128.0 loaded the checkout probe.
Its report passed in **15.542 s** with the saved remote edit, all four services in the integrated terminal, a definition inside `.venv/.../psycopg/connection_async.py`, `AsyncClient` completion, a cleared MD001 Markdown diagnostic, hovers for `database`, `httpx.AsyncClient` and `psycopg.AsyncConnection` (5.112 s, 1.701 s and 0.104 s), and HTTP `status: ok` through both VS Code forwards on ports 8080 and 5080.
Remote-SSH logged `Found existing installation at /home/student/.vscode-server...`, and the preload was unchanged after the connection.

This host's sandbox has a read-only `/run/user/1000`, and the scratch path is longer than a Unix socket permits.
The run set `XDG_RUNTIME_DIR=/tmp/vsc-rt` and disabled VS Code AI features in the isolated profile.
Both are host-only changes; the guest observations are unchanged.
This was a single-user run at 2 vCPU.
Timings at the requested 4-vCPU, 4-GiB baseline, concurrent first-use load, memory accounting, per-VM key rotation, desktop/server/extension upgrades, the guest mount check and the student-shell check remain open.

Local evidence is under `.scratch/dept-pilot.2026-12-08/`.
The passing report is `editor/editor-report.json`; the cold pull is in `compose-up.log` and the post-reboot state is in `post-reboot-state.log` and `record-verify-reboot.log`.

## Zsh plugins on 2026-12-08 Moscow

The shared `vms/student-shell.nix` module was built and activated as a temporary `nixos-rebuild test` generation on the pilot.
The build took **31.7 s** and activation **14.3 s** on the 2-vCPU guest.
The generation contained zsh-autosuggestions 0.7.1, zsh-syntax-highlighting 0.8.0, zsh-history-substring-search 1.1.0 and zsh-completions 0.36.0.

An interactive login with `TERM=xterm-256color` passed the Starship prompt, the existing Git and `nix-shell` completion checks, 10,000-entry shared history, the autosuggestions and syntax-highlighting functions, both history-substring-search widgets and their Up/Down bindings, and the `_node` completion from zsh-completions.

The original generation was activated again in **2.3 s**, and a fresh shell confirmed that the plugin sources and `zsh-completions` entry were gone.
The temporary checkout under `/tmp` was removed, and the student-owned `~/nixos-config` checkout remained clean.
No reboot was performed, so history across reboot and the four-vCPU shell gate remain open.
Raw interaction evidence is in `.scratch/plugin-shell/vm-shell.log`.
