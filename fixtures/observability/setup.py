import os
import secrets
import subprocess
from pathlib import Path
from tempfile import NamedTemporaryFile


def create_credentials(project: Path) -> None:
    destination = project / ".env"
    if destination.is_file():
        return

    with NamedTemporaryFile(
        dir=project, prefix=".env.tmp-", mode="w", encoding="utf-8"
    ) as temporary:
        os.fchmod(temporary.fileno(), 0o600)
        temporary.write(
            f"POSTGRES_PASSWORD={secrets.token_hex(24)}\n"
            "ZO_ROOT_USER_EMAIL=student@lab.invalid\n"
            f"ZO_ROOT_USER_PASSWORD=Lab{secrets.token_hex(24)}!\n"
        )
        temporary.flush()
        try:
            # Publish the complete private file and let concurrent runs keep the winner.
            os.link(temporary.name, destination)
        except FileExistsError:
            if not destination.is_file():
                raise SystemExit(".env must be a regular file") from None


def main() -> None:
    project = Path(__file__).resolve().parent
    create_credentials(project)
    subprocess.run(
        ["uv", "sync", "--project", "app", "--locked", "--no-python-downloads"],
        cwd=project,
        env={**os.environ, "UV_PROJECT_ENVIRONMENT": str(project / ".venv")},
        check=True,
    )


if __name__ == "__main__":
    main()
