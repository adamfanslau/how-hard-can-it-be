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
    "brow_blonde": "#A9782C",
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
    "hoodie_lilac_dark": "#7E70C8",
    "hoodie_teal": "#2FB5A8",
    "hoodie_teal_dark": "#23978C",
    "shirt_sky": "#A9D4F5",
    "shirt_sky_dark": "#86BCE8",
    "shirt_mint": "#BFEBD3",
    "shirt_mint_dark": "#98D6B6",
    "trouser_charcoal": "#4A4E5E",
    "belt_brown": "#6B4630",
    "shoe_brown": "#8A5A3B",
    "shoe_sole": "#F4F1EA",
    "sock_red": "#D9463E",
    "sock_yellow": "#F7C948",
    "bag_coral": "#F2705C",
    "bag_lilac": "#9A8CE0",
    # accessories
    "frame_black": "#2A2530",
    "frame_red": "#D9463E",
    "frame_tortoise": "#7A4B2A",
    "lanyard_teal": "#14857B",
    "lanyard_coral": "#E4572E",
    "badge_white": "#FBFAF6",
    "pen_red": "#D9463E",
    "pen_blue": "#3F6FB0",
    "headphone_dark": "#34476B",
    # face
    "eye_dark": "#2A2530",
    "eye_white": "#FFFFFF",
    "mouth": "#8A3B3B",
    "tongue": "#EC8A93",
    # rooms
    "wall_white": "#F4F1EA",
    "wall_teal": "#7FD1C4",
    "floor_grey": "#BCC6D6",
    "floor_tile_line": "#A7B2C4",
    "skirting": "#FFFFFF",
    "rug_lilac": "#B7ACEB",
    "door_teal": "#1F9A8E",
    "glass_blue": "#BFE3F2",
    "wood_light": "#E2B987",
    "cardboard": "#C9A26B",
    "cardboard_tape": "#E8D2A8",
    "plant_green": "#4CAF6D",
    "plant_dark": "#2F8F58",
    "pot_white": "#F4F1EA",
    # machines
    "rack_dark": "#2E3445",
    "rack_blade": "#D9DCE1",
    "unit_white": "#E6EEF5",
    "vent_dark": "#56617E",
    "pipe_blue": "#3F8FD6",
    "pipe_red": "#E4572E",
    "valve_red": "#D9463E",
    "lever_yellow": "#F7C948",
    "led_green": "#5BE38A",
    "led_red": "#FF5A4D",
    "led_amber": "#FFC247",
    "led_off": "#4A4E5E",
    "screen_blue": "#7FD6F2",
    "screen_dark": "#1B2440",
    "sign_teal": "#53D2C6",
    "sticky_yellow": "#FFE066",
    "marker_blue": "#3F6FB0",
    "marker_red": "#D9463E",
    "marker_green": "#2F8F58",
    # puzzle parts
    "crate_rail": "#C4935A",
    "mat_green": "#3FB96B",
    "hazard_yellow": "#F7C948",
    "platform_lilac": "#B7ACEB",
    "platform_lilac_dark": "#9A8CE0",
    "binder_coral": "#F2705C",
    "binder_teal": "#2FB5A8",
    "binder_yellow": "#F7C948",
    "corridor_mint": "#CDEDE6",
    # workplaces: one accent colour each (Clever Clogs AI is wall_teal)
    "wall_lilac": "#C3B9F0",
    "wall_blue": "#7DB1EC",
    "deck_blue": "#8FA3BF",
    "deck_blue_dark": "#6F84A6",
    "night_blue": "#27325A",
    # outdoors
    "pavement": "#D5DBE6",
    "kerb": "#F4F1EA",
    "road_dark": "#5B6478",
    "grass": "#8ED081",
    "building_peach": "#F9D2B4",
    "building_lilac": "#D9D2F5",
    "tyre": "#2E3445",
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
