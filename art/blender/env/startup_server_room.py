"""Style test room: the server corner of an AI startup office.

One .glb with a separate object per prop. Names starting with shell_ are the
room itself (floor, walls); everything else is furniture or machinery. The game
uses that to decide what gets an outline in the toon look.

Layout (metres): x runs left to right, y from the open front (-2.5) to the back
wall (+3.0). The racks stand against the back wall on the right, the desk
against the left wall.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from lib import core, props  # noqa: E402
from lib.core import box  # noqa: E402

WIDTH, FRONT, BACK, HEIGHT = 7.0, -2.5, 3.0, 3.0
LEFT = -WIDTH / 2
DEPTH = BACK - FRONT
MID_Y = (FRONT + BACK) / 2

args = core.parse_args()
core.reset_scene()

# ---- the room
core.join([box("floor", "floor_grey", (0, MID_Y, -0.1), (WIDTH, DEPTH, 0.2), 0.01)], "shell_floor", crisp=True)
tiles = []
for i in range(1, 7):
    tiles.append(box("line", "floor_tile_line", (LEFT + i, MID_Y, 0.001), (0.012, DEPTH, 0.004), 0.001))
for j in range(1, 6):
    tiles.append(box("line", "floor_tile_line", (0, FRONT + j * DEPTH / 6, 0.001), (WIDTH, 0.012, 0.004), 0.001))
core.join(tiles, "shell_floor_tiles")
core.join([box("wall", "wall_white", (0, BACK + 0.075, HEIGHT / 2), (WIDTH + 0.3, 0.15, HEIGHT), 0.01),
           box("skirting", "skirting", (0, BACK - 0.02, 0.06), (WIDTH, 0.04, 0.12), 0.008)],
          "shell_back_wall", crisp=True)
core.join([box("wall", "wall_teal", (LEFT - 0.075, MID_Y, HEIGHT / 2), (0.15, DEPTH, HEIGHT), 0.01),
           box("skirting", "skirting", (LEFT + 0.02, MID_Y, 0.06), (0.04, DEPTH, 0.12), 0.008)],
          "shell_left_wall", crisp=True)
core.join([box("frame", "skirting", (LEFT + 0.02, -1.1, 1.6), (0.06, 1.7, 1.3), 0.015),
           box("pane", "glass_blue|lit", (LEFT + 0.045, -1.1, 1.6), (0.02, 1.54, 1.14), 0.004),
           box("bar", "skirting", (LEFT + 0.055, -1.1, 1.6), (0.03, 0.04, 1.14), 0.006)],
          "prop_window", crisp=True)
core.join([box("rug", "rug_lilac|carpet", (-1.5, 0.6, 0.008), (2.3, 2.2, 0.016), 0.006)], "prop_rug")

# ---- the machines, along the back wall on the right
rack_y = BACK - 0.5
dead = ("led_off",) * 3 + ("led_red",) + ("led_off",) * 4
props.server_rack("prop_rack_1", (0.75, rack_y, 0))
props.server_rack("prop_rack_2", (1.45, rack_y, 0), leds=dead)
props.server_rack("prop_rack_3", (2.15, rack_y, 0), leds=("led_green",) * 5 + ("led_amber",) * 3)
props.cooling_unit("prop_cooling_unit", (3.0, BACK - 0.45, 0))
props.pipe_run("prop_pipe_cold", "pipe_blue",
               [(2.85, BACK - 0.3, 1.34), (2.85, BACK - 0.3, 2.42), (0.75, BACK - 0.3, 2.42),
                (0.75, BACK - 0.3, 2.06)])
props.pipe_run("prop_pipe_hot", "pipe_red",
               [(3.15, BACK - 0.14, 1.34), (3.15, BACK - 0.14, 2.62), (1.45, BACK - 0.14, 2.62),
                (1.45, BACK - 0.14, 2.06)])
props.breaker_panel("prop_breaker_panel", (-0.1, BACK, 1.25))
core.join(core.polyline("cable", "lever_yellow",
                        [(1.45, rack_y - 0.42, 0.06), (1.3, 1.5, 0.02), (0.5, 1.2, 0.02),
                         (0.2, 2.0, 0.02), (-0.1, BACK - 0.06, 0.02), (-0.1, BACK - 0.03, 0.86)],
                        0.02), "prop_power_cable")
core.join([core.text("sign", "door_teal", "CLEVER CLOGS AI", (-1.3, BACK - 0.02, 2.5), 0.36, depth=0.05)],
          "prop_sign")

# ---- the office corner, on the left
props.door("prop_door", (-2.55, BACK, 0))
props.whiteboard("prop_whiteboard", (-1.25, BACK, 1.5))
props.plant("prop_plant", (-3.1, 2.55, 0))
props.desk("prop_desk", (LEFT + 0.4, 0.8, 0))
props.monitor("prop_monitor", (LEFT + 0.3, 0.75, 0.74))
props.desk_clutter("prop_desk_clutter", (LEFT + 0.58, 0.72, 0.74))
props.office_chair("prop_chair", (LEFT + 1.25, 0.6, 0))
props.beanbag("prop_beanbag", (-1.3, 1.9, 0))
props.pizza_box("prop_pizza_box", (-0.75, 1.15, 0.016))
props.cardboard_boxes("prop_boxes", (2.4, 0.9, 0))

core.export_glb(args.out, apply_modifiers=True)
