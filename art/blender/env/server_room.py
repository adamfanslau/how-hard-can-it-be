"""Shift 1, the server room of Clever Clogs AI: the room itself and its furniture.

The puzzle parts (rack, fuse box, lever, crate ...) are not in here: the level
places those (game/levels/server_room.tscn). This file is everything around
them, and has to agree with that level: the room's size, its doorway, the
storage platform, and the floor the hero and the crate need. Routes used by
the level's solution are kept clear; see docs/puzzles/server-room.md.

Coordinates: metres, Z up. Blender (x, y) is the game's (x, -z), so north, the
back wall with the rack, is +Y. The room's inside is 9 x 7 x 3.

Names matter to the game:
  shell_<side>_...   floor and walls; no outline. A side is north, east,
  prop_<side>_...    south or west: the object hides with that wall when the
                     camera is behind it.
  ..._clutter_...    left out of the tidy version of the room, colliders included.
  col_...-colonly    an invisible box the hero cannot walk through.
"""

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from mathutils import Matrix  # noqa: E402

from lib import core, props  # noqa: E402
from lib.core import box  # noqa: E402

W, D, H, T = 9.0, 7.0, 3.0, 0.2
NORTH, SOUTH, WEST, EAST = D / 2, -D / 2, -W / 2, W / 2
DOOR_Y, DOOR_W, DOOR_H = -2.0, 1.2, 2.0

args = core.parse_args()
core.reset_scene()


def put(obj, at, turn=0.0):
    """Moves a prop built at the origin to `at`, turned `turn` degrees about
    the vertical. Props face -Y; 90 faces +X, -90 faces -X, 180 faces +Y."""
    obj.data.transform(Matrix.Translation(at) @ Matrix.Rotation(math.radians(turn), 4, "Z"))
    return obj


def solid(name, centre, size):
    box(f"col_{name}-colonly", "grey_mid", centre, size, 0.0)


# ---- floor
core.join([box("floor", "floor_grey", (0, 0, -0.1), (W + 2 * T, D + 2 * T, 0.2), 0.01)], "shell_floor", crisp=True)
core.join([box("corridor", "corridor_mint", (5.9, DOOR_Y, -0.1), (2.4, 2.4, 0.2), 0.01)], "shell_exit_floor", crisp=True)
lines = [box("line", "floor_tile_line", (x, 0, 0.001), (0.014, D, 0.004), 0.001) for x in range(-4, 5)]
lines += [box("line", "floor_tile_line", (0, y, 0.001), (W, 0.014, 0.004), 0.001) for y in range(-3, 4)]
core.join(lines, "shell_floor_tiles")

# ---- walls: white, with a teal one on the west and a teal stripe round the rest
core.join([box("wall", "wall_white", (0, NORTH + T / 2, H / 2), (W + 2 * T, T, H), 0.01),
           box("skirting", "grey_mid", (0, NORTH - 0.015, 0.06), (W, 0.03, 0.12), 0.008),
           box("stripe", "wall_teal", (0, NORTH - 0.004, 2.2), (W, 0.01, 0.1), 0.002)],
          "shell_north_wall", crisp=True)
core.join([box("wall", "wall_white", (0, SOUTH - T / 2, H / 2), (W + 2 * T, T, H), 0.01),
           box("skirting", "grey_mid", (0, SOUTH + 0.015, 0.06), (W, 0.03, 0.12), 0.008),
           box("stripe", "wall_teal", (0, SOUTH + 0.004, 2.2), (W, 0.01, 0.1), 0.002)],
          "shell_south_wall", crisp=True)
core.join([box("wall", "wall_teal", (WEST - T / 2, 0, H / 2), (T, D, H), 0.01),
           box("skirting", "grey_mid", (WEST + 0.015, 0, 0.06), (0.03, D, 0.12), 0.008)],
          "shell_west_wall", crisp=True)
door_low, door_high = DOOR_Y - DOOR_W / 2, DOOR_Y + DOOR_W / 2
east = [
    box("wall_a", "wall_white", (EAST + T / 2, (SOUTH + door_low) / 2, H / 2), (T, door_low - SOUTH, H), 0.01),
    box("wall_b", "wall_white", (EAST + T / 2, (door_high + NORTH) / 2, H / 2), (T, NORTH - door_high, H), 0.01),
    box("wall_c", "wall_white", (EAST + T / 2, DOOR_Y, (DOOR_H + H) / 2), (T, DOOR_W, H - DOOR_H), 0.01),
    box("skirting", "grey_mid", (EAST - 0.015, (door_high + NORTH) / 2, 0.06), (0.03, NORTH - door_high, 0.12), 0.008),
    box("stripe", "wall_teal", (EAST - 0.004, (door_high + NORTH) / 2 + 0.4, 2.2), (0.01, NORTH - door_high - 0.8, 0.1), 0.002),
]
core.join(east, "shell_east_wall", crisp=True)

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
core.join([box("rug", "shirt_mint", (-3.4, -2.0, 0.008), (1.9, 2.5, 0.016), 0.006)], "prop_rug")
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

core.export_glb(args.out, apply_modifiers=True)
