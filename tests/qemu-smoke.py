#!/usr/bin/env python3
"""Boot a disposable QEMU clone and run the SSH smoke checks across a reboot."""

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from collections import deque
from contextlib import contextmanager
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
HOST_KEY = re.compile(r"sshd-keygen[^:\n]*: (SHA256:[A-Za-z0-9+/]+)")
DESTINATION = "qemu-smoke"
CHECKOUT = "ci-smoke-checkout"


def prepare_clone(args, trial):
    if args.arch == "x86_64":
        code = Path("/usr/share/OVMF/OVMF_CODE_4M.fd")
        variables = code.with_name("OVMF_VARS_4M.fd")
        machine, cpu = "q35", "max"
        devices = ["-drive", "media=cdrom,readonly=on,format=raw,file=seed.iso"]
    else:
        code = Path("/usr/share/AAVMF/AAVMF_CODE.fd")
        variables = code.with_name("AAVMF_VARS.fd")
        machine, cpu = "virt", "cortex-a72"
        devices = [
            "-device", "ramfb",
            "-drive", "if=none,id=seed,format=raw,readonly=on,file=seed.iso",
            "-device", "virtio-blk-pci,drive=seed",
        ]

    shutil.copyfile(variables, trial / "vars.fd")
    subprocess.run([
        "qemu-img", "create", "-f", "qcow2", "-F", "qcow2", "-b", str(args.image), "disk.qcow2",
    ], cwd=trial, check=True)
    subprocess.run([
        "ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-f", "student-key",
    ], cwd=trial, check=True)
    subprocess.run([
        sys.executable, str(REPO / "vms/qemu/make-seed.py"),
        "--hostname", DESTINATION, "--instance-id", trial.name,
        "--student-key", "student-key.pub", "--output", "seed.iso",
    ], cwd=trial, check=True)
    (trial / "ssh_config").write_text(
        f"Host {DESTINATION}\n"
        "    HostName 127.0.0.1\n"
        "    User student\n"
        f"    Port {args.port}\n"
        "    IdentityFile ./student-key\n"
        "    IdentitiesOnly yes\n"
        "    IdentityAgent none\n"
        "    UserKnownHostsFile ./known_hosts\n"
        "    GlobalKnownHostsFile /dev/null\n"
        "    HostKeyAlgorithms ssh-ed25519\n"
        "    StrictHostKeyChecking yes\n"
        "    BatchMode yes\n"
        "    ConnectTimeout 5\n",
        encoding="utf-8",
    )

    return [
        f"qemu-system-{args.arch}", "-machine", f"{machine},accel={args.accel}",
        "-cpu", "host" if args.accel == "kvm" else cpu, "-smp", "4", "-m", "4096",
        "-display", "none", "-monitor", "none", "-no-reboot",
        "-drive", f"if=pflash,unit=0,format=raw,readonly=on,file={code}",
        "-drive", "if=pflash,unit=1,format=raw,file=vars.fd",
        "-drive", "if=none,id=system,format=qcow2,file=disk.qcow2",
        "-device", "virtio-blk-pci,drive=system,bootindex=0",
        *devices,
        "-nic", f"user,restrict=on,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:{args.port}-:22",
    ]


@contextmanager
def launch(qemu, trial, phase):
    serial = trial / f"serial-{phase}.log"
    log = trial / f"qemu-{phase}.log"
    with log.open("w", encoding="utf-8") as output:
        vm = subprocess.Popen(
            [*qemu, "-serial", f"file:{serial.name}"], cwd=trial,
            stdin=subprocess.DEVNULL, stdout=output, stderr=subprocess.STDOUT,
        )
    try:
        yield vm, serial
    except (OSError, RuntimeError, subprocess.SubprocessError):
        for path in (log, serial):
            if path.exists():
                with path.open(encoding="utf-8", errors="replace") as lines:
                    print(f"Last lines from {path.name}", file=sys.stderr)
                    sys.stderr.writelines(deque(lines, maxlen=50))
        raise
    finally:
        if vm.poll() is None:
            vm.terminate()
            try:
                vm.wait(timeout=10)
            except subprocess.TimeoutExpired:
                vm.kill()
                vm.wait()


def wait_for_ssh(vm, serial, trial, port, timeout):
    started = time.monotonic()
    known_hosts = trial / "known_hosts"
    last_error = ""
    while time.monotonic() - started < timeout:
        if vm.poll() is not None:
            raise RuntimeError(f"QEMU exited during boot with status {vm.returncode}")
        if not known_hosts.exists() and serial.exists():
            key = HOST_KEY.search(serial.read_text(encoding="utf-8", errors="replace"))
            if key:
                scan = subprocess.run([
                    "ssh-keyscan", "-T", "3", "-t", "ed25519", "-p", str(port), "127.0.0.1",
                ], check=False, capture_output=True, text=True, timeout=6)
                if scan.returncode == 0:
                    fingerprint = subprocess.run(
                        ["ssh-keygen", "-lf", "/dev/stdin"],
                        input=scan.stdout, capture_output=True, text=True, check=True, timeout=5,
                    ).stdout.split()[1]
                    if fingerprint != key[1]:
                        raise RuntimeError("SSH host key does not match the QEMU console")
                    known_hosts.write_text(scan.stdout, encoding="utf-8")

        if known_hosts.exists():
            try:
                probe = ssh(trial, 'test "$(hostname)" = qemu-smoke', capture_output=True)
                if probe.returncode == 0:
                    print(f"{serial.stem}: verified student SSH after {time.monotonic() - started:.1f} s")
                    return
                last_error = probe.stderr.strip()
                if "Host key verification failed" in last_error:
                    raise RuntimeError(last_error)
            except subprocess.TimeoutExpired as error:
                last_error = str(error)
        time.sleep(2)
    raise RuntimeError(f"Timed out waiting for verified student SSH after {timeout} s. {last_error}".rstrip())


def ssh(trial, command, *, check=False, **kwargs):
    return subprocess.run(
        ["ssh", "-T", "-F", "ssh_config", DESTINATION, command], cwd=trial,
        env={**os.environ, "LC_ALL": "C"}, check=check, text=True, timeout=30, **kwargs,
    )


def run_smoke(args, trial):
    qemu = prepare_clone(args, trial)
    smoke = [
        sys.executable, str(REPO / "tests/smoke.py"), "--target", "qemu", "--arch", args.arch,
        "-F", "ssh_config", "--checkout", CHECKOUT, DESTINATION,
    ]
    with launch(qemu, trial, "initial") as (vm, serial):
        wait_for_ssh(vm, serial, trial, args.port, args.boot_timeout)
        boot_id, commit = ssh(trial, "sh -se", check=True, stdout=subprocess.PIPE, input=f"""\
            cat /proc/sys/kernel/random/boot_id
            mkdir "$HOME/{CHECKOUT}"
            cd "$HOME/{CHECKOUT}"
            git init --quiet
            printf '%s\\n' 'QEMU smoke checkout' > marker
            git add marker
            git -c user.name='QEMU Smoke' -c user.email=smoke@lab.invalid commit --quiet -m smoke
            git rev-parse HEAD
        """).stdout.splitlines()
        subprocess.run([*smoke, "--expect-commit", commit], cwd=trial, check=True)
        stop_guest(vm, trial, "reboot")

    with launch(qemu, trial, "rebooted") as (vm, serial):
        wait_for_ssh(vm, serial, trial, args.port, args.boot_timeout)
        subprocess.run([
            *smoke, "--after-boot-id", boot_id, "--expect-commit", commit,
        ], cwd=trial, check=True)
        ssh(trial, f'git -C "$HOME/{CHECKOUT}" diff --exit-code HEAD --', check=True)
        stop_guest(vm, trial, "poweroff")

    subprocess.run(["qemu-img", "check", "-f", "qcow2", "disk.qcow2"], cwd=trial, check=True)


def stop_guest(vm, trial, action):
    result = ssh(trial, f"sudo -n systemctl --no-block {action}")
    if result.returncode not in (0, 255):
        result.check_returncode()
    status = vm.wait(timeout=90)
    if status:
        raise RuntimeError(f"QEMU exited with status {status} during guest {action}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--image", type=Path, required=True, help="unbooted base QCOW2 image")
    parser.add_argument("--arch", choices=("x86_64", "aarch64"), required=True)
    parser.add_argument("--accel", choices=("kvm", "tcg"), default="tcg")
    parser.add_argument("--port", type=int, default=24220, help="unused loopback SSH port")
    parser.add_argument("--boot-timeout", type=int, default=360, metavar="SECONDS")
    args = parser.parse_args()
    args.image = args.image.resolve()
    if not args.image.is_file():
        parser.error("--image must name an existing QCOW2 file")
    if not 1 <= args.port <= 65535:
        parser.error("--port must be between 1 and 65535")
    if args.boot_timeout <= 0:
        parser.error("--boot-timeout must be positive")

    try:
        scratch = REPO / ".scratch"
        scratch.mkdir(exist_ok=True)
        trial = Path(tempfile.mkdtemp(prefix=f"qemu-smoke-{args.arch}.", dir=scratch))
        print(f"QEMU smoke logs and overlay: {trial}")
        run_smoke(args, trial)
    except (OSError, RuntimeError, ValueError, subprocess.SubprocessError) as error:
        print(f"FAIL: {error}", file=sys.stderr)
        return 1
    print("PASS: QEMU boot, SSH smoke checks, and checkout persistence")
    return 0


if __name__ == "__main__":
    sys.exit(main())
