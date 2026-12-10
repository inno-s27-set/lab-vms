"""Check a guest's VS Code preload and exercise it through the desktop client."""

from collections import deque
import hashlib
import json
import os
from pathlib import Path
import re
import signal
import subprocess
import sys
import time


PROBE = Path(__file__).resolve().parent / "editor-probe"
REMOTE_SSH = "ms-vscode-remote.remote-ssh"
REMOTE_SSH_VERSION = "0.128.0"
EXISTING_INSTALLATION = re.compile(
    r"^\[[\d:.]+\] > Found existing installation at /home/student/\.vscode-server(?:[/.]|$)",
    re.MULTILINE,
)
EXTENSIONS = {
    "ms-python.debugpy",
    "ms-python.python",
    "ms-python.vscode-pylance",
    "ms-python.vscode-python-envs",
}


def preload_manifest(profile):
    (product_path,) = profile.glob("cli/servers/Stable-*/server/product.json")
    product = json.loads(product_path.read_text())
    commit, version = product["commit"], product["version"]
    if not re.fullmatch(r"[0-9a-f]{40}", commit) or not re.fullmatch(
        r"\d+\.\d+\.\d+", version
    ):
        raise RuntimeError("Invalid version or commit in the VS Code preload")

    registry = json.loads((profile / "extensions/extensions.json").read_text())
    if (
        len(registry) != len(EXTENSIONS)
        or {item["identifier"]["id"].lower() for item in registry} != EXTENSIONS
    ):
        raise RuntimeError(
            "The built preload does not register all four course extensions"
        )
    hashes = {}
    for binary in (profile / f"code-{commit}", product_path.with_name("node")):
        with binary.open("rb") as stream:
            hashes[binary.name] = hashlib.file_digest(stream, "sha256").hexdigest()
    return (
        commit,
        version,
        sorted(
            f"{item['identifier']['id'].lower()}@{item['version']}" for item in registry
        ),
        hashes,
    )


def check_preload(ssh, expected):
    commit, version, extensions, hashes = expected
    script = Path(__file__).with_name("guest-vscode.py").read_text()
    output = ssh(
        f"python3 - {commit} {version}",
        input=script,
        stdout=subprocess.PIPE,
        check=True,
    ).stdout
    actual = json.loads(output)
    if actual["extensions"] != extensions:
        raise RuntimeError(
            f"Guest VS Code extensions differ from the preload: {actual['extensions']}"
        )
    if actual["hashes"] != hashes:
        raise RuntimeError(
            "Guest VS Code server or bootstrap differs from the built preload"
        )
    print(f"Verified the writable VS Code {version} preload and four extensions")
    return actual


def prepare_desktop(
    code, trial, expected, *, ssh_config, destination, desktop_settings=None
):
    commit, version, _, _ = expected
    local_version = subprocess.check_output(
        [code, "--version"], text=True, timeout=30
    ).splitlines()
    if local_version[:2] != [version, commit]:
        raise RuntimeError(
            f"VS Code desktop version does not match the preload: {local_version}"
        )

    profile = trial / "editor-data"
    user = profile / "User"
    user.mkdir(parents=True)
    (user / "settings.json").write_text(
        json.dumps(
            {
                "remote.SSH.configFile": str(ssh_config),
                "remote.SSH.remotePlatform": {destination: "linux"},
                "remote.SSH.localServerDownload": "off",
                "remote.SSH.useExecServer": True,
                "remote.SSH.connectTimeout": 60,
                "remote.autoForwardPorts": False,
                "security.workspace.trust.enabled": False,
                "telemetry.telemetryLevel": "off",
                "update.mode": "none",
                "extensions.autoUpdate": False,
                "extensions.autoCheckUpdates": False,
                "extensions.ignoreRecommendations": True,
                "workbench.startupEditor": "none",
                **(desktop_settings or {}),
            }
        )
    )
    extensions = trial / "editor-extensions"
    cli = [
        str(code),
        "--user-data-dir",
        str(profile),
        "--extensions-dir",
        str(extensions),
    ]
    subprocess.run(
        [*cli, "--install-extension", f"{REMOTE_SSH}@{REMOTE_SSH_VERSION}"],
        check=True,
        timeout=180,
    )
    installed = subprocess.check_output(
        [*cli, "--list-extensions", "--show-versions"], text=True, timeout=30
    )
    if f"{REMOTE_SSH}@{REMOTE_SSH_VERSION}" not in installed.splitlines():
        raise RuntimeError(
            f"Expected Remote-SSH {REMOTE_SSH_VERSION} in the isolated profile"
        )
    return cli


def check_editor(cli, trial, arch, destination):
    report_path = trial / "editor-report.json"
    env = {
        **os.environ,
        "UNKERNEL_LAB_VSCODE_AUTORUN": "1",
        "UNKERNEL_LAB_VSCODE_COURSE": "1",
        "UNKERNEL_LAB_VSCODE_WORKSPACE": "/home/student/observability",
        "UNKERNEL_LAB_VSCODE_ARCH": arch,
        "UNKERNEL_LAB_VSCODE_REPORT": str(report_path),
        "UNKERNEL_LAB_VSCODE_CLOSE": "1",
    }
    report = {}
    with (trial / "editor-launch.log").open("w") as output:
        desktop = subprocess.Popen(
            [
                *cli,
                "--new-window",
                "--wait",
                f"--extensionDevelopmentPath={PROBE}",
                "--folder-uri",
                f"vscode-remote://ssh-remote+{destination}/home/student/observability",
            ],
            env=env,
            cwd=trial,
            stdout=output,
            stderr=subprocess.STDOUT,
            start_new_session=True,
        )
        try:
            deadline = time.monotonic() + 720
            while time.monotonic() < deadline:
                if report_path.exists():
                    report = json.loads(report_path.read_text())
                    if "passed" in report:
                        break
                if desktop.poll() is not None:
                    raise RuntimeError(
                        f"VS Code exited before a final probe report. See {trial}"
                    )
                time.sleep(2)
            if report.get("passed") is not True:
                stage = report.get("failedStage", report.get("stage", "startup"))
                detail = report.get("error", "no passing report before the deadline")
                output = (report.get("terminalOutput") or "").strip()
                if output:
                    detail += f" terminalOutput={output[-500:]!r}"
                attempts = report.get("terminalDispatchAttempts") or []
                if attempts:
                    detail += f" dispatchAttempts={attempts!r}"
                raise RuntimeError(f"VS Code probe failed at {stage}: {detail}")
            hover = report.get("hover", {}).get("results", [])
            forwards = report.get("forwards", {})
            if not (
                report.get("edit") is True
                and report.get("terminal") is True
                and report.get("compose") is True
                and len(hover) == 3
                and all(result.get("passed") is True for result in hover)
                and report.get("definition")
                and report.get("completion") == "AsyncClient"
                and forwards.get("app")
                and forwards.get("openobserve")
            ):
                raise RuntimeError(
                    "VS Code reported success without all required observations"
                )
            logs = (trial / "editor-data/logs").rglob("*Remote - SSH.log")
            # The log can also contain the installer script that emits this message.
            if not any(EXISTING_INSTALLATION.search(log.read_text()) for log in logs):
                raise RuntimeError(
                    "Remote-SSH did not report finding the existing server installation"
                )
        except RuntimeError:
            launch_log = trial / "editor-launch.log"
            if launch_log.exists():
                print("Last lines from editor-launch.log", file=sys.stderr)
                with launch_log.open(encoding="utf-8", errors="replace") as lines:
                    sys.stderr.writelines(deque(lines, maxlen=50))
            raise
        finally:
            # The --wait CLI and Electron share a dedicated process group.
            try:
                os.killpg(desktop.pid, signal.SIGTERM)
            except ProcessLookupError:
                pass
            try:
                desktop.wait(timeout=10)
            except subprocess.TimeoutExpired:
                os.killpg(desktop.pid, signal.SIGKILL)
                desktop.wait()
    print(
        "PASS: Remote-SSH edit, terminal, language features, and HTTP to both Compose services"
    )
