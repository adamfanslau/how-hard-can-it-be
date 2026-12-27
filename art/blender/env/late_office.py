"""Shift 3, working late at Clever Clogs AI: the server corner and, through a
glass wall, the office: the room itself and its furniture.

The puzzle parts (rack, reel, mats, the assistant's screens, cardboard Gary,
the glass wall ...) are not in here: the level places those
(game/levels/working_late.tscn). This file is everything around them, and
has to agree with that level: the room's size, its doorway, the two desks,
the coat stand, and the floor the temp and the two crates need. Routes used
by the level's solution are kept clear; see docs/puzzles/clever-clogs-3.md.

How a room is laid out, and what its object names mean to the game, is at
the top of lib/room.py. The room's inside is 13 x 7 x 3; the glass wall runs
north to south at x = -1.5.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from lib import core, props  # noqa: E402
from lib.core import box  # noqa: E402
from lib.room import Room, put, solid  # noqa: E402

args = core.parse_args()
core.reset_scene()

room = Room(13.0, 7.0, 3.0, door_y=-2.6, accent="wall_teal")
room.shell()
NORTH, SOUTH, WEST, EAST = room.north, room.south, room.west, room.east
DOOR_Y = room.door_y
GLASS = -1.5


def workstation(tag, at):
    """A desk along the glass's far side of the room, its user to the south,
    where the room's mat lies. The level has a block of the desk's size."""
    put(props.desk(f"prop_{tag}_desk", (0, 0, 0)), at, -90)
    put(props.monitor(f"prop_{tag}_monitor", (-0.1, 0.05, 0.74)), at, -90)
    put(props.desk_clutter(f"prop_clutter_{tag}_desk", (0.18, -0.08, 0.74)), at, -90)


# The office is carpeted; the server corner keeps the bare floor.
core.join([box("floor", "shirt_mint|carpet", ((GLASS + EAST) / 2, 0, 0.003), (EAST - GLASS, room.depth, 0.006), 0.001)],
          "shell_office_floor", crisp=True)

# ---- the server corner, west of the glass
put(props.window("prop_west_window_1", (0, 0, 0)), (WEST, 1.4, 1.8), 90)
put(props.window("prop_west_window_2", (0, 0, 0)), (WEST, -1.4, 1.8), 90)
put(props.poster("prop_west_clutter_poster", (0, 0, 0), ["LAST ONE OUT", "TURNS OFF", "NOTHING"], "tee_coral",
                 width=1.0, height=0.74, size=0.11), (WEST, 0.0, 1.8), 90)
workstation("corner", (-3.2, -0.55, 0))
put(props.office_chair("prop_corner_chair", (0, 0, 0)), (-4.65, -0.6, 0), 200)
solid("corner_chair", (-4.65, -0.6, 0.4), (0.44, 0.44, 0.8))
props.cardboard_boxes("prop_clutter_boxes", (-4.4, -3.05, 0))
solid("clutter_boxes", (-4.23, -2.98, 0.31), (0.92, 0.62, 0.62))
props.pizza_box("prop_clutter_pizza", (-3.75, -0.6, 0.742))

# ---- the office, east of the glass
core.join([core.text("sign", "door_teal", "CLEVER CLOGS AI", (4.6, NORTH - 0.02, 2.62), 0.3, depth=0.05)],
          "prop_north_sign")
workstation("office", (2.0, -0.55, 0))
props.whiteboard("prop_north_whiteboard", (2.9, NORTH, 1.6), width=1.2, height=0.8)
props.coat_stand("prop_coat_stand", (5.95, 3.1, 0))
put(props.office_chair("prop_office_chair", (0, 0, 0), colour="tee_coral"), (-0.75, 2.5, 0), 140)
solid("office_chair", (-0.75, 2.5, 0.4), (0.44, 0.44, 0.8))
put(props.window("prop_east_window", (0, 0, 0)), (EAST, 0.8, 1.8), -90)
put(props.exit_sign("prop_east_exit_sign", (0, 0, 0)), (EAST, DOOR_Y, 2.55), -90)
put(props.extinguisher("prop_east_extinguisher", (0, 0, 0)), (EAST, -1.6, 1.0), -90)
put(props.wall_clock("prop_east_clock", (0, 0, 0)), (EAST, -0.6, 2.5), -90)

# ---- south wall: mostly hidden, because the camera starts behind it
put(props.shelf_unit("prop_south_shelves", (0, 0, 0)), (1.6, -3.28, 0), 180)
solid("south_shelves", (1.6, -3.28, 0.9), (1.7, 0.42, 1.8))
props.beanbag("prop_clutter_beanbag", (-0.9, -3.0, 0))
solid("clutter_beanbag", (-0.9, -3.0, 0.25), (0.8, 0.8, 0.5))
props.plant("prop_south_plant", (4.9, -3.22, 0))
solid("plant", (4.9, -3.22, 0.5), (0.4, 0.4, 1.0))
put(props.noticeboard("prop_south_clutter_noticeboard", (0, 0, 0)), (-4.0, SOUTH, 1.65), 180)

# ---- pieces from a CC0 kit (KayKit Furniture Bits), in the richer look only. Each stands on
# something that is already in the way, so none needs a collider.
KIT = "kaykit_furniture"
core.kit("prop_clutter_kit_lamp", KIT, "lamp_table", (2.62, -0.36, 0.765), scale=0.42)
core.kit("prop_south_clutter_kit_cactus", KIT, "cactus_small_A", (1.2, -3.28, 1.8 + 0.02), scale=0.5)

core.export_glb(args.out, apply_modifiers=True)
