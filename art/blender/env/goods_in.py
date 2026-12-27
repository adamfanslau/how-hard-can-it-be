"""Shift 2, goods-in at Clever Clogs AI: the delivery bay and, behind a glass
wall, the cold room where the card rig is kept: the room itself and its
furniture.

The puzzle parts (belt, scale, parcel, rig, levers, the glass wall ...) are
not in here: the level places those (game/levels/parcel.tscn). This file is
everything around them, and has to agree with that level: the room's size,
its doorway, the barrier, the fuse cabinet the temp climbs, and the floor the
temp and the parcel need. Routes used by the level's solution are kept
clear; see docs/puzzles/clever-clogs-2.md.

How a room is laid out, and what its object names mean to the game, is at
the top of lib/room.py. The room's inside is 13 x 7 x 3; the glass wall runs
north to south at x = -1.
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
GLASS = -1.0

# The cold room has a floor of its own colour, so that the two rooms read as two.
core.join([box("floor", "shirt_sky|terrazzo", ((GLASS + EAST) / 2, 0, 0.003), (EAST - GLASS, room.depth, 0.006), 0.001)],
          "shell_cold_floor", crisp=True)

# ---- goods-in, west of the glass: where deliveries arrive
put(props.shutter("prop_west_shutter", (0, 0, 0)), (WEST, 0.9, 0), 90)
put(props.window("prop_west_window", (0, 0, 0)), (WEST, -2.0, 1.8), 90)
props.floor_bay("shell_bay", (-4.7, 1.2), (1.1, 1.1), "PARCELS")
core.join([core.text("sign", "door_teal", "GOODS IN", (-3.9, NORTH - 0.02, 2.62), 0.3, depth=0.05)],
          "prop_north_sign_goods")
props.shelf_unit("prop_north_shelves", (-3.7, 3.28, 0))
solid("shelves", (-3.7, 3.28, 0.9), (1.7, 0.42, 1.8))
props.wall_clock("prop_north_clock", (-2.0, NORTH, 2.62))
props.plant("prop_west_plant", (-6.15, -0.8, 0))
solid("plant", (-6.15, -0.8, 0.5), (0.4, 0.4, 1.0))
props.cardboard_boxes("prop_clutter_boxes", (-5.95, -3.05, 0))
solid("clutter_boxes", (-5.78, -2.98, 0.31), (0.92, 0.62, 0.62))
put(props.noticeboard("prop_south_clutter_noticeboard", (0, 0, 0)), (-3.6, SOUTH, 1.65), 180)
put(props.poster("prop_west_clutter_poster", (0, 0, 0), ["SIGN", "FOR", "NOTHING"], "tee_coral",
                 width=0.9, height=0.74, size=0.14), (WEST, -3.0, 1.8), 90)

# The barrier between the scale and the way round. The level has a block of the same size.
props.railing("prop_barrier", (-3.4, -0.9, 0), (-1.06, -0.9, 0), height=0.9)

# ---- the cold room, east of the glass
core.join([core.text("sign", "pipe_blue", "COLD ROOM", (0.6, NORTH - 0.02, 2.62), 0.3, depth=0.05)],
          "prop_north_sign_cold")
# The fuse cabinet the temp climbs onto from the parcel. The level has a block of the same size.
props.storage_unit("prop_cabinet", (5.85, 2.6, 0.6), (1.3, 1.8, 1.2), label="FUSES")
props.pipe_run("prop_north_pipe_cold", "pipe_blue", [(5.0, 3.42, 1.4), (5.0, 3.42, 2.6), (6.44, 3.42, 2.6)])
props.pipe_run("prop_north_pipe_hot", "pipe_red", [(4.7, 3.3, 1.4), (4.7, 3.3, 2.4), (6.44, 3.3, 2.4)])
put(props.gauge("prop_east_gauge", (0, 0, 0), needle=-50.0, label="COLD"), (EAST, 0.6, 1.75), -90)
put(props.poster("prop_east_clutter_poster", (0, 0, 0), ["KEEP", "THE DOOR", "SHUT"], "night_blue",
                 width=0.9, height=0.74, size=0.13), (EAST, -0.9, 1.75), -90)
put(props.exit_sign("prop_east_exit_sign", (0, 0, 0)), (EAST, DOOR_Y, 2.55), -90)
put(props.extinguisher("prop_east_extinguisher", (0, 0, 0)), (EAST, -1.75, 1.0), -90)

# ---- south wall: mostly hidden, because the camera starts behind it
put(props.shelf_unit("prop_south_shelves", (0, 0, 0)), (1.75, -3.28, 0), 180)
solid("south_shelves", (1.75, -3.28, 0.9), (1.7, 0.42, 1.8))
put(props.cooling_unit("prop_south_cooling_unit", (0, 0, 0), width=0.8, depth=0.7, height=1.3), (3.3, -3.12, 0), 180)
solid("cooling_unit", (3.3, -3.12, 0.67), (0.8, 0.7, 1.34))

# ---- pieces from a CC0 kit (KayKit Furniture Bits), in the richer look only. Each stands on
# something that is already in the way, so none needs a collider.
KIT = "kaykit_furniture"
core.kit("prop_south_clutter_kit_cactus", KIT, "cactus_small_A", (3.3, -3.12, 1.34), scale=0.5)
core.kit("prop_north_clutter_kit_books", KIT, "book_set", (-3.3, 3.28, 1.8 + 0.125), scale=0.5)

core.export_glb(args.out, apply_modifiers=True)
