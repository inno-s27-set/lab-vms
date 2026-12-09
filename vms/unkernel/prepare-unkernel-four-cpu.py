"""Stage a four-vCPU Unkernel trial from the archived two-vCPU bundle."""

import argparse
import hashlib
import json
from pathlib import Path


def replace_once(launcher: bytes, before: bytes, after: bytes) -> bytes:
    if launcher.count(before) != 1:
        raise ValueError(f"unexpected archived launcher content for {before!r}")
    return launcher.replace(before, after)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="archived Node bundle")
    parser.add_argument("output", type=Path, help="new writable trial directory")
    parser.add_argument(
        "--root-image", type=Path, help="override with a clone-first NixOS ext4 image"
    )
    args = parser.parse_args()

    source = args.source.resolve(strict=True)
    manifest = json.loads((source / "checksums.json").read_text(encoding="utf-8"))
    launcher = (source / "launcher.mjs").read_bytes()
    if hashlib.sha256(launcher).hexdigest() != manifest.get("launcher.mjs"):
        parser.error("the archived launcher did not match its manifest")
    root_image = None
    try:
        launcher = replace_once(launcher, b"cpus: 2,", b"cpus: 4,")
        launcher = replace_once(launcher, b"two guest CPUs", b"four guest CPUs")
        if args.root_image is not None:
            if "assets/root.ext4" not in manifest:
                parser.error("the archived manifest does not include assets/root.ext4")
            root_image = args.root_image.resolve(strict=True)
            with root_image.open("rb") as image:
                image_digest = hashlib.file_digest(image, "sha256").hexdigest()
            launcher = replace_once(
                launcher, b"[[2222, 22], [8080, 80], [5080, 5080]]", b"[[2222, 22]]"
            )
            launcher = replace_once(
                launcher,
                b"JSON.stringify(state)",
                b"JSON.stringify({publicKey: state.publicKey})",
            )
            launcher = replace_once(
                launcher,
                b"Project: /home/student/lab\\nApplication: http://127.0.0.1:8080\\n"
                b"OpenObserve: http://127.0.0.1:5080\\nRun docker compose up --build -d in the guest project.",
                b"Connect with VS Code Remote-SSH and clone the exercise into your home directory. "
                b"Use VS Code to forward the exercise ports.",
            )
    except (OSError, ValueError) as error:
        parser.error(str(error))

    entries = set()
    for filename in manifest:
        path = Path(filename)
        if (
            path.is_absolute()
            or not path.parts
            or ".." in path.parts
            or path.parts[0] == "checksums.json"
        ):
            parser.error(f"invalid manifest path {filename!r}")
        if not (source / path).is_file():
            parser.error(f"missing archived file {filename!r}")
        entries.add(path.parts[0])

    args.output.mkdir(mode=0o700)
    if root_image is None:
        for entry in sorted(entries - {"launcher.mjs"}):
            (args.output / entry).symlink_to(source / entry)
    else:
        for name in list(manifest):
            output = args.output / name
            if name == "assets/root.ext4":
                output.parent.mkdir(parents=True, exist_ok=True)
                output.symlink_to(root_image)
                manifest[name] = image_digest
            elif Path(name).parts[0] in {"assets", "test"} or name in {
                "lib.mjs",
                "package.json",
                "package-lock.json",
            }:
                output.parent.mkdir(parents=True, exist_ok=True)
                output.symlink_to(source / name)
            elif name != "launcher.mjs":
                del manifest[name]
    with (args.output / "launcher.mjs").open("xb") as output:
        output.write(launcher)
    manifest["launcher.mjs"] = hashlib.sha256(launcher).hexdigest()
    with (args.output / "checksums.json").open("x", encoding="utf-8") as output:
        output.write(json.dumps(manifest, indent=2) + "\n")


if __name__ == "__main__":
    main()
