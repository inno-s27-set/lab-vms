#!/usr/bin/env python3
"""Run the course VM smoke checks over a configured SSH connection."""

import argparse
import os
from pathlib import Path
import re
import shlex
import subprocess
import sys
import time


UNCHANGED_BOOT = 75
TRANSIENT_SSH_ERRORS = (
    "connection refused",
    "connection reset",
    "connection closed",
    "connection timed out",
    "operation timed out",
    "no route to host",
    "broken pipe",
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", help="SSH alias or user@host")
    parser.add_argument("-F", "--ssh-config", type=Path, help="OpenSSH config file")
    parser.add_argument(
        "--target", choices=("qemu", "unkernel", "department"), required=True
    )
    parser.add_argument(
        "--arch", choices=("x86_64", "aarch64"), help="expected guest architecture"
    )
    parser.add_argument(
        "--wait",
        type=int,
        default=0,
        metavar="SECONDS",
        help="retry a boot in progress for up to this many seconds",
    )
    parser.add_argument(
        "--after-boot-id", help="require a boot ID different from this one"
    )
    parser.add_argument(
        "--checkout", help="guest Git checkout, absolute or relative to its home"
    )
    parser.add_argument(
        "--expect-commit", help="require this full Git commit ID in --checkout"
    )
    parser.add_argument(
        "--containers",
        action="store_true",
        help="also check Docker pulls, bridges, published ports and builds",
    )
    args = parser.parse_args()

    if args.target == "unkernel":
        if args.arch == "x86_64":
            parser.error("the Unkernel guest requires aarch64")
        args.arch = "aarch64"
    elif args.arch is None:
        parser.error("--arch is required for QEMU and department guests")
    if args.wait < 0:
        parser.error("--wait must be non-negative")
    if args.after_boot_id is not None and not re.fullmatch(
        r"[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}", args.after_boot_id
    ):
        parser.error("--after-boot-id must be a lowercase Linux boot ID")
    if args.checkout == "":
        parser.error("--checkout must be a non-empty path")
    if args.expect_commit is not None:
        if args.checkout is None:
            parser.error("--expect-commit requires --checkout")
        if not re.fullmatch(r"(?:[0-9a-f]{40}|[0-9a-f]{64})", args.expect_commit):
            parser.error("--expect-commit must be a full lowercase Git commit ID")

    ssh = [
        "ssh",
        "-T",
        "-S",
        "none",
        "-o",
        "BatchMode=yes",
        "-o",
        "StrictHostKeyChecking=yes",
        "-o",
        "ClearAllForwardings=yes",
        "-o",
        "ConnectTimeout=5",
    ]
    if args.ssh_config is not None:
        ssh.extend(("-F", str(args.ssh_config)))

    def remote(script, *arguments, shell="sh", timeout=30):
        invocation = [
            *ssh,
            "--",
            args.destination,
            shlex.join([shell, "-s", "--", *arguments]),
        ]
        return subprocess.run(
            invocation,
            input=script,
            capture_output=True,
            encoding="utf-8",
            errors="replace",
            env={**os.environ, "LC_ALL": "C"},
            timeout=timeout,
        )

    try:
        script = Path(__file__).with_name("guest-smoke.sh").read_text(encoding="utf-8")
        deadline = time.monotonic() + args.wait
        while True:
            try:
                result = remote(
                    script,
                    args.target,
                    args.arch,
                    args.after_boot_id or "",
                    args.checkout or "",
                    args.expect_commit or "",
                )
            except subprocess.TimeoutExpired:
                result = None

            retry = (
                result is None
                or result.returncode == UNCHANGED_BOOT
                or (
                    result.returncode == 255
                    and any(
                        error in result.stderr.lower() for error in TRANSIENT_SSH_ERRORS
                    )
                )
            )
            remaining = deadline - time.monotonic()
            if not retry or remaining <= 0:
                break
            time.sleep(min(2, remaining))
    except OSError as error:
        print(f"FAIL: {error}", file=sys.stderr)
        return 1

    if result is None:
        print("FAIL: SSH smoke check timed out after 30 seconds", file=sys.stderr)
        return 1
    sys.stdout.write(result.stdout)
    sys.stderr.write(result.stderr)
    if result.returncode:
        print(
            f"FAIL: smoke check exited with status {result.returncode}", file=sys.stderr
        )
        return 1
    if result.stdout.splitlines()[-1:] != ["PASS: VM smoke checks"]:
        print("FAIL: guest did not report completed smoke checks", file=sys.stderr)
        return 1
    if not args.containers:
        return 0
    return check_containers(remote, args.arch)


def check_containers(remote, arch):
    script = Path(__file__).with_name("guest-containers.sh").read_text(encoding="utf-8")
    try:
        result = remote(script, arch, shell="bash", timeout=600)
    except subprocess.TimeoutExpired:
        print(
            "FAIL: guest container checks timed out after 600 seconds", file=sys.stderr
        )
        return 1
    sys.stdout.write(result.stdout)
    sys.stderr.write(result.stderr)
    if result.returncode:
        print(
            f"FAIL: guest container checks exited with status {result.returncode}",
            file=sys.stderr,
        )
        return 1
    if result.stdout.splitlines()[-1:] != ["PASS: guest container checks"]:
        print(
            "FAIL: the guest did not report completed container checks", file=sys.stderr
        )
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
