#!/usr/bin/env python3
"""Build a NoCloud ISO with the public login keys for one classroom VM."""

import argparse
import base64
import binascii
import json
import re
import subprocess
import tempfile
from pathlib import Path


def read_public_key(path):
    lines = path.read_bytes().strip().splitlines()
    fields = lines[0].split(maxsplit=2) if len(lines) == 1 else []
    if len(fields) >= 2 and fields[0] == b"ssh-ed25519":
        try:
            key = base64.b64decode(fields[1], validate=True)
        except binascii.Error:
            key = b""
        header = b"\x00\x00\x00\x0bssh-ed25519\x00\x00\x00\x20"
        if key.startswith(header) and len(key) == len(header) + 32:
            return f"ssh-ed25519 {base64.b64encode(key).decode('ascii')}"
    raise ValueError(f"Expected one OpenSSH Ed25519 public key in {path}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--hostname", required=True)
    parser.add_argument("--instance-id", required=True)
    parser.add_argument("--student-key", action="append", type=Path, required=True)
    parser.add_argument("--admin-key", action="append", type=Path, default=[])
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    if not re.fullmatch(r"[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?", args.hostname):
        parser.error("--hostname must be a lowercase DNS label")
    if not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9._-]{0,127}", args.instance_id):
        parser.error(
            "--instance-id must contain only letters, digits, dots, underscores or hyphens"
        )

    try:
        files = []
        for account, paths in [
            ("student", args.student_key),
            ("lab-admin", args.admin_key),
        ]:
            keys = [read_public_key(path) for path in paths]
            if keys:
                files.append(
                    {
                        "path": f"/etc/classroom/authorized_keys/{account}",
                        "owner": "root:root",
                        "permissions": "0644",
                        "content": "\n".join(keys) + "\n",
                    }
                )
        metadata = {"instance-id": args.instance_id, "local-hostname": args.hostname}

        with tempfile.TemporaryDirectory(dir=args.output.parent) as temporary:
            staging = Path(temporary)
            user_data = staging / "user-data"
            meta_data = staging / "meta-data"
            image = staging / "seed.iso"
            user_data.write_text(
                "#cloud-config\n" + json.dumps({"write_files": files}) + "\n"
            )
            meta_data.write_text(json.dumps(metadata) + "\n")
            subprocess.run(
                [
                    "xorriso",
                    "-as",
                    "mkisofs",
                    "-quiet",
                    "-volid",
                    "CIDATA",
                    "-joliet",
                    "-rock",
                    "-output",
                    str(image),
                    str(user_data),
                    str(meta_data),
                ],
                check=True,
            )
            image.chmod(0o600)
            args.output.hardlink_to(image)
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
