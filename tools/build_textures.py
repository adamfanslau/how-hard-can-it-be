"""Turns CC0 photographs of surfaces into the game's surface tiles.

    make textures

The game's look is flat colour in two tones. A surface tile adds a hint of
what a thing is made of without bringing a photograph into a drawn room: it
is grey only (the colour stays the palette's), evened out so it repeats
without patches, cut to a few steps like the shading is, and kept so light
that it lowers a colour by a few percent at most. The game multiplies the
colour by it (game/look/toon_look.gd).

Sources are in art/third_party/ambientcg/, from ambientCG under CC0. A tile
is 512 px square and repeats in both directions.
"""

from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / "art" / "third_party" / "ambientcg"
OUT = ROOT / "game" / "assets" / "textures"
SIZE = 512

# kind: (source, how much of the source one tile shows (1 = all of it),
#        depth: how far below white the darkest step goes, steps of grey,
#        softness: blur in pixels after cutting into steps)
TILES = {
    "wood": ("Wood026", 1.0, 0.36, 5, 1.2),
    "carpet": ("Carpet012", 0.25, 0.30, 4, 1.0),
    "fabric": ("Fabric030", 0.25, 0.22, 4, 0.9),
    "plaster": ("PaintedPlaster017", 1.0, 0.17, 4, 1.6),
    "terrazzo": ("Terrazzo013", 1.0, 0.20, 4, 0.7),
    "cardboard": ("Cardboard004", 1.0, 0.22, 4, 1.4),
    "brushed": ("Metal009", 1.0, 0.28, 5, 1.0),
}


def blur_wrapped(grey: np.ndarray, radius: float) -> np.ndarray:
    """A Gaussian blur that runs off one edge and on at the other, so a tile
    that repeats still repeats afterwards."""
    if radius <= 0:
        return grey
    h, w = grey.shape
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.fftfreq(w)[None, :]
    kernel = np.exp(-2.0 * (np.pi * radius) ** 2 * (fx * fx + fy * fy))
    return np.real(np.fft.ifft2(np.fft.fft2(grey) * kernel))


def tile(source: str, part: float, depth: float, steps: int, softness: float) -> Image.Image:
    image = Image.open(SOURCES / f"{source}_Color.jpg").convert("L")
    # A source that is not square is squeezed, not cropped: cropping would
    # break the repeat. `part` below 1 is only used where a source repeats
    # within itself closely enough that the seam cannot be seen.
    image = image.resize((int(SIZE / part), int(SIZE / part)), Image.LANCZOS)
    grey = np.asarray(image, dtype=np.float64)[:SIZE, :SIZE] / 255.0
    if part < 1.0:
        grey = mend_seam(grey)
    # Take out slow changes of brightness: they show as patches when repeated.
    grey = grey - blur_wrapped(grey, SIZE / 6.0)
    # Spread what is left between 0 and 1, ignoring the odd speck.
    low, high = np.percentile(grey, [2.0, 98.0])
    grey = np.clip((grey - low) / (high - low), 0.0, 1.0)
    grey = blur_wrapped(grey, 0.8)
    grey = np.round(grey * (steps - 1)) / (steps - 1)
    grey = blur_wrapped(grey, softness)
    return Image.fromarray(np.uint8(np.round((1.0 - depth + depth * grey) * 255.0)), "L")


def mend_seam(grey: np.ndarray) -> np.ndarray:
    """Cross-fades a cropped tile with itself shifted by half, so its edges
    meet. Only for fine, even surfaces (carpet, cloth)."""
    h, w = grey.shape
    shifted = np.roll(grey, (h // 2, w // 2), axis=(0, 1))
    y = np.abs(np.linspace(-1.0, 1.0, h))[:, None]
    x = np.abs(np.linspace(-1.0, 1.0, w))[None, :]
    edge = np.clip((np.maximum(x, y) - 0.6) / 0.4, 0.0, 1.0)  # 0 in the middle, 1 at the edges
    return grey * (1.0 - edge) + shifted * edge


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for kind, (source, part, depth, steps, softness) in TILES.items():
        result = tile(source, part, depth, steps, softness)
        path = OUT / f"surface_{kind}.png"
        result.save(path, optimize=True)
        values = np.asarray(result, dtype=np.float64) / 255.0
        print(f"[textures] {path.relative_to(ROOT)}  {path.stat().st_size // 1024} KB  "
              f"mean {values.mean():.3f}  darkest {values.min():.3f}")


if __name__ == "__main__":
    main()
