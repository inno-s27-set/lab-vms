#!/usr/bin/env python3
"""Assert that a disk image carries a GPT with an ESP and a Linux root.

Reads the first 34 sectors through qemu-img (which understands qcow2,
vhdx and vpc containers) and checks the protective MBR, the GPT header
and the partition entries. Exits non-zero with the reason on failure.
"""

import argparse
import struct
import subprocess
import sys
import tempfile
import uuid
from pathlib import Path

SECTOR = 512
ESP_TYPE = uuid.UUID("c12a7328-f81f-11d2-ba4b-00a0c93ec93b")
# Root partition types accepted: the generic Linux filesystem type
# written by make-disk-image (qemu-x86_64 qcow2, hyperv vhdx), and the
# systemd discoverable root types written by systemd-repart Type=root
# (the qemu-aarch64 offline image in vms/qemu/offline-image.nix), which
# are architecture-specific. GUIDs verified by generating repart images
# with --architecture=x86-64/arm64 under the pinned systemd.
ROOT_TYPES = {
    uuid.UUID("0fc63daf-8483-4772-8e79-3d69d8477de4"),  # Linux filesystem
    uuid.UUID("4f68bce3-e8cd-4db1-96e7-fbcaf984b709"),  # root-x86-64
    uuid.UUID("b921b045-1df0-41c3-af44-4c6f280d3fae"),  # root-arm64
}


def fail(message):
    raise SystemExit(f"FAIL: {message}")


def read_header(image, fmt):
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp) / "header.raw"
        subprocess.run(
            [
                "qemu-img",
                "dd",
                "-f",
                fmt,
                "-O",
                "raw",
                f"if={image}",
                f"of={out}",
                f"bs={SECTOR}",
                "count=34",
            ],
            check=True,
            capture_output=True,
        )
        return out.read_bytes()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("image", type=Path)
    parser.add_argument("format", choices=("qcow2", "vhdx", "vpc", "raw"))
    args = parser.parse_args()

    data = read_header(args.image, args.format)
    if len(data) < 34 * SECTOR:
        fail(
            f"{args.image}: only {len(data)} bytes readable, expected a full GPT header"
        )
    if data[510:512] != b"\x55\xaa" or data[450] != 0xEE:
        fail(f"{args.image}: missing protective MBR (type 0xEE), not a GPT disk")
    if data[SECTOR : SECTOR + 8] != b"EFI PART":
        fail(f"{args.image}: missing EFI PART header at LBA 1, not a GPT disk")

    def u32(offset):
        return struct.unpack("<I", data[offset : offset + 4])[0]

    def u64(offset):
        return struct.unpack("<Q", data[offset : offset + 8])[0]

    header = SECTOR
    entries_lba = u64(header + 72)
    entry_count = u32(header + 80)
    entry_size = u32(header + 84)
    if entry_size < 56 or entries_lba * SECTOR + entry_count * entry_size > len(data):
        fail(f"{args.image}: GPT entry array lies outside the readable header")

    found = {}
    for index in range(entry_count):
        offset = entries_lba * SECTOR + index * entry_size
        ptype = uuid.UUID(bytes_le=data[offset : offset + 16])
        if ptype.int == 0:
            continue
        first, last = u64(offset + 32), u64(offset + 40)
        name = (
            data[offset + 56 : offset + 56 + 36]
            .decode("utf-16le", errors="replace")
            .rstrip("\x00")
        )
        found.setdefault(ptype, []).append((first, last, name))

    if ESP_TYPE not in found:
        fail(f"{args.image}: no EFI system partition (type {ESP_TYPE}) in the GPT")
    root_type = next((ptype for ptype in ROOT_TYPES if ptype in found), None)
    if root_type is None:
        accepted = ", ".join(str(ptype) for ptype in sorted(ROOT_TYPES))
        fail(f"{args.image}: no root partition (type one of {accepted})")

    for label, ptype in (("ESP", ESP_TYPE), ("root", root_type)):
        first, last, name = found[ptype][0]
        print(
            f"{label}: type={ptype} LBA {first}-{last} "
            f"{(last - first + 1) * SECTOR / 1048576:.0f} MiB name={name!r}"
        )
    print(f"PASS: {args.image} is a GPT disk with an ESP and a Linux root")


if __name__ == "__main__":
    sys.exit(main())
