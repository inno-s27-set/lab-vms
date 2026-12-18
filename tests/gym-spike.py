"""Measure two fresh KVM guests with the same images and outbound access disabled."""

import argparse
import importlib
import subprocess
import tempfile
import time
from pathlib import Path

qemu = importlib.import_module("qemu-smoke")
gym = qemu.REPO / "tools/gym"


def measure(args):
    trial = Path(tempfile.mkdtemp(prefix="gym-", dir=qemu.REPO / ".scratch"))
    print(trial, "compressed bytes", args.image.stat().st_size)
    command = qemu.prepare_clone(args, trial) + qemu.guest_network(args.port)
    manifest = (args.bundle / "manifest").read_text().splitlines()
    if len(manifest) != 7:
        raise ValueError("expected seven images")

    def remote(command, **kwargs):
        return qemu.ssh(trial, command, check=True, timeout=600, **kwargs)

    def storage(stage):
        print(stage)
        remote("""set -e
          sync
          df -B1 --output=used,avail /
          sudo -n du -s -B1 "$(docker info --format '{{.DockerRootDir}}')"
        """)
        print("overlay allocated bytes", (trial / "disk.qcow2").stat().st_blocks * 512)

    for phase in ("initial", "reboot"):
        start = time.monotonic()
        with qemu.launch(command, trial, phase) as (vm, serial):
            qemu.wait_for_ssh(vm, serial, trial, args.port, args.boot_timeout)
            remote(
                "systemctl --user start docker && docker info -f '{{.SecurityOptions}}' | grep rootless"
            )
            if args.bundled:
                remote("""timeout 540 bash -c '
                    until systemctl --user is-active --quiet gym-images; do
                      systemctl --user is-failed --quiet gym-images && exit 1
                      sleep 1
                    done'
                """)
                log = remote(
                    "sudo -n journalctl -b _SYSTEMD_USER_UNIT=gym-images.service -o cat",
                    stdout=subprocess.PIPE,
                ).stdout
                print(log)
                event = "loaded" if phase == "initial" else "unchanged"
                if log.count("Verified " + event) != len(manifest) or (
                    phase == "initial" and "Initial images: 0" not in log
                ):
                    raise RuntimeError("unexpected preload history")
            elif phase == "initial":
                remote('test -z "$(docker image ls -aq)"')
                for line in manifest:
                    with (args.bundle / line.split()[2]).open("rb") as archive:
                        remote("docker image load", stdin=archive, text=False)
            print("images ready seconds", time.monotonic() - start)
            remote(
                """set -e
              while read -r tag expected archive; do
                test "$(docker image inspect -f '{{.Id}}' "$tag")" = "$expected"
              done""",
                input="\n".join(manifest) + "\n",
            )
            storage(phase)
            if phase == "initial":
                checkout = subprocess.check_output(
                    [
                        "tar",
                        "cf",
                        "-",
                        "-C",
                        gym / "checkout",
                        "compose.yaml",
                        "Caddyfile",
                        "Dockerfile",
                        "web.Dockerfile",
                        "main.ts",
                        "main.py",
                        ".dockerignore",
                    ]
                )
                remote("mkdir gym && tar xf - -C gym", input=checkout, text=False)
                for revision in ("first", "second"):
                    before = time.monotonic()
                    remote(
                        f"bash -s -- {revision}", input=(gym / "deploy.sh").read_text()
                    )
                    print(
                        revision,
                        "deployment seconds",
                        time.monotonic() - before,
                        "since boot",
                        time.monotonic() - start,
                    )
                    storage(revision)
            remote(
                "systemctl --failed --no-legend; systemctl --user --failed --no-legend"
            )
            qemu.stop_guest(vm, trial, "poweroff")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("image", type=Path)
    parser.add_argument("bundle", type=Path)
    parser.add_argument("--bundled", action="store_true")
    parser.add_argument("--port", type=int, default=22917)
    # Match qemu-smoke.py's default: a first boot that seeds the VS Code
    # preload from the store (the Hyper-V template) needs well over the
    # old hardcoded 180 s on this host (149.6 s measured 2026-12-18).
    parser.add_argument("--boot-timeout", type=int, default=360)
    parser.set_defaults(arch="x86_64", accel="kvm")
    args = parser.parse_args()
    args.image = args.image.resolve(strict=True)
    measure(args)
