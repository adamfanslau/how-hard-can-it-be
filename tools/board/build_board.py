#!/usr/bin/env python3
"""Assemble the review board into build/board/, ready to publish.

Takes the page (tools/board/index.html), the decisions and content
(tools/board/manifest.json) and the current build outputs: models and renders.
Run `make assets renders` first.
"""

from __future__ import annotations

import base64
import json
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "tools" / "board"
BUILD = ROOT / "build"
OUT = BUILD / "board"

VIEWS = {"lineup_front": "view_00.png", "lineup_back": "view_03.png"}


def need(path: Path, hint: str) -> Path:
    if not path.exists():
        sys.exit(f"missing {path.relative_to(ROOT)}; run: {hint}")
    return path


def main() -> None:
    manifest = json.loads((SRC / "manifest.json").read_text())
    looks = [(look["build"], look["look"]) for look in manifest["looks"]]

    if OUT.exists():
        shutil.rmtree(OUT)
    for folder in ("models", "renders"):
        (OUT / folder).mkdir(parents=True)

    # Page, with the manifest inlined so it renders without a second request.
    page = (SRC / "index.html").read_text()
    inline = json.dumps(manifest, ensure_ascii=False).replace("</", "<\\/")
    if "/*MANIFEST*/" not in page:
        sys.exit("index.html has no /*MANIFEST*/ placeholder")
    (OUT / "index.html").write_text(page.replace("/*MANIFEST*/", inline))

    # Models: the review host does not serve .glb, so each one is wrapped as
    # base64 in a .json file. The bytes are the .glb the game uses.
    for build, number in looks:
        name = f"look_{build}_{number}"
        glb = need(BUILD / "models" / "characters" / f"{name}.glb", "make assets")
        encoded = base64.b64encode(glb.read_bytes()).decode("ascii")
        (OUT / "models" / f"{name}.json").write_text(json.dumps({"glb": encoded}))
        hero = need(BUILD / "renders" / "characters" / f"{name}_hero.png", "make renders")
        shutil.copy(hero, OUT / "renders" / f"{build}_{number}.png")

    # Line-ups: every look from the front and from behind, in manifest order.
    for sheet, view in VIEWS.items():
        frames = [need(BUILD / "renders" / "characters" / f"look_{build}_{number}" / view,
                       "make renders") for build, number in looks]
        subprocess.run(["magick", "montage", *map(str, frames), "-tile", f"{len(frames)}x1",
                        "-geometry", "+0+0", str(OUT / "renders" / f"{sheet}.png")], check=True)

    total = 0
    for path in sorted(p for p in OUT.rglob("*") if p.is_file()):
        size = path.stat().st_size
        total += size
        print(f"  {size / 1024:8.0f} KB  {path.relative_to(OUT)}")
    print(f"[board] {OUT.relative_to(ROOT)}: {total / 1024 / 1024:.1f} MB")


if __name__ == "__main__":
    main()
