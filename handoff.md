# Course VM maintainer handoff

Use the [plan](plan.md) for acceptance checks and [progress](progress.md)
for current evidence. Run new tests on dedicated disks. Keep retained
instances and GC roots in place. Use the [probe guide](handoff/README.md)
for maintainer tooling.

The standard image and its runtime `lab-install-extensions` path are retired.
The current recipes ship the pinned VS Code Server, Remote-SSH bootstrap
and five course extensions. `vms/vscode/preload.nix` defines the shared pin
and seed service.

## Run the VM smoke checks

Boot a dedicated test guest and verify its SSH host fingerprint using the
[VM access instructions](vms/README.md#connect-from-vs-code). From the
repository root, run the smoke check against the student SSH destination
with a key that can authenticate without prompting. Set `--arch aarch64`
for ARM64 QEMU. For a department guest, use `--target department` and its
expected architecture. The Unkernel example uses the `suite` directory
from the [Unkernel launch instructions](vms/unkernel/README.md#build-the-clone-first-unkernel-image).

```sh
python3 tests/smoke.py --target qemu --arch x86_64 --wait 90 qemu-local
python3 tests/smoke.py --target unkernel --wait 120 \
  -F "$suite/instance/ssh_config" unkernel-lab
```

The runner checks student SSH access, architecture, four online vCPUs,
common VM shared-folder filesystems, failed system units, Git, Python, uv,
Docker and Compose. It expects rootless Docker on QEMU and department VMs,
and the `lab-crun` default runtime on Unkernel. Confirm host file sharing
is disabled in the launch or hypervisor configuration as well.
Guests below the four-vCPU baseline exit at that assertion before the mount,
failed-unit and tool checks run. Record the unmet baseline and the remaining
checks separately; do not treat the vCPU failure as a guest failure. The
2026-12-08 department pilot had 2 vCPU and was checked directly.

To check a checkout across a restart, include `--checkout observability`
and save the printed boot ID and checkout commit. Reboot the test guest
using its target instructions, then run the check again with the same
`--checkout`, `--after-boot-id` set to the earlier boot ID,
and `--expect-commit` set to the earlier commit. `--wait` retries transient
SSH failures, including stalled attempts, and waits for a changed boot ID
when requested. Keep any saved output under `.scratch/` and require
`PASS: VM smoke checks` and a zero exit status. Continue with the full
[shared acceptance test](plan.md#shared-acceptance-test) for the desktop
editor, exercise services and volumes.

### Boot a QEMU image and run the checks automatically

On Ubuntu 24.04, use `qemu-utils`, `openssh-client`, `xorriso` and `ipxe-qemu` with
`qemu-system-x86` and `ovmf` for x86-64, or `qemu-system-arm` and
`qemu-efi-aarch64` for ARM64. Run the same entry point as CI from the
repository root.

```sh
python3 -u tests/qemu-smoke.py --arch x86_64 --accel kvm --student-shell \
  --image /path/to/qemu-x86_64.qcow2
python3 -u tests/qemu-smoke.py --arch aarch64 --student-shell \
  --image /path/to/qemu-aarch64.qcow2
```

The runner creates a fresh overlay, writable UEFI variables and a NoCloud
seed under `.scratch/`. It starts a four-vCPU, 4096 MiB guest with loopback
SSH and guest outbound access disabled. It pins the guest SSH key using
the serial console, creates a Git checkout on the guest disk and runs the
shared smoke checks before and after reboot. A pass also requires a clean
guest poweroff and a successful `qemu-img check` on the overlay. Use
`--port` if loopback port 24220 is occupied and `--boot-timeout` to change
the SSH readiness deadline for each boot. The default accelerator is TCG.

CI passes `--student-shell` for both QEMU images. This checks quiet remote
commands, a first interactive Zsh login with Starship, Git and Nix
completion, the four Zsh plugins and their Up/Down bindings, history across
reconnect and reboot, and preservation of a customized `.zshrc` when
tmpfiles runs again and after reboot. The runner saves the interactive SSH
transcripts alongside the overlay.

## Continue student shell validation

The 2026-12-07 17:35 MSK handoff uses `.scratch/student-shell-resume.wLStny9L/`
for build and guest logs. A build or probe can outlive the session. Check
these logs, artifact paths and host processes before starting another run.

| Check | Resume point |
| --- | --- |
| x86-64 offline QEMU | `build-x86-retry.log` reached raw disk assembly. Expected image is `qemu-image/qemu-x86_64.qcow2` in the run directory. A probe was queued on port 24223. Check `image-x86-check.log`, `image-x86-sha256.txt` and `guest-x86.log`. |
| ARM64 QEMU and Unkernel builds | `build-arm.log` records the restarted TCG builder on port 24224. The dedicated builder directory is `.scratch/student-shell-arm-resume.o5nyt54r/`. Look for `Verified` entries for `qemu-aarch64.qcow2` and `unkernel-root.ext4` there before using the transferred files. |
| ARM64 guest probes | Probes were queued to start once the transfers are verified. Check `image-arm-check.log`, `guest-arm.log` and `guest-unkernel.log` in the run directory. QEMU uses port 24225 and Unkernel uses 2222. |

If the corrected x86-64 image is ready and the queued probe did not finish,
set `image=.scratch/student-shell-resume.wLStny9L/qemu-image/qemu-x86_64.qcow2`
and run the final three commands in the x86-64 block below. If the build
ended without an output link, check the Nix daemon build filesystem
and `/nix/store` before retrying. The earlier conversion ran out of disk
space. The latest retry cleared stalled cache downloads and entered disk
assembly. Allow space for the staged root, raw filesystems, partitioned disk
and compressed output together. Preserve retained guest disks and GC roots.
[Build evidence](vms/qemu/VALIDATION.md#student-shell-build-attempts-on-2026-12-07-moscow)

For a rebuild, run from the repository root on an x86-64 builder with the
host tools listed above.

```sh
mkdir -p .scratch
trial=$(mktemp -d .scratch/student-shell.XXXXXXXX)
XDG_CACHE_HOME="$PWD/$trial/cache" nix --extra-experimental-features 'nix-command flakes' \
  build --offline -L path:./vms#packages.x86_64-linux.qemu-image-offline \
  --out-link "$trial/qemu-image"
image="$trial/qemu-image/qemu-x86_64.qcow2"
qemu-img check "$image"
sha256sum "$image"
python3 -u tests/qemu-smoke.py --arch x86_64 --accel kvm --student-shell \
  --port 24223 --image "$image"
```

Use `--accel tcg` if KVM is unavailable. Save the output under `.scratch/`
and record the image checksum, accelerator, SSH timings and pass or failure
in the QEMU validation log.

For ARM64, prefer a native Linux builder with sufficient disk space. Build
`path:./vms#packages.aarch64-linux.qemu-image-offline` and
`path:./vms#packages.aarch64-linux.unkernel-image` separately. If the local
TCG builder stopped before transferring the images, confirm it is stopped
and run a read-only `qemu-img check` on its dedicated overlay. The host-local
helper `.scratch/student-shell-resume.wLStny9L/resume-arm-after-wait.py`
resumes that overlay. It uses a temporary DNS relay if needed, builds in
detached guest services and verifies each transfer against the guest's
SHA-256. Check the log for the existing build state before using the helper.

If the queued ARM64 probes did not finish, run these commands from the
repository root after verifying both transfers in `build-arm.log`.

```sh
builder=.scratch/student-shell-arm-resume.o5nyt54r
qemu-img check "$builder/qemu-aarch64.qcow2"
python3 -u tests/qemu-smoke.py --arch aarch64 --accel tcg --student-shell \
  --port 24225 --boot-timeout 480 --image "$builder/qemu-aarch64.qcow2"
PYTHONDONTWRITEBYTECODE=1 python3 -u \
  .scratch/student-shell.9UhCC7/check-unkernel-shell.py "$builder/unkernel-root.ext4"
```

The Unkernel helper also accepts the verified artifact from run
`47844687687` at
`.scratch/unkernel-shell-artifact.M1DEWc/unkernel-aarch64.ext4`.
It uses the recovered pinned launch bundle, port 2222 and a fresh data
disk. It checks `e2fsck -fn`, shell behavior and clean shutdown across
two launches. Record the results in the target validation files and
`progress.md`. Both hosted QEMU jobs passed the student shell checks
on 2026-12-07 Moscow. The department pilot's plugin startup checks passed
on 2026-12-08; its four-vCPU and history-across-reboot gates remain open.
[Hosted evidence](vms/qemu/VALIDATION.md#hosted-student-shell-checks-on-2026-12-07-moscow) ·
[Unkernel setup](vms/unkernel/README.md#build-the-clone-first-unkernel-image) ·
[Shell acceptance checks](plan.md#verify-the-student-shell)

On 2026-12-08 Moscow, the department pilot passed the new plugin startup
checks in a temporary `nixos-rebuild test` generation and then returned to
its original generation. To repeat, copy the student-owned
`~/nixos-config` checkout to a temporary directory, overwrite its
`student-shell.nix` with the current module, and run:

```sh
nixos-rebuild build --flake /tmp/<copy>#hyperv-pilot
sudo nixos-rebuild test --flake /tmp/<copy>#hyperv-pilot
```

Use an interactive `TERM=xterm-256color` login for the shell checks.
Restore with `sudo nixos-rebuild test --flake "$HOME/nixos-config#hyperv-pilot"`
and remove the temporary copy. The pilot has 2 vCPU, so the four-vCPU gate
and history persistence across reboot remain separate checks.
[Pilot evidence](vms/hyperv/VALIDATION.md#zsh-plugins-on-2026-12-08-moscow)

## Qualify the GitHub Actions runners

The [Build VM images](.github/workflows/build-vm-images.yml) workflow runs
from the tagged source when a GitHub release is published. Use **Run workflow**
to build downloadable candidates from a branch or tag before release. The
workflow selects a native package on each runner.
[Runner evidence](vms/qemu/VALIDATION.md#github-actions-build-on-2026-12-05-moscow)

- On `ubuntu-24.04`, the [KVM probe](handoff/probe-actions-kvm.sh) checks the
  device, logs the Nix version and runs a fresh KVM derivation. The job
  then builds `qemu-image` using the pinned Nixpkgs `make-disk-image.nix`.
  If the probe fails, check the Nix daemon's `kvm` feature, device
  permissions and QEMU logs.
- On `ubuntu-24.04-arm`, the job builds the experimental
  [`qemu-image-offline`](vms/qemu/offline-image.nix) package. It installs the
  native NixOS closure and system profile in a staging tree, then uses
  `systemd-repart` and `qemu-img` to assemble the disk. The first-boot
  service initializes the writable VS Code profile from the bundled copy.
  A KVM-capable ARM64 Linux builder can still build `qemu-image`.
- A separate `ubuntu-24.04-arm` job builds `unkernel-image`, checks the
  raw ext4 root image with read-only `e2fsck`, and runs the
  [Unkernel desktop check](#run-the-unkernel-ci-editor-check).
- Both QEMU jobs run `qemu-img check` and the automated boot and SSH smoke
  test on the candidate before upload. The x86-64 job uses KVM and the
  ARM64 job uses TCG.
- All three jobs record build time, image size, SHA-256 and remaining disk
  space. Keep the runner label and image version, Nix version and build log
  for each result. Each successful job uploads its unbooted image and
  `SHA256SUMS`.

### Run the QEMU CI checks

Use **Build VM images → Run workflow** to run the full suite on x86-64 KVM
and ARM64 TCG. The desktop Remote-SSH and Compose persistence, student
rebuild, and rollback checks run before image upload on every manual or
release build. Each suite uses a fresh overlay with four vCPUs and
loopback-only SSH. The checked-in observability exercise is the fixture.

The desktop test starts the exercise with `docker compose up --build`
inside the VM. It creates a record and searches for its matching
OpenObserve event. After a reboot it checks that both persisted, then
starts the pinned VS Code desktop under Xvfb. The probe verifies the
existing server installation, a remote edit, the four running services in
the integrated terminal, and the course language checks. It requests
`/health` from the app and `/healthz` from OpenObserve through VS Code's
forwarded ports 8080 and 5080. On GitHub, inspect the
`qemu-x86_64-vscode-report` and `qemu-aarch64-vscode-report` artifacts for
`passed: true` and both successful forwards. The runner keeps the SSH keys
and raw logs in its disposable trial directory.

To reproduce from the repository root, set `image` to a current,
checksum-verified image and `code` to the pinned desktop's `bin/code` for
the Linux host. Use `arch=aarch64 config=qemu-aarch64 accel=tcg` for the
ARM64 image and `accel=tcg` for x86-64 without KVM. The guest needs network
access during exercise setup and the separate rebuild test.

```sh
arch=x86_64 config=qemu accel=kvm
preload=$(nix build --no-write-lock-file --no-link --print-out-paths \
  "path:./vms#nixosConfigurations.$config.config.system.build.labVscodePreload.source")
python3 -Bu tests/qemu-smoke.py --arch "$arch" --accel "$accel" --port 24220 \
  --image "$image" --student-shell --vscode-preload "$preload"
xvfb-run -a python3 -Bu tests/qemu-smoke.py --arch "$arch" --accel "$accel" \
  --image "$image" --code "$code" --vscode-preload "$preload"
python3 -Bu tests/qemu-smoke.py --arch "$arch" --accel "$accel" \
  --image "$image" --integration
```

The runner prints the path to each `.scratch/qemu-*` trial directory. For
the editor run, start with `editor-report.json`, then inspect
`editor-launch.log` and the Remote-SSH output under `editor-data/logs`.
For Compose and rebuild failures, use the failing step's console output
and the serial log for that boot. Keep the instance and reports private.

On 2026-12-07 Moscow, the `qemu-x86_64` artifact from run `47844687687`
passed its published `SHA256SUMS` and `qemu-img check` after a parallel
range download. The verified base is in `.scratch/ci-current-image.ai6g3H/ranged/`.
On this host, the default guest resolver failed for the Nix cache, PyPI,
Docker Hub and ECR. The temporary IPv4 relay restored access for the lab
exercise setup. The host's `code --version` matches the 1.148.0 preload.
Xvfb and `xauth` were unpacked locally under
`.scratch/ci-xvfb.T1yb5X/`. To use them without a system install, add that
directory's `usr/bin` to `PATH` and its `usr/lib/x86_64-linux-gnu` to
`LD_LIBRARY_PATH` when running `xvfb-run`.
The local KVM integration log is in `.scratch/ci-current-image.ai6g3H/`.
The passing desktop report is in `.scratch/qemu-editor-continuation.bqwldhi0/`.
[Local desktop evidence](vms/qemu/VALIDATION.md#desktop-vs-code-and-compose-on-2026-12-07-moscow)

### Download and verify the QEMU images

Open the [Build VM images runs](https://github.com/inno-s27-set/lab-vms/actions/workflows/build-vm-images.yml),
select the successful run for the desired tag or branch, and choose
`qemu-x86_64` or `qemu-aarch64` under **Artifacts**. Sign in with an account
that has read access to the repository. The upload requests 90 days, the
maximum retention for public repositories. A maintainer with write access can
delete an artifact from the run page before it expires.
[GitHub artifact downloads](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/download-workflow-artifacts)

To download and verify the ARM64 disk on Linux, replace `RUN_ID` with the
numeric ID from the run URL. For x86-64, set `arch=x86_64`.

```sh
arch=aarch64
mkdir -p .scratch
image_dir=$(mktemp -d .scratch/qemu-download.XXXXXX)
gh run download RUN_ID --repo inno-s27-set/lab-vms \
  --name "qemu-$arch" --dir "$image_dir" &&
  (cd "$image_dir" && sha256sum -c SHA256SUMS && qemu-img check -f qcow2 "qemu-$arch.qcow2")
```

On macOS, use `shasum -a 256 -c SHA256SUMS` for the checksum check. Use the
downloaded disk as the read-only base for a fresh overlay and NoCloud seed.
On x86-64, use `"$(realpath "$image_dir/qemu-x86_64.qcow2")"` as the backing
file in the boot instructions.
On a throttled link, `gh run download` can be slow because it fetches the
archive over one connection. The signed blob URL behind the artifact API
supports byte ranges, so parallel ranged requests are a fallback.
[Download evidence](vms/qemu/VALIDATION.md#release-artifact-download-on-2026-12-05-moscow)
[Local QEMU boot instructions](vms/qemu/README.md#boot-a-local-qemu-clone)

For the local x86-64 comparison, build `path:./vms#qemu-image-offline`,
run `qemu-img check`, and use a fresh four-vCPU overlay and NoCloud seed.
The current build log and TCG smoke procedure are under
`.scratch/qemu-repart.KYXUmT/`.
[Local evidence](vms/qemu/VALIDATION.md#offline-disk-assembly-prototype-on-2026-12-05-moscow)

## Build and boot the ARM64 QEMU image

1. Build `path:./vms#qemu-image-offline` on a native ARM64 Linux builder
   or run the hosted workflow on an authorized revision. Use
   `packages.aarch64-linux.qemu-image` on a qualified KVM builder if needed.
   Run `qemu-img check` on `qemu-aarch64.qcow2` and record its SHA-256.
   The automated TCG smoke test covers UEFI boot, VirtIO storage and
   NoCloud SSH. Use `.#qemu-aarch64` from the
   [student checkout](vms/README.md#change-the-nixos-configuration) for
   rebuilds on the test guest.
2. On a physical Apple Silicon Mac, verify the candidate's SHA-256 and use
   `qemu-system-aarch64`, the `virt` machine, HVF, and ARM64 UEFI firmware.
   Confirm that the disk boots with fresh firmware variables
   through its `EFI/BOOT/BOOTAA64.EFI` fallback and that `ttyAMA0` shows the
   console. Attach the [NoCloud seed](vms/qemu/README.md#per-vm-access) on a
   read-only device supported by the ARM64 machine. Keep the base QCOW2 read
   only and give each test instance its own writable overlay, firmware
   state, seed, and loopback SSH port. Start at four vCPUs and 4 GiB RAM.
   Confirm SSH uses the student key from the seed and verify the host
   fingerprint from the console. Reboot the same instance and verify the
   fingerprint and guest data persist.
3. Use a clean desktop profile to verify that the managed desktop reuses the
   preloaded server and sees all five extensions on first connection.
   Run the [shared acceptance test](plan.md#shared-acceptance-test) on the
   physical Mac and x86-64 Linux, keeping the candidate hashes with the
   results. The observability workload in this checkout can exercise
   Docker, native Python and OpenObserve before course Git URLs are ready.
   Record student-account cloning of the assigned repos as pending until
   those URLs are available. Save test logs under `.scratch/` and summarize
   results in [QEMU validation](vms/qemu/VALIDATION.md) and
   [progress](progress.md).

## Continue student NixOS rebuild validation

The local images ship the [VM flake](vms/flake.nix) and its lock file in
`/etc/nixos`, with the pinned nixpkgs and editor catalog in the guest store.
New builds seed a student-owned Git checkout in `~/nixos-config` on the
persistent guest disk. On older course images, use the documented steps
to initialize the checkout. Rebuild from the checkout with
`nixos-rebuild --elevate=sudo` and the configuration name for the image.
[Guest rebuild check](vms/README.md#verify-guest-rebuilds)
Unkernel initializes its system profile on
persistent storage and uses the selected generation when its `init` is
available. Otherwise it starts the baked generation.

The source check for the Git seeding service passed. A disposable x86-64
offline image build was started for the guest check, which remains pending.
See `.scratch/nixos-config-validation.blGGQa/build.log` and check for
`image/qemu-x86_64.qcow2` in that directory. If the build needs to be
resumed, run `nix build path:./vms#qemu-image-offline` with `--out-link`
pointing to that directory's `image`. Run its `smoke.sh` from the repo
root to boot a fresh four-vCPU TCG overlay with a dedicated NoCloud seed,
then check the first-login repository, rebuild, reboot and rollback.

Before the preload-only consolidation, the 2026-12-02 shared-pin standard
image passed the packaged-flake rebuild, switch, reboot and rollback check on
a fresh overlay, including offline input resolution and a rootless Compose
volume across both boots. The preloaded image passed the offline flake check
and exposed the writable five-extension profile. Both images passed
`qemu-img check`. Evidence is in
[QEMU validation](vms/qemu/VALIDATION.md#packaged-images-and-guest-rebuild-on-2026-12-02-moscow)
and `.scratch/guest-flake-validation/`.

The preload-only image built on 2026-12-02 as
`.scratch/preload-only/qemu`, passed `qemu-img check`, and gave a fresh
four-vCPU guest all five extensions in a writable student profile. The
first-boot seed unit restored the profile after the baked copy was removed.
Evidence is in
[QEMU validation](vms/qemu/VALIDATION.md#preload-only-image-on-2026-12-02-moscow)
and `.scratch/preload-only/qemu-test.Qyp0TL/`. The remaining QEMU network and
desktop checks are in the section below.

Run the rebuild check on the fresh ARM64 QEMU candidate as part of the
shared acceptance test. When IT supplies the pilot VM, use the
[department provisioning instructions](vms/department.md) and repeat the
check with that platform's boot, network and recovery setup.

## Repeat the QEMU exercise checks

Use a fresh [QEMU clone](vms/qemu/README.md#boot-a-local-qemu-clone) from
the current shared-pin image and one isolated desktop window. The
local reproduction inputs are under
`.scratch/course-clone-first.rIyRIq/`, including both Git bundles and
`clone-language-probe-corrected.vsix` for `/home/student/observability`.
Install the probe after the course extensions, create `.run-python-probe`
in the checkout, and open or reload the folder. Require a fresh
`passed: true` report with a psycopg definition in the checkout's `.venv`
and completion including `AsyncClient`. The
[Python hover probe](handoff/README.md#python-hover) passed separately on
the preload-only image.
Check both checkouts and their data after reboot, then power off and check
the overlay.
[Clone-first evidence](vms/qemu/VALIDATION.md#clone-first-classroom-image-on-2026-12-01-moscow)

On a fresh compressed clone, check the first `record.created` event after
cold Compose startup. Time guest shutdown with the stack still running
and keep the serial log through the student user manager's stop deadline.
[Compressed image evidence](vms/qemu/VALIDATION.md#compressed-flake-image)

On another supported host network, record default resolver access to Git,
the registries, the Python package index and the Nix cache. If DNS fails,
save the failing check and repeat with the temporary IPv4 relay.

## Unkernel reference

Keep the retained prototype and its evidence while the ARM64 QEMU pilot is
in progress. Download the clone-first root image from a successful
[Build VM images run](#qualify-the-github-actions-runners) or
[build it locally on ARM64](vms/unkernel/README.md#build-the-clone-first-unkernel-image).
On a dedicated instance, verify profile initialization,
switch, reboot and rollback, pinned SSH, persistent data and Compose with
the crun adapter. Use a separate disposable instance to check fallback when
the system profile is missing.

### Run the Unkernel CI editor check

The Unkernel job uses the pinned Unkernel npm package on Node.js 24, four
guest vCPUs, 3072 MiB of guest RAM and a dedicated 16 GiB sparse data disk.
It reaches the guest through pinned loopback SSH on port 2222, starts the checked-in
observability exercise, and checks that its PostgreSQL record and
OpenObserve event survive a clean relaunch. The same desktop probe as QEMU
then checks server preload reuse, editing, the integrated terminal, Python
language features, Markdown lint and both VS Code port forwards. Inspect
the `unkernel-aarch64-vscode-report` artifact for `passed: true` and both
forwards. Image upload requires the probe and a clean shutdown.

From the repository root, set `image` to the checksum-verified root image
and `code` to the matching Linux desktop's `bin/code`. Use Node.js 24 or
newer, `e2fsprogs`, OpenSSH, curl, Xvfb and an unused port 2222.

```sh
preload=$(nix build --no-write-lock-file --no-link --print-out-paths \
  'path:./vms#nixosConfigurations.unkernel.config.system.build.labVscodePreload.source')
xvfb-run -a python3 -Bu tests/unkernel-vscode.py \
  --image "$image" --code "$code" --vscode-preload "$preload"
```

The runner stages the launcher from the checkout and generates a blank
data seed using the archived ext4 recipe. It downloads the existing
`unkernel@0.2.0-261128-df6d726` tarball from npm and verifies its SHA-256
before offline installation. Use `--runtime-tarball` to supply a local
copy under the same checksum check. The disposable instance and raw logs
stay in `.scratch/unkernel-vscode-aarch64.*`.

### Continue the local Unkernel CI trial

The 2026-12-07 trial in `.scratch/unkernel-vscode-aarch64.ovwr7sxd/`
verified that PostgreSQL record 1 and its OpenObserve event survived
relaunch. The first desktop report failed at Python hover after the
remote extension host missed its startup deadline. The guest powered off
cleanly and the data disk passed `e2fsck -fn`. See the
[local validation](vms/unkernel/VALIDATION.md#ci-editor-trial-on-2026-12-07-moscow).

The retry used a fresh isolated desktop profile with VS Code AI features
disabled. Pylance started its language server late in the hover check,
and the report still failed at hover. Shutdown and the disk check passed.
The evidence is in `editor-retry.y48nb197/editor-report.json`,
`launcher-editor-retry.y48nb197.log`, and
`.scratch/unkernel-ci-inputs.GZygZU/retry-editor.log`. In CI, require
`passed: true`, all language observations and both HTTP forwards.
The Remote-SSH log must show that it found the existing installation.
Confirm that the launcher flushed disk writes, `instance/last-run.json`
reports `clean: true` for this launch, and `running.lock` was released.
For a fresh run use the [normal entry point](#run-the-unkernel-ci-editor-check)
with the current build's preload and a new data disk.

### Download and verify the Unkernel root image

Replace `RUN_ID` with the numeric ID of the desired successful run. Set
`artifact` to `node-unkernel-aarch64` for run `47658673553`, which used
the previous artifact name.

```sh
artifact=unkernel-aarch64
mkdir -p .scratch
image_dir=$(mktemp -d .scratch/unkernel-download.XXXXXX)
gh run download RUN_ID --repo inno-s27-set/lab-vms \
  --name "$artifact" --dir "$image_dir" &&
  (cd "$image_dir" && sha256sum -c SHA256SUMS && e2fsck -fn "$artifact.ext4")
```

After verification, pass `"$image_dir/$artifact.ext4"` as
`--root-image` in the [four-vCPU staging procedure](vms/unkernel/README.md#build-the-clone-first-unkernel-image).
The staging script still uses the retained bundle for the launcher, kernel,
base initramfs and data seed.

### Repeat the ARM64 editor diagnostics

Use the clone-first image on dedicated test disks and compare fresh VS Code
profiles with Python and Pylance disabled and enabled. Run one isolated
window at a time. Collect timestamped renderer, extension-host and Pylance
logs alongside a pinned SSH heartbeat. Check HTTP through each reported
port forward and require fresh passing language and
[hover reports](handoff/README.md#python-hover) with Python and Pylance
enabled. After each trial, verify the launcher's instance path, interrupt
it once and check for `clean: true` and release of `running.lock`.

The recovered prototype in `.scratch/unkernel-four-cpu-editor.X3ey19/`
reused an installed ARM64 server with the Remote-SSH local server disabled
and a 120 s SSH setup timeout. It passed forwarding and language checks
despite extension-host reconnects. The first two timeouts preceded the
Pylance client startup, and the recovered workspace had an existing lock.
[Timeout timeline](vms/unkernel/VALIDATION.md#timeout-timeline-reviewed-on-2026-12-02-moscow)
