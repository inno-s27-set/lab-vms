#!/usr/bin/env python3
"""Check relative markdown links and heading anchors in the docs tree.

Runs without network access. External (http/https/mailto) links are skipped.
Directories named .scratch, .git, .venv, node_modules and the
sentences-per-line submodule are not scanned, so maintainer evidence and
third-party docs kept there do not break the check.
"""

import re
import sys
from pathlib import Path

SKIP_DIRS = {
    ".scratch",
    ".git",
    ".venv",
    "node_modules",
    "__pycache__",
    "sentences-per-line",
}
LINK_RE = re.compile(r"\[[^\]]*\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
HEADING_RE = re.compile(r"^#{1,6}\s+(.*)$")


def github_anchor(heading: str) -> str:
    """Approximate GitHub's heading-anchor slugification."""
    text = heading.strip().lower()
    text = re.sub(r"[`*_~]", "", text)
    text = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", text)
    text = re.sub(r"[^\w\s-]", "", text, flags=re.UNICODE)
    text = re.sub(r"\s+", "-", text)
    return text.strip("-")


def anchors_for(path: Path) -> set[str]:
    anchors: set[str] = set()
    seen: dict[str, int] = {}
    try:
        lines = path.read_text(encoding="utf-8").splitlines()
    except (OSError, UnicodeDecodeError):
        return anchors
    in_fence = False
    for line in lines:
        if line.lstrip().startswith("```"):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        m = HEADING_RE.match(line)
        if not m:
            continue
        base = github_anchor(m.group(1))
        count = seen.get(base, 0)
        seen[base] = count + 1
        anchors.add(base if count == 0 else f"{base}-{count}")
    return anchors


def iter_markdown(root: Path):
    for path in sorted(root.rglob("*.md")):
        if any(part in SKIP_DIRS for part in path.parts):
            continue
        yield path


def main() -> int:
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(".")
    failures: list[str] = []
    anchor_cache: dict[Path, set[str]] = {}

    for md in iter_markdown(root):
        text = md.read_text(encoding="utf-8")
        for m in LINK_RE.finditer(text):
            target = m.group(1).strip("<>")
            if target.startswith(("http://", "https://", "mailto:", "tel:")):
                continue
            link_path, _, anchor = target.partition("#")
            resolved = md.parent / link_path if link_path else md
            if link_path and ".scratch" in Path(link_path).parts:
                continue
            if link_path and not resolved.exists():
                failures.append(f"{md}: broken link -> {target}")
                continue
            if anchor and resolved.suffix == ".md" and resolved.exists():
                key = resolved.resolve()
                if key not in anchor_cache:
                    anchor_cache[key] = anchors_for(resolved)
                if anchor not in anchor_cache[key]:
                    failures.append(f"{md}: broken anchor -> {target}")

    if failures:
        print("Markdown link check FAILED:")
        for failure in failures:
            print(f"  {failure}")
        return 1
    print("Markdown link check passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
