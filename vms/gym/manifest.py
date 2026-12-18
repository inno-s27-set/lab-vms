"""Predict Docker 29 containerd image IDs for uncompressed docker-archive layers."""

import hashlib
import json
import tarfile
from pathlib import Path


def digest(data):
    return "sha256:" + hashlib.sha256(data).hexdigest()


def image_id(archive, image):
    raw = archive.extractfile(image["Config"]).read()
    config = json.loads(raw)
    if (config["os"], config["architecture"]) != ("linux", "amd64"):
        raise ValueError(f"unexpected platform for {image['RepoTags']}")
    # Docker reconstructs a schema 2 manifest on import. Field order and
    # whitespace affect its digest. The outer zstd stream is not a layer.
    manifest = {
        "schemaVersion": 2,
        "mediaType": "application/vnd.docker.distribution.manifest.v2+json",
        "config": {
            "mediaType": "application/vnd.docker.container.image.v1+json",
            "digest": digest(raw),
            "size": len(raw),
        },
        "layers": [
            {
                "mediaType": "application/vnd.docker.image.rootfs.diff.tar",
                "digest": diff_id,
                "size": archive.getmember(name).size,
            }
            for name, diff_id in zip(
                image["Layers"], config["rootfs"]["diff_ids"], strict=True
            )
        ],
    }
    return digest(json.dumps(manifest, separators=(",", ":")).encode())


for path in sorted(Path.cwd().glob("*.tar")):
    with tarfile.open(path) as archive:
        (image,) = json.load(archive.extractfile("manifest.json"))
        (tag,) = image["RepoTags"]
        print(tag, image_id(archive, image), path.name + ".zst")
