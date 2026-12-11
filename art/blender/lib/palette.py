"""Shared colours. Generators take colours from here and never invent their own.

Values are sRGB hex. This is a provisional palette for blockouts; the art bible
(Gate 1) replaces it.
"""

PALETTE = {
    # skin and hair
    "skin_light": "#F2C9A5",
    "skin_tan": "#D9A074",
    "skin_brown": "#9B6A47",
    "hair_brown": "#5B3A29",
    "hair_black": "#2B2730",
    "hair_ginger": "#C8632B",
    "hair_blonde": "#E6C06A",
    # clothes
    "tee_teal": "#2FB5A8",
    "tee_coral": "#F2705C",
    "tee_yellow": "#F7C948",
    "hoodie_lilac": "#9A8CE0",
    "jeans_blue": "#3F6FB0",
    "jeans_dark": "#34476B",
    "chino_sand": "#D7B98A",
    "shoe_white": "#F4F1EA",
    "shoe_red": "#D9463E",
    # face
    "eye_dark": "#2A2530",
    "eye_white": "#FFFFFF",
    "mouth": "#8A3B3B",
    # neutral
    "grey_light": "#D9DCE1",
    "grey_mid": "#9AA1AB",
}


def srgb_to_linear(channel: float) -> float:
    if channel <= 0.04045:
        return channel / 12.92
    return ((channel + 0.055) / 1.055) ** 2.4


def rgba(name_or_hex: str) -> tuple[float, float, float, float]:
    """Linear RGBA for a palette name or a hex string."""
    value = PALETTE.get(name_or_hex, name_or_hex).lstrip("#")
    r, g, b = (int(value[i : i + 2], 16) / 255 for i in (0, 2, 4))
    return (srgb_to_linear(r), srgb_to_linear(g), srgb_to_linear(b), 1.0)
