#!/usr/bin/env python3
"""Assemble the review board into build/board/, ready to publish.

Takes the page (tools/board/index.html), the decisions and content
(tools/board/manifest.json) and the current build outputs: models, renders,
shots and clips. Run `make assets renders look-shots move-clips shift-clips sprites ui-shots env-shots` first.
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

# Views used for the hero sheet: front, three-quarter and back of each.
HERO_VIEWS = {"man": ("view_00.png", "view_01.png", "view_03.png"),
              "woman": ("view_00.png", "view_07.png", "view_05.png")}


def need(path: Path, hint: str) -> Path:
    if not path.exists():
        sys.exit(f"missing {path.relative_to(ROOT)}; run: {hint}")
    return path


def main() -> None:
    manifest = json.loads((SRC / "manifest.json").read_text())

    if OUT.exists():
        shutil.rmtree(OUT)
    for folder in ("models", "renders", "shots", "clips", "concepts"):
        (OUT / folder).mkdir(parents=True)

    # Page, with the manifest inlined so it renders without a second request.
    page = (SRC / "index.html").read_text()
    inline = json.dumps(manifest, ensure_ascii=False).replace("</", "<\\/")
    if "/*MANIFEST*/" not in page:
        sys.exit("index.html has no /*MANIFEST*/ placeholder")
    (OUT / "index.html").write_text(page.replace("/*MANIFEST*/", inline))

    # Clips. The reel gets a poster frame taken from it; the rooms have proper
    # screenshots, which are sharper than a video frame.
    (OUT / "shots" / "faces").mkdir()
    rooms = [room["name"] for room in manifest["rooms"]["items"]]
    clips = [("moves_reel", "make move-clips", "3.4"), ("look_room", "make look-shots", None)]
    for name, hint, poster_at in clips:
        shutil.copy(need(BUILD / "clips" / f"{name}.mp4", hint), OUT / "clips")
        if poster_at:
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-ss", poster_at, "-i",
                            str(OUT / "clips" / f"{name}.mp4"), "-frames:v", "1",
                            str(OUT / "shots" / f"{name}.png")], check=True)
    shutil.copy(need(BUILD / "shots" / "look_room.png", "make look-shots"), OUT / "shots")
    for name in rooms:
        shutil.copy(need(BUILD / "shots" / f"env_{name}_play.png", "make env-shots"),
                    OUT / "shots" / f"{name}.png")

    # Gate 4: the parts sheet, and the stills and clips of every room and the
    # street. The clips are made smaller: they are a third of the page's weight.
    env = manifest["env"]
    wanted = {"env_kit.png"}
    for item in env["approved"] + sum((manifest[step]["items"] for step in ("step2", "step3", "step4", "lookgate", "movegate", "lookrooms", "handgate", "lookfx", "partsgate", "puzzlegate", "stagegate", "plaingate", "artgate", "rotabuilt")), []):
        wanted |= {shot["file"] for shot in item.get("shots", [])}
        wanted |= {item[key] for key in ("clip_poster", "spoiler_poster") if key in item}
        for key in ("clip", "spoiler"):
            if key in item:
                source = need(BUILD / "clips" / f"{item[key]}.mp4", "make env-shots slice-clips")
                subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(source),
                                "-c:a", "aac", "-b:a", "96k",
                                "-vf", "scale=960:-2", "-c:v", "libx264", "-pix_fmt", "yuv420p",
                                "-crf", "27", "-preset", "slow", "-movflags", "+faststart",
                                str(OUT / "clips" / source.name)], check=True)
    for name in sorted(wanted):
        shutil.copy(need(BUILD / "shots" / name, "make env-shots slice-clips"), OUT / "shots")

    # Gate 5: every sound effect as the game has it, and which of them loop.
    (OUT / "sounds").mkdir(exist_ok=True)
    made = {row["name"]: row for row in json.loads(
        need(BUILD / "sounds" / "sounds.json", "make sounds").read_text())}
    for group in manifest["sound"]["effects"]["groups"]:
        for row in group["rows"]:
            shutil.copy(need(ROOT / "game" / "assets" / "audio" / "sfx" / f"{row['name']}.wav",
                             "make sounds"), OUT / "sounds")
            if row["loops"] != made[row["name"]]["loops"]:
                sys.exit(f"manifest.json and build_sounds.py disagree on whether {row['name']} loops")

    # Gate 3: the real screens, the sprite sheet, and the logo and app icon
    # candidates turned into PNG.
    ui = manifest["ui"]
    for item in ui["items"]:
        for shot in item.get("shots", []):
            shutil.copy(need(BUILD / "shots" / shot["file"], "make ui-shots"), OUT / "shots")
    shutil.copy(need(BUILD / "concepts" / "ui" / "sheet.png", "make sprites"), OUT / "concepts")
    # The puzzle designs of 0.3.0, as floor plans.
    for item in manifest["puzzlegate"]["items"]:
        name = Path(item["image"]).name
        shutil.copy(need(BUILD / "concepts" / "puzzles" / name, "make puzzle-plans"), OUT / "concepts")
    # The rota of 0.3.0, as two layouts.
    for item in manifest["rotagate"]["items"]:
        name = Path(item["image"]).name
        shutil.copy(need(BUILD / "concepts" / "ui" / name, "make rota-concepts"), OUT / "concepts")
    sprites = ROOT / "game" / "assets" / "sprites"
    pictures = [(sprites / "logo.svg", "logo.png", "900")]
    pictures += [(sprites / "app_icons" / f"{option['key']}.svg", f"app_icon_{option['key']}.png", "256")
                 for option in ui["app_icons"]["options"]]
    for source, name, width in pictures:
        subprocess.run(["rsvg-convert", "-w", width, str(need(source, "make sprites")),
                        "-o", str(OUT / "concepts" / name)], check=True)

    # One still per hero per expression.
    for hero in manifest["heroes"]:
        for expression in manifest["faces"]["expressions"]:
            name = f"{hero['build']}_{expression['key']}.png"
            shutil.copy(need(BUILD / "shots" / "faces" / name, "make look-shots"),
                        OUT / "shots" / "faces")

    # Heroes. The review host does not serve .glb, so each model is wrapped as
    # base64 in a .json file. The bytes are the .glb the game uses.
    sheet: list[Path] = []
    for hero in manifest["heroes"]:
        build = hero["build"]
        name = f"hero_{build}"
        glb = need(BUILD / "models" / "characters" / f"{name}.glb", "make assets")
        encoded = base64.b64encode(glb.read_bytes()).decode("ascii")
        (OUT / "models" / f"{name}.json").write_text(json.dumps({"glb": encoded}))
        views = BUILD / "renders" / "characters" / name
        sheet += [need(views / view, "make renders") for view in HERO_VIEWS[build]]
    subprocess.run(["magick", "montage", *map(str, sheet), "-tile", f"{len(sheet)}x1",
                    "-geometry", "+0+0", str(OUT / "renders" / "heroes.png")], check=True)

    total = 0
    for path in sorted(p for p in OUT.rglob("*") if p.is_file()):
        size = path.stat().st_size
        total += size
        print(f"  {size / 1024:8.0f} KB  {path.relative_to(OUT)}")
    print(f"[board] {OUT.relative_to(ROOT)}: {total / 1024 / 1024:.1f} MB")


if __name__ == "__main__":
    main()
