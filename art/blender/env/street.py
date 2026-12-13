"""The street outside Clever Clogs AI: where a shift starts, before going in.

An outdoor scene with no puzzle in it. The game walks the hero about on it
(game/levels/outside.tscn). Coordinates as in the rooms: metres, Z up, and
Blender (x, y) is the game's (x, -z). The buildings stand to the north (+Y),
the pavement runs east to west in front of them, and the road is to the south.

Names as in lib/room.py: shell_... is ground (no outline), prop_... everything
else, col_...-colonly an invisible box the hero cannot walk through.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from lib import core, props  # noqa: E402
from lib.core import box  # noqa: E402
from lib.room import put, solid  # noqa: E402

args = core.parse_args()
core.reset_scene()

FRONT = 1.0  # the buildings' front wall
KERB = -3.0  # where the pavement ends and the road begins
HALF = 17.0  # the scene runs from -HALF to HALF along the street
GLASS = "shirt_sky_dark|gloss"  # windows seen from outside

# ---- ground
core.join([box("pavement", "pavement", (0, (FRONT + KERB) / 2 + 2.5, -0.1), (2 * HALF, FRONT - KERB + 5, 0.2), 0.01)],
          "shell_pavement", crisp=True)
core.join([box("kerb", "kerb", (0, KERB - 0.1, -0.13), (2 * HALF, 0.2, 0.2), 0.02)], "shell_kerb", crisp=True)
core.join([box("road", "road_dark", (0, KERB - 3.6, -0.22), (2 * HALF, 7.0, 0.2), 0.01)], "shell_road", crisp=True)
core.join([box("dash", "kerb", (x, KERB - 3.4, -0.118), (1.4, 0.14, 0.006), 0.002) for x in range(-15, 16, 3)],
          "shell_road_dashes")
slabs = [box("joint", "floor_tile_line", (x, (FRONT + KERB) / 2, 0.001), (0.02, FRONT - KERB, 0.004), 0.001)
         for x in range(-16, 17, 2)]
slabs.append(box("joint", "floor_tile_line", (0, (FRONT + KERB) / 2, 0.001), (2 * HALF, 0.02, 0.004), 0.001))
core.join(slabs, "shell_pavement_joints")
core.join([box("grass", "grass", (x, KERB + 0.75, 0.012), (2.2, 1.1, 0.024), 0.01) for x in (-8.0, 8.5)], "shell_grass")


def building(name, x, width, height, colour, depth=6.0):
    """A plain neighbour: a box with a row of windows on each floor."""
    parts = [
        box("body", colour, (x, FRONT + depth / 2, height / 2), (width, depth, height), 0.04),
        box("plinth", "grey_mid", (x, FRONT + depth / 2 - 0.02, 0.2), (width + 0.06, depth + 0.04, 0.4), 0.02),
        box("parapet", "grey_light", (x, FRONT + depth / 2, height + 0.08), (width + 0.2, depth + 0.2, 0.16), 0.03),
    ]
    core.join(parts, name, crisp=True)
    floors = int(height // 2.8)
    bays = int(width // 2.4)
    for floor in range(floors):
        for bay in range(bays):
            wx = x - width / 2 + width / bays * (bay + 0.5)
            props.window(f"{name}_window_{floor}_{bay}", (wx, FRONT, 1.7 + 2.8 * floor), width=1.3, height=1.3, glass=GLASS)


# ---- Clever Clogs AI: two floors, white with a teal band, the way in at the middle
WIDTH, HEIGHT = 13.0, 7.3
office = [
    box("body", "wall_white", (0, FRONT + 3.0, HEIGHT / 2), (WIDTH, 6.0, HEIGHT), 0.04),
    box("plinth", "grey_mid", (0, FRONT + 2.98, 0.2), (WIDTH + 0.06, 6.04, 0.4), 0.02),
    box("band", "door_teal", (0, FRONT - 0.03, 3.25), (WIDTH + 0.02, 0.08, 0.34), 0.02),
    box("parapet", "wall_teal", (0, FRONT + 3.0, HEIGHT + 0.1), (WIDTH + 0.24, 6.24, 0.2), 0.04),
]
core.join(office, "prop_office", crisp=True)
for floor in range(2):
    for bay in range(5):
        if floor == 0 and bay == 2:
            continue
        props.window(f"prop_office_window_{floor}_{bay}", (-WIDTH / 2 + WIDTH / 5 * (bay + 0.5), FRONT, 1.75 + 3.0 * floor),
                     width=1.7, height=1.5, glass=GLASS)
entrance = [
    box("frame", "door_teal", (0, FRONT - 0.04, 1.2), (2.2, 0.1, 2.4), 0.03),
    box("canopy", "door_teal", (0, FRONT - 0.55, 2.52), (2.8, 1.1, 0.12), 0.03),
    box("mat", "vent_dark", (0, FRONT - 0.6, 0.01), (1.8, 0.9, 0.02), 0.006),
]
for sx in (-1, 1):
    entrance.append(box(f"glass_{sx}", GLASS, (sx * 0.5, FRONT - 0.1, 1.15), (0.92, 0.03, 2.1), 0.01))
    entrance.append(box(f"pull_{sx}", "grey_light", (sx * 0.12, FRONT - 0.14, 1.1), (0.04, 0.04, 0.5), 0.012))
core.join(entrance, "prop_office_entrance", crisp=True)
core.join([core.text("sign", "door_teal", "CLEVER CLOGS AI", (0, FRONT - 0.03, 6.25), 0.66, depth=0.08)],
          "prop_office_sign")
props.cooling_unit("prop_roof_unit_1", (-3.6, FRONT + 2.2, HEIGHT + 0.2), width=1.1, depth=0.9, height=0.9)
props.cooling_unit("prop_roof_unit_2", (-2.2, FRONT + 2.2, HEIGHT + 0.2), width=1.1, depth=0.9, height=0.9)

# ---- the neighbours, and one wall for all of them
building("prop_neighbour_west", -11.9, 10.2, 8.6, "building_lilac")
building("prop_neighbour_east", 11.6, 9.6, 5.4, "building_peach")
solid("buildings", (0, FRONT + 3.0, 3.0), (2 * HALF, 6.0, 6.0))

# ---- the street: what a temp walks past on the way in
props.van("prop_van", (-4.6, KERB - 1.15, -0.12))
solid("van", (-4.6, KERB - 1.15, 0.9), (4.1, 1.8, 2.0))
props.tree("prop_tree_west", (-8.0, KERB + 0.75, 0))
solid("tree_west", (-8.0, KERB + 0.75, 1.0), (0.4, 0.4, 2.0))
props.tree("prop_tree_east", (8.5, KERB + 0.75, 0), height=3.9)
solid("tree_east", (8.5, KERB + 0.75, 1.0), (0.4, 0.4, 2.0))
props.lamp_post("prop_lamp", (4.6, KERB + 0.4, 0))
solid("lamp", (4.6, KERB + 0.4, 1.0), (0.3, 0.3, 2.0))
props.bench("prop_bench", (-3.6, FRONT - 0.45, 0))
solid("bench", (-3.6, FRONT - 0.4, 0.4), (1.6, 0.55, 0.8))
props.bike_rack("prop_bike_rack", (4.2, FRONT - 0.7, 0))
solid("bike_rack", (4.2, FRONT - 0.7, 0.5), (2.2, 1.3, 1.0))
props.plant("prop_plant_west", (-1.75, FRONT - 0.4, 0))
solid("plant_west", (-1.75, FRONT - 0.4, 0.5), (0.5, 0.5, 1.0))
props.plant("prop_plant_east", (1.75, FRONT - 0.4, 0))
solid("plant_east", (1.75, FRONT - 0.4, 0.5), (0.5, 0.5, 1.0))
put(props.sandwich_board("prop_clutter_board", (0, 0, 0), ["TEMPS:", "USE THE", "BACK DOOR"]), (2.6, KERB + 1.5, 0), -12)
solid("clutter_board", (2.6, KERB + 1.6, 0.5), (0.85, 0.5, 1.0))
props.waste_bin("prop_clutter_bin", (-6.4, FRONT - 0.4, 0))
solid("clutter_bin", (-6.4, FRONT - 0.4, 0.18), (0.3, 0.3, 0.36))

# ---- where the scene ends
solid("end_west", (-HALF + 4.5, -3.0, 2.0), (0.4, 16.0, 4.0))
solid("end_east", (HALF - 4.5, -3.0, 2.0), (0.4, 16.0, 4.0))
# The hero stays on the pavement: the road is one step down and has a van on it.
solid("end_south", (0, KERB - 0.3, 2.0), (2 * HALF, 0.4, 4.0))

core.export_glb(args.out, apply_modifiers=True)
