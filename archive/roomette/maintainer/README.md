# Build and validation

This runbook covers the archived Go Unkernel prototype. Use the
[course VM overview](../../../vms/README.md) for current guest tests.

## Reproducible source build

From the umbrella repository, with Nix and a native or configured remote
**aarch64-linux** builder:

```sh
mkdir -p .scratch
work=$(mktemp -d .scratch/roomette-build.XXXXXX)
git -C roomette worktree add --detach "$PWD/$work/runtime" \
  0656b85360b100c99e4052d833d17883c41d1ae7
nix build --file archive/roomette/default.nix bundle --out-link "$work/result"
cp -rL --sparse=always "$work/result" "$work/bundle"
chmod -R u+w "$work/bundle"
node "$work/bundle/maintainer/prepare.mjs" --runtime-source "$PWD/$work/runtime"
```

The Nix output contains the root image and lab source. The preparation step
adds a native Go runtime for the current host, kernel license notices,
`runtime.json` and checksums; only then is the writable directory ready to run.
It needs Go 1.26 or newer, Git and Node.js 24 or newer. Students need only Node,
OpenSSH and VS Code; no Go toolchain, npm dependencies or host Docker.
Keep the generated bundle local; do not publish it without authorization.

`archive/roomette/default.nix` pins NixOS 26.05 revision
`2ced669bc364aaadc953d5891c0d3edb6f521a00`, including the extracted source hash.
The bundle includes the archived source and the shared ARM64 image modules
from `vms/unkernel/`, with their pinned nixpkgs input. An x86_64 host needs an
ARM builder or separately configured binfmt environment for the image build.

The native runner is built against a clean Roomette checkout at
`0656b85360b100c99e4052d833d17883c41d1ae7`, which uses the original Go Unkernel
module path. Preparation checks that revision and rejects tracked changes.
Its embedded kernel is SHA-256 pinned in the runner and matches
`v0.2.0-261128-df6d726`. The Go runtime defaults to one
guest CPU and allocates 3072 MiB of memory. It uses full disk flushes and its
embedded sparse 16 GiB data template. No files from upstream `vendor/` trees
are inputs.

For a source-checkout run with an existing built root image:

```sh
node archive/roomette/maintainer/prepare.mjs --runtime-source "$PWD/$work/runtime" \
  --root-image /absolute/path/to/root.ext4
node archive/roomette/launcher.mjs --instance /absolute/path/to/a/new/instance
```

Preparation copies the root image without replacing an existing destination.
Use a fresh test instance when validating runtime changes. Never point the
new launcher at a running or experimental disk. The existing retained test
disks and GC roots remain in `.scratch/`.

To try three guest CPUs in a prepared bundle, select a fresh test instance:

```sh
node launcher.mjs --cpus 3 --instance instances/three-cpu-test
```

`--cpus` accepts counts from 1 to 16. Counts above one select the embedded
bundle's SMP kernel. That kernel interprets ARM64 user code. The one-CPU
default uses Go Unkernel's native user-code translator on supported hosts.
See [the measured results](../VALIDATION.md) for the three-CPU trial.

The Go runner injects a temporary systemd session unit under `/run`; NixOS
still starts through its own init. The session provisions credentials, reports
the SSH host key and readiness, then polls an authenticated service reachable
only on this VM's private gateway. This service has no host listener. Ctrl+C
requests `systemctl poweroff` through that session; a second interrupt cancels
execution. The Node parent holds the instance lock until the Go child exits.
The only host listeners are loopback 2222, 8080 and 5080.

`.env`, virtualenvs, installed Node packages, instances, generated runtime
manifests, assets and Python caches are filtered from Nix image/bundle sources.
The runtime binary and upstream license notices are added during preparation.

The root image is immutable. `/data` comes from the pinned base initramfs;
`lab-storage.service` checks its device, filesystem, and volume label before
Docker or SSH can start. `/home` binds to `/data/lab/home`, Docker stores its
layers directly in `/data/lab/docker`, and SSH host keys are under
`/data/lab/ssh`. Root overlay changes and the Nix database live under
`/data/distros/nixoslab`. Never attach an existing student's disk to an
experimental guest concurrently.

The runtime adapter changes the OCI device rules to allow all devices and
removes an empty `blockIO` object before calling the Nix store's `crun`.
This follows [upstream's Debian integration](https://github.com/pithings/unkernel/blob/df6d726/guest/distro/debian/rootfs/usr/local/libexec/kw-docker-runtime).
It preserves nonempty I/O requests so unsupported requests fail visibly.
The Docker service also sets `DOCKER_BUILDKIT_RUNC_COMMAND` to this adapter:
the pinned Engine's embedded BuildKit otherwise selects runc independently
of `default-runtime`, failing Dockerfile `RUN` steps on device-cgroup BPF.
This override is an internal Engine hook verified against the pinned source;
recheck it when upgrading Docker.
CPU, memory, I/O and device isolation limits are unverified. The Compose file
sets application budgets rather than claiming cgroup enforcement.

VS Code uses nix-ld and a library path containing its runtime prerequisites.
Validate actual desktop Remote-SSH installation and extension behavior, as
required by the [VS Code Linux prerequisites](https://code.visualstudio.com/docs/remote/linux).
An SSH command alone does not pass that gate.

## Local source checks

```sh
nix-instantiate --eval --strict --json archive/roomette/maintainer/check-config.nix
cd archive/roomette
npm test
cd example
POSTGRES_PASSWORD=validation-only ZO_ROOT_USER_EMAIL=validation@lab.invalid \
  ZO_ROOT_USER_PASSWORD=validation-only docker compose config --quiet
cd app
uv lock --check
uv sync --locked
uv run python -m unittest discover -s tests -v
```

Node tests use `ssh-keygen` and `ssh -G` to check key format and SSH
configuration; these are maintainer test dependencies. Student key generation
uses Node's crypto APIs and requires no host shell or key-generation command.
Application tests isolate the database dependency; they do not validate SQL
against a real PostgreSQL server.

The configuration check evaluates the final merged NixOS modules and the system
and bundle derivations. It rejects personal emulator session services, competing
control transports, an appended unconditional store-registration script, missing
storage dependencies, mismatched Docker/BuildKit runtimes, and failed NixOS
assertions. It does not build an image or
prove that a guest boots. With an independently hash-verified copy of the pinned
nixpkgs source, evaluation can also run without daemon access:

```sh
nix-instantiate --store dummy:// --eval --strict --json \
  archive/roomette/maintainer/check-config.nix --arg nixpkgsPath /path/to/pinned-nixpkgs
```

Image realization still requires Nix daemon access and an ARM64 builder or
configured binfmt environment. Host Docker is not needed: Docker Engine and the
Compose acceptance workload run inside the Unkernel guest.

## Full guest acceptance run

Use a separate empty instance. Keep logs and host measurements with each run.

1. Build from a clean source checkout, prepare the native Go runner, and copy
   the bundle into a path with spaces. Start the launcher. Check console logs,
   `/etc/os-release`, PID 1, `systemctl --failed`, the `/data` ext4 mount, Docker
   data root, and Nix database registration. Investigate every failed unit.
2. Before the full stack, test an ARM64 container, an outbound image pull/build,
   default IPv4 bridge/NAT, two containers resolving each other by service
   name, and published guest ports. Check the crun adaptation against the
   generated OCI bundle. Record available cgroup controllers and actual limit
   behavior. The Go launcher defaults to one guest CPU. Repeat these checks
   when changing the CPU count or runtime.
3. Start OpenObserve's exact standard OSS image first. Check `/healthz`, ingest
   an event, and search it. The [v1.2.0 configuration source](https://github.com/openobserve/openobserve/blob/v1.2.0/src/config/src/config.rs)
   defines the MB-valued memory/cache settings used here. They bound selected
   budgets and do not cap total process memory.
4. Connect desktop VS Code through the generated config; install its ARM64
   server, open a terminal, edit the project, exercise Python tooling, and run
   `docker compose up --build -d`. Confirm all services, health checks, Caddy,
   record creation/listing, and the OpenObserve event.
5. Stop OpenObserve, then create another record. Confirm HTTP success and the
   delivery warning. Restart it, create a new record, and confirm ingestion.
   Stop and restart Caddy/app individually and verify unrelated services and
   database state survive. Logging intentionally has no retry/outbox.
6. Edit a source file and record database/OpenObserve contents, image IDs,
   host-key fingerprint and Nix registration marker. Cleanly shut down and
   restart. Compare everything and reconnect VS Code. Repeat after an occupied
   port and a refused concurrent-launch attempt.
7. Measure cold/cached boot, first/cached Compose build, steady/peak **total
   host** memory including Node, the Go runtime, VS Code, browser and children, plus actual
   disk allocation. `last-run.json` reports sampled Node process RSS only.
   Repeat with the full workload on a real 8 GB laptop.
8. Run actual Windows and macOS tests, including spaces in paths, identity-file
   permissions, sparse-file behavior, Ctrl+C shutdown and restart. Linux-only
   evidence does not validate the cross-platform bundle.

Record results in [VALIDATION.md](../VALIDATION.md). If a CPU/kernel requirement
blocks the selected image or measured memory/performance misses the target,
report the exact failure and measurements before changing the workload or
runtime. A successful partial probe does not satisfy full lab acceptance.
