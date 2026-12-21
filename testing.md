# Course VM checks

Use Backlog tasks (`backlog task list`) for acceptance criteria and status, milestone m-1 for the objective, the shared checklist below for the acceptance procedure, and the performing task's implementation notes for recorded evidence.
Record each run as dated implementation notes on the task that performed it.
Those notes explain the main decisions and tradeoffs behind each run, including alternatives rejected and why, and record any check that was not run explicitly rather than inferred.
Maintainer tooling lives in `tests/` and `tools/`; see [maintainer tools](#maintainer-tools) for the by-hand editor probe and the host memory sampler.

The standard image and its runtime `lab-install-extensions` path are retired.
The current recipes ship the pinned VS Code Server, Remote-SSH bootstrap and four course extensions. `vms/vscode/preload.nix` defines the shared pin and seed service.

## Run the VM smoke checks

Boot a dedicated test guest and verify its SSH host fingerprint using the [VM access instructions](vms/README.md#connect-from-vs-code).
From the repository root, run the smoke check against the student SSH destination with a key that can authenticate without prompting.
Set `--arch aarch64` for ARM64 QEMU.
For a department guest, use `--target department` and its expected architecture.
The Unkernel example uses the `suite` directory from the [Unkernel launch instructions](vms/unkernel/README.md#build-the-clone-first-unkernel-image).

```sh
python3 tests/smoke.py --target qemu --arch x86_64 --wait 90 qemu-local
python3 tests/smoke.py --target unkernel --wait 120 \
  -F "$suite/instance/ssh_config" unkernel-lab
```

The runner checks student SSH access, architecture, four online vCPUs, common VM shared-folder filesystems, failed system units, Git, Python, uv, Docker and Compose.
It expects rootless Docker on QEMU and department VMs, and the `lab-crun` default runtime on Unkernel.
Confirm host file sharing is disabled in the launch or hypervisor configuration as well.
Guests below the four-vCPU baseline exit at that assertion before the mount, failed-unit and tool checks run.
Record the unmet baseline and the remaining checks separately; do not treat the vCPU failure as a guest failure.

To check a checkout across a restart, include `--checkout observability` and save the printed boot ID and checkout commit.
Reboot the test guest using its target instructions, then run the check again with the same `--checkout`, `--after-boot-id` set to the earlier boot ID, and `--expect-commit` set to the earlier commit. `--wait` retries transient SSH failures, including stalled attempts, and waits for a changed boot ID when requested.
Keep any saved output under `.scratch/` and require `PASS: VM smoke checks` and a zero exit status.
Continue with the full [shared acceptance test](#shared-acceptance-test) for the desktop editor, workload services and volumes.

Add `--containers` on a dedicated guest to check Docker itself: it pulls the pinned image, requires the guest's native architecture, checks default-bridge DNS and HTTP, checks user-bridge service DNS and a published guest port, and builds an image with `RUN` and `COPY`.
CI does not run this check because the Compose integration already builds and pulls images; the script exits at its first failed assertion and prints `PASS: guest container checks` only at the end.

### Boot a QEMU image and run the checks automatically

On Ubuntu 24.04, use `qemu-utils`, `openssh-client`, `xorriso` and `ipxe-qemu` with `qemu-system-x86` and `ovmf` for x86-64, or `qemu-system-arm` and `qemu-efi-aarch64` for ARM64.
Run the same entry point as CI from the repository root.

To rebuild the offline image on an x86-64 builder, keep its cache and output under `.scratch/` and check the result before booting it:

```sh
mkdir -p .scratch
trial=$(mktemp -d .scratch/qemu-build.XXXXXXXX)
XDG_CACHE_HOME="$PWD/$trial/cache" nix --extra-experimental-features 'nix-command flakes' \
  build --offline -L path:./vms#packages.x86_64-linux.qemu-image-offline \
  --out-link "$trial/qemu-image"
qemu-img check "$trial/qemu-image/qemu-x86_64.qcow2"
sha256sum "$trial/qemu-image/qemu-x86_64.qcow2"
```

The ARM64 variant is in [Build and boot the ARM64 QEMU image](#build-and-boot-the-arm64-qemu-image).

```sh
python3 -u tests/qemu-smoke.py --arch x86_64 --accel kvm --student-shell \
  --image /path/to/qemu-x86_64.qcow2
python3 -u tests/qemu-smoke.py --arch aarch64 --student-shell \
  --image /path/to/qemu-aarch64.qcow2
```

The runner creates a fresh overlay, writable UEFI variables and a NoCloud seed under `.scratch/`.
It starts a four-vCPU, 4096 MiB guest with loopback SSH and guest outbound access disabled.
It pins the guest SSH key using the serial console, creates a Git checkout on the guest disk and runs the shared smoke checks before and after reboot.
A pass also requires a clean guest poweroff and a successful `qemu-img check` on the overlay.
Use `--port` if loopback port 24220 is occupied and `--boot-timeout` to change the SSH readiness deadline for each boot.
The default accelerator is TCG.

CI passes `--student-shell` for both QEMU images.
This checks quiet remote commands, a first interactive Zsh login with Starship, Git and Nix completion, the four Zsh plugins and their Up/Down bindings, history across reconnect and reboot, and preservation of a customized `.zshrc` when tmpfiles runs again and after reboot.
The runner saves the interactive SSH transcripts alongside the overlay.

## Shared acceptance test

Use this checklist for fresh clone-first guests.
Instances of this checklist are tracked per target in Backlog (TASK-5.1 to TASK-5.4).
Repeat the checklist on an IT-provisioned VM when the pilot starts.
Start with the [automated SSH smoke checks](#run-the-vm-smoke-checks).

1. Confirm host file sharing is disabled in the VM launch or hypervisor configuration.
   Start a fresh VM and use `findmnt` inside the guest to verify that no host directories are mounted.
   Verify four online vCPUs and connect through a fresh desktop VS Code Remote-SSH profile.
   Verify an empty exercise workspace before cloning and confirm that the documented editor setup provides all four course extensions in the remote profile.
   From the remote terminal, clone the first exercise from its course Git URL into the guest's persistent home, run its setup, and start it with `docker compose up --build -d`.
   Verify Python completion, definition lookup and [hover](#python-hover).
2. Forward ports 8080 and 5080 for this exercise.
   Create a record through the app and find the matching `record.created` event in OpenObserve.
   Run `docker compose down`, start the stack again, and verify that the record and event persist.
   Reboot and verify SSH, the checkout, and both volumes.
3. Clone and run a second exercise with a different published port.
   Reach it from the same VS Code connection using the same VM image and firewall settings.
4. Boot fresh QEMU x86-64, QEMU ARM64 and Unkernel guests on dedicated test disks.
   At first SSH login, check that `~/nixos-config` is student-owned and has a clean baseline commit containing the packaged flake and lock.
   As `student`, edit and stage a change, activate it with `nixos-rebuild test --elevate=sudo`, commit it and switch.
   Reboot into the selected generation, roll back and reboot again.
   Verify that SSH, the Git commit and exercise data remain available.
   Repeat in the department pilot with the checkout provided by IT.
   [Rebuild check](vms/README.md#verify-guest-rebuilds)

### Verify the student shell

Shell instances are tracked separately in Backlog (TASK-5.5 to TASK-5.7).
Use the [check procedure](#boot-a-qemu-image-and-run-the-checks-automatically) for the QEMU run.

## Qualify the GitHub Actions runners

The [Test VM images](.github/workflows/ci.yml) workflow runs from the tagged source when a GitHub release is published.
Use **Run workflow** to build downloadable candidates from a branch or tag before release.
The `source` job runs on every event, and the image build matrix needs it.
Manual and release builds therefore fail before building any image when the source checks fail.
Pull requests run only the source job.
The source job runs one documentation link check.
Lychee (see [lychee.toml](lychee.toml)) checks external links, relative Markdown links and heading anchors in the living docs.
Lychee excludes generated trees such as `.direnv` and `.scratch`, the CLI-managed `backlog/` notes, and the untracked `TODO.md`.
Run `nix develop --command lychee .` locally, or add `--offline` for a fast local-only pass.
The workflow selects a native package on each runner.
Runner evidence is recorded in TASK-8.4 implementation notes in Backlog.

- On `ubuntu-24.04`, the [KVM runner check](tests/runner-kvm.sh) checks the device, logs the Nix version and runs a fresh KVM derivation.
  The job then builds `qemu-image` using the pinned Nixpkgs `make-disk-image.nix`.
  If the probe fails, check the Nix daemon's `kvm` feature, device permissions and QEMU logs.
- On `ubuntu-24.04-arm`, the job builds the experimental [`qemu-image-offline`](vms/qemu/offline-image.nix) package.
  It installs the native NixOS closure and system profile in a staging tree, then uses `systemd-repart` and `qemu-img` to assemble the disk.
  The first-boot service initializes the writable VS Code profile from the bundled copy.
  A KVM-capable ARM64 Linux builder can still build `qemu-image`.
- A separate `ubuntu-24.04-arm` job builds `unkernel-image`, checks the raw ext4 root image with read-only `e2fsck`, and runs the [Unkernel desktop check](#run-the-unkernel-ci-editor-check).
- Both QEMU jobs run `qemu-img check` and the automated boot and SSH smoke test on the candidate before upload.
  The x86-64 job uses KVM and the ARM64 job uses TCG.
- All three jobs record build time, image size, SHA-256 and remaining disk space.
  Keep the runner label and image version, Nix version and build log for each result.
  Each successful job uploads its unbooted image and `SHA256SUMS`.

### Debug a manual run with tmate

Maintainers can open an interactive tmate session on the runner when a manually dispatched run needs inspection.
Tick the `debug_tmate` input in **Run workflow** to enable it.
The step is last in both the `source` job and each build matrix leg.
It runs even when an earlier step failed.
Each job that starts opens its own session, so a full manual run can expose up to five sessions.
The session ends when the maintainer creates a `continue` file in the session, disconnects and ends it, or reaches the 30 minute step timeout.

#### Restrict who can join

The `No public SSH keys found for <actor>` warning is about the account that dispatched the run, not about the tmate server.
The workflow does not set `limit-access-to-actor`, so the action default `auto` applies.
With `auto`, the action fetches every public SSH key registered on the triggering actor's GitHub profile and authorizes only the matching private keys to join.
With no registered key, the action warns and creates the session without that restriction.
Anyone who can then read the run log and copy the connection string can join, so treat the log output as sensitive until the dispatching actor registers a key.

| Credential                | Where it lives                                                                                                                     | Role                                                                          |
| ------------------------- | ---------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| Actor SSH keypair         | Public half on the dispatching actor's GitHub profile, private half only on the machine used to join                               | Authorizes joining when `auto` finds the public half                          |
| tmate server host keys    | Private RSA and Ed25519 halves in `~/tmate/ssh_keys/` on the tmate host, fingerprints in the `TMATE_SERVER_*` repository variables | Proves the server identity to the tmate client on the runner                  |
| Session connection string | Printed in the tmate step log                                                                                                      | Names the session and is enough to join when no actor-key restriction applies |

Every public key on the dispatching actor's profile is authorized equally, so that profile should carry only personal keys belonging to people who may join.
A registered key also authenticates to GitHub as that actor over SSH.
Use a dedicated personal keypair for that account rather than reusing a service, autochecker, or server-admin key.
Only the `.pub` half ever goes to GitHub, and the private half stays on the joining machine.

To enable the restriction for the account that dispatches manual runs, register that public half and confirm the profile now lists at least one key.
If a suitable personal keypair already exists on the joining machine, register its `.pub` half instead of generating a new one:

```sh
ssh-keygen -t ed25519 -a 100 -f ~/.ssh/github-tmate -C github-tmate
gh ssh-key add ~/.ssh/github-tmate.pub --title github-tmate
gh api users/deemp/keys --jq 'length' # dispatching actor; expect at least 1
```

The `gh ssh-key add` command needs the `admin:public_key` scope, and GitHub's [adding a new SSH key to your account](https://docs.github.com/en/authentication/connecting-to-github-with-ssh/adding-a-new-ssh-key-to-your-github-account) page gives the equivalent browser steps under **Settings → SSH and GPG keys**.
Join with an explicit identity when the joining machine holds several keys, since the restricted step prints an `ssh -i <path-to-private-SSH-key> ...` variant of the connection string for exactly that case.
A later manual dispatch shows the restriction is active when the `No public SSH keys found` warning is gone and the tmate server log records the joining client as restricted to the registered keys.

The upstream hosted tmate servers (`ssh.tmate.io`) were shut down in July 2025, so the default endpoint does not connect today.
Point the step at a self-hosted [tmate-ssh-server](https://github.com/tmate-io/tmate-ssh-server) through repository variables.
The server must be reachable from the GitHub-hosted runner and from the maintainer's machine.
A public IP or hostname, a tunnel endpoint, or a tailnet address all qualify, provided the runner can route to it.
The workflow does not join the runner to a tailnet, so a tailnet-only server also needs such a step added first.

| Repository variable                | Meaning                                                         |
| ---------------------------------- | --------------------------------------------------------------- |
| `TMATE_SERVER_HOST`                | Hostname or IP address of the tmate server                      |
| `TMATE_SERVER_PORT`                | SSH port of the tmate server                                    |
| `TMATE_SERVER_RSA_FINGERPRINT`     | RSA host-key fingerprint (`SHA256:...`) of the tmate server     |
| `TMATE_SERVER_ED25519_FINGERPRINT` | Ed25519 host-key fingerprint (`SHA256:...`) of the tmate server |

Unset variables keep the upstream default endpoint and fingerprints.
The current maintainer server runs on `timeful-cloud-ru` at `192.144.13.176:2200`.
It is the `tmate/tmate-ssh-server:latest` Docker image, pulled as digest `sha256:e1ad116990649bd9185326ecf0eba649146b60d71d270cc32fab8086733a3945`.
On that host, `~/tmate/docker-compose.yml` publishes port `2200` with the `SYS_ADMIN` capability the server needs for session namespaces, restarts the container unless stopped, and advertises `192.144.13.176` to tmate clients.
The RSA and Ed25519 host keys persist in `~/tmate/ssh_keys/` on the host, mounted read-only, so the fingerprints below stay stable across container restarts.
Set the repository variables to `TMATE_SERVER_HOST=192.144.13.176` and `TMATE_SERVER_PORT=2200` on that server.
The RSA fingerprint is `SHA256:0jW9b2KvBzRTI3OBUbzfPycfHphRgB8QB6lp9JjdxJc`.
The Ed25519 fingerprint is `SHA256:ygThU9nRefBYt963osuIi77Vhrny6M7F/9M9UNpE7Jc`.
Both clients connect inbound to that one TCP port, so the cloud edge needs only an inbound TCP `2200` rule for the VM, with no outbound rule and no UDP.
On 2026-12-11, a tmate 2.4.0 client session against this server passed an end-to-end test through an SSH local forward to the host, with a throwaway key restricting the session and a command typed over the joining SSH connection executing in the pane.
That test used the same client version and `set-option -g tmate-server-*` wiring as the pinned action, and the server log recorded the joining client.
External reachability was proven on 2026-12-11 after the inbound TCP `2200` provider rule took effect, where earlier the same external checks still timed out.
Three check-host.net nodes then connected to `192.144.13.176:2200` in 49-175 ms, a synchronized host tcpdump captured their SYNs and the server SYN-ACKs, and a direct tmate client session joined over SSH from a public source address executed a pane command that wrote its marker.
Hosting the relay inside a browser Unkernel guest on GitHub Pages does not work.
Pages serves static files only, and a browser guest accepts no inbound network connections except from tailnet peers (see Unkernel's [known limits](https://github.com/pithings/unkernel#-known-limits)).
A live GitHub session was proven on 2026-12-11 in the [dispatch run 48790820156](https://github.com/inno-s27-set/lab-vms/actions/runs/48790820156) against this server.
The maintainer joined the source job session over SSH and left it cleanly, after which the run was cancelled during the build legs to avoid builder-time and idle tmate waits in each leg.
The session was unrestricted because the dispatching actor has no GitHub-registered public SSH keys, so anyone who copied the connection string from the log could have joined during that window.

### Run the QEMU CI checks

Use **Test VM images → Run workflow** to run the full suite on x86-64 KVM and ARM64 TCG.
The desktop Remote-SSH and Compose persistence, student rebuild, and rollback checks run before image upload on every manual or release build.
Each suite uses a fresh overlay with four vCPUs and loopback-only SSH.
The checked-in example lab under `fixtures/lab-observability` is the reference stack.
The `qemu-x86_64-preload` job builds the preload image on the same runner.
After the integration check and before upload, its step runs the [bundled measurement](tests/preload-spike.py) against the built image and the separately built `lab-bundle`.
That step verifies the preloaded archives load into rootless Docker with matching image IDs, are skipped unchanged on reboot, and serve both offline deployments with the PostgreSQL row retained.
The `hyperv-preload-x86_64` job builds the preload Hyper-V template for IT on the same runner.
Its preload step converts the VHDX to QCOW2 for the spike harness and runs the same bundled measurement.
Converting the container does not change the guest bytes and is not a real Hyper-V boot test.

The desktop test starts the workload with `docker compose up --build` inside the VM.
It creates a record and searches for its matching OpenObserve event.
After a reboot it checks that both persisted, then starts the pinned VS Code desktop under Xvfb.
The probe verifies the existing server installation, a remote edit, the four running services in the integrated terminal, and the course language checks.
It requests `/health` from the app and `/healthz` from OpenObserve through VS Code's forwarded ports 8080 and 5080.
On GitHub, inspect the `qemu-x86_64-vscode-report` and `qemu-aarch64-vscode-report` artifacts for `passed: true` and both successful forwards.
For a failed editor step, the same artifact carries `editor-launch.log`, the QEMU and serial logs, and the Remote-SSH output under `editor-data/logs`.
The runner keeps the SSH keys in its disposable trial directory and never uploads them.

To reproduce from the repository root, set `image` to a current, checksum-verified image and `code` to the pinned desktop's `bin/code` for the Linux host.
Use `arch=aarch64 config=qemu-aarch64 accel=tcg` for the ARM64 image and `accel=tcg` for x86-64 without KVM.
The guest needs network access during lab setup and the separate rebuild test.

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

The runner prints the path to each `.scratch/qemu-*` trial directory.
For the editor run, start with `editor-report.json`, then inspect `editor-launch.log` and the Remote-SSH output under `editor-data/logs`.
For Compose and rebuild failures, use the failing step's console output and the serial log for that boot.
Keep the instance and reports private.

### Download and verify the QEMU images

Open the [Test VM images runs](https://github.com/inno-s27-set/lab-vms/actions/workflows/ci.yml), select the successful run for the desired tag or branch, and choose `qemu-x86_64`, `qemu-x86_64-preload`, `qemu-aarch64`, `hyperv-x86_64` or `hyperv-preload-x86_64` under **Artifacts**.
Sign in with an account that has read access to the repository.
The upload requests 90 days, the maximum retention for public repositories.
A maintainer with write access can delete an artifact from the run page before it expires.
[GitHub artifact downloads](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/download-workflow-artifacts)

To download and verify the ARM64 disk on Linux, replace `RUN_ID` with the numeric ID from the run URL.
For x86-64, set `arch=x86_64`.

```sh
arch=aarch64
mkdir -p .scratch
image_dir=$(mktemp -d .scratch/qemu-download.XXXXXX)
gh run download RUN_ID --repo inno-s27-set/lab-vms \
  --name "qemu-$arch" --dir "$image_dir" &&
  (cd "$image_dir" && sha256sum -c SHA256SUMS && qemu-img check -f qcow2 "qemu-$arch.qcow2")
```

On macOS, use `shasum -a 256 -c SHA256SUMS` for the checksum check.
Use the downloaded disk as the read-only base for a fresh overlay and NoCloud seed.
On x86-64, use `"$(realpath "$image_dir/qemu-x86_64.qcow2")"` as the backing file in the boot instructions.
On a throttled link, `gh run download` can be slow because it fetches the archive over one connection.
The signed blob URL behind the artifact API supports byte ranges, so parallel ranged requests are a fallback.
Download evidence is recorded in TASK-8.4 implementation notes in Backlog.
[Local QEMU boot instructions](vms/qemu/README.md#verify-seed-and-boot)

## Build and boot the ARM64 QEMU image

1. Build `path:./vms#qemu-image-offline` on a native ARM64 Linux builder or run the hosted workflow on an authorized revision.
   Use `packages.aarch64-linux.qemu-image` on a qualified KVM builder if needed.
   Run `qemu-img check` on `qemu-aarch64.qcow2` and record its SHA-256.
   The automated TCG smoke test covers UEFI boot, VirtIO storage and NoCloud SSH.
   Use `.#qemu-aarch64` from the [student checkout](vms/README.md#change-the-nixos-configuration) for rebuilds on the test guest.
2. On a physical Apple Silicon Mac, verify the candidate's SHA-256 and use `qemu-system-aarch64`, the `virt` machine, HVF, and ARM64 UEFI firmware.
   Confirm that the disk boots with fresh firmware variables through its `EFI/BOOT/BOOTAA64.EFI` fallback and that `ttyAMA0` shows the console.
   Attach the [NoCloud seed](vms/qemu/README.md#per-vm-access) on a read-only device supported by the ARM64 machine.
   Keep the base QCOW2 read only and give each test instance its own writable overlay, firmware state, seed, and loopback SSH port.
   Start at four vCPUs and 4 GiB RAM.
   Confirm SSH uses the student key from the seed and verify the host fingerprint from the console.
   Reboot the same instance and verify the fingerprint and guest data persist.
3. Use a clean desktop profile to verify that the managed desktop reuses the preloaded server and sees all four extensions on first connection.
   Run the [shared acceptance test](#shared-acceptance-test) on the physical Mac and x86-64 Linux, keeping the candidate hashes with the results.
   The observability workload in this checkout can exercise Docker, native Python and OpenObserve before course Git URLs are ready.
   Record student-account cloning of the assigned repos as pending until those URLs are available.
   Save test logs under `.scratch/` and summarize results in the performing Backlog task's implementation notes.

## Repeat the QEMU exercise checks

Use a fresh [QEMU clone](vms/qemu/README.md#verify-seed-and-boot) from the current shared-pin image and one isolated desktop window.
Run the [Python hover probe](#python-hover) or the full desktop check on the cloned exercise.
Require a fresh `passed: true` report with a psycopg definition in the checkout's `.venv` and completion including `AsyncClient`.
Check both checkouts and their data after reboot, then power off and check the overlay.
Clone-first evidence is recorded in TASK-11 implementation notes in Backlog.

On a fresh compressed clone, check the first `record.created` event after cold Compose startup.
Time guest shutdown with the stack still running and keep the serial log through the student user manager's stop deadline.
Compressed-image evidence is recorded in TASK-7 implementation notes in Backlog.

On another supported host network, record default resolver access to Git, the registries, the Python package index and the Nix cache.
If DNS fails, save the failing check and repeat with the temporary IPv4 relay.

## Unkernel reference

Keep the retained prototype and its evidence while the ARM64 QEMU pilot is in progress.
Download the clone-first root image from a successful [Test VM images run](#qualify-the-github-actions-runners) or [build it locally on ARM64](vms/unkernel/README.md#build-the-clone-first-unkernel-image).
On a dedicated instance, verify profile initialization, switch, reboot and rollback, pinned SSH, persistent data and Compose with the crun adapter.
Use a separate disposable instance to check fallback when the system profile is missing.

### Run the Unkernel CI editor check

The Unkernel job uses the pinned Unkernel npm package on Node.js 24, four guest vCPUs, 3072 MiB of guest RAM and a dedicated 16 GiB sparse data disk.
It reaches the guest through pinned loopback SSH on port 2222, starts the checked-in observability workload, and checks that its PostgreSQL record and OpenObserve event survive a clean relaunch.
The same desktop probe as QEMU then checks server preload reuse, editing, the integrated terminal, Python language features and both VS Code port forwards.
Inspect the `unkernel-aarch64-vscode-report` artifact for `passed: true` and both forwards, or its launch, launcher, and Remote-SSH logs when the editor step fails.
Image upload requires the probe and a clean shutdown.

From the repository root, set `image` to the checksum-verified root image and `code` to the matching Linux desktop's `bin/code`.
Use Node.js 24 or newer, `e2fsprogs`, OpenSSH, curl, Xvfb and an unused port 2222.

```sh
preload=$(nix build --no-write-lock-file --no-link --print-out-paths \
  'path:./vms#nixosConfigurations.unkernel.config.system.build.labVscodePreload.source')
xvfb-run -a python3 -Bu tests/unkernel-vscode.py \
  --image "$image" --code "$code" --vscode-preload "$preload"
```

The runner stages the launcher from the checkout and generates a blank data seed using the archived ext4 recipe.
It downloads the existing `unkernel@0.2.0-261128-df6d726` tarball from npm and verifies its SHA-256 before offline installation.
Use `--runtime-tarball` to supply a local copy under the same checksum check.
The disposable instance and raw logs stay in `.scratch/unkernel-vscode-aarch64.*`.

### Download and verify the Unkernel root image

Replace `RUN_ID` with the numeric ID of the desired successful run.

```sh
artifact=unkernel-aarch64
mkdir -p .scratch
image_dir=$(mktemp -d .scratch/unkernel-download.XXXXXX)
gh run download RUN_ID --repo inno-s27-set/lab-vms \
  --name "$artifact" --dir "$image_dir" &&
  (cd "$image_dir" && sha256sum -c SHA256SUMS && e2fsck -fn "$artifact.ext4")
```

After verification, pass `"$image_dir/$artifact.ext4"` as `--root-image` in the [four-vCPU staging procedure](vms/unkernel/README.md#build-the-clone-first-unkernel-image).
The staging script still uses the retained bundle for the launcher, kernel, base initramfs and data seed.

### Repeat the ARM64 editor diagnostics

Use the clone-first image on dedicated test disks and compare fresh VS Code profiles with Python and Pylance disabled and enabled.
Run one isolated window at a time.
Collect timestamped renderer, extension-host and Pylance logs alongside a pinned SSH heartbeat.
Check HTTP through each reported port forward and require fresh passing language and [hover reports](#python-hover) with Python and Pylance enabled.
After each trial, verify the launcher's instance path, interrupt it once and check for `clean: true` and release of `running.lock`.
Compare with the timeout timeline recorded in TASK-11 implementation notes in Backlog.

## Maintainer tools

These helpers are not CI gates.
They run against a live guest or host session and produce a report or a measurement, so record the date, conditions and units with each result.

### Measure offline lab image loading on x86-64

Run from the repository root on a Linux KVM host with the [QEMU prerequisites](vms/qemu/README.md#what-you-need).
The [bundle](vms/preload/default.nix) builds independently of either disk.
Only the preload image starts the [student user service](vms/preload/service.nix).
The bundle carries six pinned linux/amd64 images for a generic course Python project:

- `postgres:17.6` for SQL storage
- `caddy:2.10.2` as the reverse proxy in front of the app
- `public.ecr.aws/zinclabs/openobserve:v1.2.0` for event search
- `dpage/pgadmin4:9.10` for SQL inspection
- `python:3.13.9-slim-bookworm` as the base for uv-locked project builds
- `lab-app:1`, a Nix-built Python 3.13 base with FastAPI, Uvicorn, Psycopg and Httpx for offline app builds

The [staged checkout](tools/preload/checkout/compose.yaml) is a generic Python project stack adapted from the [observability fixture](fixtures/lab-observability/compose.yaml): it records a message in PostgreSQL and delivers a `record.created` event to OpenObserve.

```sh
mkdir -p .scratch/preload
nix build path:./vms#lab-bundle -o .scratch/preload/bundle
wc -c .scratch/preload/bundle/*.tar.zst
nix build path:./vms#qemu-image -o .scratch/preload/control
nix build path:./vms#qemu-image-preload -o .scratch/preload/preloaded
python3 tests/preload-spike.py .scratch/preload/control/*.qcow2 .scratch/preload/bundle
python3 tests/preload-spike.py .scratch/preload/preloaded/*.qcow2 .scratch/preload/bundle --bundled
```

The [measurement script](tests/preload-spike.py) creates a fresh overlay and seed for each run, allows only loopback SSH forwarding and leaves the trial under `.scratch/`.
The control streams the same archives over SSH without saving them on the guest.
Its loading time depends on host throughput and does not predict Harbor latency.
Both runs check image IDs, rebuild the changed app source, verify a persistent PostgreSQL row after container recreation and boot the same disk again.
Both runs also find the record's `record.created` event in OpenObserve and check pgAdmin responds.
Compare boot-to-SSH and boot-to-ready seconds separately.
Record allocated overlay bytes, Docker data directory bytes and guest free bytes at each stage.
These measurements overlap and should not be added together.

To measure the bundled Hyper-V template, build `hyperv-image-preload` and convert its VHDX to QCOW2 for the harness.
The converted guest runs the same student profile and lab images service as the bundled QEMU guest.

```sh
nix build path:./vms#packages.x86_64-linux.hyperv-image-preload -o .scratch/preload/hyperv-preloaded
qemu-img convert -f vhdx -O qcow2 \
  .scratch/preload/hyperv-preloaded/hyperv-preload-x86_64.vhdx \
  .scratch/preload/hyperv-preloaded.qcow2
python3 tests/preload-spike.py .scratch/preload/hyperv-preloaded.qcow2 .scratch/preload/bundle --bundled
```

### Run the desktop editor probe by hand

The probe edits the project and writes a terminal marker.
For an isolated normal window, set `UNKERNEL_LAB_VSCODE_AUTORUN=1` and a unique `UNKERNEL_LAB_VSCODE_REPORT` path.
Load the probe with `--extensionDevelopmentPath` or install it in the isolated profile's extensions directory.
Set `UNKERNEL_LAB_VSCODE_COMPOSE=1` to assert all four services in the integrated terminal, `UNKERNEL_LAB_VSCODE_RECONNECT=1` for the reconnect check, or `UNKERNEL_LAB_VSCODE_CLOSE=1` to close the window after the report. `UNKERNEL_LAB_VSCODE_FILESYSTEM_TIMEOUT_MS` sets the probe's filesystem deadline, which defaults to 180000 ms.

`UNKERNEL_LAB_VSCODE_WORKSPACE` and `UNKERNEL_LAB_VSCODE_ARCH` select the expected workspace and guest architecture.
The defaults are `/home/student/lab` and `aarch64`. `UNKERNEL_LAB_VSCODE_COURSE=1` checks the running observability stack, Python hover/completion/definition, Markdown diagnostics, and HTTP responses through the app and OpenObserve port forwards.
The QEMU CI runner loads this probe from the checkout with `--extensionDevelopmentPath` in an isolated desktop profile.
[QEMU CI procedure](#run-the-qemu-ci-checks)

Require a fresh report with `passed: true` and each asserted observation.
For the clone-first checkout, use the workspace-specific language probe described in [repeat the QEMU exercise checks](#repeat-the-qemu-exercise-checks).

#### Python hover

Clone the observability workload on the test guest and run its setup to prepare the locked `.venv`.
Use the preloaded Python and Pylance extensions.
Open the checkout as the workspace root in the isolated desktop profile.
For example, with `test_dir` set to the absolute path of the configured profile's test directory and `ssh_alias` set to its Remote-SSH destination, run this from the repository root.

```sh
UNKERNEL_LAB_VSCODE_AUTORUN=1 \
UNKERNEL_LAB_VSCODE_HOVER=1 \
UNKERNEL_LAB_VSCODE_REPORT="$test_dir/hover-01.json" \
  code --new-window --user-data-dir "$test_dir/editor-data" \
    --extensions-dir "$test_dir/editor-extensions" \
    --extensionDevelopmentPath="$PWD/tests/editor-probe" \
    --folder-uri "vscode-remote://ssh-remote+${ssh_alias}/home/student/observability"
```

Hover mode opens `app/main.py` and checks the effective hover setting and provider output for `database`, `httpx.AsyncClient`, and `psycopg.AsyncConnection`.
Each symbol has up to 120 s to return matching content.
The host-side report records elapsed seconds and returned content for each symbol.
Require a fresh `startedAt`, `passed: true`, and three passing entries in `hover.results`.
Use a new report path for each run.
To check the visible tooltip, also hover over each symbol in the editor and confirm that the tooltip replaces “Loading…” with the Python signature.
Hold the configured modifier if `editor.hover.enabled` is `onKeyboardModifier`.

On a sandboxed host or a two-vCPU guest, the isolated profile may need `"chat.disableAIFeatures": true` and a longer `remote.SSH.connectTimeout` to keep Copilot startup from competing with Pylance.
If the default runtime directory is read-only, or the scratch path is too long for a Unix socket, set `XDG_RUNTIME_DIR` to a short writable directory.
These are host-only settings: record them with the report. `tests/vscode_smoke.prepare_desktop` accepts them in `desktop_settings`.
The 2026-12-08 department pilot passed with AI features disabled in **15.5 s**.

### Sample host memory

In the host process namespace, identify the launcher, isolated editor and browser PIDs.
Replace the example PIDs below.

```sh
mkdir -p .scratch/logs
python3 tools/memory_sample.py .scratch/logs/desktop-memory.csv 120 \
  launcher=12345 editor=12346 browser=12347 > .scratch/logs/desktop-memory.json
```

The sampler includes descendants and deduplicates overlapping process trees.
RSS counts shared pages in each process, and PSS apportions them.
PSS is empty when a selected process cannot be read.
Check that all three process groups stayed present over the reported interval.
Host available memory also includes unrelated workloads.
SIGINT and SIGTERM write the final summary.

## Interrupted runs

A build or probe can outlive the terminal that started it.
Before starting another run, check for its processes and for the trial directory it printed under `.scratch/`.
The directory holds that run's serial and runner logs, overlays, seeds and probe reports; inspect them before reusing a disk and keep them private.
The runners create a fresh trial directory per invocation, so a new run never reuses an earlier guest disk.
