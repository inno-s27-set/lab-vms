"""Package the maintainer probes using only Python's standard library."""
import argparse
import json
from pathlib import Path
import zipfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("output", type=Path)
parser.add_argument("--hover", action="store_true")
args = parser.parse_args()
source = Path(__file__).resolve().parent
package = json.loads((source / "package.json").read_text())
manifest = (source / "extension.vsixmanifest").read_text()
files = ["extension.cjs", "tests.cjs"]
if args.hover:
    package["name"] = "unkernel-lab-hover-probe"
    package["main"] = "./hover.cjs"
    package["contributes"] = {"commands": [{"command": "unkernelLab.checkHover", "title": "Unkernel Lab: Check Hover"}]}
    manifest = manifest.replace("unkernel-lab-python-probe", package["name"])
    files = ["hover.cjs"]
with zipfile.ZipFile(args.output, "w", zipfile.ZIP_DEFLATED) as archive:
    archive.writestr("extension.vsixmanifest", manifest)
    archive.writestr("[Content_Types].xml", (source / "[Content_Types].xml").read_bytes())
    archive.writestr("extension/package.json", json.dumps(package, indent=2))
    for name in files:
        archive.write(source / name, "extension/" + name)
