"""Shift 2, the airlock of Placebo Works: the room itself and its furniture.

The puzzle parts (doors, handle, pedal, crate ...) are not in here: the level
places those (game/levels/airlock.tscn). This file is everything around them,
and has to agree with that level: the room's size, its doorway, the partition
between the lab and the airlock, and the two benches the hero climbs over.
Routes used by the level's solution are kept clear; see docs/puzzles/airlock.md.

How a room is laid out, and what its object names mean to the game, is at
the top of lib/room.py. The room's inside is 10 x 6 x 3: the lab is the west
part, the airlock the east, and the partition stands at x = 0.5.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from lib import core, props  # noqa: E402
from lib.core import box  # noqa: E402
from lib.room import Room, put, solid  # noqa: E402

args = core.parse_args()
core.reset_scene()

room = Room(10.0, 6.0, 3.0, door_y=1.5, accent="wall_lilac")
room.shell()
NORTH, SOUTH, WEST, EAST = room.north, room.south, room.west, room.east
WALL_X = 0.5


def partition(tag, low, high, glazed):
    """A stretch of the wall between lab and airlock, from y = low to high:
    1.2 m of solid panel, and above it glass up to door height or nothing."""
    middle, length = (low + high) / 2, high - low
    parts = [
        box("panel", "unit_white", (WALL_X, middle, 0.58), (0.3, length, 1.16), 0.015),
        box("kick", "vent_dark", (WALL_X, middle, 0.05), (0.32, length, 0.1), 0.006),
        box("cap", "shirt_sky_dark", (WALL_X, middle, 1.18), (0.34, length, 0.04), 0.012),
    ]
    if glazed:
        parts.append(box("pane", "glass_blue|lit", (WALL_X, middle, 1.6), (0.04, length - 0.08, 0.8), 0.004))
        parts.append(box("rail", "unit_white", (WALL_X, middle, 2.02), (0.1, length, 0.06), 0.012))
        for y in (low + 0.04, high - 0.04):
            parts.append(box("post", "unit_white", (WALL_X, y, 1.6), (0.1, 0.08, 0.84), 0.012))
        solid(f"glass_{tag}", (WALL_X, middle, 1.62), (0.1, length, 0.84))
    core.join(parts, f"prop_partition_{tag}", crisp=True)


# ---- the partition: glazed, except where the two benches let you over it.
# The level has blocks of the same size for the solid part and the benches.
partition("south", -3.0, -2.1, glazed=True)
partition("middle", -0.9, 1.4, glazed=True)
partition("north", 1.4, 3.0, glazed=False)
put(props.step_bench("prop_bench_lab", (0, 0, 0.3), (0.7, 1.4, 0.6)), (0.0, 2.2, 0))
put(props.step_bench("prop_bench_airlock", (0, 0, 0.3), (0.7, 1.4, 0.6)), (1.0, 2.2, 0), 180)
put(props.poster("prop_north_clutter_poster", (0, 0, 0), ["SHOES OFF", "SWING OVER", "SHOES ON"], "pipe_blue",
                 width=0.9, height=0.62, size=0.11), (WALL_X, NORTH, 1.95))

# ---- the lab: north wall
core.join([core.text("sign", "hoodie_lilac_dark", "PLACEBO WORKS", (-2.45, NORTH - 0.02, 2.62), 0.3, depth=0.05)],
          "prop_north_sign")
props.coating_drum("prop_north_drum", (-4.25, 2.5, 0))
solid("drum", (-4.25, 2.5, 0.6), (0.9, 0.9, 1.2))
put(props.poster("prop_north_clutter_hands", (0, 0, 0), ["WASH HANDS", "AGAIN"], "tee_coral", width=0.8, height=0.5,
                 size=0.11), (-1.25, NORTH, 1.6))

# ---- the lab: west wall, the workbench
props.lab_bench("prop_west_bench", (-4.63, 0.3, 0), length=2.6)
solid("bench", (-4.63, 0.3, 0.45), (0.7, 2.6, 0.9))
props.glassware("prop_west_glassware", (-4.68, 0.95, 0.9))
props.monitor("prop_west_monitor", (-4.78, -0.25, 0.9), sticky=False)
props.desk_clutter("prop_clutter_keyboard", (-4.5, -0.3, 0.9))
put(props.wall_cabinet("prop_west_cabinet_1", (0, 0, 0)), (WEST, 1.0, 1.95), 90)
put(props.wall_cabinet("prop_west_cabinet_2", (0, 0, 0)), (WEST, -0.4, 1.95), 90)
props.pedal_bin("prop_west_bin", (-4.7, -1.4, 0), "hoodie_lilac")
solid("bin_west", (-4.7, -1.4, 0.25), (0.36, 0.36, 0.5))
props.pedal_bin("prop_clutter_bin_full", (-4.68, -1.88, 0), "tee_yellow", overflowing=True)
solid("clutter_bin_full", (-4.68, -1.88, 0.25), (0.36, 0.36, 0.5))
props.pedal_bin("prop_clutter_bin_lab", (0.08, 0.55, 0), "tee_coral")
solid("clutter_bin_lab", (0.08, 0.55, 0.25), (0.36, 0.36, 0.5))

# ---- the lab: south wall, mostly hidden because the camera starts behind it
put(props.shelf_unit("prop_south_shelves", (0, 0, 0)), (-2.3, SOUTH + 0.21, 0), 180)
solid("shelves", (-2.3, SOUTH + 0.21, 0.9), (1.7, 0.42, 1.8))

# ---- the airlock
core.join([core.text("sign", "hoodie_lilac_dark", "AIRLOCK", (2.9, NORTH - 0.02, 2.62), 0.3, depth=0.05)],
          "prop_north_airlock_sign")
props.air_shower("prop_north_air_shower", (2.9, NORTH, 1.35))
props.gauge("prop_north_gauge", (4.3, NORTH, 1.7), needle=55, label="PRESSURE")
put(props.exit_sign("prop_east_exit_sign", (0, 0, 0)), (EAST, room.door_y, 2.55), -90)
put(props.coat_hooks("prop_east_coats", (0, 0, 0)), (EAST, -1.0, 1.8), -90)
core.join([box("mat", "shirt_sky", (4.35, room.door_y, 0.006), (1.1, 1.1, 0.012), 0.004),
           box("mat_edge", "shirt_sky_dark", (4.35, room.door_y, 0.004), (1.2, 1.2, 0.008), 0.003)], "prop_sticky_mat")
props.pedal_bin("prop_east_bin", (4.62, -2.65, 0), "tee_yellow")
solid("bin_east", (4.62, -2.65, 0.25), (0.36, 0.36, 0.5))
put(props.noticeboard("prop_south_clutter_noticeboard", (0, 0, 0)), (2.8, SOUTH, 1.65), 180)

core.export_glb(args.out, apply_modifiers=True)
