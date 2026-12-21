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
from functools import partial
from pathlib import Path

from observability_smoke import COMPOSE, check_record, start_exercise
from vscode_smoke import check_editor, check_preload, preload_manifest, prepare_desktop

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
            "-device",
            "ramfb",
            "-drive",
            "if=none,id=seed,format=raw,readonly=on,file=seed.iso",
            "-device",
            "virtio-blk-pci,drive=seed",
        ]

    shutil.copyfile(variables, trial / "vars.fd")
    subprocess.run(
        [
            "qemu-img",
            "create",
            "-f",
            "qcow2",
            "-F",
            "qcow2",
            "-b",
            str(args.image),
            "disk.qcow2",
        ],
        cwd=trial,
        check=True,
    )
    subprocess.run(
        [
            "ssh-keygen",
            "-q",
            "-t",
            "ed25519",
            "-N",
            "",
            "-f",
            "student-key",
        ],
        cwd=trial,
        check=True,
    )
    subprocess.run(
        [
            sys.executable,
            str(REPO / "vms/qemu/make-seed.py"),
            "--hostname",
            DESTINATION,
            "--instance-id",
            trial.name,
            "--student-key",
            "student-key.pub",
            "--output",
            "seed.iso",
        ],
        cwd=trial,
        check=True,
    )
    (trial / "ssh_config").write_text(
        f"Host {DESTINATION}\n"
        "    HostName 127.0.0.1\n"
        "    User student\n"
        f"    Port {args.port}\n"
        f'    IdentityFile "{trial / "student-key"}"\n'
        "    IdentitiesOnly yes\n"
        "    IdentityAgent none\n"
        f'    UserKnownHostsFile "{trial / "known_hosts"}"\n'
        "    GlobalKnownHostsFile /dev/null\n"
        "    HostKeyAlgorithms ssh-ed25519\n"
        "    StrictHostKeyChecking yes\n"
        "    BatchMode yes\n"
        "    ConnectTimeout 5\n",
        encoding="utf-8",
    )

    return [
        f"qemu-system-{args.arch}",
        "-machine",
        f"{machine},accel={args.accel}",
        "-cpu",
        "host" if args.accel == "kvm" else cpu,
        "-smp",
        str(getattr(args, "cpus", 4)),
        "-m",
        "4096",
        "-display",
        "none",
        "-monitor",
        "none",
        "-no-reboot",
        "-drive",
        f"if=pflash,unit=0,format=raw,readonly=on,file={code}",
        "-drive",
        "if=pflash,unit=1,format=raw,file=vars.fd",
        "-drive",
        "if=none,id=system,format=qcow2,file=disk.qcow2",
        "-device",
        "virtio-blk-pci,drive=system,bootindex=0",
        *devices,
    ]


def guest_network(port, *, outbound=False):
    restrict = "off" if outbound else "on"
    return [
        "-nic",
        f"user,restrict={restrict},model=virtio-net-pci,hostfwd=tcp:127.0.0.1:{port}-:22",
    ]


@contextmanager
def launch(qemu, trial, phase):
    serial = trial / f"serial-{phase}.log"
    log = trial / f"qemu-{phase}.log"
    with log.open("w", encoding="utf-8") as output:
        vm = subprocess.Popen(
            [*qemu, "-serial", f"file:{serial.name}"],
            cwd=trial,
            stdin=subprocess.DEVNULL,
            stdout=output,
            stderr=subprocess.STDOUT,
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
                scan = subprocess.run(
                    [
                        "ssh-keyscan",
                        "-T",
                        "3",
                        "-t",
                        "ed25519",
                        "-p",
                        str(port),
                        "127.0.0.1",
                    ],
                    check=False,
                    capture_output=True,
                    text=True,
                    timeout=6,
                )
                if scan.returncode == 0:
                    fingerprint = subprocess.run(
                        ["ssh-keygen", "-lf", "/dev/stdin"],
                        input=scan.stdout,
                        capture_output=True,
                        text=True,
                        check=True,
                        timeout=5,
                    ).stdout.split()[1]
                    if fingerprint != key[1]:
                        raise RuntimeError(
                            "SSH host key does not match the QEMU console"
                        )
                    known_hosts.write_text(scan.stdout, encoding="utf-8")

        if known_hosts.exists():
            try:
                probe = ssh(
                    trial, 'test "$(hostname)" = qemu-smoke', capture_output=True
                )
                if probe.returncode == 0:
                    print(
                        f"{serial.stem}: verified student SSH after {time.monotonic() - started:.1f} s"
                    )
                    return
                last_error = probe.stderr.strip()
                if "Host key verification failed" in last_error:
                    raise RuntimeError(last_error)
            except subprocess.TimeoutExpired as error:
                last_error = str(error)
        time.sleep(2)
    raise RuntimeError(
        f"Timed out waiting for verified student SSH after {timeout} s. {last_error}".rstrip()
    )


def ssh(trial, command=None, *, check=False, timeout=30, text=True, **kwargs):
    terminal = "-tt" if command is None else "-T"
    invocation = ["ssh", terminal, "-F", "ssh_config", DESTINATION]
    env = {**os.environ, "LC_ALL": "C"}
    if command is None:
        env["TERM"] = "xterm-256color"
    else:
        invocation.append(command)
    return subprocess.run(
        invocation,
        cwd=trial,
        env=env,
        check=check,
        text=text,
        timeout=timeout,
        **kwargs,
    )


def check_interactive_shell(trial, phase, history_command, *, record_history=False):
    commands = [
        '[[ -o login && -o interactive && -n "$ZSH_VERSION" ]] || exit 41',
        '[[ "$STARSHIP_SHELL" == zsh && "$PROMPT" == *starship* ]] || exit 42',
        "(( $+functions[prompt_starship_precmd] )) || exit 42",
        '[[ "${_comps[git]}" == _git && "${_comps[nix-shell]}" == _nix-shell ]] || exit 43',
        '[[ "$HISTFILE" == "$HOME/.zsh_history" && "$HISTSIZE" == 10000 '
        '&& "$SAVEHIST" == 10000 && -o sharehistory ]] || exit 44',
        "(( $+functions[_zsh_autosuggest_start] )) || exit 46",
        "(( $+functions[_zsh_highlight] )) || exit 47",
        "(( $+functions[history-substring-search-up] )) || exit 48",
        'bindkey | grep -q "history-substring-search-up" || exit 48',
        '[[ "${_comps[node]}" == _node ]] || exit 49',
    ]
    if record_history:
        commands.append(history_command)
    else:
        commands.append(
            f"fc -l 1 | sed -E 's/^[[:space:]]*[0-9]+[[:space:]]+//' "
            f"| grep -Fx '{history_command}' >/dev/null || exit 45"
        )
    completion_marker = "PASS: student shell checks"
    commands.append(f"printf '\\n%s\\n' '{completion_marker}'; exit 0")

    log = trial / f"shell-{phase}.log"
    with log.open("w", encoding="utf-8") as output:
        session = ssh(
            trial,
            input="\n".join(commands) + "\n",
            stdout=output,
            stderr=subprocess.STDOUT,
            timeout=90,
        )
    transcript = log.read_text(encoding="utf-8", errors="replace")
    if (
        "zsh-newuser-install" in transcript
        or "Z Shell configuration function" in transcript
    ):
        raise RuntimeError(f"{phase}: the Zsh first-run wizard appeared. See {log}")
    if session.returncode:
        checks = {
            41: "Zsh login",
            42: "Starship",
            43: "completion",
            44: "history settings",
            45: "saved history",
            46: "zsh-autosuggestions",
            47: "zsh-syntax-highlighting",
            48: "history-substring-search",
            49: "zsh-completions",
        }
        failed = checks.get(session.returncode, f"SSH exit {session.returncode}")
        raise RuntimeError(f"{phase}: {failed} check failed. See {log}")
    if completion_marker not in transcript.splitlines():
        raise RuntimeError(
            f"{phase}: the SSH session ended before completing the shell checks. See {log}"
        )
    print(
        f"{phase}: interactive Zsh, Starship, Git and Nix completion, and history passed"
    )


def check_quiet_shell(trial):
    result = ssh(
        trial,
        'test -n "$ZSH_VERSION" && test -z "$STARSHIP_SHELL" && test -z "$HISTFILE"',
        capture_output=True,
    )
    if result.returncode or result.stdout or result.stderr:
        raise RuntimeError(f"Non-interactive Zsh SSH startup check failed: {result!r}")
    print("Non-interactive Zsh SSH stayed quiet")


def run_smoke(args, trial, preload):
    qemu = [*prepare_clone(args, trial), *guest_network(args.port)]
    smoke = [
        sys.executable,
        str(REPO / "tests/smoke.py"),
        "--target",
        "qemu",
        "--arch",
        args.arch,
        "-F",
        "ssh_config",
        "--checkout",
        CHECKOUT,
        DESTINATION,
    ]
    history_command = f"print -r -- {trial.name}-history"
    custom_zshrc = "# QEMU student shell smoke test"
    check_zshrc = (
        'test -O ~/.zshrc && test "$(stat -c %a ~/.zshrc)" = 600 '
        f"&& printf '%s\\n' '{custom_zshrc}' | cmp - ~/.zshrc"
    )
    with launch(qemu, trial, "initial") as (vm, serial):
        wait_for_ssh(vm, serial, trial, args.port, args.boot_timeout)
        if preload:
            check_preload(partial(ssh, trial), preload)
        if args.student_shell:
            check_quiet_shell(trial)
            check_interactive_shell(
                trial, "initial", history_command, record_history=True
            )
            check_interactive_shell(trial, "reconnect", history_command)
            ssh(
                trial,
                f"""\
                test -O ~/.zshrc && test "$(stat -c %a ~/.zshrc)" = 644 || exit 1
                printf '%s\\n' '{custom_zshrc}' > ~/.zshrc && chmod 0600 ~/.zshrc || exit 1
                sudo -n systemd-tmpfiles --create 20-lab-student-shell.conf
            """,
                check=True,
            )
            ssh(trial, check_zshrc, check=True)
            print("Tmpfiles preserved the customized .zshrc contents, owner, and mode")
        boot_id, commit = ssh(
            trial,
            "sh -se",
            check=True,
            stdout=subprocess.PIPE,
            input=f"""\
            cat /proc/sys/kernel/random/boot_id
            mkdir "$HOME/{CHECKOUT}"
            cd "$HOME/{CHECKOUT}"
            git init --quiet
            printf '%s\\n' 'QEMU smoke checkout' > marker
            git add marker
            git -c user.name='QEMU Smoke' -c user.email=smoke@lab.invalid commit --quiet -m smoke
            git rev-parse HEAD
        """,
        ).stdout.splitlines()
        subprocess.run([*smoke, "--expect-commit", commit], cwd=trial, check=True)
        stop_guest(vm, trial, "reboot")

    with launch(qemu, trial, "rebooted") as (vm, serial):
        wait_for_ssh(vm, serial, trial, args.port, args.boot_timeout)
        if preload:
            check_preload(partial(ssh, trial), preload)
        subprocess.run(
            [
                *smoke,
                "--after-boot-id",
                boot_id,
                "--expect-commit",
                commit,
            ],
            cwd=trial,
            check=True,
        )
        ssh(trial, f'git -C "$HOME/{CHECKOUT}" diff --exit-code HEAD --', check=True)
        if args.student_shell:
            check_quiet_shell(trial)
            check_interactive_shell(trial, "rebooted", history_command)
            ssh(trial, check_zshrc, check=True)
            print("Reboot preserved the customized .zshrc contents, owner, and mode")
        stop_guest(vm, trial, "poweroff")


def run_editor(args, trial, preload):
    qemu = prepare_clone(args, trial)
    guest_ssh = partial(ssh, trial)
    cli = prepare_desktop(
        args.code,
        trial,
        preload,
        ssh_config=trial / "ssh_config",
        destination=DESTINATION,
    )
    with launch([*qemu, *guest_network(args.port, outbound=True)], trial, "setup") as (
        vm,
        serial,
    ):
        wait_for_ssh(vm, serial, trial, args.port, args.boot_timeout)
        start_exercise(guest_ssh, args.arch)
        stop_guest(vm, trial, "reboot")

    with launch([*qemu, *guest_network(args.port)], trial, "editor") as (vm, serial):
        wait_for_ssh(vm, serial, trial, args.port, args.boot_timeout)
        check_record(guest_ssh, "verify")
        before = check_preload(guest_ssh, preload)
        check_editor(cli, trial, args.arch, DESTINATION)
        after = check_preload(guest_ssh, preload)
        if before != after:
            raise RuntimeError(
                "The first editor connection changed the preloaded server or extension versions"
            )
        stop_guest(vm, trial, "poweroff")
    print(
        "PASS: the pinned desktop reused the guest preload with guest networking restricted"
    )


def run_integration(args, trial):
    qemu = [*prepare_clone(args, trial), *guest_network(args.port, outbound=True)]
    guest_ssh = partial(ssh, trial)
    rebuild_script = (REPO / "tests/guest-rebuild.sh").read_text()
    configuration = "qemu" if args.arch == "x86_64" else "qemu-aarch64"

    def check_rebuild(phase):
        ssh(
            trial,
            f"bash -s -- {phase} {configuration}",
            input=rebuild_script,
            check=True,
            timeout=900,
        )

    with launch(qemu, trial, "integration") as (vm, serial):
        wait_for_ssh(vm, serial, trial, args.port, args.boot_timeout)
        start_exercise(guest_ssh, args.arch)
        ssh(
            trial,
            f"{COMPOSE} down && docker compose up --wait --wait-timeout 240",
            check=True,
            timeout=360,
        )
        check_record(guest_ssh, "verify")
        check_rebuild("switch")
        stop_guest(vm, trial, "reboot")

    with launch(qemu, trial, "switched") as (vm, serial):
        wait_for_ssh(vm, serial, trial, args.port, args.boot_timeout)
        check_record(guest_ssh, "verify")
        check_rebuild("rollback")
        stop_guest(vm, trial, "reboot")

    with launch(qemu, trial, "rolled-back") as (vm, serial):
        wait_for_ssh(vm, serial, trial, args.port, args.boot_timeout)
        check_rebuild("verify")
        check_record(guest_ssh, "verify")
        stop_guest(vm, trial, "poweroff")
    print("PASS: Compose persistence, student rebuild, reboot, and rollback")


def stop_guest(vm, trial, action):
    result = ssh(trial, f"sudo -n systemctl --no-block {action}")
    if result.returncode not in (0, 255):
        result.check_returncode()
    status = vm.wait(timeout=90)
    if status:
        raise RuntimeError(f"QEMU exited with status {status} during guest {action}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--image", type=Path, required=True, help="unbooted base QCOW2 image"
    )
    parser.add_argument("--arch", choices=("x86_64", "aarch64"), required=True)
    parser.add_argument("--accel", choices=("kvm", "tcg"), default="tcg")
    parser.add_argument(
        "--port", type=int, default=24220, help="unused loopback SSH port"
    )
    parser.add_argument("--boot-timeout", type=int, default=360, metavar="SECONDS")
    parser.add_argument(
        "--cpus", type=int, default=4, metavar="N", help="guest vCPUs (default 4)"
    )
    parser.add_argument(
        "--student-shell",
        action="store_true",
        help="verify Zsh, Starship, plugin and history settings on a fresh student home",
    )
    parser.add_argument(
        "--vscode-preload",
        type=Path,
        help="verify the guest preload against this built Nix profile",
    )
    suite = parser.add_mutually_exclusive_group()
    suite.add_argument(
        "--code",
        type=Path,
        help="run the Remote-SSH course probe with this VS Code executable",
    )
    suite.add_argument(
        "--integration",
        action="store_true",
        help="run the Compose and rebuild integration checks",
    )
    args = parser.parse_args()
    args.image = args.image.resolve()
    if not args.image.is_file():
        parser.error("--image must name an existing QCOW2 file")
    if not 1 <= args.port <= 65535:
        parser.error("--port must be between 1 and 65535")
    if args.boot_timeout <= 0:
        parser.error("--boot-timeout must be positive")
    if args.cpus < 1:
        parser.error("--cpus must be positive")
    if args.code and not args.vscode_preload:
        parser.error("--code requires --vscode-preload")
    if (args.code or args.integration) and args.student_shell:
        parser.error("run --student-shell separately from --code and --integration")
    if args.code:
        args.code = args.code.resolve()

    try:
        preload = preload_manifest(args.vscode_preload) if args.vscode_preload else None
        scratch = REPO / ".scratch"
        scratch.mkdir(exist_ok=True)
        suite_name = (
            "vscode" if args.code else "integration" if args.integration else "smoke"
        )
        trial = Path(
            tempfile.mkdtemp(prefix=f"qemu-{suite_name}-{args.arch}.", dir=scratch)
        )
        print(f"QEMU smoke logs and overlay: {trial}")
        if args.code:
            run_editor(args, trial, preload)
        elif args.integration:
            run_integration(args, trial)
        else:
            run_smoke(args, trial, preload)
        subprocess.run(
            ["qemu-img", "check", "-f", "qcow2", "disk.qcow2"], cwd=trial, check=True
        )
    except (OSError, RuntimeError, ValueError, subprocess.SubprocessError) as error:
        print(f"FAIL: {error}", file=sys.stderr)
        return 1
    if args.student_shell:
        print("PASS: student shell checks across reconnect and reboot")
    if not args.code and not args.integration:
        print("PASS: QEMU boot, SSH smoke checks, and checkout persistence")
    return 0


if __name__ == "__main__":
    sys.exit(main())
