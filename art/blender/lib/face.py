"""The hero's face: eyes, brows and mouth as one small mesh that carries a
shape key for each expression.

Every expression is built by the same code with different numbers, so all of
them have the same vertices in the same order. The neutral face is the mesh;
each other expression is stored as a shape key (a blend shape in Godot) and
can be mixed in by any amount.

A part that an expression does not show (teeth behind a closed mouth, the
glint on a shut eye) is not removed, it is sunk inside the head.
"""

from __future__ import annotations

import math
from dataclasses import dataclass
from typing import Callable

import bpy

from . import core

Pair = tuple[float, float]  # (the character's left, right)

HIDDEN = -0.07  # lift, in head heights, that puts a part well inside the head
OPEN_HEIGHT = 0.08  # how far a fully open mouth drops, in head heights


@dataclass(frozen=True)
class Expression:
    eye_height: Pair = (1.0, 1.0)  # 1 is open, 0.1 is shut
    eye_size: float = 1.0
    # Height of each brow's inner and outer end above its resting line, in head heights.
    brow_inner: Pair = (0.022, 0.022)
    brow_outer: Pair = (-0.004, -0.004)
    mouth_width: float = 0.085  # half the width, in head heights
    mouth_curve: float = 1.0  # 1 is a smile, 0 straight, -1 a frown
    mouth_open: float = 0.0  # 0 is a closed line, 1 wide open
    mouth_shift: float = 0.0  # sideways, towards the character's left
    teeth: bool = False
    tongue: bool = False


NEUTRAL = Expression()

# Names are what the game asks for: HeroFace.show("Happy").
EXPRESSIONS: dict[str, Expression] = {
    "Happy": Expression(eye_height=(0.88, 0.88), brow_inner=(0.045, 0.045),
                        brow_outer=(0.03, 0.03), mouth_width=0.12, mouth_curve=1.4,
                        mouth_open=0.55, teeth=True, tongue=True),
    "Surprised": Expression(eye_size=1.18, brow_inner=(0.06, 0.06), brow_outer=(0.05, 0.05),
                            mouth_width=0.042, mouth_curve=0.0, mouth_open=0.85),
    "Puzzled": Expression(eye_height=(1.0, 0.8), brow_inner=(0.05, -0.002),
                          brow_outer=(0.045, 0.016), mouth_width=0.055, mouth_curve=-0.3,
                          mouth_shift=0.03),
    "Worried": Expression(eye_size=1.06, brow_inner=(0.06, 0.06), brow_outer=(-0.02, -0.02),
                          mouth_width=0.07, mouth_curve=-1.1, mouth_open=0.12),
    "Determined": Expression(eye_height=(0.82, 0.82), brow_inner=(-0.012, -0.012),
                             brow_outer=(0.03, 0.03), mouth_width=0.075, mouth_curve=0.5,
                             mouth_shift=0.02),
    "Oops": Expression(eye_size=1.12, brow_inner=(0.058, 0.058), brow_outer=(-0.012, -0.012),
                       mouth_width=0.105, mouth_curve=-0.5, mouth_open=0.32, teeth=True),
    "Blink": Expression(eye_height=(0.1, 0.1)),
}


class Face:
    """Builds the face for one head. `on_face(x, z, lift)` gives a point on the
    front of the head at an offset from its centre, in head heights."""

    def __init__(self, name: str, on_face: Callable[[float, float, float], tuple],
                 head_height: float, brow: str, eye_x: float, eye_z: float, brow_z: float,
                 mouth_z: float = -0.2605):
        self.name = name
        self.on_face = on_face
        self.hh = head_height
        self.brow = brow
        self.eye_x = eye_x
        self.eye_z = eye_z
        self.brow_z = brow_z
        self.mouth_z = mouth_z

    def build(self, look: Expression, name: str | None = None) -> bpy.types.Object:
        hh, on_face = self.hh, self.on_face
        parts = []
        for index, (side, sx) in enumerate((("L", 1), ("R", -1))):
            ex = sx * self.eye_x
            size, height = look.eye_size, look.eye_height[index]
            parts.append(core.ellipsoid(f"eye_{side}", "eye_dark", on_face(ex, self.eye_z, -0.006),
                                        (0.058 * size * hh, 0.03 * hh, 0.08 * size * height * hh),
                                        bone="Head", segments=16, rings=10))
            glint_lift = 0.012 if height > 0.4 else HIDDEN
            parts.append(core.ellipsoid(f"glint_{side}", "eye_white",
                                        on_face(ex + 0.018 * size,
                                                self.eye_z + 0.03 * size * height, glint_lift),
                                        (0.018 * hh, 0.012 * hh, 0.02 * hh), bone="Head",
                                        segments=10, rings=6))
            parts.append(core.capsule(f"brow_{side}", self.brow,
                                      on_face(ex - sx * 0.06,
                                              self.brow_z + look.brow_inner[index], 0.004),
                                      on_face(ex + sx * 0.06,
                                              self.brow_z + look.brow_outer[index], 0.004),
                                      0.015 * hh, bone="Head", segments=8))
        parts += self._mouth(look)
        return core.join(parts, name or self.name)

    def _mouth(self, look: Expression) -> list[bpy.types.Object]:
        on_face = self.on_face
        width, shift = look.mouth_width, look.mouth_shift
        sag = 0.031 * look.mouth_curve * width / 0.085
        thick = 0.011

        def taper(t: float) -> float:
            return math.sqrt(max(0.0, 1.0 - t * t))

        def middle(t: float) -> float:  # the line where the lips meet
            return self.mouth_z + sag * (t * t - 0.5)

        def above(t: float) -> float:
            return thick * (0.5 + 0.5 * taper(t)) + look.mouth_open * 0.012 * taper(t)

        def below(t: float) -> float:
            return thick * (0.5 + 0.5 * taper(t)) + look.mouth_open * OPEN_HEIGHT * taper(t)

        def bulge(t: float, v: float) -> float:
            # The rim is sunk into the head and the middle stands proud of it.
            return -0.004 + 0.012 * (1.0 - v * v) * (1.0 - t ** 4)

        columns, rows = 14, 6
        grid = []
        for i in range(columns + 1):
            t = -1.0 + 2.0 * i / columns
            column = []
            for j in range(rows + 1):
                v = -1.0 + 2.0 * j / rows
                z = middle(t) + (v * above(t) if v > 0 else v * below(t))
                column.append(on_face(shift + width * t, z, bulge(t, v)))
            grid.append(column)
        parts = [core.patch("mouth", "mouth", grid, bone="Head")]

        # Teeth: a strip along the top of the open mouth.
        grid = []
        for i in range(9):
            t = -0.78 + 1.56 * i / 8
            top = middle(t) + above(t) * 0.55
            depth = min(0.022, 0.6 * (above(0) + below(0))) * (0.4 + 0.6 * taper(t))
            column = []
            for j in range(3):
                z = top - depth * (1.0 - j / 2)
                offset = z - middle(t)
                v = offset / above(t) if offset > 0 else offset / below(t)
                lift = bulge(t, v) + 0.004 if look.teeth else HIDDEN
                column.append(on_face(shift + width * t, z, lift))
            grid.append(column)
        parts.append(core.patch("teeth", "eye_white", grid, bone="Head"))

        tongue_z = middle(0) - below(0) + 0.018
        parts.append(core.ellipsoid("tongue", "tongue",
                                    on_face(shift, tongue_z, 0.0 if look.tongue else HIDDEN),
                                    (0.034 * self.hh, 0.018 * self.hh, 0.016 * self.hh),
                                    bone="Head", segments=12, rings=8))
        return parts

    def build_with_expressions(self) -> bpy.types.Object:
        """The neutral face, with one shape key per entry in EXPRESSIONS."""
        face = self.build(NEUTRAL)
        face.shape_key_add(name="Basis")
        for key, look in EXPRESSIONS.items():
            other = self.build(look, name=f"{self.name}_{key}")
            if len(other.data.vertices) != len(face.data.vertices):
                raise RuntimeError(f"expression {key} has a different vertex count")
            shape = face.shape_key_add(name=key, from_mix=False)
            for vertex in other.data.vertices:
                shape.data[vertex.index].co = vertex.co
            mesh = other.data
            bpy.data.objects.remove(other)
            bpy.data.meshes.remove(mesh)
        return face
