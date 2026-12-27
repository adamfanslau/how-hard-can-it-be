"""Shift 3, the dish room of Upwards Space Agency: the room and its furniture.

The puzzle parts (dish, lift, fuse boxes, handles, pedal, crate ...) are not
in here: the level places those (game/levels/dish.tscn). This file is
everything around them, and has to agree with that level: the room's size,
its doorway, the raised deck and the two steps up to it. Routes used by the
level's solution are kept clear; see docs/puzzles/dish.md.

How a room is laid out, and what its object names mean to the game, is at
the top of lib/room.py. The room's inside is 11 x 7 x 4.2. The deck, 1.8 m
up, fills the north-east corner; the goods lift is beside it to the west.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from lib import core, props  # noqa: E402
from lib.core import box  # noqa: E402
from lib.room import Room, put, solid  # noqa: E402

args = core.parse_args()
core.reset_scene()

room = Room(11.0, 7.0, 4.2, door_y=-2.0, accent="wall_blue")
room.shell()
NORTH, SOUTH, WEST, EAST = room.north, room.south, room.west, room.east
DECK = 1.8

# ---- the deck and the steps. The level has blocks of the same sizes.
deck = [
    box("body", "deck_blue", (3.5, 1.6, DECK / 2 - 0.02), (4.0, 3.8, DECK - 0.04), 0.02),
    box("base", "deck_blue_dark", (3.5, 1.6, 0.08), (4.04, 3.84, 0.16), 0.01),
    box("plate", "grey_light", (3.5, 1.6, DECK - 0.015), (3.92, 3.72, 0.03), 0.008),
    box("edge_south", "hazard_yellow", (3.5, -0.25, DECK - 0.012), (4.0, 0.1, 0.03), 0.006),
    box("edge_west", "hazard_yellow", (1.55, 1.6, DECK - 0.012), (0.1, 3.8, 0.03), 0.006),
]
deck += [box("seam", "deck_blue_dark", (x, -0.305, 0.95), (0.03, 0.02, 1.46), 0.004) for x in (2.5, 3.5, 4.5)]
deck += [box("seam", "deck_blue_dark", (1.495, y, 0.95), (0.02, 0.03, 1.46), 0.004) for y in (0.6, 1.5)]
core.join(deck, "prop_deck", crisp=True)
for tag, x, height in (("low", 2.8, 0.6), ("high", 3.8, 1.2)):
    core.join([box("body", "deck_blue_dark", (x, -0.8, height / 2 - 0.01), (1.0, 1.0, height - 0.02), 0.02),
               box("tread", "grey_light", (x, -0.8, height - 0.012), (0.94, 0.94, 0.024), 0.008),
               box("nosing", "hazard_yellow", (x - 0.45, -0.8, height - 0.01), (0.1, 1.0, 0.026), 0.006)],
              f"prop_step_{tag}", crisp=True)
props.railing("prop_rail", (4.45, -0.24, DECK), (5.42, -0.24, DECK))
solid("rail", (4.95, -0.24, DECK + 0.5), (1.1, 0.1, 1.0))

# Pat's table by the rail, where the large gear is a coaster (the second stage). The level
# has a block of the same size.
props.side_table("prop_table", (5.1, 0.4, DECK + 0.25), (0.7, 0.7, 0.5), card="PAT'S HANDS OFF")

# ---- west wall: mission control
props.console("prop_west_console", (-5.08, -0.2, 0), length=2.6)
solid("console", (-5.08, -0.2, 0.6), (0.8, 2.6, 1.2))
for i, y in enumerate((0.45, -0.85)):
    props.office_chair(f"prop_west_chair_{i}", (-4.25, y, 0), colour="tee_coral")
    solid(f"chair_{i}", (-4.25, y, 0.4), (0.44, 0.44, 0.8))
put(props.clock_row("prop_west_clocks", (0, 0, 0)), (WEST, -0.2, 2.2), 90)
put(core.join([core.text("name", "badge_white", "UPWARDS", (0, -0.02, 0.2), 0.36, depth=0.05),
               core.text("kind", "badge_white", "SPACE AGENCY", (0, -0.02, -0.2), 0.24, depth=0.05)],
              "prop_west_sign"), (WEST, -0.2, 3.3), 90)
props.pizza_box("prop_clutter_pizza", (-4.85, -1.15, 0.775))

# ---- north wall, ground floor: the big screen over the lift's fuse box and handle
props.wall_screen("prop_north_screen", (-2.6, NORTH, 2.95), width=3.2, height=1.5)
props.vending_machine("prop_north_vending", (-4.95, 3.08, 0))
solid("vending", (-4.95, 3.08, 0.95), (0.95, 0.8, 1.9))
put(props.poster("prop_north_clutter_poster", (0, 0, 0), ["T MINUS", "WHENEVER"], "night_blue", width=0.9, height=0.56,
                 size=0.13), (0.5, NORTH, 3.3))

# The box the gearbox's wheels were tipped out of, against the deck, its open end towards them.
put(props.parts_box("prop_gear_box", (0, 0, 0), label_turn=90), (1.2, 1.3, 0), -78)
solid("gear_box", (1.2, 1.3, 0.18), (0.5, 0.56, 0.36))

# ---- east wall and the way out
put(props.exit_sign("prop_east_exit_sign", (0, 0, 0)), (EAST, room.door_y, 2.55), -90)
put(props.extinguisher("prop_east_extinguisher", (0, 0, 0)), (EAST, -0.85, 1.0), -90)
props.rocket_model("prop_east_rocket", (4.95, -3.02, 0))
solid("rocket", (4.95, -3.02, 0.9), (0.6, 0.6, 1.8))

# ---- south wall, mostly hidden because the camera starts behind it
put(props.noticeboard("prop_south_clutter_noticeboard", (0, 0, 0)), (-2.4, SOUTH, 1.65), 180)
props.cardboard_boxes("prop_clutter_boxes", (-0.9, -3.05, 0))
solid("clutter_boxes", (-0.73, -2.98, 0.31), (0.92, 0.62, 0.62))

core.export_glb(args.out, apply_modifiers=True)
