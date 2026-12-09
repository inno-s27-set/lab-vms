# Course lab status

Updated 2026-12-09 Moscow.
See the [remaining work](plan.md), its tracked tasks in Backlog (`backlog task list --status "To Do" --plain`), and the [testing runbook](testing.md).

On 2026-12-09 Moscow, markdownlint was removed from the guest preload (four Python extensions remain) and from maintainer linting, which is ESLint-only on the host.
The desktop probe no longer checks Markdown lint.
Fresh-guest image and probe revalidation remains pending; the dated entries below describe the previous five-extension profile.

## QEMU CI checks on 2026-12-07 Moscow

For manual image builds and release builds, both QEMU jobs are configured to run the student-shell and writable VS Code preload checks, the desktop Remote-SSH course probe, and the Compose persistence and NixOS rebuild and rollback checks before image upload.
The x86-64 job uses KVM and the ARM64 job uses TCG.
Each uses a pinned Linux desktop build for its architecture and uploads its own editor report.
Pull requests run the source checks.
[Workflow](.github/workflows/ci.yml) · [CI checks](testing.md#run-the-qemu-ci-checks)

Local workflow lint, shell and probe syntax, Compose rendering, the Python lock check, and four app unit tests passed.
The sandbox blocked the local Nix daemon and the initial QEMU loopback listener.
With loopback access, a fresh x86-64 KVM overlay passed pinned SSH, rootless Docker, and the writable VS Code preload and checkout checks across reboot.
Hosted results for the full workflow remain pending on both runners.
[Local preload evidence](vms/qemu/VALIDATION.md#ci-preload-check-on-2026-12-07-moscow)

The x86-64 KVM integration run on the verified image from CI run `47844687687` passed cold Compose startup, record and event persistence after Compose down/up, and a student rebuild and rollback across two reboots.
Exercise setup used the temporary IPv4 DNS relay on this host.
[Integration evidence](vms/qemu/VALIDATION.md#compose-persistence-and-rebuild-on-2026-12-07-moscow)

The desktop probe now loads from the checkout so VS Code activates it in the isolated profile.
On the same KVM guest, the corrected run passed Remote-SSH preload reuse, editing, all four Compose services in the integrated terminal, Python hover/completion/definition, Markdown lint, and HTTP through both forwards.
The guest shut down cleanly with the stack running.
[Desktop evidence](vms/qemu/VALIDATION.md#desktop-vs-code-and-compose-on-2026-12-07-moscow)

## Unkernel CI editor check on 2026-12-07 Moscow

The ARM64 Unkernel image job now stages the pinned four-vCPU launcher from a fresh checkout and runs the desktop Remote-SSH course probe before uploading the image and checksum.
The runner verifies the five preloaded extensions, checks record and event persistence across relaunch, and uploads the editor report as `unkernel-aarch64-vscode-report`.
Workflow lint and all six archived launcher instance tests passed locally.
On the downloaded ARM64 image, a fresh guest passed pinned SSH, all five preloaded extensions and cold Compose startup.
Two probes hit the original 30 s SSH command deadline.
With a 180 s deadline for Unkernel, a retry on the disposable disk passed native imports and verified PostgreSQL record 1 and its OpenObserve event before a clean shutdown.
After relaunch, pinned SSH saw a changed boot ID and verified the same record and event.
Remote-SSH reused the installed server, saved a remote edit and saw all four Compose services in the terminal.
The extension host missed its startup deadline and the report failed at Python hover.
The guest powered off cleanly and its data disk passed a read-only ext4 check.
With VS Code AI features disabled, the retry reached Python and Pylance activation and passed the edit and terminal checks.
The first hover still timed out after Pylance started its language server late.
Clean shutdown and the disk check passed again.
The runner now verifies clean shutdown even when a check fails.
Hosted validation remains open.
[Workflow](.github/workflows/ci.yml) · [Local evidence](vms/unkernel/VALIDATION.md#ci-editor-trial-on-2026-12-07-moscow) · [Editor check procedure](testing.md#run-the-unkernel-ci-editor-check)

| Target                    | Latest evidence                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 | Open checks                                                                                                                                                                                                                                                                                          |
| ------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| QEMU/KVM                  | On 2026-12-07 Moscow, the downloaded x86-64 image passed cold Compose, rebuild and rollback, and desktop Remote-SSH course checks. Public GitHub clone and fetch passed on a separate clone with a temporary Git address override after the default resolver failed. [Git evidence](vms/qemu/VALIDATION.md#x86-64-git-on-2026-12-07-moscow)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     | Repeat outbound Git, registry, PyPI and Nix cache access on other host networks and run the revised hosted workflow.                                                                                                                                                                                 |
| QEMU/HVF on Apple Silicon | On 2026-12-06 Moscow, the downloaded ARM64 candidate booted in QEMU TCG on x86-64 Linux with four guest vCPUs. NoCloud student SSH, rootless Docker, and a student-home test file survived reboot. A fresh VS Code 1.148.0 desktop profile reused the preloaded server and passed the remote edit and integrated terminal probe. [Boot evidence](vms/qemu/VALIDATION.md#downloaded-arm64-artifact-boot-on-2026-12-06-moscow) · [Editor evidence](vms/qemu/VALIDATION.md#arm64-desktop-remote-ssh-on-2026-12-06-moscow)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          | Verify rebuild and rollback, test a different desktop version, and run the course checks with HVF on physical Apple Silicon. [Plan](plan.md#apple-silicon-image-and-release)                                                                                                                         |
| Unkernel                  | On 2026-12-06 Moscow, the hosted clone-first ARM64 image booted with four vCPUs on x86-64 Linux and passed the desktop VS Code 1.148.0 Remote-SSH edit and terminal probe. The observability Compose retry started with zero cached images and reached both guest HTTP health endpoints in **7 min 21.103 s** with four native ARM64 images. The first PostgreSQL record and its OpenObserve event survived a clean guest restart. [Editor validation](vms/unkernel/VALIDATION.md#downloaded-clone-first-artifact-on-2026-12-06-moscow) · [Compose timings](vms/unkernel/VALIDATION.md#observability-compose-check-on-2026-12-06-moscow)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        | Keep Unkernel as a reference during the QEMU pilot. Rebuild and rollback, Compose down/up persistence, Docker limit enforcement, editor language and forwarding checks, and laptop memory and platform checks remain open for the clone-first image. [Unkernel notes](testing.md#unkernel-reference) |
| Department VMs            | On 2026-12-08 Moscow, the Hyper-V pilot guest was reinstalled at 10.93.26.233: Gen2 UEFI with Secure Boot disabled, 2 vCPU, 3.7 GiB RAM and a 60 GiB GPT disk. nixos-anywhere installed the disko GPT/ESP layout, the Hyper-V initrd modules, KVP/heartbeat and the pilot's static networking. The installed NixOS 26.11 booted twice with `eth0` at 10.93.26.233, zero failed units, student and lab-admin key access, passwordless sudo, refused root login, rootless Docker and Compose 5.7.1, and accepted a `nixos-rebuild test --flake .#hyperv-pilot`. On the same guest, the checked-in observability exercise pulled and built four images and reached healthy in **110 s**; record 1 and its OpenObserve event survived Compose down/up and a reboot. The isolated VS Code 1.148.0 Remote-SSH course probe passed in **15.5 s** with preload reuse, the remote edit, all four terminal services, Python hover/completion/definition, Markdown lint and both forwards. The smoke runner still stops at the 2-vCPU count. [Platform and provisioning](vms/department.md#platform) · [Hyper-V instructions](vms/hyperv/README.md) · [Pilot checks](vms/hyperv/VALIDATION.md#compose-and-remote-ssh-on-2026-12-08-moscow) | Raise the pilot to 4 vCPU and 4 GiB, repeat the timings, and measure concurrent first-use load. Per-VM key rotation, desktop/server/extension upgrades, the guest mount check and the student-shell check remain open.                                                                               |

## Department pilot Compose and editor checks on 2026-12-08 Moscow

The Hyper-V pilot guest at 10.93.26.233 passed the Compose and editor checks.
The smoke runner stopped at its four-vCPU expectation; the guest has 2 online vCPUs.
The reinstall replaced the Ubuntu host keys, so the pinned scratch connection used the new ED25519 fingerprint `SHA256:SyqN7NsTJcC7JB28D+RgzVLYQOdIxU+FzSFGrhQNiq4`; the existing `~/.ssh/set-uni` student key authenticated.

The checked-in observability exercise built and started all four services from no cached images in 110 s.
A Compose down/up restart took 20 s, and record 1 and its matching OpenObserve event survived that cycle and a reboot.
Student SSH returned in about 30 s and the four containers restarted automatically.
The pinned VS Code 1.148.0 preload and its five extension versions matched the built profile before and after the isolated desktop course probe.
Its report passed in 15.5 s with the remote edit, the four terminal services, Python hover/completion/definition, Markdown lint and both HTTP forwards, and Remote-SSH reused the installed server.
[Validation](vms/hyperv/VALIDATION.md#compose-and-remote-ssh-on-2026-12-08-moscow)

## Student shell on 2026-12-07 Moscow

The shared module configures Zsh and Starship for QEMU, Unkernel and department VMs that import the student profile.
Zsh saves 10,000 history entries in `~/.zsh_history`.
Before the first-login fix, the all-systems flake check passed, the department sample evaluated, and the packaged rebuild source reproduced all three guest configurations.
The pinned x86-64 binaries and generated startup files passed an isolated prompt and history check across two sessions.
The pinned ARM64 binaries passed architecture checks.
[Student shell module](vms/student-shell.nix)

The first x86-64 offline QCOW2 passed `qemu-img check` and a fresh four-vCPU TCG guest reached NoCloud student SSH in 150.6 s.
The shell probe found Starship after Zsh's first-run wizard interrupted its input.
The probe stopped before reboot.
The non-interactive SSH check passed and the seeded `~/nixos-config` contained `student-shell.nix`.
The original image, checksum and guest log are under `.scratch/student-shell.9UhCC7/`, and the console logs are under `.scratch/qemu-smoke-x86_64.vgd8sebv/`.

The current module seeds a comment-only `.zshrc` to skip the wizard.
An isolated test with pinned systemd 262.2 verified that the creation-only rule writes a missing file and preserves the contents and `0600` mode of an existing file.
The corrected configuration passed `nix flake check --offline --no-build --all-systems path:./vms`.
The packaged source seeded a clean Git checkout and reproduced all three guest system derivations.
The department sample evaluated with Zsh, Starship, completion and persistent history on both x86-64 and ARM64.
These source checks are under `.scratch/student-shell-source.CbozmM/`.

On 2026-12-07 Moscow, the hosted run at `227c1d9` passed the student shell gate on x86-64 KVM and ARM64 TCG before uploading both QEMU images.
Both guests passed interactive Zsh, Starship and completion checks and retained history and a customized `.zshrc` across reboot.
The same run checked and uploaded the ARM64 Unkernel ext4 image.
The downloaded Unkernel archive and root image passed both SHA-256 checks and a read-only ext4 check.
The Unkernel guest and department pilot shell checks remain open.
GitHub set the three artifacts to expire on 2027-02-05.
[Hosted evidence](vms/qemu/VALIDATION.md#hosted-student-shell-checks-on-2026-12-07-moscow) · [Test procedure](testing.md#boot-a-qemu-image-and-run-the-checks-automatically)

On 2026-12-08 Moscow, the shared shell module gained autosuggestions, syntax highlighting, additional completions and history substring search.
The all-systems flake evaluation passed, and the x86-64 QEMU system closure built with the four plugin packages without file collisions.
The same module was built and activated temporarily on the department pilot; an interactive login confirmed the four plugins, their widgets and Up/Down bindings, and the `_node` completion.
The original generation was restored and the temporary checkout removed.
The QEMU boot checks and the ARM64 and Unkernel runtime checks remain pending.
[Pilot evidence](vms/hyperv/VALIDATION.md#zsh-plugins-on-2026-12-08-moscow) · [Shell checks](tests/qemu-smoke.py)

At 17:35 MSK on 2026-12-07, the x86-64 retry had installed the closure and assembled the partitioned raw disk.
The corrected QCOW2 output link was still pending.
The separate ARM64 TCG builder had passed the overlay integrity check and reached pinned SSH after 198.8 s, with 28 GiB free in its 35 GiB guest root filesystem.
Corrected ARM64 artifacts and fresh-guest results on all targets remained pending at the time of this record.
The department shell still needs a pilot login.
[QEMU build evidence](vms/qemu/VALIDATION.md#student-shell-build-attempts-on-2026-12-07-moscow) · [Hosted shell evidence](vms/qemu/VALIDATION.md#hosted-student-shell-checks-on-2026-12-07-moscow)

The image-build workflow now requires a boot and SSH smoke pass before either QEMU image is uploaded.
On 2026-12-07 Moscow, the automation passed locally on the downloaded x86-64 image with KVM and TCG and on the downloaded ARM64 image with TCG.
Each run confirmed four online vCPUs, rootless Docker, a changed boot ID and a persistent Git checkout.
The shared SSH checks also passed across restart on ARM64 Unkernel using the retained launcher.
[QEMU procedure](testing.md#boot-a-qemu-image-and-run-the-checks-automatically) · [QEMU evidence](vms/qemu/VALIDATION.md#ci-qemu-smoke-runner-on-2026-12-07-moscow) · [Unkernel evidence](vms/unkernel/VALIDATION.md#automated-ssh-smoke-checks-on-2026-12-07-moscow)

On 2026-12-07 Moscow, the first hosted run passed x86-64 KVM boot, SSH and checkout persistence across reboot, then uploaded the checked disk.
The ARM64 QEMU disk passed its integrity check, but QEMU stopped before guest boot because the runner lacked `efi-virtio.rom`.
The upload gate skipped the ARM64 QEMU artifact.
The ARM64 Unkernel disk passed its ext4 check and uploaded.
The later run at `227c1d9` passed ARM64 TCG with the ROM package installed.
[Hosted evidence](vms/qemu/VALIDATION.md#hosted-qemu-smoke-checks-on-2026-12-07-moscow)

The hosted workflow validated disk integrity for the KVM recipe on x86-64 and the offline recipe on ARM64.
The downloaded ARM64 disk passed NoCloud SSH in local QEMU.
Rebuild checks on the offline recipe remain pending.
[Offline assembly evidence](vms/qemu/VALIDATION.md#offline-disk-assembly-prototype-on-2026-12-05-moscow)

The workflow builds on published releases and on manual dispatch, and uploads each checked QCOW2 with a SHA-256 manifest.
The images include the pinned VS Code preload.
On 2026-12-05 Moscow, a manual run uploaded both disks, and maintainer downloads passed the archive digest, `sha256sum -c` and `qemu-img check`.
The artifacts expire on 2027-03-05.
Both downloaded disks passed NoCloud SSH in local QEMU.
Student-account download remains open.
[Download evidence](vms/qemu/VALIDATION.md#release-artifact-download-on-2026-12-05-moscow) · [Procedure](testing.md#download-and-verify-the-qemu-images)

Both local image recipes share the [nixpkgs lock](vms/flake.lock) at `3fa8acbc070d` and set `system.stateVersion = "26.11"`.
The all-systems flake check passed without building the images.
The local image recipes enable flakes and package the shared VM flake in `/etc/nixos`.
The extension catalog is locked at `8689236c7e2d`, and the shared preload pins VS Code 1.148.0 for x86-64 and ARM64.
Offline source checks showed that the packaged flake reproduces both system derivations and picks up edits to `configuration.nix`.
The preload-only QEMU image built and passed `qemu-img check` and a fresh-clone extension check; the standard image and runtime installer were retired.
The hosted ARM64 image includes the preload.
The remote server CLI listed all five course extensions before and after the first desktop connection to the ARM64 guest in QEMU TCG.
The course editor features still need validation on ARM64.
[VM build flake](vms/README.md#build-an-image)

The `qemu-image` package is available for x86-64 with guest configuration `qemu`, and for ARM64 with `qemu-aarch64`.
The disks are named `qemu-x86_64.qcow2` and `qemu-aarch64.qcow2`.
The ARM64 `unkernel-image` uses the `unkernel` configuration, with `unkernel-aarch64` as its hosted artifact name.
On 2026-12-05, the local image recipes switched to taking the locked nixpkgs path from the VM flake, and the Unkernel configuration assertions moved into the flake's checks.
The offline all-systems flake check passed with image builds disabled.

The offline all-systems check also passed after moving the shared helpers into `vms/rebuild/` and `vms/vscode/`.
Both image derivations reference the packaged source, which reproduces both checkout system derivations and picks up an edit to `configuration.nix`.
The department's direct module imports evaluated with the locked VS Code preload.
These were source checks with image builds disabled.
[Rebuild source list](vms/rebuild/source.nix)

The QEMU and Unkernel configurations now include first-boot seeding of a student-owned Git repository at `~/nixos-config` from the packaged flake.
On 2026-12-06 Moscow, the all-systems flake check passed with builds disabled.
The seed script created a clean baseline commit in a test home.
The Git checkout reproduced all three system derivations, picked up a staged module, and kept local edits and commits when the script ran again.
Source-check evidence is in `.scratch/nixos-config-validation.blGGQa/check.log`.
On 2026-12-07 Moscow, the first boot of the current configuration on an x86-64 KVM clone seeded a clean, student-owned repository and recognized a newly staged NixOS module in offline flake evaluation.
The student's commit and the observability checkout survived reboot.
Activation from the checkout, rollback and first boot from a newly assembled image remain open.
[x86-64 guest evidence](vms/qemu/VALIDATION.md#student-configuration-repository) [Student workflow](vms/README.md#change-the-nixos-configuration) · [Rebuild check](vms/README.md#verify-guest-rebuilds)

The QEMU flake now builds a 1.63 GiB zlib-compressed QCOW2 with a 20 GiB virtual disk.
It passed `qemu-img check`.
Three fresh KVM boots per image on an NVMe host had median SSH times of 20.39 s for the 4.66 GiB original template and 20.90 s for its zlib conversion.
The difference was about one polling interval.
A fresh clone of the compressed flake image passed desktop Remote-SSH edit and terminal checks using its preloaded server.
Rootless Compose built the app and started all four services with the temporary IPv4 DNS relay.
A record and its OpenObserve event persisted across reboot after stopping and restarting Compose.
[Compression trial](vms/qemu/VALIDATION.md#qcow2-compression-trial-on-2026-12-03-moscow)

The retired Go prototype and its maintainer probes were removed from the checkout.
Local build artifacts and test evidence are retained under `.scratch/`.

Students clone course repositories inside the guest, with host file sharing disabled.
Source review confirmed that the documented QEMU boot command and pinned Node launcher attach virtual disks for guest storage.
Offline evaluation on 2026-12-03 Moscow confirmed that neither local NixOS configuration declares host-directory mounts or automounts.
The Node Unkernel `/home` bind mount uses its persistent guest disk.
The department platform still needs the guest mount check during the pilot.
[Student file workflow](vms/README.md#get-the-exercise-files)

The standalone observability checkout provides a Python 3.13 development shell for x86-64 and ARM64 Linux.
The shell gets uv 0.13.10 from locked nixpkgs, and `pyproject.toml` pins that exact version for the app image build; the flake fails evaluation if the two differ.
Earlier validation ran the lock with both the shell and Docker's uv 0.13.12.
Setup reruns and all four application tests passed on the host and in a fresh QEMU clone.
All four Compose services reached healthy under rootless Docker using the temporary IPv4 DNS relay.
A source-only rebuild on the host reused the uv and dependency layers.
The hosted ARM64 Unkernel image passed the locked setup, lock check and four app tests with shell uv 0.13.10, and built the app image with uv 0.13.13.
The course Git URL and student-account access are pending.
[Fixture source](fixtures/lab-observability/README.md) · [QEMU validation](vms/qemu/VALIDATION.md#observability-toolchain-on-2026-12-03-moscow) · [Unkernel validation](vms/unkernel/VALIDATION.md#observability-compose-check-on-2026-12-06-moscow)

On 2026-12-07 Moscow, the observability app switched to a uv builder and a non-root runtime.
The venv stays at `/opt/venv` so the Compose source mount at `/app` can support live reload.
On x86-64 Linux, Docker built the image with uv 0.13.13.
The runtime imported the native dependencies as a non-root user without uv installed, and a source-only rebuild reused the dependency layer.
The lock check and four app tests passed in the exercise dev shell.
An isolated host Compose run passed HTTP health checks, reloaded an edit to `main.py`, and saved and read a PostgreSQL record through Caddy.
OpenObserve accepted the app's event.
The app log is in `.scratch/observability-multistage.agmPYi/app.log`.
The new image still needs a guest run on the course targets.
[App Dockerfile](fixtures/lab-observability/app/Dockerfile)

On 2026-12-08 Moscow, the fixture pinned `required-version` to `==0.13.10`, the locked nixpkgs uv.
The shell assertion evaluated, shell uv 0.13.10 passed `uv lock --check` and the four app tests, and a local Docker image build installed uv 0.13.10 and ran the locked sync.
The QEMU and Unkernel guest runs above predate the pin and were not repeated.
