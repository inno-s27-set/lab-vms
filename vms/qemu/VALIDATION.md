# QEMU/KVM VM validation

The current target is x86-64 QEMU/KVM with UEFI, four vCPUs, 4096 MiB RAM and a 20 GiB virtual disk.
The department hypervisor remains open.
[Acceptance plan](../../plan.md#local-qemu)

## CI preload check on 2026-12-07 Moscow

The revised smoke runner booted the retained x86-64 offline image in a fresh four-vCPU, 4096 MiB QEMU TCG overlay with restricted guest networking.
It verified pinned student SSH after **179.0 s**.
On that boot the student owned the writable VS Code profile, the 1.148.0 server and bootstrap matched the built preload, and the server CLI registered all five pinned extension versions.
The across-reboot result was pending at that point.
This run used the earlier offline image and the SSH preload check.

A separate fresh KVM overlay completed the SSH smoke and preload checks on the same base.
Pinned SSH took **64.7 s** on first boot and **37.4 s** after reboot.
Both boots verified the writable server and all five pinned extension versions, four online vCPUs, rootless Docker, and no failed system units.
The checkout and commit survived reboot, and `qemu-img check` passed after power-off.
The offline base SHA-256 was `e2a3d785e3198b6d77be3621eb77a36d21719fd17561b2e1450d4f16b48e5c54`.

Local evidence is in `.scratch/qemu-smoke-x86_64.9preufmn/` (TCG) and `.scratch/qemu-smoke-x86_64.ggq8m3t_/` (KVM).
[CI checks](../../testing.md#run-the-qemu-ci-checks)

## Compose persistence and rebuild on 2026-12-07 Moscow

The x86-64 image from [CI run 47844687687](https://github.com/inno-s27-set/lab-vms/actions/runs/47844687687) passed `SHA256SUMS` and `qemu-img check`.
A fresh 4-vCPU, 4096 MiB KVM overlay booted to pinned student SSH in **40.4 s**.
Exercise setup and image pulls used the temporary IPv4 DNS relay after the guest's default resolver failed.
The suite built the current observability app under rootless Docker, verified its native x86-64 Python imports, and found the first PostgreSQL record and its matching `record.created` event in OpenObserve.
Both persisted after Compose down/up.

The student tested and switched a staged NixOS module, committed it, and rebooted into the new generation.
Pinned SSH returned after **30.4 s**.
After rollback, SSH returned after **23.3 s** and the guest booted the original generation with the student's commit still in Git.
Both reboots retained the original record and event.
The guest powered off and its overlay passed `qemu-img check`.

The image and run log are under `.scratch/ci-current-image.ai6g3H/`.
The overlay and serial logs are in `.scratch/qemu-integration-x86_64.qsmun6e2/`.

## Desktop VS Code and Compose on 2026-12-07 Moscow

The earlier x86-64 offline image also started the stack in a fresh four-vCPU, 4096 MiB TCG overlay.
Its four container images reported `linux/amd64`.
The first PostgreSQL record and matching OpenObserve event survived reboot with Compose running.
That trial used the temporary IPv4 DNS relay and the current comment-only `.zshrc` to skip the first-login wizard on the older image.
Its serial and Compose logs are under `.scratch/qemu-vscode-x86_64.8_i6lo3j/`.

VS Code initially marked the probe extension as removed because the harness had copied it into a profile with an existing extension registry.
The harness now loads the probe with `--extensionDevelopmentPath`.
The retry booted the current CI artifact's KVM integration overlay with guest outbound networking restricted.
It verified the original record and event before connecting with VS Code 1.148.0 and Remote-SSH 0.128.0.
Remote-SSH reported finding the server, and the server and bootstrap hashes and inodes and all five extension versions matched before and after the connection.

The corrected probe reported `passed: true` in **13.0 s** from activation.
It saved a remote edit, saw all four Compose services from the integrated terminal, passed all three Python hover checks, resolved the psycopg definition into the locked `.venv`, found `AsyncClient` in completion, and detected and cleared Markdown MD001.
The app `/health` and OpenObserve `/healthz` returned healthy responses through the desktop forwards.
Clean power-off with the stack running took **3.1 s** from the SSH shutdown request to QEMU exit.
The overlay passed `qemu-img check` afterward.

The final report and Remote-SSH log are under `.scratch/qemu-editor-continuation.bqwldhi0/`.
The launcher and shutdown timing are in `.scratch/ci-current-image.ai6g3H/kvm-desktop-retry.log`.

## Hosted student shell checks on 2026-12-07 Moscow

The manual run on `ci/student-shell-227c1d9` built commit `227c1d9`.
Both base images passed `qemu-img check`.
The runner booted each candidate with UEFI, four vCPUs, 4096 MiB RAM, a fresh overlay and NoCloud seed.
SSH used the guest host key verified from the serial console.
The table measures QEMU launch to authenticated student SSH on each boot.
The ARM64 runner installed `ipxe-qemu` before launching QEMU.
[Actions run](https://github.com/inno-s27-set/lab-vms/actions/runs/47844687687)

| Guest and accelerator | Runner image version                 | First SSH | SSH after reboot |
| --------------------- | ------------------------------------ | --------: | ---------------: |
| x86-64 KVM            | `ubuntu-24.04`, `20261129.29.1`      |    22.3 s |           23.2 s |
| ARM64 TCG             | `ubuntu-24.04-arm`, `20261129.199.1` |   141.6 s |          111.5 s |

Both guests passed quiet non-interactive SSH, interactive Zsh and Starship, Git and Nix completions, and history across reconnect and reboot.
The customized `.zshrc` retained its contents, owner and mode after reapplying tmpfiles and rebooting.
The shared SSH checks and Git checkout persistence passed, both guests powered off cleanly, and both overlays passed `qemu-img check`.
The workflow uploaded both QCOW2 images and their SHA-256 manifests.
The ARM64 Unkernel job passed its ext4 integrity check and uploaded its image.
GitHub lists 2027-02-05 as the expiration date for all three artifacts.
Job logs are under `.scratch/actions-smoke-47844687687/`.

## Student shell build attempts on 2026-12-07 Moscow

The corrected x86-64 offline build installed the pinned guest closure and assembled the partitioned raw disk. `qemu-img convert` failed with `No space left on device` at output byte offset 1,041,301,504.
The `qemu-image-preserve` output link was absent.
The earlier QCOW2 in the same scratch directory passed disk integrity and booted in x86-64 TCG, but the Zsh wizard interrupted the first interactive login before the history and reboot checks.

The ARM64 build attempt used QEMU 8.2.2 TCG on an Intel i7-1165G7 Linux host, with four guest vCPUs, 4096 MiB RAM and a separate builder overlay.
The first builder boot reached authenticated SSH in 218.4 s and failed to resolve `cache.nixos.org`.
A fresh builder overlay reached SSH in 219.7 s.
The temporary DNS relay reached the Nix cache and the build began copying its closure into the offline assembly root.
SSH then timed out.
The test harness sent SIGTERM to QEMU after the 90 s poweroff wait expired.
The cause of the SSH timeout is unconfirmed.
There was no corrected ARM64 image available for a boot check.

The build logs are under `.scratch/student-shell.9UhCC7/`.
The second ARM64 builder overlay and console are under `.scratch/student-shell-arm-builder.bvigw4yp/`.

The tracked `--student-shell` runner rejected the earlier x86-64 QCOW2 after verified SSH at 42.5 s.
The non-interactive check passed, and the first interactive login displayed the Zsh wizard.
The runner exited with status 1 and saved the transcript under `.scratch/qemu-smoke-x86_64.81zdp_o0/`.
`actionlint` passed on the updated workflow.

At 17:35 MSK the x86-64 retry had installed the closure and assembled the raw disk.
The corrected output link was pending.
A separate 36 GiB ARM64 builder overlay used the stopped builder disk as its read-only backing.
The overlay passed `qemu-img check` before restart, then reached verified SSH in 198.8 s with four vCPUs, 4096 MiB RAM and 28 GiB free in the guest.
The new build and runner logs are under `.scratch/student-shell-resume.wLStny9L/`.
[Shell check procedure](../../testing.md#boot-a-qemu-image-and-run-the-checks-automatically)

## CI QEMU smoke runner on 2026-12-07 Moscow

The CI smoke runner was exercised locally against both QCOW2 files from run `47539018234` using QEMU 8.2.2 on an Intel i7-1165G7 Linux host.
Each guest used four vCPUs, 4096 MiB RAM, a fresh overlay and NoCloud seed, and a console-verified SSH key.
QEMU restricted networking to the loopback SSH forward and attached no host directories.
The runs overlapped on the same host.
The table measures QEMU launch to authenticated SSH with the provisioned hostname.

| Guest and accelerator | First SSH | SSH after reboot |
| --------------------- | --------: | ---------------: |
| x86-64 KVM            |    36.6 s |           37.4 s |
| x86-64 TCG            |   161.1 s |          133.5 s |
| ARM64 TCG             |   244.3 s |          154.7 s |

All three guests passed the shared smoke checks on both boots, kept their Git commit and tracked file across reboot, and powered off cleanly.
The overlays passed `qemu-img check`.
The downloaded base files passed their SHA-256 manifests.
The updated image-build workflow passed `actionlint`.
Local logs are in `.scratch/qemu-smoke-x86_64.wdydsbce/`, `.scratch/qemu-smoke-x86_64.yssekjaa/` and `.scratch/qemu-smoke-aarch64.6lachp94/`.

A second local pass used the same downloaded images and fresh overlays, with the x86-64 KVM and ARM64 TCG runs overlapping.
The x86-64 guest reached SSH in 22.4 s on first boot and 23.3 s after reboot.
The ARM64 guest took 143.4 s and 108.3 s.
Both runs passed, including checkout persistence, clean poweroff and overlay integrity.
Logs are in `.scratch/qemu-smoke-x86_64.ppa72ejp/` and `.scratch/qemu-smoke-aarch64.m8s7km46/`.
[Runner procedure](../../testing.md#boot-a-qemu-image-and-run-the-checks-automatically)

## Hosted QEMU smoke checks on 2026-12-07 Moscow

The manual workflow ran from `main` at `ef83889` with Nix 2.35.2.
Both QEMU candidates passed `qemu-img check` before the four-vCPU, 4096 MiB boot trials.
Build step time includes the integrity check and artifact staging.
SSH times measure authenticated student SSH with the provisioned hostname.
[Actions run](https://github.com/inno-s27-set/lab-vms/actions/runs/47710224480)

| Guest and accelerator | Runner and image version             | Build step | Boot and upload result                                                                                                                                                                                                            |
| --------------------- | ------------------------------------ | ---------: | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| x86-64 KVM            | `ubuntu-24.04`, `20261129.29.1`      | 4 min 22 s | SSH in 22.3 s on first boot and 23.2 s after reboot. Both smoke passes, checkout persistence and overlay integrity passed before upload. [Job](https://github.com/inno-s27-set/lab-vms/actions/runs/47710224480/job/146273943927) |
| ARM64 TCG             | `ubuntu-24.04-arm`, `20261129.199.1` | 4 min 41 s | QEMU exited before guest boot because `efi-virtio.rom` was missing. Upload was skipped. [Job](https://github.com/inno-s27-set/lab-vms/actions/runs/47710224480/job/146273943668)                                                  |

The workflow installs dependencies with `--no-install-recommends`.
Ubuntu's `ipxe-qemu` package supplies the missing virtio ROM.
The Unkernel job on the same ARM64 runner image passed `e2fsck -fn` and uploaded its ext4 image.
Job logs are in `.scratch/actions-smoke-47710224480/`.
[Ubuntu package files](https://packages.ubuntu.com/noble/all/ipxe-qemu/filelist) · [Unkernel job](https://github.com/inno-s27-set/lab-vms/actions/runs/47710224480/job/146273943923)

## Automated SSH smoke checks on 2026-12-07 Moscow

The shared smoke runner passed on the x86-64 QCOW2 downloaded from run `47539018234`.
QEMU 8.2.2 used TCG on Linux with UEFI, four vCPUs, 4096 MiB RAM, a dedicated overlay and a NoCloud seed.
SSH was bound to loopback and pinned to the host key fingerprint from the guest console.
The runner confirmed four online vCPUs, zero failed system units, rootless Docker and a working Compose CLI.
It reconnected after reboot, observed a changed boot ID and confirmed the same Git commit on the persistent overlay.
The guest powered off cleanly and `qemu-img check` passed.
Logs are in `.scratch/vm-smoke-qemu.6nLUvh/`.
[Smoke check procedure](../../testing.md#run-the-vm-smoke-checks)

## x86-64 Git on 2026-12-07 Moscow

The downloaded `qemu-x86_64.qcow2` from run `47539018234` passed its SHA-256 manifest and `qemu-img check`.
QEMU 8.2.2 booted it with KVM, UEFI, four vCPUs and 4096 MiB RAM on an Intel i7-1165G7 Linux host.
The test used a dedicated QCOW2 overlay and NoCloud seed, with host file sharing disabled.
The first boot and the reboot each reached student SSH with the verified host key in **23 s**.

Git 2.56.1 ran as `student` on the guest's ext4 disk.
The student cloned a test repository, created a branch, staged and committed an edit, pushed to a bare repository on the guest, and fetched the branch back.
The commit matched at both ends, `git fsck --full` passed, and the branch, commit and checkout files survived reboot.

With the default QEMU resolver at `10.0.2.3`, the guest could not resolve `github.com`.
A retry with a host-resolved IPv4 address supplied through Git's per-command `http.curloptResolve` cloned the public `octocat/Hello-World` repository over HTTPS in **0.893 s**, fetched from origin, and passed `git fsck --full`.
Course repository access with student credentials still needs a test once its URL is available.
The guest powered off cleanly and the overlay passed `qemu-img check`.
Logs are in `.scratch/qemu-x86-git.4PA7Cn/`.

### Student configuration repository

A separate four-vCPU KVM overlay of the downloaded image booted the current NixOS configuration using `nixos-rebuild boot --elevate=sudo`.
The rebuild fetched 12 paths from the Nix cache, totaling 1.8 MiB downloaded, using a temporary address override for `cache.nixos.org`.

On first login to the updated generation, `~/nixos-config` was writable and owned by `student`.
Its clean baseline commit matched the source used to build the generation, and its flake evaluated offline to the running system.
The student staged a new NixOS module, verified its setting with offline flake evaluation, committed it, and cloned the observability exercise from a local Git bundle over the guest SSH connection.
The clean configuration repository and the exercise checkout survived reboot.
Both systemd managers reported zero failed units.
The guest powered off cleanly and the overlay passed `qemu-img check`.
The checkout activation and rollback sequence and first boot from a newly assembled image remain open.
Logs are in `.scratch/qemu-x86-git.4PA7Cn/updated.1MfKbA/`.

## Downloaded ARM64 artifact boot on 2026-12-06 Moscow

The downloaded `qemu-aarch64.qcow2` from artifact `15940254117` passed its SHA-256 manifest and `qemu-img check`.
On an x86-64 Intel i7-1165G7 Linux host, QEMU 8.2.2 used TCG, the `virt` machine, `cortex-a72`, a RAM framebuffer, four vCPUs, 4096 MiB RAM, and AAVMF 2024.02.
The test used a fresh QCOW2 overlay and firmware variables, a read-only NoCloud ISO on VirtIO block, and loopback SSH forwarding.
Host file sharing and guest outbound access were disabled.
[GitHub Actions artifact](https://github.com/inno-s27-set/lab-vms/actions/runs/47539018234/artifacts/15940254117)

UEFI booted to the `ttyAMA0` console, with ext4 on `/dev/vda2` and the FAT ESP on `/dev/vda1`.
NoCloud read the seed from `/dev/vdb` and applied the hostname and student login key.
Student SSH with the host key verified against the serial console succeeded at **198 s** from launch, including a retry with a longer key-scan timeout.
The guest reported `aarch64` and four CPUs.
The booted generation matched the installed Nix profile, its Nix store registration was readable, and the bundled `/etc/nixos` flake evaluated offline to the booted system.
The writable VS Code Server profile contained five extension directories.
Rootless Docker and Compose 5.7.1 responded, with zero failed system units.

The guest reached pinned SSH **130 s** after QEMU relaunched from a guest reboot.
The hostname, host key, booted generation, and a student-home test file persisted.
Rootless Docker responded and there were zero failed system units after reboot.
The guest powered off cleanly and the overlay passed `qemu-img check`.
Guest rebuild and rollback remain open, along with physical Apple Silicon HVF.

The same QEMU version aborted with `-cpu max` both through UEFI and when booting the kernel and initrd extracted from the artifact.
QEMU reported an assertion in `regime_is_user`.
Test logs are in `.scratch/qemu-aarch64-artifact-smoke.2ShKFO/`, with the two aborts in `.scratch/qemu-aarch64-artifact-smoke.PXCiEZ/` and `.scratch/qemu-aarch64-artifact-direct.CGmbTH/`.

## ARM64 desktop Remote-SSH on 2026-12-06 Moscow

The same downloaded artifact booted on a dedicated fresh overlay with four vCPUs and 4096 MiB RAM in QEMU 8.2.2 TCG on x86-64 Linux.
A fresh desktop VS Code 1.148.0 Stable profile with Remote-SSH 0.128.0 connected over pinned loopback SSH.
The guest had no outbound access or host file mounts, and Remote-SSH local server downloads were disabled.
The Remote-SSH log showed `arch==aarch64==`, an existing server installation, no local download, and a running remote extension host.
The remote server CLI listed all five preloaded course extensions before and after the connection.
The bootstrap and server binary checksums and file metadata matched across both checks.

The desktop probe opened and saved a remote Python file and ran a command in the integrated terminal that wrote `editor-terminal-ok aarch64`.
SSH confirmed both markers on the guest disk.
The probe reported `passed: true` **117.6 s** after desktop launch and **80.0 s** after probe activation.
Remote shell environment discovery timed out during startup.
The integrated terminal subsequently completed the check.
The guest had no failed system units, powered off cleanly, and the overlay passed `qemu-img check`.
This single run tested the pinned desktop with a small probe workspace.
The course extensions' editor features, a different desktop version, and physical Apple Silicon HVF remain open.
Local evidence is in `.scratch/qemu-aarch64-editor.Wocqpg/`.

## Release artifact download on 2026-12-05 Moscow

The manual workflow at commit `23fdcea` on `ci/release-artifacts` uploaded each checked disk with its `SHA256SUMS` as a per-architecture artifact.
Both jobs used Nix 2.35.2.
The x86-64 job passed the forced-KVM probe, and each build step ran `qemu-img check` before the upload.
The artifacts expire on 2027-03-05 after the requested 90 days.
[Actions run](https://github.com/inno-s27-set/lab-vms/actions/runs/47539018234)

| Architecture | Runner image                         | Build and check | Upload | Image bytes   | SHA-256                                                            |
| ------------ | ------------------------------------ | --------------- | ------ | ------------- | ------------------------------------------------------------------ |
| x86-64       | `ubuntu-24.04`, `20261129.29.1`      | 4 min 23 s      | 31 s   | 1,749,483,520 | `8f1c0848dce729e56f3872d77d5b684b4a138009fdc3a4df7871a605a58e10e2` |
| ARM64        | `ubuntu-24.04-arm`, `20261129.199.1` | 4 min 29 s      | 15 s   | 1,367,932,928 | `5e07e9ab636fb93c39a7f766cae026d0a7ccc4dc1edb6836f898add58ac39044` |

Both archives were downloaded from the run's signed artifact URLs into `.scratch/release-artifacts-47539018234/`.
Their SHA-256 values matched the artifact API digests. `sha256sum -c SHA256SUMS` and `qemu-img check` passed for both disks.
The runners reported 79 GiB and 99 GiB free at the end of the x86-64 and ARM64 jobs.
Both disks subsequently booted.
[x86-64 boot and Git check](#x86-64-git-on-2026-12-07-moscow) · [ARM64 boot check](#downloaded-arm64-artifact-boot-on-2026-12-06-moscow) Guest rebuild and rollback and downloading with a student account remain open for these artifacts.

## Hosted build without KVM on ARM64 on 2026-12-05 Moscow

The manual workflow at commit `107c703` ran on `ci/qemu-offline-check`.
Both jobs used Nix 2.35.2 and passed `qemu-img check`.
The step duration includes the image build and disk check.
[Actions run](https://github.com/inno-s27-set/lab-vms/actions/runs/47536985260)

| Architecture | Runner image version                 | Recipe               | KVM probe      | Build and check | QCOW2 end offset               | Free disk at end                                                                                 |
| ------------ | ------------------------------------ | -------------------- | -------------- | --------------- | ------------------------------ | ------------------------------------------------------------------------------------------------ |
| x86-64       | `ubuntu-24.04`, `20261129.29.1`      | `qemu-image`         | Passed in 16 s | 4 min 27 s      | 1,749,417,984 bytes (1.63 GiB) | 81 GiB [Job](https://github.com/inno-s27-set/lab-vms/actions/runs/47536985260/job/145726511532)  |
| ARM64        | `ubuntu-24.04-arm`, `20261129.199.1` | `qemu-image-offline` | Skipped        | 4 min 27 s      | 1,367,932,928 bytes (1.27 GiB) | 100 GiB [Job](https://github.com/inno-s27-set/lab-vms/actions/runs/47536985260/job/145726511751) |

The disks stayed on the runners.
Both build steps wrote the SHA-256 digest to their job summary.
The downloaded logs under `.scratch/actions-qemu-47536985260/` show the disk checks and byte offsets.
Boot, NoCloud SSH, guest rebuild and rollback, and physical Apple Silicon validation remain open.

## GitHub Actions build on 2026-12-05 Moscow

The manual workflow ran at commit `365bcaf` with Nix 2.35.2 in daemon mode on both GitHub-hosted runners.
The KVM probe used the locked Nixpkgs VM helper and forced hardware acceleration.
[Actions run](https://github.com/inno-s27-set/lab-vms/actions/runs/47530398446)

| Architecture | Runner and image version             | Result                                                                                                                                                                                                                                                                                                            |
| ------------ | ------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| x86-64       | `ubuntu-24.04`, `20261129.29.1`      | The KVM probe passed in 22 s. The full build and `qemu-img check` passed in 5 min 34 s. The QCOW2 end offset was 1,749,155,840 bytes (1.63 GiB). The runner reported 85 GiB free before the probe and 78 GiB at the end. [Job](https://github.com/inno-s27-set/lab-vms/actions/runs/47530398446/job/145706058626) |
| ARM64        | `ubuntu-24.04-arm`, `20261129.199.1` | `/dev/kvm` was absent and the image build was skipped. The repository had no self-hosted runner available. [Job](https://github.com/inno-s27-set/lab-vms/actions/runs/47530398446/job/145706058308)                                                                                                               |

The generated x86-64 disk stayed on the runner.
Local copies of the job logs are under `.scratch/actions-qemu.b2nYVS/`.

## Offline disk assembly prototype on 2026-12-05 Moscow

The workflow selects `qemu-image` on the x86-64 KVM runner and `qemu-image-offline` on the native ARM64 runner.
Both jobs check the QCOW2 and report build time, compressed byte count and SHA-256.
The offline recipe installs the guest closure and generation 1 with `nixos-install`, then assembles a 20 GiB GPT disk from FAT and ext4 filesystem images.
The existing first-boot service copies the bundled VS Code profile into the student home.
[Recipe](offline-image.nix) · [Workflow](../../.github/workflows/ci.yml)

- The offline all-systems flake evaluation and workflow lint passed.
  The ARM64 derivation targets `aarch64-linux`, includes `EFI/BOOT/BOOTAA64.EFI`, and has an empty `requiredSystemFeatures` value.
- The first local attempt reached `nixos-install` and hit the Nix sandbox's user-namespace restriction during repartitioning.
  The revised recipe uses `systemd-repart` with preformatted partition images.
  On the x86-64 Linux host, it installed the closure and profile, assembled the GPT disk and reached QCOW2 compression.
  Disk integrity and guest boot checks were pending at the time of this log entry.
- The [revised hosted workflow](#hosted-build-without-kvm-on-arm64-on-2026-12-05-moscow) later completed the native ARM64 build.
  Guest rebuild and rollback and physical Apple Silicon validation remain open.

Local logs and the dedicated x86-64 TCG smoke procedure are under `.scratch/qemu-repart.KYXUmT/`.

## Observability toolchain on 2026-12-03 Moscow

A fresh x86-64 KVM clone of the trial image booted with four vCPUs, 4096 MiB RAM, its own NoCloud seed and a dedicated overlay.
The guest used the temporary IPv4 DNS relay to reach the package and image registries.
From a standalone Git clone, `nix develop` provided Python 3.13.18 and uv 0.9.13.
Setup ran twice, `uv lock --check` passed, and all four app unit tests passed.
Rootless Docker built the app image and its `uv --version` reported 0.9.13. `docker compose up --build -d --wait` brought all four services to healthy.
Compose stopped before guest shutdown, and `qemu-img check` passed on the overlay.

On the x86-64 Linux host, a source-only rebuild reused seven filesystem layers and the cached `uv sync` step.
Guest logs are in `.scratch/observability-toolchain.BxMwHa/`.

A second fresh clone tested the `0.13.*` series from `pyproject.toml` under the same conditions.
The dev shell used nixpkgs uv 0.13.10.
Setup ran twice, the lock check passed, and all four app unit tests passed.
Rootless Docker installed uv 0.13.12 and built the app with the locked dependencies.
All four Compose services reached healthy.
Compose stopped before guest shutdown, and `qemu-img check` passed on the overlay.
On the host, both patch releases passed `uv lock --check`, and a source-only rebuild again reused seven filesystem layers and the cached `uv sync` step.
Guest logs are in `.scratch/observability-toolchain.yRBoVx/`.

## QCOW2 compression trial on 2026-12-03 Moscow

QEMU 8.2.2 converted the unbooted preload-only template at `.scratch/preload-only/qemu/classroom-nixos.qcow2`.
Both compressed QCOW2 copies retained 20 GiB of virtual capacity.
Sizes are host file lengths.

| Artifact                                                  |         Bytes |  GiB |
| --------------------------------------------------------- | ------------: | ---: |
| Original QCOW2                                            | 4,999,741,440 | 4.66 |
| QCOW2 with `qemu-img convert -c` (zlib)                   | 1,750,269,952 | 1.63 |
| QCOW2 with `qemu-img convert -c -o compression_type=zstd` | 1,689,124,864 | 1.57 |
| Archive of the original QCOW2 with `zstd -T4 -6`          | 1,417,112,588 | 1.32 |

Both compressed QCOW2 copies passed `qemu-img check` and `qemu-img compare` against the original.
A fresh overlay passed `qemu-img check` and matched its zstd backing image in `qemu-img compare`.
The original archive `.scratch/qemu-compression.ACul20/qemu-original.qcow2.zst` passed `zstd -t`.
On 2026-12-07 Moscow, cleanup removed both generated variants and their obsolete test overlays.
Decompress the archive to repeat the conversions.

### KVM boot comparison

On the same Intel i7-1165G7 host with NVMe storage and QEMU 8.2.2, three fresh clones of each image booted sequentially with four vCPUs, 4096 MiB RAM, Q35/OVMF, and separate NoCloud seeds and overlays.
The compressed base was the zlib conversion of the original template.
Before each boot, the harness advised eviction of that base file from the host page cache.
It measured elapsed time from immediately before QEMU launch to the first successful authenticated SSH command, polling approximately every 0.5 s.

| Base       | Fresh boot to SSH, seconds | Median, seconds | Reboot to SSH, seconds |
| ---------- | -------------------------- | --------------: | ---------------------: |
| Original   | 23.42, 20.39, 20.39        |           20.39 |                  21.10 |
| Zlib QCOW2 | 20.90, 20.39, 20.90        |           20.90 |                  21.11 |

The 0.51 s median difference was about one polling interval.
The six clones exposed all five preloaded extensions and ran rootless Docker with Compose available.
The final clone of each base kept its SSH host key and a student-home marker through reboot.
All six overlays passed `qemu-img check` after shutdown.
Logs are in `.scratch/qemu-boot-comparison.pNCXyF/`.

### Compressed flake image

The shared-pin `qemu-image` build produced `qemu-x86_64.qcow2` at 1,750,073,344 bytes (1.63 GiB), a 65% reduction from the retained uncompressed template. `qemu-img info` reported zlib and a 20 GiB virtual disk. `qemu-img check` found no errors.
The offline flake check evaluated both guest architectures.
The image is retained at `.scratch/qemu-boot-comparison.pNCXyF/nix-image`, with its SHA-256 in `.scratch/qemu-boot-comparison.pNCXyF/nix-image.sha256`.

A fresh clone reached SSH in 25.93 s and rebooted to SSH in 26.14 s, keeping its host key and student-home marker.
One isolated VS Code 1.148.0 profile per image connected to each guest after reboot using Remote-SSH 0.128.0.
Both sessions reused the preloaded server and passed the remote edit and integrated-terminal checks.
Time from desktop launch to probe pass was 10.84 s on the original image and 8.11 s on the compressed flake image.
These are single-run desktop timings.

Rootless Compose built the observability app and started all four services using the temporary IPv4 DNS relay.
OpenObserve closed the first search request without a response.
During shutdown with Compose running, the student user manager was still stopping when the harness terminated QEMU at its 60 s deadline.
The overlay passed `qemu-img check` before recovery.
The first PostgreSQL record survived, and its event was unavailable after recovery.
A second record returned a matching `record.created` event.
After stopping Compose, rebooting the guest, and restarting Compose from its cached images, both the second record and its event remained available.
The overlay passed `qemu-img check` again after shutdown.

### Candidates for further reduction

The guest's Nix store metadata reports about 931 MiB for the VS Code preload, 108 MiB for the Python, NixOS HTML, and Nix documentation outputs combined, and 143 MiB for the kernel module package.
These are NAR sizes before QCOW2 compression.
The image builder also copies the VS Code profile to the student home.
[Image recipe](default.nix) · [Profile seed service](../vscode/preload.nix)

The closure analysis followed [Nixcademy's image guide](https://nixcademy.com/posts/minimizing-nixos-images/).
The [LowEndSpirit RAM tuning write-up](https://lowendspirit.com/discussion/11543/shrinking-nixos-ram-footprint-and-resource-requirements-to-the-bare-minimum) and [Natkr's live ISO experiment](https://natkr.com/2026-06-19-nixos-but-smol/) also informed the follow-up candidates.
The course requires in-guest NixOS rebuilds, SSH, and runtime kernel modules for the lab workload.

## Preload-only image on 2026-12-02 Moscow

The standard image and the runtime `lab-install-extensions` path were retired.
The `qemu` package at the time of this run included the shared preload through `vms/student.nix`.
QEMU and department guests use the same extension set.
The ARM64 preload derivation resolves the ARM64 server and CLI archives; it was inspected on x86-64 but not built or booted without an ARM64 builder.

The image built as `.scratch/preload-only/qemu` with SHA-256 `29f3241f837d56bfde7909cbd9cd63824d13edc7d8db280738755090ad038ad8` (4,999,741,440 bytes; 20 GiB virtual capacity). `qemu-img check` found no errors.
A fresh four-vCPU, 4096 MiB KVM overlay with a separate NoCloud seed reached pinned SSH in **57 s**.
The student profile was owned by `student:users` with mode `0700`, listed all five course extensions, and the pinned CLI reported `code 1.148.0 (commit 661626d0e72f97806550790a98fb87116c9db825)`. `lab-vscode-preload` was active and `systemctl is-system-running --wait` reported `running` with no failed units.

Renaming `.vscode-server` and restarting `lab-vscode-preload` re-seeded the profile with five extensions and student ownership, covering the first-boot path used by Unkernel and department guests.
After a clean poweroff the overlay passed `qemu-img check`.
Evidence is in `.scratch/preload-only/qemu-smoke.sh` and `.scratch/preload-only/qemu-test.Qyp0TL/`.

### Python hovers on a fresh four-vCPU clone

On 2026-12-02 Moscow, desktop VS Code 1.148.0 and Remote-SSH 0.128.0 connected to a fresh x86-64 overlay of the preload-only image with four vCPUs and 4096 MiB RAM.
The observability checkout matched the exercise source tree and setup populated its locked `.venv` through the temporary IPv4 DNS relay.
Python 2026.10.0 and Pylance 2026.4.1 came from the guest preload.

The hover report passed **7.511 s after probe activation** and **12.2 s after desktop launch**.
The hover provider returned signatures for `database` in **5.975 s**, `httpx.AsyncClient` in **0.611 s**, and `psycopg.AsyncConnection` in **0.020 s**.
The mouse tooltip displayed all three signatures.
A second isolated profile with a Python-specific `editor.hover.enabled` value of `off` produced `passed: false` and reported the disabled setting.
The exercise source remained clean, both systemd managers had zero failed units, and the overlay passed `qemu-img check` after poweroff.
Reports and screenshots are in `.scratch/qemu-hover.7mDqy5/`.
[Hover check](../../testing.md#python-hover)

## Guest flake on 2026-12-02 Moscow

The all-systems flake check passed offline with substituters disabled.
The standard and preloaded image recipes both reference the same VM flake and lock for `/etc/nixos`.
Offline evaluation from the packaged tree reproduced both system derivations and picked up a marker edit to `configuration.nix`.
Both configurations enable `nix-command` and `flakes` and reference the locked nixpkgs and catalog sources.

The VS Code 1.148.0 preload built with x86-64 server and bootstrap binaries.
Its profile contains Python 2026.10.0, Pylance 2026.4.1, markdownlint 0.63.1, Debugpy 2026.6.0, and Python Environments 1.44.0.
Build and source checks are in `.scratch/guest-flake-validation/`.

## Packaged images and guest rebuild on 2026-12-02 Moscow

The standard and preloaded images built from the shared pin as `.scratch/shared-nixpkgs/qemu` (SHA-256 `2192c3a97fc89e22bbe9cbeff871479a6ce1eb0a9312188b1684de47ffa4287a`, 2.9 GiB) and `.scratch/shared-nixpkgs/qemu-vscode` (SHA-256 `e8e522e0996b2d1d250c295772c12ab51f1c3551f092337c043df0bc2539fb3f`, 3.8 GiB).
Both templates passed `qemu-img check`.

Two fresh four-vCPU, 4096 MiB KVM overlays with separate NoCloud seeds reached pinned SSH in **51.7 s** (standard) and **22.7 s** (preloaded) on this host.
In both guests, `/etc/nixos/flake.nix` and `flake.lock` matched the source, `nix flake archive --offline` resolved the locked nixpkgs and catalog sources from the guest store, and the packaged configuration toplevel matched `/run/booted-system`.
The preloaded guest's writable `~/.vscode-server` profile contained the pinned VS Code 1.148.0 server, bootstrap and all five course extensions.

On the standard guest, the student cloned the exercise, created a rootless Compose volume and added a `configuration.nix` marker with `sudoedit`. `nixos-rebuild test --flake /etc/nixos#classroom` activated it while generation 1 stayed selected; `switch` created generation 2.
The test build fetched 11 cache paths through the temporary IPv4 relay because the default guest resolver failed; switch and rollback downloaded nothing.
Generation 2 booted after restart. `switch --rollback` returned to generation 1, removed the marker, and survived another restart.
Both restarts preserved pinned SSH, the source edit, the exercise revision and the Docker volume, and both systemd managers reported zero failed units.
The overlays passed `qemu-img check` after clean shutdown.

Evidence is in `.scratch/guest-flake-validation/qemu-smoke.log`, `.scratch/guest-flake-validation/qemu-vscode-smoke.log`, `.scratch/qemu-student-rebuild.pDQAE1/` and `.scratch/qemu-student-rebuild.ZdHR76/`.

## Shared nixpkgs pin on 2026-12-02 Moscow

Both QEMU configurations evaluated against `nixos-26.11` revision `3fa8acbc070d` with the same system derivation.
The packaged rebuild starter reproduced that derivation, and a marker edit changed it.
The VS Code 1.148.0 preload derivation built with all five pinned extensions.

Both images were later realized, checked with `qemu-img check` and booted on fresh overlays in the section above.
Their links and build logs are under `.scratch/shared-nixpkgs/`.
[Rebuild guide](../README.md#verify-guest-rebuilds)

## Student rebuild configuration on 2026-12-02 Moscow

The previous standard image, at `.scratch/classroom-image-student-rebuild`, passed `qemu-img check` and used 2.85 GiB on the host.
That image and its GC root were retired on 2026-12-02; the then-current standard image was `.scratch/shared-nixpkgs/qemu`.
A fresh four-vCPU, 4096 MiB KVM overlay with its own NoCloud seed reached pinned SSH in **29.3 s**.
The student cloned the exercise from a local Git bundle and used `sudoedit` to edit `/etc/nixos/configuration.nix`.
The guest's default resolver failed for `cache.nixos.org`.
A temporary IPv4 relay allowed the rebuild to fetch 11 signed cache paths, totaling 1.8 MiB downloaded.

`nixos-rebuild test` activated the marker with generation 1 still selected. `switch` selected generation 2, which booted after restart.
Rollback booted generation 1 and removed the runtime marker.
Both restarts preserved pinned SSH, student sudo, the source edit, the exercise revision and a rootless BusyBox Compose volume marker.
Both systemd managers reported zero failed units.
The guest powered off cleanly and the overlay passed `qemu-img check`.

Evidence is in `.scratch/qemu-student-rebuild.hQucq8/` and `.scratch/rebuild-validation/qemu-smoke-final.log`.
The full observability workload and desktop checks used the prior clone-first image below.

## Clone-first classroom image on 2026-12-01 Moscow

- The standard QCOW2 passed `qemu-img check` and the fresh four-vCPU, 4096 MiB KVM overlay reached pinned SSH in **19.9 s**, with host affinity to CPU threads 0–3.
  The student home started without an exercise and Docker started with an empty image cache.
  Rootless Docker, Compose 5.7.1 and all 735 running closure paths passed.
- The default QEMU resolver failed on this host.
  A temporary IPv4 relay enabled Git, registry and PyPI access.
  A separate fresh clone used the relay to shallow-clone GitHub's public `octocat/Hello-World` repository in **1.605 s** and passed `git fsck --full`.
  Its revision and README hash matched the Unkernel checkout.
- Desktop VS Code 1.148.0 with Remote-SSH 0.128.0 cloned the observability exercise from a local Git bundle in the integrated terminal.
  Setup preserved its private credentials on rerun, and the lock check, Compose render and four app unit tests passed.
  Several concurrent diagnostic windows exhausted guest memory and the kernel killed rootless Docker.
  After a reboot, one isolated VS Code window started the four services and reached both health endpoints in **249.4 s** with partial registry layers cached.
  The images reported `linux/amd64`.
- The PostgreSQL record and matching OpenObserve event survived Compose down/up.
  One desktop connection forwarded ports 8080 and 5080 for observability and port 8181 for the second Git exercise.
  On the prepared checkout, the language probe passed in **7.7 s from activation**.
  It selected `.venv/bin/python`, imported the locked dependencies, resolved `psycopg.AsyncConnection` into that environment, returned 95 completions including `AsyncClient`, and detected and cleared Markdown MD001.
- After reboot, pinned SSH, both Git checkouts, the record, event and container image IDs persisted.
  The first stack's endpoints were healthy **26.7 s** after the reboot check began, and the second exercise served again after a manual Compose start.
  Both systemd managers reported zero failed units.
  The guest powered off cleanly and its overlay passed `qemu-img check`.

The GC root was `.scratch/classroom-image-clone-first`; it was retired on 2026-12-02.
The current preload-only image is under `.scratch/preload-only/`; the older standard and preloaded templates remain under `.scratch/shared-nixpkgs/` for historical evidence.
The passing forwarding and language reports, DNS and memory diagnostics, and final overlay check are in `.scratch/course-clone-first.rIyRIq/guest/`.
The public Git smoke logs are in `.scratch/git-clone-smoke.C81CK5/qemu/`.
[Reproduction](../../testing.md#repeat-the-qemu-exercise-checks)

## Build-time VS Code preload on 2026-12-01 Moscow

On earlier fresh x86-64 KVM clones with 2 vCPUs, 4 GiB RAM and restricted guest networking, the standard and build-time preload each reached pinned SSH in **22.0 s**.
With the workspace and locked virtual environment prepared, VS Code 1.148.0 and Remote-SSH 0.128.0 reused the installed server, bootstrap and five extensions without downloads.
Python and Markdown checks passed **15.7 s from desktop launch**.
Profile contents matched the build output, a canary survived reboot, and both overlays passed `qemu-img check` after clean shutdown.
The preload template used **3.79 GiB** on the host.
Evidence is in `.scratch/classroom-baked-benchmark.6FsZx1/`.
Retest the current four-vCPU build and the managed desktop version with fresh overlays.
[Preload checks](MAINTAINER.md#vs-code-server-preload)

## Per-VM provisioning baseline on 2026-11-30

Two fresh x86-64 UEFI KVM clones with 2 vCPUs and 4096 MiB RAM accepted only their assigned student keys and generated distinct host identities.
The second clone kept its NoCloud-assigned hostname, rotated login key and pinned host identity after reboot.
The revoked key stayed rejected.
A separate Fail2ban check confirmed that the ban blocked a correct key from the banned source address until the admin unbanned it.
Evidence is in `.scratch/classroom-hostname-smoke/` and `.scratch/classroom-smoke/`.
Repeat the access checks with the current student sudo policy on the department platform.
[Department pilot](../../plan.md#department-pilot)

## Historical VirtioFS experiment on 2026-12-01 Moscow

The supported workflow uses Git clones inside the guest.
[Student file workflow](../README.md#get-the-exercise-files)

On a fresh four-vCPU, 4096 MiB KVM overlay, QEMU 8.2.2 used shared memfd guest memory and a `vhost-user-fs-pci` device.
Virtiofsd 1.14.0 served a fixture through a private Unix socket with `--readonly`.
The student copied the fixture from the `ro,nosuid,nodev,noexec` mount and verified its SHA-256.
A guest root write was rejected.
The guest powered off cleanly and the overlay passed `qemu-img check`.
Logs and the host-specific boot command are in `.scratch/classroom-virtiofs.aV1Ff5/`.
