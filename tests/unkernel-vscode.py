#!/usr/bin/env python3
"""Run the Remote-SSH course probe on a disposable four-vCPU Unkernel guest."""

import argparse
from collections import deque
from contextlib import contextmanager
from functools import partial
import hashlib
import json
import os
from pathlib import Path
import shutil
import signal
import subprocess
import sys
import tempfile
import time

from observability_smoke import check_record, start_exercise
from vscode_smoke import check_editor, check_preload, preload_manifest, prepare_desktop


REPO = Path(__file__).resolve().parents[1]
DESTINATION = "unkernel-lab"
ARCH = "aarch64"
RUNTIME = "unkernel-0.2.0-261128-df6d726.tgz"
RUNTIME_SHA256 = "0ebeec77c56961336cf2714de33e24566aaf940d55ea3b19fa4b08f642c16dfd"


def sha256(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def prepare_launcher(args, trial):
    launch = trial / "launch"
    shutil.copytree(REPO / "vms/unkernel/launcher", launch)
    assets = launch / "assets"
    assets.mkdir()
    runtime = assets / RUNTIME
    if args.runtime_tarball:
        shutil.copyfile(args.runtime_tarball, runtime)
    else:
        subprocess.run(
            [
                "curl",
                "--fail",
                "--silent",
                "--show-error",
                "--location",
                "--retry",
                "3",
                "--max-time",
                "120",
                "--output",
                str(runtime),
                f"https://registry.npmjs.org/unkernel/-/{RUNTIME}",
            ],
            check=True,
            timeout=180,
        )
    if sha256(runtime) != RUNTIME_SHA256:
        raise RuntimeError(
            "Unkernel npm tarball checksum differs from the archived runtime pin"
        )
    subprocess.run(
        [
            "npm",
            "ci",
            "--offline",
            "--ignore-scripts",
            "--no-audit",
            "--no-fund",
            "--cache",
            str(trial / "npm-cache"),
        ],
        cwd=launch,
        check=True,
        timeout=120,
    )

    seed = launch / "seed.ext4"
    with seed.open("xb") as stream:
        stream.truncate(64 * 1024**2)
    subprocess.run(
        [
            "mkfs.ext4",
            "-q",
            "-L",
            "kwdata",
            "-U",
            "11111111-2222-4333-8444-555555555555",
            "-E",
            "lazy_itable_init=0,lazy_journal_init=0",
            seed.name,
        ],
        cwd=launch,
        check=True,
        timeout=60,
    )
    subprocess.run(
        ["node", "make-seed.mjs", seed.name, "assets/data.kwsparse.gz"],
        cwd=launch,
        check=True,
        timeout=60,
    )
    (assets / "root.ext4").symlink_to(args.image)
    files = [
        "launcher.mjs",
        "lib.mjs",
        "assets/data.kwsparse.gz",
        "assets/root.ext4",
        f"assets/{RUNTIME}",
    ]
    (launch / "checksums.json").write_text(
        json.dumps({name: sha256(launch / name) for name in files})
    )


@contextmanager
def boot(trial, phase, timeout):
    instance = trial / "instance"
    log = trial / f"launcher-{phase}.log"
    with log.open("w", encoding="utf-8") as output:
        process = subprocess.Popen(
            ["node", "launcher.mjs", "--instance", str(instance)],
            cwd=trial / "launch",
            stdin=subprocess.DEVNULL,
            stdout=output,
            stderr=subprocess.STDOUT,
            start_new_session=True,
        )
    try:
        try:
            deadline = time.monotonic() + timeout
            while time.monotonic() < deadline:
                if process.poll() is not None:
                    raise RuntimeError(
                        f"Unkernel exited before readiness with status {process.returncode}"
                    )
                if "Lab ready in " in log.read_text(encoding="utf-8", errors="replace"):
                    break
                time.sleep(2)
            else:
                raise RuntimeError(f"Timed out waiting for Unkernel after {timeout} s")
            yield
        finally:
            if process.poll() is None:
                process.send_signal(signal.SIGINT)
                try:
                    process.wait(timeout=120)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait()
                    raise
            if (
                process.returncode != 0
                or (instance / "running.lock").exists()
                or "Guest powered off; disk writes flushed."
                not in log.read_text(encoding="utf-8", errors="replace")
                or json.loads((instance / "last-run.json").read_text()).get("clean")
                is not True
            ):
                raise RuntimeError(
                    "Unkernel did not shut down cleanly and release its instance lock"
                )
            print(f"{phase}: Unkernel shut down cleanly")
    except (OSError, RuntimeError, ValueError, subprocess.SubprocessError):
        with log.open(encoding="utf-8", errors="replace") as lines:
            print(f"Last lines from {log}", file=sys.stderr)
            sys.stderr.writelines(deque(lines, maxlen=30))
        raise


def ssh(config, command, *, timeout=180, text=True, **kwargs):
    # Server CLI startup and native imports can compete with Compose startup.
    return subprocess.run(
        [
            "ssh",
            "-T",
            "-S",
            "none",
            "-F",
            str(config),
            "-o",
            "BatchMode=yes",
            "-o",
            "ConnectTimeout=5",
            DESTINATION,
            command,
        ],
        timeout=timeout,
        text=text,
        env={**os.environ, "LC_ALL": "C"},
        **kwargs,
    )


def run_editor(args, trial, preload):
    prepare_launcher(args, trial)
    config = trial / "instance/ssh_config"
    cli = prepare_desktop(
        args.code,
        trial,
        preload,
        ssh_config=config,
        destination=DESTINATION,
        desktop_settings={
            "remote.SSH.useLocalServer": False,
            "remote.SSH.connectTimeout": 120,
            # Avoid starting Copilot and its agent during the course probe.
            "chat.disableAIFeatures": True,
        },
    )
    smoke = [
        sys.executable,
        str(REPO / "tests/smoke.py"),
        "--target",
        "unkernel",
        "-F",
        str(config),
        "--wait",
        "60",
        DESTINATION,
    ]
    guest_ssh = partial(ssh, config)
    with boot(trial, "setup", args.boot_timeout):
        subprocess.run(smoke, check=True)
        boot_id = guest_ssh(
            "cat /proc/sys/kernel/random/boot_id", capture_output=True, check=True
        ).stdout.strip()
        check_preload(guest_ssh, preload)
        start_exercise(guest_ssh, ARCH)

    with boot(trial, "editor", args.boot_timeout):
        subprocess.run([*smoke, "--after-boot-id", boot_id], check=True)
        check_record(guest_ssh, "verify")
        before = check_preload(guest_ssh, preload)
        check_editor(cli, trial, ARCH, DESTINATION)
        if check_preload(guest_ssh, preload) != before:
            raise RuntimeError(
                "The first editor connection changed the preloaded server or extension versions"
            )
    subprocess.run(
        ["e2fsck", "-fn", str(trial / "instance/data.ext4")], check=True, timeout=120
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--image", type=Path, required=True, help="unbooted ARM64 ext4 root image"
    )
    parser.add_argument(
        "--code", type=Path, required=True, help="matching VS Code desktop executable"
    )
    parser.add_argument(
        "--vscode-preload", type=Path, required=True, help="built Nix preload profile"
    )
    parser.add_argument(
        "--runtime-tarball", type=Path, help="local copy of the pinned npm tarball"
    )
    parser.add_argument("--boot-timeout", type=int, default=360, metavar="SECONDS")
    args = parser.parse_args()
    args.image = args.image.resolve()
    args.code = args.code.resolve()
    if not args.image.is_file():
        parser.error("--image must name an existing ext4 file")
    if args.boot_timeout <= 0:
        parser.error("--boot-timeout must be positive")
    try:
        preload = preload_manifest(args.vscode_preload)
        scratch = REPO / ".scratch"
        scratch.mkdir(exist_ok=True)
        trial = Path(tempfile.mkdtemp(prefix="unkernel-vscode-aarch64.", dir=scratch))
        print(f"Unkernel editor logs and data disk: {trial}")
        run_editor(args, trial, preload)
    except (OSError, RuntimeError, ValueError, subprocess.SubprocessError) as error:
        print(f"FAIL: {error}", file=sys.stderr)
        return 1
    print("PASS: Unkernel desktop Remote-SSH, exercise persistence, and clean shutdown")
    return 0


def interrupt_on_sigterm(signum, _frame):
    # Unwind the desktop and VM context managers on supervisor cancellation.
    signal.signal(signum, signal.SIG_IGN)
    raise SystemExit(128 + signum)


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, interrupt_on_sigterm)
    sys.exit(main())
