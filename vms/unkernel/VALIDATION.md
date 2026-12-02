# Node Unkernel validation

Track the remaining acceptance work in [the course plan](../../plan.md).

## Shared nixpkgs pin on 2026-12-02 Moscow

All Node configuration assertions passed on the x86-64 host against the
shared `nixos-26.11` revision `3fa8acbc070d`. NixOS 26.11 always generates
boot metadata. The Node guest uses the launcher's kernel and
base initramfs, the crun adapter, and `system.stateVersion = "26.05"`.
The packaged starter reproduced the image system derivation, and an edit
produced a different generation. The x86-64 host has no ARM64 builder
configured. Image realization and the guest rebuild trial remain open.

## Student rebuild configuration on 2026-12-02 Moscow

The clone-first Node configuration evaluated with the pinned ARM64
nixpkgs, sudo and profile selection. Evaluating the packaged config files
on the host produced the image system derivation. Adding the marker
setting produced a new derivation. The archived Go system and root image
derivations matched the pre-rebuild baseline. The attempted image build failed on
the x86-64 Nix daemon with a platform mismatch for ARM64 derivations.
Image realization and the guest rebuild, reboot and rollback checks are
pending. See [continuation](../../handoff.md#continue-student-nixos-rebuild-validation).

## Public HTTPS Git clone on 2026-12-01 Moscow

The pinned Node Unkernel prototype used Node.js 25.9.0, the
`unkernel@0.2.0-261128-df6d726` package, the archived root image, and a fresh
data disk. Pinned SSH confirmed ARM64 and four online vCPUs with 3072 MiB
configured. From the student SSH session, Git 2.54.0 cloned the public
repository by HTTPS with default networking in **3.184 s**.

```sh
git clone --depth 1 https://github.com/octocat/Hello-World.git ~/git-clone-smoke
```

The shallow checkout had a clean working tree and passed `git fsck --full`.
Its HEAD matched the upstream `7fd1a60b01f91b314f59955a4e4d4e80d8edf11d`,
and its README SHA-256 matched the QEMU checkout. The launcher flushed the
disk, recorded `clean: true` and released its lock.
Evidence is in `.scratch/git-clone-smoke.C81CK5/unkernel/`.

## Four-vCPU Node Unkernel trial — 2026-12-01 Moscow

- On a Linux x86-64 host with eight logical CPUs and 31 GiB RAM, Node.js
  25.9.0 booted the archived `k2ydn227…` root image and npm package
  `unkernel@0.2.0-261128-df6d726`. The launcher selected four vCPUs and
  3072 MiB on a fresh 16 GiB data disk with disk flushes enabled.
  Launcher readiness took **22.9 s**. Pinned SSH verified an ARM64 guest
  with CPUs `0-3` online, successful affinity to each CPU, no failed
  systemd units and a mounted ext4 data disk. Docker 29.9.3 reported
  four CPUs and the guest provided Compose 5.6.1.
- Cloned the standalone observability exercise from a local Git bundle into
  `~/observability`. Setup downloaded the locked dependencies on ARM64.
  The private credentials file, Compose render and all four application unit
  tests passed. The archived prototype image also provisioned its own
  bundled example and used its existing system Docker daemon and crun adapter.
- From an empty image cache, one `docker compose up --build -d --wait` run
  took **6 min 29.082 s** while the host fetched QEMU build inputs.
  All four images reported `linux/arm64`, and both
  guest loopback health endpoints responded. The first record was saved in
  PostgreSQL. Its OpenObserve delivery timed out and the stream was absent
  from search at that point. A retry on the warm stack saved a second record
  and found its matching `record.created` event.
- Desktop VS Code 1.148.0 with Remote-SSH 0.128.0 opened the standalone
  checkout. The UI probe saved a remote Python edit and verified all four
  services through the integrated terminal. This took about **249 s** from
  desktop launch, including server setup, and **46.411 s** from probe activation.
- A second Git checkout served HTTP on guest loopback port 8181 alongside
  the first exercise. Both the database record and its matching
  OpenObserve event survived `docker compose down` and `docker compose up -d --wait`.
- A separate editor probe installed Python and Pylance from Marketplace,
  selected the checkout's `.venv` and passed native imports. Definition
  lookup timed out after 240 s. The report ended with `passed: false` after
  652.273 s from activation, before the completion check.
- At handoff the trial launcher had exited with a stale instance lock
  and no clean-shutdown report. The recovery trials below continued the
  restart, persistence and desktop forwarding checks.

Evidence is in `.scratch/unkernel-four-cpu.yfa44lrd/`.
[Reproduction](README.md#reproduce-the-four-vcpu-node-unkernel-trial)

### Clean restart on the recovered maintainer copy

On 2026-12-01 Moscow, the earlier trial's stopped test disk was copied to
`.scratch/unkernel-four-cpu-recovery.UNJTpC/`. A preen check replayed
the journal and cleared one orphan on the copy. The earlier disk and lock
were retained. The copy used 3072 MiB, four vCPUs, and host threads 4–7
while the classroom guest used threads 0–3.

- The first recovered launch reached readiness in **147.9 s**. The checkout
  and source hash matched the earlier run. Record 2 and its OpenObserve
  event were searchable. The second Compose exercise served port 8181
  after a manual start.
- The first copied-disk run powered off cleanly and released its lock.
  The restart reached launcher readiness in **74.5 s**. Pinned SSH confirmed
  a new boot ID, ARM64 CPUs `0–3`, zero failed units, the same checkout and
  source hash, and the same SSH host key. Record 2 and its matching event
  survived the restart. The second exercise served again after a manual start.
- The recovered desktop session authenticated but repeatedly lost its
  Remote-SSH transport. The diagnostic profile used a longer SSH setup
  timeout and disabled Remote-SSH's local server. VS Code reported three
  port mappings. The HTTP checks timed out and the launcher exited with
  its lock still present.

Evidence includes `fsck.log`, `first-clean-last-run.json`,
`clean-restart.log`, and `clean-restart-persistence.log`.

### Desktop forwarding on a separate recovered copy

The stopped disk above was copied to
`.scratch/unkernel-four-cpu-editor.X3ey19/` on 2026-12-01 Moscow. An
ext4 preen check on the new copy replayed the journal and cleared an
orphan-file entry. The four-vCPU, 3072 MiB launcher ran on host threads
4–7 and reached readiness in **40.8 s**. Pinned SSH, the persisted record
and event, and the second service after a manual Compose start passed.

One isolated VS Code 1.148.0 window with Remote-SSH 0.128.0 reused the
installed ARM64 server and used a 120 s SSH setup timeout with the local
server disabled. The three loopback forwards returned HTTP 200 with
the expected bodies for the app on 8080, OpenObserve on 5080 and the second
exercise on 8181. During startup the renderer reported extension-host
keepalive and unacknowledged-message timeouts, followed by reconnects.
A simultaneous pinned SSH session delivered all 11 heartbeat lines in
55 s.

The language probe passed **206.4 s after activation**, about **295 s**
after desktop launch with the server and extensions already installed.
It selected the checkout's `.venv`, imported the native dependencies,
resolved `psycopg.AsyncConnection` into the checkout's `.venv`, and
returned 95 completions including `AsyncClient`. The Pylance log records
slow startup and parsing during the trial. The cause of the recurring
desktop timeouts remains open.

All three forwards passed again after the language report. The launcher
flushed the disk and released the instance lock with `clean: true`.
A read-only ext4 check passed after shutdown. Peak launcher RSS was
**2.99 GiB**, including its worker. Total host memory with the editor and
browser remains unmeasured.

Evidence includes `forwarded-http.json`, `python-report.json`,
`python-language-server.log`, `ssh-heartbeat.log`, `guest-editor-state.log`,
`clean-shutdown.json`, `final-fsck.log` and the isolated desktop logs.

### Timeout timeline reviewed on 2026-12-02 Moscow

On the recovered editor copy, the renderer logged an extension-host
keepalive timeout at 20:53:07 Moscow after 22.939 s without received data.
It logged two further extension-host timeouts at 20:53:43 and 20:54:34,
with 94 and 28 unacknowledged messages, respectively. The extension-host
connection recovered after each timeout. The guest logged Pylance activation
at 20:54:14 and Pylance's client startup at 20:54:55, after the first two
timeouts. Pylance subsequently logged an 8.628 s parse of `builtins.pyi`.
The remote extension host also logged an existing workspace lock on this
recovered profile. The renderer's Remote Agent Host connection gave up
after ten retries at 20:56:51. The separate Python probe passed at about
20:57:09, and all three forwarded ports responded again afterward.

Compare fresh editor profiles with Python and Pylance disabled and enabled
to determine whether the extension-host stalls recur before language
startup. The combined logs establish the order on the recovered copy.
The cause and fresh clone-first image behavior remain open.

## Clone-first Node image source on 2026-12-01 Moscow

- The opt-in ARM64 image drops the packaged example and provisions the
  student home and SSH key on persistent storage. The launcher uses the
  original Node tarball and kernel, with four vCPUs and a loopback SSH
  listener. Exercise port forwarding goes through VS Code.
- Both Nix configurations passed the seven merged configuration checks.
  The clone-first check confirmed the Node control service, absence of
  `/etc/lab/example`, and the crun adapter for Docker and embedded BuildKit.
  The staged launcher passed JavaScript syntax and checksum verification,
  offline npm installation, and six instance tests with the archived
  image used as a staging fixture.
- Nix rejected an image build on the x86-64 host at the ARM64
  `check-sshd-config` derivation with a platform mismatch. The host daemon
  had no ARM64 builder or emulation platform configured. Image realization,
  a fresh empty-home boot and the clone-first Compose trial remain open.
  [Build and staging procedure](README.md#build-the-clone-first-node-unkernel-image)
