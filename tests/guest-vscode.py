"""Inspect the built VS Code profile over SSH as the student."""

import hashlib
import json
import os
from pathlib import Path
import stat
import subprocess
import sys

commit, version = sys.argv[1:]
agent = Path.home() / ".vscode-server"
bootstrap = agent / f"code-{commit}"
server = agent / "cli/servers" / f"Stable-{commit}" / "server"
node = server / "node"
registry = agent / "extensions/extensions.json"

for path in (agent, agent / "extensions", registry, bootstrap, server, node):
    if path.is_symlink() or not path.exists() or path.stat().st_uid != os.getuid():
        sys.exit(f"Expected a student-owned preload path: {path}")
    if not path.stat().st_mode & stat.S_IWUSR or not os.access(path, os.W_OK):
        sys.exit(f"Preload path is not writable by the student: {path}")

product = json.loads((server / "product.json").read_text())
if (product["commit"], product["version"], product["quality"]) != (
    commit,
    version,
    "stable",
):
    sys.exit("Preloaded VS Code Server product metadata differs from the pin")
if (
    subprocess.check_output([bootstrap, "--version"], text=True).strip()
    != f"code {version} (commit {commit})"
):
    sys.exit("Preloaded Remote-SSH bootstrap version differs from the pin")

extensions = subprocess.check_output(
    [server / "bin/code-server", "--list-extensions", "--show-versions"],
    text=True,
).splitlines()
hashes = {}
for binary in (bootstrap, node):
    with binary.open("rb") as stream:
        hashes[binary.name] = hashlib.file_digest(stream, "sha256").hexdigest()

print(
    json.dumps(
        {
            "extensions": sorted(extensions),
            "hashes": hashes,
            "inodes": [path.stat().st_ino for path in (bootstrap, node)],
        }
    )
)
