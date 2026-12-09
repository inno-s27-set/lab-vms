"""Set up the checked-in observability lab and verify record persistence."""

from pathlib import Path
import subprocess


REPO = Path(__file__).resolve().parents[1]
COMPOSE = 'cd "$HOME/observability" && docker compose'


def start_exercise(ssh, arch):
    archive = subprocess.check_output(
        ["git", "archive", "HEAD:fixtures/lab-observability"], cwd=REPO
    )
    ssh(
        'mkdir "$HOME/observability" && tar -xf - -C "$HOME/observability"',
        input=archive,
        text=False,
        check=True,
    )
    ssh(
        'cd "$HOME/observability" && nix develop --no-write-lock-file path:. --command python3 setup.py',
        check=True,
        timeout=600,
    )
    ssh(f"{COMPOSE} up --build --wait --wait-timeout 240", check=True, timeout=1200)
    native_imports = (
        "import platform, psycopg, psycopg_binary.pq, pydantic_core._pydantic_core; "
        f"assert platform.machine() == {arch!r} and psycopg.pq.__impl__ == 'binary'"
    )
    ssh(f'{COMPOSE} exec -T app python -c "{native_imports}"', check=True)
    check_record(ssh, "create")


def check_record(ssh, phase):
    script = Path(__file__).with_name("guest-observability.py").read_text()
    ssh(
        f'cd "$HOME/observability" && python3 - {phase}',
        input=script,
        check=True,
        timeout=390,
    )
