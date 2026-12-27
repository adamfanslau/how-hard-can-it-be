"""Shift 1, the server room of Clever Clogs AI: the room itself and its furniture.

The puzzle parts (rack, fuse box, lever, crate ...) are not in here: the level
places those (game/levels/server_room.tscn). This file is everything around
them, and has to agree with that level: the room's size, its doorway, the
storage platform, and the floor the hero and the crate need. Routes used by
the level's solution are kept clear; see docs/puzzles/server-room.md.

How a room is laid out, and what its object names mean to the game, is at
the top of lib/room.py. The room's inside is 9 x 7 x 3.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from lib import core, props  # noqa: E402
from lib.core import box  # noqa: E402
from lib.room import Room, put, solid  # noqa: E402

args = core.parse_args()
core.reset_scene()

room = Room(9.0, 7.0, 3.0, door_y=-2.0, accent="wall_teal")
room.shell()
NORTH, SOUTH, WEST, EAST = room.north, room.south, room.west, room.east
DOOR_Y = room.door_y

# ---- north wall: the machines' side
core.join([core.text("sign", "door_teal", "CLEVER CLOGS AI", (-1.05, NORTH - 0.02, 2.62), 0.3, depth=0.05)],
          "prop_north_sign")
props.whiteboard("prop_north_whiteboard", (-2.6, NORTH, 1.78))
props.cooling_unit("prop_north_cooling_unit", (4.2, 3.12, 0), width=0.5, depth=0.7, height=1.3)
solid("cooling_unit", (4.2, 3.12, 0.67), (0.5, 0.7, 1.34))
props.pipe_run("prop_north_pipe_cold", "pipe_blue",
               [(4.1, 3.3, 1.34), (4.1, 3.3, 2.32), (1.9, 3.3, 2.32), (1.9, 3.3, 1.98)])
props.pipe_run("prop_north_pipe_hot", "pipe_red",
               [(4.32, 3.42, 1.34), (4.32, 3.42, 2.5), (1.1, 3.42, 2.5), (1.1, 3.42, 1.98)])
props.wall_clock("prop_north_clock", (3.1, NORTH, 2.62))
props.plant("prop_north_plant", (-4.1, 3.05, 0))
solid("plant_north", (-4.1, 3.05, 0.5), (0.4, 0.4, 1.0))
props.cardboard_boxes("prop_clutter_boxes", (-4.15, 1.95, 0))
solid("clutter_boxes", (-3.98, 2.02, 0.31), (0.92, 0.62, 0.62))

# The storage platform the fuse is left on. The level has a block of the same size.
props.storage_unit("prop_platform", (-2.6, 1.9, 0.6), (1.6, 1.4, 1.2))

# The water cooler the extension reel's cable is wound round (the second stage). The level has
# a block of the same size.
props.water_cooler("prop_water_cooler", (1.7, 1.4, 0))

# ---- west wall: the office corner
put(props.window("prop_west_window_1", (0, 0, 0)), (WEST, -1.8, 1.8), 90)
put(props.window("prop_west_window_2", (0, 0, 0)), (WEST, 1.0, 1.8), 90)
put(props.poster("prop_west_clutter_poster", (0, 0, 0), ["IT", "WORKED", "YESTERDAY"], "tee_coral",
                 width=0.96, height=0.74, size=0.14), (WEST, -0.4, 1.8), 90)
props.desk("prop_west_desk", (-4.1, -1.8, 0))
solid("desk", (-4.1, -1.8, 0.37), (0.72, 1.6, 0.74))
props.monitor("prop_west_monitor", (-4.2, -1.75, 0.74))
props.desk_clutter("prop_clutter_desk", (-3.92, -1.88, 0.74))
props.office_chair("prop_west_chair", (-3.45, -1.95, 0))
solid("chair", (-3.45, -1.95, 0.4), (0.44, 0.44, 0.8))
props.pizza_box("prop_clutter_pizza", (-4.05, -2.35, 0.742))
core.join([box("rug", "shirt_mint|carpet", (-3.4, -2.0, 0.008), (1.9, 2.5, 0.016), 0.006)], "prop_rug")
props.beanbag("prop_clutter_beanbag", (-3.95, -3.05, 0))
solid("clutter_beanbag", (-3.95, -3.05, 0.25), (0.8, 0.8, 0.5))

# ---- east wall: stores, and the way out
put(props.shelf_unit("prop_east_shelves", (0, 0, 0)), (4.28, 1.55, 0), -90)
solid("shelves", (4.28, 1.55, 0.9), (0.42, 1.7, 1.8))
put(props.exit_sign("prop_east_exit_sign", (0, 0, 0)), (EAST, DOOR_Y, 2.55), -90)
put(props.extinguisher("prop_east_extinguisher", (0, 0, 0)), (EAST, -0.75, 1.0), -90)
put(props.poster("prop_east_clutter_poster", (0, 0, 0), ["DAYS SINCE", "LAST OUTAGE", "0"], "valve_red",
                 width=0.9, height=0.62, size=0.11), (EAST, 0.05, 1.75), -90)

# ---- south wall: mostly hidden, because the camera starts behind it
put(props.noticeboard("prop_south_clutter_noticeboard", (0, 0, 0)), (-1.6, SOUTH, 1.65), 180)
props.plant("prop_south_plant", (4.1, -3.15, 0))
solid("plant_south", (4.1, -3.15, 0.5), (0.4, 0.4, 1.0))
props.waste_bin("prop_south_clutter_bin", (0.15, -3.25, 0))
solid("clutter_bin", (0.15, -3.25, 0.18), (0.3, 0.3, 0.36))

# ---- pieces from a CC0 kit (KayKit Furniture Bits), shown in the richer look only for now.
# All of them stand on something that is already in the way, so none needs a collider.
KIT = "kaykit_furniture"
core.kit("prop_west_clutter_kit_lamp", KIT, "lamp_table", (-4.24, -1.26, 0.765), scale=0.42)
core.kit("prop_north_clutter_kit_cactus", KIT, "cactus_small_A", (4.2, 2.95, 1.34), scale=0.5)
core.kit("prop_east_clutter_kit_books", KIT, "book_set", (4.28, 1.15, 1.8 + 0.125), turn=-90, scale=0.5)
core.kit("prop_north_clutter_kit_frame", KIT, "pictureframe_medium", (-4.0, NORTH, 1.95), scale=0.55)
core.kit("prop_north_clutter_kit_frame_small", KIT, "pictureframe_small_A", (-3.6, NORTH, 2.3), scale=0.5)

core.export_glb(args.out, apply_modifiers=True)
