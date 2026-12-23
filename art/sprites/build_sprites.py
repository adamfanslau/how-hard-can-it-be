"""Draws every 2D sprite of the game as SVG: icons, reaction bubbles, particles,
the logo and the app icon. Sprites are code, like the models: change the
drawing here and run `make sprites`; never edit a generated .svg.

    uv run --with fonttools python3 art/sprites/build_sprites.py

Writes into game/assets/sprites/, and a sheet of everything into
build/concepts/ui/sheet.html for review.

The look is UI-B "Sticker" (Gate 3): navy line, round ends, flat palette fills.
Godot's SVG importer reads plain attributes only, so nothing here uses CSS,
<use>, <text> or filters. Lettering is turned into outlines with fontTools.
"""

from __future__ import annotations

import math
import re
from pathlib import Path

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "game" / "assets" / "sprites"
FONTS = ROOT / "game" / "assets" / "fonts"
SHEET = ROOT / "build" / "concepts" / "ui" / "sheet.html"

# The UI colours. Must match UiKit in game/ui/ui_kit.gd.
NAVY = "#1B2440"
COLOURS = {
    "a": "#FFFFFF",
    "b": "#F7C948",  # yellow: the thing you can use
    "c": "#A9D4F5",  # sky: housings and metal
    "navy": NAVY,
    "teal": "#1F9A8E",
    "mint": "#7FD1C4",
    "coral": "#F2705C",
    "lilac": "#B7ACEB",
    "wood": "#E2B987",
    "green": "#3FB96B",
    "red": "#E4572E",
    "sky": "#A9D4F5",
    "yellow": "#F7C948",
}
LINE = 3.6  # on the 48-unit icon grid


def polygon(points: list[tuple[float, float]]) -> str:
    return "M" + "L".join(f"{x:.2f} {y:.2f}" for x, y in points) + "z"


def gear_path(teeth: int = 8, outer: float = 19.0, inner: float = 14.0) -> str:
    points = []
    step = math.tau / teeth
    for tooth in range(teeth):
        base = tooth * step
        for angle, radius in ((-0.30, inner), (-0.17, outer), (0.17, outer), (0.30, inner)):
            a = base + angle * step * 1.6
            points.append((24 + radius * math.sin(a), 24 - radius * math.cos(a)))
    return polygon(points)


def star_path(cx: float, cy: float, outer: float, inner: float, points: int = 5) -> str:
    result = []
    for index in range(points * 2):
        radius = outer if index % 2 == 0 else inner
        a = index * math.pi / points
        result.append((cx + radius * math.sin(a), cy - radius * math.cos(a)))
    return polygon(result)


# name -> drawing on a 48 x 48 grid. class="…" picks a fill from COLOURS;
# an element without a class is line only.
ICONS: dict[str, str] = {
    # things in a room
    "fuse": '<rect class="c" x="17" y="5" width="14" height="9" rx="2"/><rect class="c" x="17" y="34" width="14" height="9" rx="2"/>'
    '<rect class="b" x="13" y="12" width="22" height="24" rx="4"/><path d="M26 17l-5 7h6l-5 7"/>',
    "fuse_box": '<rect class="c" x="7" y="5" width="34" height="38" rx="4"/><rect class="a" x="16" y="13" width="16" height="22" rx="3"/>'
    '<path d="M26 18l-5 6h6l-5 6"/><path d="M12 10h.01M36 10h.01M12 38h.01M36 38h.01"/>',
    "lever": '<path d="M24 35L34 14"/><rect class="c" x="9" y="33" width="30" height="10" rx="3"/><circle class="b" cx="35" cy="12" r="6.5"/>',
    "button": '<path class="coral" d="M13 31v-5a11 11 0 0 1 22 0v5z"/><rect class="c" x="7" y="31" width="34" height="11" rx="3"/>'
    '<path d="M24 5v5M10 9l3 4M38 9l-3 4"/>',
    "pedal": '<path d="M24 5v17M16 15l8 8 8-8"/><rect class="coral" x="6" y="30" width="36" height="9" rx="3"/><path d="M4 43h40"/>',
    "crate": '<rect class="wood" x="7" y="9" width="34" height="32" rx="3"/><path d="M7 20h34M7 30h34M17 20l14 10"/>',
    "door": '<rect class="teal" x="12" y="5" width="24" height="38" rx="2"/><circle class="b" cx="30" cy="25" r="2.4"/><path d="M5 43h38"/>',
    "exit": '<path class="teal" d="M8 43V7a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2v36z"/><circle class="b" cx="20" cy="25" r="2.2"/>'
    '<path d="M4 43h28"/><path d="M31 24h13M39 18l6 6-6 6"/>',
    "lift": '<path d="M24 27V6M16 14l8-8 8 8"/><rect class="c" x="7" y="31" width="34" height="10" rx="2"/><path d="M12 31v10M36 31v10"/>',
    "cable": '<path d="M19 5v8M29 5v8"/><path class="b" d="M13 13h22v7a11 11 0 0 1-22 0z"/><path d="M24 31v4a8 8 0 0 0 8 8h12"/>',
    "valve": '<circle class="coral" cx="24" cy="24" r="17"/><path d="M24 7v34M7 24h34"/><circle class="a" cx="24" cy="24" r="5.5"/>',
    "gear": f'<path class="c" d="{gear_path()}"/><circle class="a" cx="24" cy="24" r="5.5"/>',
    "belt": '<rect class="c" x="4" y="24" width="40" height="14" rx="7"/><circle class="a" cx="11" cy="31" r="3"/>'
    '<circle class="a" cx="37" cy="31" r="3"/><rect class="wood" x="15" y="8" width="14" height="13" rx="2"/><path d="M33 14h10M39 9l5 5-5 5"/>',
    "gauge": '<path class="a" d="M5 34a19 19 0 0 1 38 0v2a3 3 0 0 1-3 3H8a3 3 0 0 1-3-3z"/><path d="M11 30l3 1.5M24 19v3.5M37 30l-3 1.5"/>'
    '<path d="M24 33l8-10"/><circle class="coral" cx="24" cy="33" r="3"/>',
    "key": '<circle class="b" cx="15" cy="24" r="9.5"/><circle class="a" cx="15" cy="24" r="2.6"/><path d="M25 24h19M37 24v7M43 24v5"/>',
    "badge": '<path d="M16 3l8 10 8-10"/><rect class="a" x="11" y="13" width="26" height="31" rx="4"/><circle class="c" cx="24" cy="25" r="5"/>'
    '<path d="M17 36h14"/>',
    "battery": '<rect class="a" x="4" y="14" width="35" height="20" rx="4"/><path d="M43.500 21v6"/>'
    '<rect class="green" x="9.500" y="19.500" width="15" height="9" rx="1" stroke-width="0"/>',
    "server": '<rect class="c" x="9" y="5" width="30" height="38" rx="4"/><path d="M9 18h30M9 30h30"/><path d="M15 11.500h9M15 24h9M15 36.500h9"/>'
    '<path d="M32 11.500h.01M32 24h.01M32 36.500h.01"/>',
    "dish": '<path d="M19 31v12M10 43h18"/><path class="a" d="M6 14a20 20 0 0 0 28 20z"/><path d="M20 24l9-9"/>'
    '<circle class="coral" cx="31" cy="13" r="3.2"/><path d="M38 5a8 8 0 0 1 5 5"/>',
    "note": '<path class="b" d="M8 7h32v24L30 41H8z"/><path d="M40 31H30v10"/><path d="M15 16h18M15 24h11"/>',
    "job_sheet": '<rect class="a" x="9" y="8" width="30" height="36" rx="4"/><rect class="c" x="17" y="4" width="14" height="8" rx="2.500"/>'
    '<path d="M15 22l2.500 2.500 4-5M27 22h6M15 33l2.500 2.500 4-5M27 33h6"/>',
    # what the hero does
    "carry": '<rect class="wood" x="14" y="6" width="20" height="18" rx="3"/>'
    '<path class="a" d="M5 32h9l7 4h6l7-4h9v7a4 4 0 0 1-4 4H9a4 4 0 0 1-4-4z"/>',
    "push": '<rect class="wood" x="24" y="13" width="20" height="25" rx="3"/><path d="M3 26h14M11 20l6 6-6 6"/><path d="M3 43h42"/>',
    "jump": '<path d="M8 39C10 19 20 11 35 11"/><path d="M28 4l8 7-7 7"/><path d="M4 44h16"/>',
    "camera": '<rect class="a" x="11" y="16" width="26" height="17" rx="4"/><circle class="c" cx="24" cy="24.500" r="4.500"/>'
    '<path d="M7 11a21 21 0 0 1 33-1M41 3v8h-8"/><path d="M41 38a21 21 0 0 1-33 1M7 46v-8h8"/>',
    "swap": '<circle class="b" cx="13" cy="15" r="8"/><circle class="mint" cx="35" cy="33" r="8"/>'
    '<path d="M27 9h8a5 5 0 0 1 5 5v4M35.500 14.500L40 19l4.500-4.500"/><path d="M21 39h-8a5 5 0 0 1-5-5v-4M12.500 33.500L8 29l-4.500 4.500"/>',
    # the screen itself
    "restart": '<path d="M40 24a16 16 0 1 1-5-11.600"/><path d="M36 4v9h-9"/>',
    "next": '<circle class="green" cx="24" cy="24" r="19"/><path d="M14 24h19M26 16l8 8-8 8" stroke="#FFFFFF" stroke-width="4.400"/>',
    "hint": '<path class="b" d="M24 5a13 13 0 0 0-8 23c1.500 1.300 2 2.600 2 4v1h12v-1c0-1.400.5-2.700 2-4a13 13 0 0 0-8-23z"/>'
    '<path d="M19 38h10M21.500 43h5"/>',
    "timer": '<circle class="a" cx="24" cy="26" r="17"/><path d="M24 16v10l6 4M19 4h10"/>',
    "tick": '<circle class="green" cx="24" cy="24" r="19"/><path d="M14 25l7 7 13-15" stroke="#FFFFFF" stroke-width="4.600"/>',
    "cross": '<circle class="coral" cx="24" cy="24" r="19"/><path d="M16 16l16 16M32 16L16 32" stroke="#FFFFFF" stroke-width="4.600"/>',
    "lock": '<path d="M15 21v-6a9 9 0 0 1 18 0v6"/><rect class="b" x="9" y="21" width="30" height="22" rx="4"/><path d="M24 29v6"/>',
    "unlock": '<path d="M15 21v-6a9 9 0 0 1 17.500-3"/><rect class="mint" x="9" y="21" width="30" height="22" rx="4"/><path d="M24 29v6"/>',
    "sound_on": '<path class="a" d="M5 19h8l10-9v28l-10-9H5z"/><path d="M30 17a9 9 0 0 1 0 14M35 10a18 18 0 0 1 0 28"/>',
    "sound_off": '<path class="a" d="M5 19h8l10-9v28l-10-9H5z"/><path d="M31 18l12 12M43 18L31 30"/>',
    "settings": '<path d="M6 12h36M6 24h36M6 36h36"/><circle class="b" cx="16" cy="12" r="4.800"/><circle class="coral" cx="32" cy="24" r="4.800"/>'
    '<circle class="mint" cx="21" cy="36" r="4.800"/>',
    "pause": '<rect class="a" x="9" y="8" width="11" height="32" rx="3"/><rect class="a" x="28" y="8" width="11" height="32" rx="3"/>',
    "power": '<path d="M15 12a16 16 0 1 0 18 0"/><path d="M24 5v17"/>',
    "star": f'<path class="b" d="{star_path(24, 25.500, 19, 8.500)}"/>',
}

GLASSES = (
    '<path d="M15 31h27M57 27q14-9 28 0" stroke-width="7"/>'
    '<rect class="a" x="11" y="42" width="33" height="27" rx="8" stroke-width="7"/>'
    '<rect class="a" x="56" y="42" width="33" height="27" rx="8" stroke-width="7"/>'
    '<path d="M44 53q6-5 12 0M11 50l-6-4M89 50l6-4" stroke-width="6"/><path d="M40 84q11 6 21-3" stroke-width="6"/>'
)


def paint(drawing: str) -> str:
    """Turns class="name" into a fill attribute."""

    def fill(match: re.Match) -> str:
        return f'fill="{COLOURS[match.group(1)]}"'

    return re.sub(r'class="(\w+)"', fill, drawing)


def svg(width: float, height: float, view: str, body: str) -> str:
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width:g}" height="{height:g}" viewBox="{view}">'
        f"{body}</svg>\n"
    )


def lined(body: str, width: float = LINE, extra: str = "") -> str:
    return (
        f'<g fill="none" stroke="{NAVY}" stroke-width="{width:g}" stroke-linecap="round" '
        f'stroke-linejoin="round"{extra}>{body}</g>'
    )


class Lettering:
    """Glyph outlines of one font at one weight, as SVG path data."""

    def __init__(self, file: str, weight: int) -> None:
        font = TTFont(FONTS / file)
        axes = {axis.axisTag: axis.defaultValue for axis in font["fvar"].axes}
        axes["wght"] = weight
        if "wdth" in axes:
            axes["wdth"] = 100
        self.font = instancer.instantiateVariableFont(font, axes)
        self.glyphs = self.font.getGlyphSet()
        self.cmap = self.font.getBestCmap()
        self.units = self.font["head"].unitsPerEm

    def path(self, text: str, size: float, x: float = 0.0, y: float = 0.0, tracking: float = 0.0) -> tuple[str, float]:
        """Path data for `text` with its baseline starting at (x, y), and its width."""
        scale = size / self.units
        pen = SVGPathPen(self.glyphs, ntos=lambda v: f"{v:.1f}")
        cursor = x
        for char in text:
            name = self.cmap[ord(char)]
            self.glyphs[name].draw(TransformPen(pen, (scale, 0, 0, -scale, cursor, y)))
            cursor += self.glyphs[name].width * scale + tracking
        return pen.getCommands(), cursor - x - tracking


def write(folder: str, name: str, text: str) -> Path:
    path = OUT / folder / f"{name}.svg" if folder else OUT / f"{name}.svg"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)
    return path


def build_icons() -> list[str]:
    for name, drawing in ICONS.items():
        write("icons", name, svg(96, 96, "0 0 48 48", lined(paint(drawing))))
    return list(ICONS)


# The bubble: round, with a square corner at the bottom left that points at the hero.
BUBBLE = "M38 5C56 5 69 17 69 32S56 59 38 59H11a4 4 0 0 1-4-4V32C7 17 20 5 38 5z"


def build_bubbles(bold: Lettering) -> list[str]:
    def glyph(text: str, colour: str, size: float = 40.0) -> str:
        _, width = bold.path(text, size)
        data, _ = bold.path(text, size, 38 - width / 2, 32 + size * 0.36)
        return f'<path d="{data}" fill="{colour}"/>'

    bulb = (
        '<g transform="translate(17 9) scale(0.88)">'
        + lined(paint(ICONS["hint"]), LINE)
        + "</g>"
    )
    drop = lined(
        f'<path d="M38 15c7 9 10 14 10 19a10 10 0 0 1-20 0c0-5 3-10 10-19z" fill="{COLOURS["sky"]}"/>'
        '<path d="M33 35a5 5 0 0 0 4 4" stroke="#FFFFFF" stroke-width="2.600"/>',
        3.2,
    )
    dots = "".join(f'<circle cx="{x}" cy="33" r="4.200" fill="{NAVY}"/>' for x in (25, 38, 51))
    contents = {
        "question": ("#FFFFFF", glyph("?", COLOURS["coral"], 44)),
        "exclaim": (COLOURS["yellow"], glyph("!", COLOURS["red"], 44)),
        "ha": ("#FFFFFF", glyph("ha!", COLOURS["teal"], 27)),
        "dots": ("#FFFFFF", dots),
        "idea": ("#FFFFFF", bulb),
        "oops": ("#FFFFFF", drop),
    }
    for name, (fill, inside) in contents.items():
        body = (
            f'<path d="{BUBBLE}" transform="translate(3 4)" fill="{NAVY}" stroke="{NAVY}" stroke-width="4" stroke-linejoin="round"/>'
            f'<path d="{BUBBLE}" fill="{fill}" stroke="{NAVY}" stroke-width="4" stroke-linejoin="round"/>{inside}'
        )
        write("bubbles", name, svg(152, 136, "0 0 76 68", body))
    return list(contents)


def build_particles() -> list[str]:
    puff_circles = ((22, 38, 13), (40, 40, 14), (31, 25, 14))
    puff = "".join(
        f'<circle cx="{x}" cy="{y}" r="{r}" fill="{NAVY}" stroke="{NAVY}" stroke-width="7"/>' for x, y, r in puff_circles
    ) + "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#FFFFFF"/>' for x, y, r in puff_circles)
    spark = "M32 4C34 22 42 30 60 32C42 34 34 42 32 60C30 42 22 34 4 32C22 30 30 22 32 4z"
    particles = {
        "puff": puff,
        "spark": lined(f'<path d="{spark}" fill="{COLOURS["yellow"]}"/>', 4),
        "star": lined(f'<path d="{star_path(32, 34, 25, 11.500)}" fill="{COLOURS["yellow"]}"/>', 4),
        # white, so that the game can tint it
        "confetti": lined('<rect x="12" y="12" width="40" height="40" rx="9" fill="#FFFFFF"/>', 6),
    }
    for name, body in particles.items():
        write("particles", name, svg(64, 64, "0 0 64 64", body))
    return list(particles)


def build_logo(bold: Lettering) -> None:
    """Three tilted lines, each white, yellow or mint with a navy outline and a
    hard shadow. Everything is laid out in one 640 x 440 box."""
    size = 112.0
    lines = [
        # words, colour, x, baseline y, tilt in degrees
        ([("How hard", "#FFFFFF", size)], 26.0, 122.0, -3.0),
        ([("can it", COLOURS["yellow"], size)], 96.0, 246.0, 2.0),
        ([("be", COLOURS["mint"], size), ("?", COLOURS["coral"], size * 1.2)], 58.0, 386.0, -2.0),
    ]
    shadows, outlines, fills = [], [], []
    for words, x, y, tilt in lines:
        cursor = x
        turn = f'transform="rotate({tilt:g} {x:g} {y:g})"'
        for text, colour, text_size in words:
            data, width = bold.path(text, text_size, cursor, y, tracking=1.5)
            cursor += width + 22.0
            shadows.append(
                f'<path {turn} d="{data}" transform-origin="0 0" fill="{NAVY}" stroke="{NAVY}" stroke-width="22" stroke-linejoin="round"/>'
            )
            outlines.append(f'<path {turn} d="{data}" fill="{NAVY}" stroke="{NAVY}" stroke-width="22" stroke-linejoin="round"/>')
            fills.append(f'<path {turn} d="{data}" fill="{colour}"/>')
    body = f'<g transform="translate(7 9)">{"".join(shadows)}</g>{"".join(outlines)}{"".join(fills)}'
    write("", "logo", svg(1280, 880, "0 0 640 440", body.replace(' transform-origin="0 0"', "")))


def build_app_icons(bold: Lettering) -> list[str]:
    """Three candidates on the same rounded tile. `app_icon.svg` is a copy of
    the one in use (APP_ICON)."""

    def tile(colour: str, inside: str) -> str:
        shape = 'x="92" y="84" width="824" height="824" rx="196"'
        return svg(
            1024,
            1024,
            "0 0 1024 1024",
            f'<rect {shape} transform="translate(22 30)" fill="{NAVY}" stroke="{NAVY}" stroke-width="40"/>'
            f'<rect {shape} fill="{colour}" stroke="{NAVY}" stroke-width="40"/>{inside}',
        )

    face = f'<g transform="translate(152 150) scale(7.04)">{lined(paint(GLASSES), 7)}</g>'
    mark, width = bold.path("?", 640)
    mark, _ = bold.path("?", 640, 504 - width / 2, 730)
    question = (
        f'<path d="{mark}" transform="translate(16 20)" fill="{NAVY}" stroke="{NAVY}" stroke-width="64" stroke-linejoin="round"/>'
        f'<path d="{mark}" fill="{NAVY}" stroke="{NAVY}" stroke-width="64" stroke-linejoin="round"/>'
        f'<path d="{mark}" fill="{COLOURS["coral"]}"/>'
    )
    lever = f'<g transform="translate(120 116) scale(16)">{lined(paint(ICONS["lever"]), 3.2)}</g>'
    icons = {
        "glasses": tile(COLOURS["teal"], face),
        "question": tile(COLOURS["yellow"], question),
        "lever": tile(COLOURS["lilac"], lever),
    }
    for name, text in icons.items():
        write("app_icons", name, text)
    write("", "app_icon", icons[APP_ICON])
    return list(icons)


APP_ICON = "glasses"


def build_sheet(icons: list[str], bubbles: list[str], particles: list[str], app_icons: list[str]) -> None:
    """One page that shows every sprite, for the review board."""
    rel = "../../../game/assets"

    def cell(folder: str, name: str, size: int) -> str:
        return (
            f'<figure><img src="{rel}/sprites/{folder}/{name}.svg" width="{size}" height="{size}" '
            f'style="object-fit:contain"><figcaption>{name.replace("_", " ")}</figcaption></figure>'
        )

    keys = "".join(f'<span class="key">{k}</span>' for k in ("F", "Space", "R", "B", "N", "Tab", "Q", "E"))
    pads = "".join(
        f'<span class="pad" style="background:{c}">{k}</span>'
        for k, c in (("A", COLOURS["green"]), ("B", COLOURS["coral"]), ("X", COLOURS["lilac"]), ("Y", COLOURS["yellow"]))
    )
    page = f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>Sprite sheet</title>
<style>
@font-face {{ font-family: Fredoka; src: url("{rel}/fonts/fredoka.ttf"); font-weight: 300 700; }}
@font-face {{ font-family: Figtree; src: url("{rel}/fonts/figtree.ttf"); font-weight: 300 900; }}
* {{ box-sizing: border-box; margin: 0; }}
html, body {{ width: 1280px; height: 860px; overflow: hidden; }}
body {{ background: #A9D4F5; color: {NAVY}; font: 600 12px Figtree, sans-serif; padding: 26px 34px; }}
h2 {{ font: 600 13px Figtree, sans-serif; letter-spacing: .1em; text-transform: uppercase; opacity: .7; margin: 0 0 8px; }}
section {{ margin-bottom: 18px; }}
.grid {{ display: grid; grid-template-columns: repeat(13, 1fr); gap: 10px 6px; }}
.row {{ display: flex; gap: 22px; align-items: flex-end; }}
figure {{ text-align: center; }}
figcaption {{ margin-top: 2px; white-space: nowrap; }}
.cols {{ display: grid; grid-template-columns: 500px 1fr; gap: 30px; }}
.key, .pad {{ display: inline-grid; place-items: center; min-width: 42px; height: 42px; padding: 0 11px; margin-right: 6px;
  border: 4px solid {NAVY}; border-radius: 13px; background: #F7C948; box-shadow: 0 5px 0 {NAVY};
  font: 600 20px Fredoka, sans-serif; }}
.pad {{ border-radius: 50%; padding: 0; }}
</style></head><body>
<section><h2>Icons ({len(icons)})</h2><div class="grid">{"".join(cell("icons", n, 62) for n in icons)}</div></section>
<div class="cols">
<div>
<section><h2>Logo</h2><img src="{rel}/sprites/logo.svg" width="420"></section>
</div>
<div>
<section><h2>Reaction bubbles</h2><div class="row">{"".join(cell("bubbles", n, 84) for n in bubbles)}</div></section>
<section><h2>Keys and gamepad buttons</h2><div>{keys}{pads}</div></section>
<section style="margin-top:26px"><h2>Particles</h2><div class="row">{"".join(cell("particles", n, 52) for n in particles)}</div></section>
<section><h2>App icon candidates</h2><div class="row">{"".join(cell("app_icons", n, 120) for n in app_icons)}</div></section>
</div>
</div>
</body></html>
"""
    SHEET.parent.mkdir(parents=True, exist_ok=True)
    SHEET.write_text(page)


def main() -> None:
    bold = Lettering("fredoka.ttf", 700)
    icons = build_icons()
    bubbles = build_bubbles(bold)
    particles = build_particles()
    build_logo(bold)
    app_icons = build_app_icons(bold)
    build_sheet(icons, bubbles, particles, app_icons)
    count = len(icons) + len(bubbles) + len(particles) + len(app_icons) + 2
    print(f"[sprites] {count} sprites -> {OUT.relative_to(ROOT)}; sheet -> {SHEET.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
