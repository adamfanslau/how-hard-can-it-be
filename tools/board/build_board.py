#!/usr/bin/env python3
"""Assemble the review board into build/board/, ready to publish.

Takes the page (tools/board/index.html), the decisions and content
(tools/board/manifest.json) and the current build outputs: models, renders,
the test-room screenshot and clip. Run `make assets renders shot clip` first.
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

BUILDS = ("man", "woman")
TURNTABLE_OF = "characters/blockout_man_b"


def need(path: Path, hint: str) -> Path:
    if not path.exists():
        sys.exit(f"missing {path.relative_to(ROOT)}; run: {hint}")
    return path


def main() -> None:
    manifest = json.loads((SRC / "manifest.json").read_text())
    options = [p["option"] for p in manifest["proportions"]]

    if OUT.exists():
        shutil.rmtree(OUT)
    for folder in ("models", "renders", "shots", "clips"):
        (OUT / folder).mkdir(parents=True)

    # Page, with the manifest inlined so it renders without a second request.
    page = (SRC / "index.html").read_text()
    inline = json.dumps(manifest, ensure_ascii=False).replace("</", "<\\/")
    if "/*MANIFEST*/" not in page:
        sys.exit("index.html has no /*MANIFEST*/ placeholder")
    (OUT / "index.html").write_text(page.replace("/*MANIFEST*/", inline))

    # Models: the review host does not serve .glb, so each one is wrapped as
    # base64 in a .json file. The bytes are the .glb the game uses.
    heroes: list[Path] = []
    for build in BUILDS:
        for option in options:
            name = f"blockout_{build}_{option}"
            glb = need(BUILD / "models" / "characters" / f"{name}.glb", "make assets")
            encoded = base64.b64encode(glb.read_bytes()).decode("ascii")
            (OUT / "models" / f"{name}.json").write_text(json.dumps({"glb": encoded}))
            hero = need(BUILD / "renders" / "characters" / f"{name}_hero.png", "make renders")
            shutil.copy(hero, OUT / "renders" / f"{build}_{option}.png")
            heroes.append(hero)

    subprocess.run(["magick", "montage", *map(str, heroes), "-tile", f"{len(heroes)}x1",
                    "-geometry", "+0+0", str(OUT / "renders" / "lineup.png")], check=True)
    shutil.copy(need(BUILD / "renders" / f"{TURNTABLE_OF}.png", "make renders"),
                OUT / "renders" / "turntable.png")
    shutil.copy(need(BUILD / "shots" / "test_room.png", "make shot"), OUT / "shots" / "test_room.png")
    shutil.copy(need(BUILD / "clips" / "test_room.mp4", "make clip"), OUT / "clips" / "test_room.mp4")

    total = 0
    for path in sorted(p for p in OUT.rglob("*") if p.is_file()):
        size = path.stat().st_size
        total += size
        print(f"  {size / 1024:8.0f} KB  {path.relative_to(OUT)}")
    print(f"[board] {OUT.relative_to(ROOT)}: {total / 1024 / 1024:.1f} MB")


if __name__ == "__main__":
    main()
