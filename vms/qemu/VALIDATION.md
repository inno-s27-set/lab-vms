# Classroom VM validation

The current target is x86-64 Linux on QEMU/KVM with UEFI, 4 vCPUs, 4096 MiB
RAM, and a 20 GiB virtual disk. Earlier trials used 2 vCPUs. IT's production
hypervisor is unspecified.

## Shared nixpkgs pin on 2026-12-02 Moscow

The standard and preloaded QEMU configurations evaluated against
`nixos-26.11` revision `3fa8acbc070d` with the same system derivation.
The packaged starter reproduced that derivation. A marker edit produced
a new generation. The VS Code 1.148.0 preload derivation built with all
five pinned extensions.

The image builds were started with output links at
`.scratch/shared-nixpkgs/qemu` and `.scratch/shared-nixpkgs/qemu-vscode`.
Their build logs are in the same directory. Verify the outputs and run the
guest checks on fresh overlays as described in the
[continuation](../../handoff.md#continue-student-nixos-rebuild-validation).

## Student rebuild configuration on 2026-12-02 Moscow

The standard and preloaded QEMU image derivations evaluated with the same
system closure. The evaluated configuration retained systemd-boot, its ESP
mount and the pinned nixpkgs path and included passwordless sudo for
`student`. Evaluating the packaged starter produced the image system
derivation. A marker edit evaluated to a new derivation.

The standard image built with a 20 GiB virtual disk and occupied 2.85 GiB
on the host. `qemu-img check` found zero errors. The GC root is
`.scratch/classroom-image-student-rebuild`. The image SHA-256 is
`9cdeadf874c02e455c77d2f29015db85848675ee65a0c8e1e87378516ba6e621`.
The [VM flake](../README.md#vm-build-flake) resolved the standard package to
this same store image and `qemu-img check` passed again. Its preloaded
package matched the direct preload recipe's derivation.

- A fresh x86-64 UEFI KVM clone used 4 vCPUs, 4096 MiB of RAM, host
  threads 0–3, and a new NoCloud seed and QCOW2 overlay. Pinned SSH and
  the initial generation check took **29.3 s**. The student cloned the
  observability exercise from a local Git bundle into the empty workspace.
- The default resolver could not resolve `cache.nixos.org`. A temporary
  IPv4 relay enabled the rebuild to fetch 11 signed cache paths totaling
  1.8 MiB downloaded. The source and the VS Code catalog came from the
  image. The student used `sudoedit` to add the marker. `nixos-rebuild
  test` activated it and kept generation 1 selected. `switch` selected
  generation 2, and `/run/booted-system` confirmed it after restart.
- `nixos-rebuild switch --rollback` selected generation 1. The second
  restart booted it and the runtime marker was gone. Both restarts
  preserved pinned SSH, passwordless student sudo, the nixpkgs path, the
  Git revision and the source edit. Compose 5.7.1 ran a local BusyBox
  container under rootless Docker and read back the named-volume marker
  after both restarts. Both systemd managers reported zero failed units.
- The guest powered off cleanly, and `qemu-img check` found zero errors in
  its overlay. Evidence is in `.scratch/qemu-student-rebuild.hQucq8/` and
  `.scratch/rebuild-validation/qemu-smoke-final.log`. The Compose fixture
  used a dedicated test volume. The full observability stack and desktop
  VS Code were exercised on the prior clone-first image below.

An earlier attempt stopped on an unsupported BusyBox applet in the test
fixture. A second attempt stopped when the temporary DNS relay failed to
resolve the cache hostname. The completed run checked the relay before
using it and used a shell read for the volume marker. The updated
preloaded variant still needs a fresh boot check.
See [continuation](../../handoff.md#continue-student-nixos-rebuild-validation).

## Public HTTPS Git clone on 2026-12-01 Moscow

The standard clone-first image booted under KVM with x86-64, four vCPUs,
4096 MiB RAM, a fresh QCOW2 overlay and a new NoCloud seed. From the
student SSH session, Git 2.56.1 failed to resolve `github.com` with default
DNS. With the temporary IPv4 DNS relay to the host resolver, the following
clone took **1.605 s**.

```sh
git clone --depth 1 https://github.com/octocat/Hello-World.git ~/git-clone-smoke-relay
```

The shallow checkout had a clean working tree and passed `git fsck --full`.
Its HEAD matched the upstream `7fd1a60b01f91b314f59955a4e4d4e80d8edf11d`,
and its README SHA-256 matched the Node Unkernel checkout. The guest
powered off cleanly and `qemu-img check` found zero errors.
Evidence is in `.scratch/git-clone-smoke.C81CK5/qemu/`.

## Four-vCPU QEMU baseline on 2026-12-01 Moscow

A fresh overlay of the earlier 26.11 beta VSIX image booted under QEMU/KVM
with 4 vCPUs and 4096 MiB RAM. The QEMU process inherited affinity to four
host CPU threads. Authenticated SSH took **33.2 s**. CPUs `0-3` were online
and accepted affinity, Docker 29.9.3 reported four CPUs and rootless mode,
and Compose 5.7.1 was available. Both systemd managers had zero failed units.
The guest powered off cleanly and its overlay passed `qemu-img check`.
This baseline used the image with the bundled exercise.
Evidence is in `.scratch/classroom-four-cpu-smoke.1JWUbY/guest/`.

## Clone-first classroom image on 2026-12-01 Moscow

- The standalone `exercises/observability` Git bundle was cloned locally.
  On the Linux host with CPython 3.13.12 and the cached wheel set, `setup.py`
  created mode `0600` credentials, kept them byte-for-byte on rerun, and
  synced the locked environment. The lock check and four app unit tests
  passed. Docker Compose 2.36.2 rendered `course-observability` with exactly
  two published ports, `127.0.0.1:8080` and `127.0.0.1:5080`.
- The shared module evaluated against the classroom nixpkgs pin with a
  sample existing VM configuration. Its hostname, SSH port and 26.05
  `system.stateVersion` were preserved. The configuration evaluated with
  student SSH keys, local forwarding, rootless Docker and lingering enabled.
  The optional QEMU image with the VS Code preload also evaluated.
- The standard clone-first QCOW2 built at
  `/nix/store/q8xjn8pqslacjnwb7k3adpgnj4vyi9vz-nixos-disk-image`.
  The GC root is `.scratch/classroom-image-clone-first`.
  `qemu-img check` found zero errors. The SHA-256 is
  `a367bbd2f097bb14c869ee238f5a9969824b5dc7a524bd64b54614451681f301`.
  The build emitted LKL directory-read diagnostics. Recursive verification
  passed for all 735 paths in the running guest closure.
- The standard clone booted under KVM with x86-64, 4 vCPUs, 4096 MiB RAM
  and host affinity to CPU threads 0–3. Pinned SSH took **19.9 s**.
  CPUs `0–3` accepted affinity, rootless Docker and Compose 5.7.1 were
  available, and the student home contained no exercise checkout or
  bundled example. The Docker image cache started empty.
- The default QEMU DNS check failed on this host. A temporary IPv4 relay
  to the host resolver enabled HTTPS to both registries, downloads of the
  locked PyPI packages, and `git ls-remote` against a public GitHub repository.
  The exercise itself was cloned from a local Git bundle in the desktop
  VS Code 1.148.0 / Remote-SSH 0.128.0 integrated terminal. The setup rerun,
  Compose render, lock check and four app unit tests passed.
- The initial offline wheel test failed because the locked URL was absent
  from uv's cache. Two terminal attempts were interrupted. The temporary
  relay expired during an SSH retry, and concurrent diagnostic desktop
  windows later exhausted guest memory and the kernel killed rootless
  Docker. After a guest reboot, a single isolated window with Copilot
  disabled started Compose from its integrated terminal. The four-service
  build and both health endpoints took **249.4 s** with partial registry
  layers cached from those attempts.
- PostgreSQL records and their OpenObserve events survived Compose down/up.
  The test verified AMD64 images, logging and service recovery, and all
  three endpoints through one VS Code connection. The second checkout
  served port 8181 alongside the first exercise's ports 8080 and 5080.
  The five pinned editor extensions installed through the explicit server
  CLI.
- The first clone language probe still checked the old workspace at
  activation. After correcting its entry point and closing the older
  diagnostic windows, one isolated VS Code 1.148.0 window on the prepared
  checkout passed in **7.7 s from probe activation**. It selected
  `.venv/bin/python`, imported the locked dependencies, resolved
  `psycopg.AsyncConnection` into the checkout's `.venv`, returned 95
  completions including `AsyncClient`, and detected and cleared Markdown
  MD001 after save. This measurement used the installed server, extensions,
  and Python environment.
- After a new guest boot, strict SSH host-key verification passed. Both
  Git revisions and the sampled source hashes matched. The first
  stack's endpoints, PostgreSQL record, matching OpenObserve event and
  image IDs passed **26.7 s** after the reboot check began. Docker remained
  rootless and both systemd managers had zero failed units. The second
  exercise served port 8181 after a manual `docker compose up -d`. The
  temporary DNS relay was absent. The guest powered off cleanly and
  `qemu-img check` reported zero errors in the overlay.

Evidence is in `.scratch/course-clone-first.rIyRIq/guest/`, including
`closure-verification.log`, `outbound-access.log`, `oom-diagnostics.log`,
`persist-and-forward.log`, `forwarded-report.json`,
`language-resumed-report.json` and `final-overlay-check.log`.
[Reproduction](../../handoff.md#repeat-the-clone-first-validation)

## Optional VirtioFS import on 2026-12-01 Moscow

A fresh x86-64 KVM clone used the clone-first QCOW2, four vCPUs, 4096 MiB
RAM and its own NoCloud seed and overlay. The host ran QEMU 8.2.2 with
shared memfd guest memory and a `vhost-user-fs-pci` device. Virtiofsd
1.14.0 served a synthetic host folder with `--readonly` and its default
namespace sandbox over a private Unix socket.

The admin mounted `course-import` at `/run/course-import` with
`ro,nosuid,nodev,noexec`. The student copied the fixture into their home
and its SHA-256 matched the host file. A guest root write failed with
`Read-only file system`, and no new file appeared on the host. The admin
unmounted the share, the guest powered off cleanly, the backend exited
and `qemu-img check` reported zero errors. This tested an optional
read-only import on one Linux host.

Evidence and the host-specific boot command are in
`.scratch/classroom-virtiofs.aV1Ff5/`.

## Full Compose exercise on NixOS 26.11 beta on 2026-12-01 Moscow

- A fresh clone of the standard VSIX image used x86-64 UEFI QEMU/KVM 8.2.2,
  2 vCPUs, 4096 MiB RAM and pinned loopback SSH. `lab-init` set up the shared
  project for `student`. Rootless Docker 29.9.3 and Compose 5.7.1 rendered
  the project, and the clone had no project containers before the first `up`.
- The default QEMU DNS path failed on the first pull. Direct queries to
  `1.1.1.1` timed out on UDP and TCP port 53, and HTTPS to that IP also timed
  out. A temporary IPv4 DNS relay to the host resolver enabled the pinned
  pulls and build.
- Starting with an empty Docker image list, `docker compose up --build -d`
  and both loopback HTTP health checks took 207.5 s. All four Compose images
  reported `linux/amd64`. Immediately after startup, the guest reported
  2918 MiB of available RAM and 4.7 GiB used on its root filesystem. This run
  used SSH without a desktop editor session.
- Through Caddy, FastAPI created and listed PostgreSQL records and emitted
  events searchable in OpenObserve. A logging outage preserved database
  writes, and OpenObserve, Caddy and the app recovered through Compose.
- After a reboot, both endpoints were healthy in 27.8 s without another
  `docker compose up`. Records, events, images and a source edit persisted.
  The temporary DNS relay was gone and both systemd managers had zero failed
  units.

The clone powered off cleanly and `qemu-img check` found no errors. Logs and
the test overlay are in `.scratch/classroom-compose-26.11.tw9CdM/`.

## Build-time VS Code preload on 2026-12-01 Moscow

The optional image now ships the installed VS Code Server, Remote-SSH
bootstrap and five pinned extensions in the student's home. The local trial
used fresh x86-64 UEFI QEMU/KVM clones with 2 vCPUs, 4 GiB RAM, restricted
guest networking and loopback SSH with pinned host keys.

- From QEMU launch, the build-time preload reached authenticated SSH in
  22.0 s, matching the standard image's 22.0 s in the same trial. Both clones
  reported the same running NixOS system path. The earlier preload installed
  the editor files before SSH during first boot and took 57.6 s in the
  benchmark below. Each value is one run.
- With the workspace and locked virtual environment prepared, VS Code 1.148.0
  Stable and Remote-SSH 0.128.0 with Exec Server enabled passed the desktop
  language probe in 15.7 s from desktop launch. The client reused the server
  and bootstrap with zero downloads. The probe checked the project interpreter,
  native imports, psycopg definition lookup, 95 Python completions and
  Markdown MD001 detection and clearance after save.
- The profile matched the build output's directory and symlink layout and
  all 14,658 file SHA-256 digests. Before desktop launch, the profile was
  writable by `student`, all five extension versions matched the pins, and
  the guest had no preload service. Compose rendering, the offline Python
  lock check and all four app unit tests passed. After closing a stale SSH
  probe connection, pinned SSH confirmed that a canary in the profile
  survived a reboot. Both clones powered off cleanly and passed
  `qemu-img check`.
- The uncompressed QCOW2 passed `qemu-img check` and used 4,065,673,216 B
  (3.79 GiB) on the host, about 740 MiB more than the earlier first-boot
  preload image. Its SHA-256 was
  `dc0d7425d0a5d413950bfacfeac41c100b0a7670d7315c6de5f39ef3e46fce14`.
- The local build used `build-on-tmpfs.nix` to put the image builder's staging
  tree and intermediate raw disk in its private RAM-backed filesystem.
  Evidence and the staging override are under
  `.scratch/classroom-baked-benchmark.6FsZx1/`.

## First connection after IT provisioning on 2026-12-01 Moscow

Each trial used a fresh x86-64 QEMU/KVM clone with 2 vCPUs, 4 GiB RAM,
restricted guest networking, loopback SSH and a fresh desktop profile. Before
timing, provisioning ran `lab-init` and installed the locked `.venv` from
offline wheels. The desktop used Remote-SSH 0.128.0 with Exec Server enabled.
The timer started at desktop launch and stopped when the passing report was
observed. Each row is one run.

| Image and desktop | QEMU launch to authenticated SSH | Desktop launch to passing language checks |
| --- | ---: | ---: |
| Preloaded, VS Code 1.148.0 Stable | 57.6 s | 23.2 s |
| Standard, VS Code 1.148.0 Stable | 26.5 s | 122.7 s |
| Preloaded, VS Code 1.141.0 Stable | 59.2 s | 93.9 s |

- The preloaded service took 27.5 s before `sshd` started. With desktop
  download fallback disabled, the matching client reused the server and
  bootstrap with zero downloads. All five pinned course extensions were
  already installed. The desktop opened the remote workspace in one window.
- The standard-image desktop downloaded the bootstrap and copied it with SCP.
  Remote-SSH then downloaded and unpacked the 245,257,683-byte server archive.
  The server process started 71.7 s after desktop launch. The log also showed
  shell environment resolution timeouts. The probe ran the documented
  `lab-install-extensions` command in the remote terminal in 7.1 s, reloaded
  the window and passed the same checks. Both reports confirmed automatic
  `.venv` selection, native imports, psycopg definition lookup, 95 Python
  completions including `AsyncClient`, and Markdown MD001 detection and
  clearance after save.
- The preloaded clone opened with VS Code 1.141.0 Stable, commit
  `2a59476c9bfcb90b3ddc372c36762471b7dfad1c`, after the desktop transferred a
  matching bootstrap and Remote-SSH downloaded the 232,637,847-byte server
  archive. The stored 1.148.0 binaries and five course extensions remained
  available. The language report passed with the same completion and lint
  results.
- Two restarts of `classroom-vscode-preload` preserved the student profile
  metadata snapshot, selected file digests and a canary. The preloaded clone
  passed recursive verification of all 744 running NixOS closure paths,
  Compose rendering, the offline Python lock check and all four application
  unit tests. All three clones had zero failed system and user units, powered off
  cleanly and passed `qemu-img check`.
- Evidence is under `.scratch/classroom-ready-benchmark.MkLw9O/`, with
  `matching/`, `baseline/` and `different/` reports, logs and timing markers.
  The timed runs ended at editor language readiness. The department's
  production hypervisor and concurrent Compose workload remain open.

## Optional VS Code Server preload on 2026-12-01 Moscow

The local pin uses VS Code 1.148.0 Stable, commit
`661626d0e72f97806550790a98fb87116c9db825`, and pins the Linux x86-64 server
and bootstrap archives by SHA-256. The desktop tests use Remote-SSH 0.128.0.
Fresh KVM clones use separate overlays, NoCloud seeds and pinned SSH host
fingerprints.
QEMU blocks guest outbound traffic. The language probe uses the same offline
wheel set and the existing `uv.lock` on each clone.
[Artifact pin](vscode-preload-pin.nix)

- Both template QCOW2 files have a 20 GiB virtual disk and passed
  `qemu-img check`. The standard image uses 3,037,085,696 B on the host
  (2.83 GiB), and the preloaded build uses 3,289,690,112 B (3.06 GiB).
  Preload adds 240.9 MiB of host allocation before a clone boots. Its QCOW2
  SHA-256 is `f11be6e1306ee19ed979993d5d4b5ece50acc8e57a4ebe3c15ed7a1835515f51`.
- On a fresh preloaded clone, the boot unit installed both binaries and all
  five VSIX files as `student` in 126.4 s. The journal records completion
  before `sshd` listened. The first SSH host-key response was 151.8 s after
  QEMU launch, compared with 34.5 s on the standard image. Authenticated
  SSH verified the bootstrap version, server version and five pinned
  extensions. The test transferred only the Python wheels and the language
  probe. The session interruption ended the clone before the rerun and
  desktop checks. The overlay check reported 26 leaked clusters after the
  unclean exit. Preserve the overlay and use a fresh one for the next test.
- The standard image took 34.8 s from QEMU launch to authenticated SSH.
  VS Code 1.148.0 downloaded its server in 154.9 s and copied it via SCP with
  `remote.SSH.localServerDownload = "always"` and `remote.SSH.useExecServer = false`.
  Remote-SSH timed out waiting for server startup. The guest log recorded a
  successful bind afterward. A new window reused the transferred server and
  `lab-install-extensions` installed all five pinned VSIX files from the remote
  terminal in 19.3 s. Python completion, psycopg definition and Markdown MD001
  detection and clearance passed 107.0 s after the retry launch, 486.1 s after
  the original launch including time spent diagnosing the timeout. The clone
  had zero failed systemd units and powered off cleanly. Its overlay passed
  `qemu-img check`.
- Local artifacts and evidence are under `.scratch/classroom-preload.p8vJap/`.
  The first-boot journal is `matching/preload-verification.log`, and the
  passing standard-image report is `baseline/retry-report.json`.
  The builder emitted LKL directory-read diagnostics and used TCG during
  image construction. The later benchmark ran recursive content verification
  on a fresh preloaded guest.

## Catalog-pinned VS Code extensions on 2026-12-01 Moscow

- The classroom image uses the release VSIX files from the pinned catalog.
  Nix fetched Python 2026.10.0, Pylance 2026.4.1, markdownlint 0.63.1,
  Debugpy 2026.6.0 and Python Environments 1.44.0. All five matched the
  November 30 pilot archives byte for byte and total 71.44 MiB.
  [nix-vscode-extensions catalog](https://github.com/nix-community/nix-vscode-extensions/tree/8689236c7e2da35d2fa4d69cc5db50220f745477)
- The rebuilt 26.11 beta image uses 2.83 GiB on the host for its 20 GiB
  virtual disk. `qemu-img check` found zero errors. The image SHA-256 is
  `e67e69beef92b225d57b892563e0f413280bb7173c10ae3454b747f1a8915000`.
- On a fresh x86-64 QEMU/KVM 8.2.2 clone with 2 vCPUs and 4096 MiB RAM,
  QEMU blocked outbound guest networking. The test staged the server and
  bootstrap for VS Code 1.148.0 and used desktop Remote-SSH 0.128.0. The
  project's 17 locked Python dependencies came from local wheels. The five
  course extensions started out absent from the guest's VS Code profile.
- `lab-install-extensions` ran in the Remote-SSH integrated terminal and
  installed all five VSIX files from the guest Nix store in 73.102 s. After
  reloading the window, the language probe passed in 64.998 s, about 194 s
  after desktop launch. It verified `.venv` selection, native imports,
  psycopg definition lookup, 95 Python completions including `AsyncClient`,
  and Markdown MD001 detection and clearance after save. The SSH logs from
  before and after reload confirm reuse of the staged server and bootstrap.
  Logs and `desktop-report.json` are in
  `.scratch/classroom-extension-validation.RHH6tM/`.
- Passing an explicit `code-server` path also installed the five pinned
  versions in an empty server data directory. Guest Compose rendering, the
  offline Python lock check and all four app unit tests passed. Both systemd
  managers reported zero failed units. The build emitted the same LKL
  directory-read diagnostics and TCG fallback as the earlier beta build.
  All 740 paths in the guest's running NixOS closure passed recursive content
  verification. The clone powered off cleanly, and its overlay passed
  `qemu-img check`.

## NixOS 26.11 beta on 2026-11-30 and 2026-12-01 Moscow

- The classroom-only pin is `26.11beta598.8ffbc60b79e3`. The `qemu-efi`
  configuration evaluates with zero failed assertions, Linux 7.3.6,
  `system.stateVersion = "26.11"`, and a 20 GiB disk. It has student-only
  rootless Docker, no rootful Docker, the Fail2ban SSH jail, and TCP 22 as
  the only allowed inbound TCP port. The shared Compose workload renders
  successfully with the classroom override.
- The image built at
  `/nix/store/3an3ih119nkfv75sz2amqbk38imw5bys-nixos-disk-image`.
  `qemu-img check` found zero errors. The QCOW2 uses 2.76 GiB on the host
  for its 20 GiB virtual disk. Its SHA-256 is
  `da07643a852fafd641f09a82a1011111e7878a5928590f13f364e5d7ae456b60`.
- On December 1, a fresh x86-64 QEMU/KVM 8.2.2 clone with 2 vCPUs and
  4096 MiB RAM booted Linux 7.3.6. NoCloud set the hostname and SSH
  authorization. The key fingerprint matched the console, the assigned key
  worked, and an unassigned key was rejected. The administrator could use
  sudo and query the active Fail2ban SSH jail.
- Docker 29.9.3 ran rootless for `student`. Compose 5.7.1 rendered the lab
  project, and BuildKit built a local test image without registry downloads.
  The rootless container served HTTP on guest loopback before and after
  reboot. The hostname, pinned SSH host key and lab project persisted, and
  both systemd managers reported zero failed units before and after reboot.
  A stale SSH connection during the reboot probe was closed on the host so the
  probe could reconnect. Seventeen hash-verified offline Python dependencies
  installed, native imports passed, and the Python lock and four application
  unit tests passed.
- The image builder emitted directory-read diagnostics during the LKL copy
  and used TCG for its build-time boot check when it could not access KVM.
  A second fresh KVM clone passed recursive Nix content verification of all
  734 store paths in its running system closure. Both clones powered off
  cleanly, and `qemu-img check` found zero errors in both overlays.
- The image build and guest logs are in `.scratch/logs/classroom-image-26.11-beta.log`,
  `.scratch/classroom-26.11-beta-smoke.5j2UA3/` and
  `.scratch/classroom-26.11-beta-integrity.YME9q0/`. The full Compose and
  desktop Remote-SSH runs below used the earlier 26.05 image.

## Source checks on 2026-11-30

- The pinned NixOS QCOW2 variant evaluates with no failed assertions. The
  merged configuration enables rootless Docker for `student`, leaves rootful
  Docker disabled, enables the Fail2ban SSH jail, and opens only inbound
  TCP 22 in the guest firewall. Student SSH keys use the per-VM file.
- Docker Compose 2.36.2 renders the inherited sample with Caddy at
  `127.0.0.1:8080` and OpenObserve at `127.0.0.1:5080`. PostgreSQL has no
  published port.
- The seed generator produced two `CIDATA` ISOs containing `user-data` and
  `meta-data`. A private-key input was rejected and a second generation
  targeting the same path left the first ISO's checksum unchanged.
  An additional seed with two student keys and no admin key rendered a
  single student authorization file. The generated ISO had mode `0600`.
- The existing Unkernel lab's six merged Nix checks and seven launcher tests
  pass after extracting the shared nixpkgs pin.

## Image build on 2026-11-30

- The local x86-64 host exposes `/dev/kvm` and Nix advertises the `kvm`
  feature in an approved host command. The sandbox blocks access to the
  Nix daemon socket and public cache, so image realization used host approval.
- The pinned input is NixOS 26.05 revision
  `2ced669bc364aaadc953d5891c0d3edb6f521a00`. The image derivation is
  `/nix/store/xnr5ai64dpfq3hkzc3r5a324npa1im9j-nixos-disk-image.drv`.
  OpenSSH's configuration check and the starter script built. The first
  image attempt logged the start of 805 of 819 substitutions before it
  stopped advancing.
- At about 12:11 UTC the retry listed 19 uncached paths and 322.5 MiB to
  fetch, including the Linux modules, GCC, Moby and QEMU dependencies.
  A direct 1 MiB range request for the signed kernel archive from
  `cache.nixos.org` received 343,448 bytes in 15.0 seconds before timing out.
  Completed substitutions are available in the local Nix store.
- The build was stopped at handoff at about 12:13 UTC. Both clone launch
  commands timed out waiting for the image before QEMU started.
- The resumed build completed. At about 12:34 UTC `.scratch/classroom-image`
  was linked to `/nix/store/is384pf9y1dd3wx0wwa8izmw6hnggvrj-nixos-disk-image`.
  `qemu-img info` reported a 20 GiB virtual disk, and `qemu-img check` reported
  zero errors for `classroom-nixos.qcow2`. Its SHA-256 is
  `a77ae505c302075426146766c153e83991c0c1055f1af3e0c5c2fe5d100e1823`.

## Local QEMU validation on 2026-11-30

- Two x86-64 KVM clones booted with QEMU 8.2.2, Q35, 2 vCPUs and 4096 MiB
  each. They used separate overlays, seeds and writable OVMF variable stores,
  with SSH forwarded only to `127.0.0.1` on ports 2422 and 2423. Both serial
  logs show successful NoCloud provisioning and SSH host-key generation about
  18 s after kernel start. Each SSH fingerprint matched its own console and
  differed from the other clone's. The original `-bios` invocation with this
  host's split OVMF image failed before guest boot.
- Both clones accepted the assigned student key, rejected the peer key and
  root login, and advertised public-key authentication only. The administrator
  could use sudo and the student could not. Student UID 1000 had a working
  rootless Docker service, with no rootful Docker socket. `lab-init` generated
  a mode `0600` credentials file and preserved it on a second run. Compose
  rendered and systemd reported zero failed system units on both first boots.
- Clone B's default Fail2ban SSH jail added the QEMU source address to the
  nftables set for TCP 22 after attempts using a deliberately invalid account.
  A fresh connection with the correct public key was blocked while banned and
  succeeded after a timed administrative unban. The peer-key rejection check
  was separate. The first ban probe targeted the student account and its
  recovery command had an incomplete systemd service `PATH`. The second
  probe captured the rule and the successful unban in `b-fail2ban-retry.log`.
- Clone B's first reboot exposed a hostname collision. NixOS recreated the
  template's `/etc/hostname` and cloud-init interpreted the difference as an
  administrator override. Clone B kept its trusted host identity and rotated
  login key. The source now leaves `/etc/hostname` to NoCloud.
- On clone A, the default QEMU DNS path failed. A temporary guest DNS-over-HTTPS
  resolver enabled the Python environment and the VS Code Server download.
  The locked Python environment installed in 7 s once DNS worked. Native
  FastAPI, HTTPX, Pydantic Core and psycopg imports passed on x86-64. The first
  Compose retry failed during registry access over IPv6. These tests used
  temporary test-clone networking and the original workload pins.
- Desktop VS Code 1.148.0 and Remote-SSH 0.128.0 installed the matching x86-64
  server, opened `/home/student/lab`, saved a remote edit and executed a
  command in the integrated terminal. The recommended remote extensions
  installed through the Marketplace. The language probe passed in 6.024 s
  after activation with the extensions installed. Python 2026.10.0 selected
  the project `.venv`, imported the native dependencies, resolved a psycopg
  definition into the environment and returned 95 completions including
  `AsyncClient`. Markdownlint 0.63.1 reported MD001 and cleared it after a saved
  fix. Reports are `a-editor-fresh-pass.json` and `a-language-report.json`.

## Rebuilt image and fresh-clone validation on 2026-11-30

- The hostname fix built as
  `/nix/store/0f387rg0wbxqqjmw03agn79c5lqiw0rg-nixos-disk-image`.
  `qemu-img check` found zero errors. The image SHA-256 is
  `59f95ed1e72049d0edad1a81790cbd902871128238e552de67b327d81a2a4f34`.
  The previous image and its root remain available.
- Two new 2-vCPU, 4096 MiB clones used fresh overlays, seeds and pinned host
  keys on loopback ports 2432 and 2433. The per-clone SSH, privilege,
  rootless Docker and project setup checks passed again. After clean reboot,
  clone B retained its assigned hostname, pinned host key, rotated login key
  and project credentials. The revoked login key stayed rejected. Both
  systemd managers reported zero failed units.
- With a temporary IPv4 DNS relay to the existing host resolver, clone A's
  fresh locked Python setup took 18 s and the cold Compose pull, build and
  startup took 222 s. Both HTTP health endpoints answered and the full API,
  OpenObserve delivery, logging outage and independent service recovery
  exercise passed. The guest reported 1406 MiB available RAM and 5.5 GiB used
  on its root filesystem immediately after startup. Workspace and editor
  setup overlapped part of this run on the local KVM host.
- Desktop VS Code opened the rebuilt clone and saved a source edit. The
  language probe passed with the recommended Marketplace extensions and
  reproduced the Python and Markdown checks above. An integrated terminal
  launched the Compose command and confirmed that all four services were
  running. The first terminal probe timed out while sending a command to an
  interactive shell. The passing probe supplied the command as a shell
  argument when creating the terminal. VS Code forwarded guest ports 8080
  and 5080 to host loopback ports 8081 and 5081. Host requests returned both
  health responses and the rebuilt clone's own API record.
- After a clean reboot, clone A accepted its pinned SSH identity in 31 s and
  both endpoints were healthy in 32 s through Docker's restart policies. The
  assigned hostname, project credentials, database records, OpenObserve
  events, four `linux/amd64` images, saved source and installed editor server
  persisted. Both systemd managers reported zero failed units.
- The existing desktop window's automatic reconnect did not produce a new
  passing report. Opening the workspace explicitly from a clean local VS Code
  profile reused the guest's cached server and extensions. A fresh integrated
  terminal and forwarding report passed, and host HTTP requests again returned
  both health responses and the saved record. Evidence is in
  `a-editor-reconnect.json` and `a-reconnect-http.log`.
- The offline Python lock check and all four application unit tests passed
  in the rebuilt guest. Both test pairs powered off cleanly. Their overlays,
  NoCloud seeds and separate firmware variable stores are retained locally.
  `qemu-img check` found zero errors in all four overlays after shutdown.

## Offline desktop preload pilot on 2026-11-30

- A fresh x86-64 QEMU/KVM clone used 2 vCPUs, 4096 MiB RAM and the hostname-fixed
  NixOS 26.05 image. QEMU user networking blocked outbound guest connections
  and kept the loopback SSH forward. The isolated desktop profile disabled
  local server download fallback. The desktop used VS Code 1.148.0, commit
  `661626d0e72f97806550790a98fb87116c9db825`, and Remote-SSH 0.128.0.
- Before the first desktop connection, provisioning staged the matching
  server and SSH bootstrap and installed five local VSIX files as `student`.
  The files matched the SHA-256 hashes in the
  [pinned catalog](https://github.com/nix-community/nix-vscode-extensions/tree/8689236c7e2da35d2fa4d69cc5db50220f745477).
  The set included Python 2026.10.0, Pylance 2026.4.1, markdownlint 0.63.1,
  Debugpy 2026.6.0 and Python Environments 1.44.0. The lab's 17 Python
  dependencies were installed offline from local wheels using hashed
  requirements exported from the existing `uv.lock`.
- First desktop connection reused the staged binaries and extensions. The
  Remote-SSH log shows no server or bootstrap download and records a failed
  Marketplace metadata request under the offline network. All language
  checks passed within 30 s of desktop launch, including selection of the
  project's `.venv`, native imports, psycopg definition lookup, 95 completions
  including `AsyncClient`, and Markdown MD001 detection and clearance after
  save. The probe itself finished in 15.423 s. The pilot powered off cleanly
  and `qemu-img check` found zero overlay errors.
- The five VSIX archives total 71.44 MiB. The server and bootstrap add
  240.51 MiB, for 311.95 MiB of compressed editor assets. Across 200 cold
  clones with the same editor build, that is about 14 GiB of extension
  archives and 61 GiB of editor archives in total. These figures measure
  artifact sizes and exclude transfer overhead, retries, other desktop
  builds and the Compose workload. This local trial covers a single editor
  build. The concurrent target-platform test and editor upgrades remain open.
- Local provisioning files, logs and the passing `desktop-report.json` are
  under `.scratch/classroom-vsix-pilot.588vFS/`.

## Resume and verify

Use `.scratch/classroom-image-26.11-beta-vscode-baked/classroom-nixos.qcow2`
as the read-only backing image when repeating the build-time preload checks.
The [optional preload build and refresh procedure](README.md#optional-vs-code-server-preload)
and [continuation handoff](../../handoff.md) cover those trials. The earlier
guest rebuild run used
`.scratch/classroom-image-student-rebuild/classroom-nixos.qcow2`.
For current standard-image testing, build the shared pin on an x86-64 KVM
builder with Nix daemon and signed-cache access.

```sh
mkdir -p .scratch/shared-nixpkgs
nix --extra-experimental-features 'nix-command flakes' build --print-build-logs \
  path:./vms#qemu --out-link .scratch/shared-nixpkgs/qemu
```

Create fresh overlays, seeds, firmware variable stores and SSH keys for new
tests. The [README](README.md#boot-a-local-qemu-clone) has the portable recipe.
The 26.05 full-workflow baseline is at
`.scratch/classroom-image-hostname/classroom-nixos.qcow2`. Its rebuilt test
pair, serial logs, SSH verification, rotation log, Compose log and desktop
profile are in `.scratch/classroom-hostname-smoke/`. Keep that directory local
because it contains test identities and disks.

On 2026-12-01 Moscow, the original 26.05 base, the beta base used before
bundling VSIX files and the first-boot preload base were retired with their
seven test overlays. Build logs, test helpers and first-image results are
still in `.scratch/classroom-smoke/`. The remaining acceptance work is tracked
in [the plan](../../plan.md).
