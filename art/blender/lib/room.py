"""The shell every indoor shift shares: floor, four walls, one doorway.

A room is a cutaway box with no ceiling. Coordinates: metres, Z up. Blender
(x, y) is the game's (x, -z), so north, the back wall, is +Y, and the doorway
is in the east wall. The inside is `width` (x) by `depth` (y) by `height`.

Names matter to the game (game/mechanics/greybox_room.gd):
  shell_<side>_...   floor and walls; no outline. A side is north, east,
  prop_<side>_...    south or west: the object hides with that wall when the
                     camera is behind it.
  ..._clutter_...    left out of the tidy version of the room, colliders included.
  col_...-colonly    an invisible box the hero cannot walk through.
"""

from __future__ import annotations

import math

from mathutils import Matrix

from . import core
from .core import box

# Wall thickness.
T = 0.2


def put(obj, at, turn=0.0):
    """Moves a prop built at the origin to `at`, turned `turn` degrees about
    the vertical. Props face -Y; 90 faces +X, -90 faces -X, 180 faces +Y."""
    obj.data.transform(Matrix.Translation(at) @ Matrix.Rotation(math.radians(turn), 4, "Z"))
    return obj


def solid(name, centre, size):
    """An invisible box the hero cannot walk through."""
    box(f"col_{name}-colonly", "grey_mid", centre, size, 0.0)


class Room:
    """The measurements of one room, and its shell."""

    def __init__(self, width, depth, height, door_y, accent="wall_teal", door_w=1.2, door_h=2.0):
        self.width, self.depth, self.height = width, depth, height
        self.door_y, self.door_w, self.door_h = door_y, door_w, door_h
        self.accent = accent
        self.north, self.south = depth / 2, -depth / 2
        self.west, self.east = -width / 2, width / 2

    def shell(self, exit_floor="corridor_mint"):
        """Floor with tile lines, the patch of floor outside the door, a west
        wall in the accent colour and three white walls with an accent stripe."""
        w, d, h = self.width, self.depth, self.height
        north, south, west, east = self.north, self.south, self.west, self.east
        core.join([box("floor", "floor_grey|terrazzo", (0, 0, -0.1), (w + 2 * T, d + 2 * T, 0.2), 0.01)],
                  "shell_floor", crisp=True)
        core.join([box("corridor", f"{exit_floor}|terrazzo", (east + T + 1.2, self.door_y, -0.1), (2.4, 2.4, 0.2), 0.01)],
                  "shell_exit_floor", crisp=True)
        half_w, half_d = int(w / 2), int(d / 2)
        lines = [box("line", "floor_tile_line", (x, 0, 0.001), (0.014, d, 0.004), 0.001)
                 for x in range(-half_w, half_w + 1) if abs(x) < w / 2]
        lines += [box("line", "floor_tile_line", (0, y, 0.001), (w, 0.014, 0.004), 0.001)
                  for y in range(-half_d, half_d + 1) if abs(y) < d / 2]
        core.join(lines, "shell_floor_tiles")

        stripe_z = 2.2
        core.join([box("wall", "wall_white|plaster", (0, north + T / 2, h / 2), (w + 2 * T, T, h), 0.01),
                   box("skirting", "grey_mid", (0, north - 0.015, 0.06), (w, 0.03, 0.12), 0.008),
                   box("stripe", self.accent, (0, north - 0.004, stripe_z), (w, 0.01, 0.1), 0.002)],
                  "shell_north_wall", crisp=True)
        core.join([box("wall", "wall_white|plaster", (0, south - T / 2, h / 2), (w + 2 * T, T, h), 0.01),
                   box("skirting", "grey_mid", (0, south + 0.015, 0.06), (w, 0.03, 0.12), 0.008),
                   box("stripe", self.accent, (0, south + 0.004, stripe_z), (w, 0.01, 0.1), 0.002)],
                  "shell_south_wall", crisp=True)
        core.join([box("wall", f"{self.accent}|plaster", (west - T / 2, 0, h / 2), (T, d, h), 0.01),
                   box("skirting", "grey_mid", (west + 0.015, 0, 0.06), (0.03, d, 0.12), 0.008)],
                  "shell_west_wall", crisp=True)
        low, high = self.door_y - self.door_w / 2, self.door_y + self.door_w / 2
        east_wall = [
            box("wall_a", "wall_white|plaster", (east + T / 2, (south + low) / 2, h / 2), (T, low - south, h), 0.01),
            box("wall_b", "wall_white|plaster", (east + T / 2, (high + north) / 2, h / 2), (T, north - high, h), 0.01),
            box("wall_c", "wall_white|plaster", (east + T / 2, self.door_y, (self.door_h + h) / 2),
                (T, self.door_w, h - self.door_h), 0.01),
        ]
        # Skirting and stripe on the longer stretch of wall beside the door.
        if north - high >= low - south:
            a, b = high, north
        else:
            a, b = south, low
        east_wall += [
            box("skirting", "grey_mid", (east - 0.015, (a + b) / 2, 0.06), (0.03, b - a, 0.12), 0.008),
            box("stripe", self.accent, (east - 0.004, (a + b) / 2 + (0.4 if a == high else -0.4), stripe_z),
                (0.01, b - a - 0.8, 0.1), 0.002),
        ]
        core.join(east_wall, "shell_east_wall", crisp=True)
