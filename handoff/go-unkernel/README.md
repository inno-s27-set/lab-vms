# Isolated Go runtime trial

Maintainer experiment for the existing ARM64 NixOS lab image. It uses the
local `go-unkernel` checkout through `go.mod`'s replace directive. The tested
revision is `9dbf0440bcf699a2609bb5c070e976868c987286`, kernel release
`v0.2.0-261128-df6d726`, Go 1.27.3, Linux x86_64. This is not a student launcher
or authorization to replace the selected runtime.

Observed on Nov 30 Moscow / Nov 29 UTC:

| Check | Time from process start |
| --- | ---: |
| Minimal initramfs guest, boot and poweroff | 0.410 s |
| Fresh NixOS provisioning and readiness | 20.291 s |
| Fresh Compose pulls/build/startup and HTTP health | 210.459 s |
| Cached NixOS readiness | 22.099 s |
| Cached Compose and HTTP health | 43.097 s |

Real database/event/outage/service-recovery checks and clean-restart
persistence pass, including the SSH identity. Both initial stack runs powered off
cleanly. A later desktop editor trial restarted the same dedicated disk; see
the current state in `progress.md` before opening it. Peak Go-process RSS was 3.03 GiB in
the fresh run and 1.80 GiB in the restart run; these exclude desktop processes.
This is not a controlled comparison against the Node launcher. Full evidence
and conditions are recorded in [progress.md](../../progress.md).

The Go runtime uses 3 GiB guest memory and one guest CPU. It has no vsock host
device or the Node SDK's `exec`/PTY transport. `kwbox tty serve` deliberately
sleeps when `/dev/vsock` is absent, so an active `lab-control.service` does not
prove that transport works. This probe injects a temporary runtime systemd
unit via an init wrapper instead. NixOS still executes its original
`/sbin/init`. Provisioning, Docker/BuildKit's crun adapter, the image and the
Compose workload are unchanged. Extra files go under `/run/systemd/system`;
injecting a real `/etc/systemd/system` directory blocks NixOS activation.

From the umbrella repository, choose a new experiment directory:

```sh
node handoff/go-unkernel/prepare.mjs .scratch/go-trial
cd handoff/go-unkernel
go build -o ../../.scratch/go-trial/runner .
cd ../..
.scratch/go-trial/runner \
  -root .scratch/lab-bundle-two-cpu/assets/root.ext4 \
  -data .scratch/go-trial/data.ext4 \
  -init .scratch/go-trial/init -publish -timeout 30m \
  > .scratch/go-trial/console.log 2>&1
```

Go dependencies and cache writes require an appropriate writable Go cache;
the session used workspace `.scratch/go-build` and `.scratch/go-mod` through
`GOCACHE`/`GOMODCACHE`. Registry downloads and loopback sockets require host
network access, which this session's command sandbox does not provide.

Preparation refuses an existing directory. The runner creates a new sparse
16 GiB disk from the embedded kernel's data template, uses full disk flushes,
and refuses existing disks without its ownership marker. It takes
`running.lock` beside the disk. Never copy an ownership marker onto a retained
lab/student disk. The upstream data template differs from the lab bundle's
64 MiB seed; this is not a controlled startup benchmark against Node.

After `GO-PROBE-READY` appears, open another terminal:

```sh
node handoff/go-unkernel/pin-host-key.mjs .scratch/go-trial .scratch/go-trial/console.log
ssh -F .scratch/go-trial/ssh_config unkernel-lab
```

It forwards SSH, application HTTP and OpenObserve to host loopback ports 2222,
8080 and 5080. `GO-PROBE-STACK-OK` requires Compose startup and HTTP health.
The probe then waits for an explicit stop marker. To shut down cleanly:

```sh
ssh -F .scratch/go-trial/ssh_config unkernel-lab \
  'touch /home/student/lab/.go-probe-stop'
```

Wait for `reboot: Power down`, a nil runtime error, all required markers, and
runner exit 0. Ctrl+C or the timeout cancels execution; neither is a clean
poweroff. A failed assertion requests a clean poweroff but the runner still
returns failure. A process crash may leave its lock; inspect processes before
removing a stale experiment lock. Do not reset its disk.

The same runner command restarts a prepared experiment after clean poweroff.
The probe removes its old stop marker, reuses credentials and data, starts
Compose without rebuilding an existing app image, and waits again. These stack
checks alone do not validate desktop VS Code or Python tooling. The subsequent
editor trial separately passed interpreter, native imports, definition,
completion and hover using `../python-probe/`; initial hover was slow during
indexing. Cgroup limits, Windows/macOS and an 8 GB laptop remain untested.

The initial session's raw logs, timings, generated identities and disks live
in `.scratch/go-experiment/`; none belongs in git. Two early probe setup
failures and their separate disks are retained there. The first successful
smoke used `instance/nixos3.ext4`; the stack trial uses
`instance/stack.ext4` with credentials in `provisioning/`.
