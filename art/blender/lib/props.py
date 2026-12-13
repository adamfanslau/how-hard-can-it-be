"""Furniture and machines for tech workplaces, built from simple shapes.

Every builder takes a name and the position of the prop's base (centre of its
footprint, on the floor or on the wall) and returns one joined object. Props
face -Y, towards the open front of the room.

The room kit of the Environment gate. The puzzle parts, which the game moves
and recolours, are in parts.py.
"""

from __future__ import annotations

import math

from . import core
from .core import box, capsule, cylinder, ellipsoid, polyline, ring


def _at(origin, dx=0.0, dy=0.0, dz=0.0):
    return (origin[0] + dx, origin[1] + dy, origin[2] + dz)


def server_rack(name, origin, leds=("led_green",) * 8, width=0.62, depth=0.9, height=2.0):
    """Tall cabinet with eight blades. `leds` gives one status colour per blade,
    top to bottom; "led_off" is a dead blade."""
    front = -depth / 2
    parts = [
        box("body", "rack_dark|metal", _at(origin, dz=height / 2 + 0.03), (width, depth, height), 0.025),
        box("plinth", "vent_dark", _at(origin, dz=0.03), (width * 0.9, depth * 0.9, 0.06), 0.01),
        box("recess", "screen_dark", _at(origin, dy=front + 0.005, dz=height / 2 + 0.03),
            (width * 0.86, 0.02, height * 0.9), 0.008),
    ]
    blade_h = height * 0.9 / len(leds)
    for i, led in enumerate(leds):
        z = height * 0.95 + 0.03 - blade_h * (i + 0.5)
        parts.append(box(f"blade_{i}", "rack_blade", _at(origin, dy=front - 0.008, dz=z),
                         (width * 0.8, 0.02, blade_h * 0.78), 0.006))
        parts.append(box(f"vent_{i}", "vent_dark", _at(origin, dx=0.06, dy=front - 0.02, dz=z),
                         (width * 0.42, 0.006, blade_h * 0.3), 0.002))
        for j in range(3):
            colour = led if led == "led_off" or j < 2 else "led_amber"
            flag = "" if colour == "led_off" else "|emit"
            parts.append(ellipsoid(f"led_{i}_{j}", colour + flag,
                                   _at(origin, dx=-width * 0.33 + 0.045 * j, dy=front - 0.02, dz=z),
                                   (0.014, 0.008, 0.014), segments=8, rings=6))
    return core.join(parts, name, crisp=True)


def cooling_unit(name, origin, width=0.8, depth=0.8, height=1.3):
    """Chiller with a vent grille, a valve wheel and a pressure gauge."""
    front = -depth / 2
    parts = [
        box("body", "unit_white", _at(origin, dz=height / 2 + 0.04), (width, depth, height), 0.035),
        box("plinth", "vent_dark", _at(origin, dz=0.04), (width * 0.92, depth * 0.92, 0.08), 0.01),
        box("grille", "screen_dark", _at(origin, dy=front - 0.002, dz=height * 0.3),
            (width * 0.78, 0.02, height * 0.34), 0.008),
    ]
    for i in range(5):
        parts.append(box(f"slat_{i}", "vent_dark",
                         _at(origin, dy=front - 0.012, dz=height * 0.3 - 0.16 + 0.08 * i),
                         (width * 0.72, 0.016, 0.03), 0.005))
    # Valve wheel on a short stub.
    wheel = _at(origin, dx=-width * 0.2, dy=front - 0.09, dz=height * 0.72)
    parts.append(cylinder("stub", "vent_dark", _at(wheel, dy=0.09), 0.03, 0.09, axis="-Y"))
    parts.append(ring("wheel", "valve_red", wheel, 0.14, 0.14, 0.022))
    for k in range(3):
        a = math.radians(60 * k)
        dx, dz = 0.13 * math.cos(a), 0.13 * math.sin(a)
        parts.append(capsule(f"spoke_{k}", "valve_red", _at(wheel, dx=-dx, dz=-dz),
                             _at(wheel, dx=dx, dz=dz), 0.014, segments=8))
    parts.append(ellipsoid("hub", "lever_yellow", wheel, (0.035, 0.03, 0.035), segments=12, rings=8))
    # Gauge with the needle in the red.
    gauge = _at(origin, dx=width * 0.22, dy=front - 0.012, dz=height * 0.74)
    parts.append(cylinder("gauge_rim", "vent_dark", _at(gauge, dy=0.012), 0.11, 0.03, axis="-Y"))
    parts.append(cylinder("gauge_face", "badge_white", _at(gauge, dy=0.0), 0.092, 0.024, axis="-Y"))
    parts.append(capsule("needle", "valve_red", _at(gauge, dy=-0.03),
                         _at(gauge, dx=0.055, dy=-0.03, dz=0.045), 0.008, segments=6))
    return core.join(parts, name, crisp=True)


def pipe_run(name, colour, points, radius=0.045):
    """A pipe through the given points, with a collar at each bend."""
    parts = polyline("pipe", colour, points, radius, segments=12)
    for i, point in enumerate(points[1:-1]):
        parts.append(ellipsoid(f"collar_{i}", "vent_dark", point,
                               (radius * 1.35,) * 3, segments=12, rings=8))
    return core.join(parts, name)


def breaker_panel(name, origin, breakers=(True, True, False, True)):
    """Wall-mounted panel. `origin` is the centre of its back, on the wall."""
    parts = [
        box("case", "grey_light", _at(origin, dy=-0.06), (0.56, 0.12, 0.72), 0.02),
        box("inner", "screen_dark", _at(origin, dy=-0.125), (0.44, 0.012, 0.42), 0.006),
        box("label", "sticky_yellow", _at(origin, dy=-0.125, dz=0.28), (0.3, 0.008, 0.07), 0.004),
    ]
    for i, on in enumerate(breakers):
        x = -0.15 + 0.1 * i
        parts.append(box(f"slot_{i}", "vent_dark", _at(origin, dx=x, dy=-0.134), (0.06, 0.008, 0.3), 0.004))
        parts.append(box(f"switch_{i}", "led_green" if on else "led_red",
                         _at(origin, dx=x, dy=-0.15, dz=0.07 if on else -0.07),
                         (0.05, 0.03, 0.11), 0.008))
    # The big lever on the side.
    pivot = _at(origin, dx=0.31, dy=-0.07, dz=-0.1)
    parts.append(cylinder("pivot", "vent_dark", _at(pivot, dx=-0.03), 0.045, 0.06, axis="X"))
    tip = _at(pivot, dx=0.06, dy=-0.12, dz=0.3)
    parts.append(capsule("lever", "grey_mid|metal", pivot, tip, 0.022, segments=10))
    parts.append(ellipsoid("knob", "lever_yellow", tip, (0.055,) * 3, segments=14, rings=10))
    return core.join(parts, name, crisp=True)


def desk(name, origin, length=1.6, depth=0.72, height=0.74):
    """Desk running along Y, with the user's side at +X."""
    parts = [box("top", "wood_light", _at(origin, dz=height - 0.025), (depth, length, 0.05), 0.012)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            parts.append(box(f"leg_{sx}_{sy}", "badge_white",
                             _at(origin, dx=sx * (depth / 2 - 0.06), dy=sy * (length / 2 - 0.08),
                                 dz=(height - 0.05) / 2),
                             (0.05, 0.05, height - 0.05), 0.008))
    return core.join(parts, name, crisp=True)


def monitor(name, origin, sticky=True):
    """Monitor standing on `origin`, screen facing +X."""
    parts = [
        cylinder("base", "vent_dark", origin, 0.11, 0.015),
        box("neck", "vent_dark", _at(origin, dz=0.1), (0.03, 0.05, 0.2), 0.006),
        box("frame", "screen_dark", _at(origin, dx=0.02, dz=0.3), (0.035, 0.62, 0.38), 0.012),
        box("screen", "screen_blue|lit", _at(origin, dx=0.04, dz=0.3), (0.006, 0.56, 0.32), 0.002),
    ]
    for i, (width, colour) in enumerate(((0.3, "badge_white"), (0.4, "badge_white"),
                                         (0.22, "led_amber"), (0.34, "badge_white"))):
        parts.append(box(f"code_{i}", colour, _at(origin, dx=0.045, dy=0.2 - width / 2 - 0.04 * (i % 2),
                                                  dz=0.39 - 0.055 * i),
                         (0.004, width, 0.018), 0.001))
    if sticky:
        parts.append(box("sticky", "sticky_yellow", _at(origin, dx=0.046, dy=-0.2, dz=0.2),
                         (0.004, 0.13, 0.13), 0.001))
    return core.join(parts, name, crisp=True)


def desk_clutter(name, origin):
    """Keyboard and mug, laid out for a user sitting at +X of `origin`."""
    parts = [
        box("keyboard", "grey_light", _at(origin, dz=0.012), (0.15, 0.42, 0.024), 0.008),
        cylinder("mug", "tee_coral", _at(origin, dx=-0.05, dy=0.42), 0.042, 0.095, bevel=0.01),
        ring("mug_handle", "tee_coral", _at(origin, dx=-0.05, dy=0.475, dz=0.05), 0.028, 0.03, 0.009,
             plane="XZ", segments=16, tube_segments=6),
    ]
    return core.join(parts, name, crisp=True)


def office_chair(name, origin, colour="tee_teal"):
    """Swivel chair with its back towards +X."""
    parts = [
        cylinder("base", "vent_dark", origin, 0.26, 0.03, bevel=0.01),
        cylinder("post", "grey_mid|metal", _at(origin, dz=0.03), 0.03, 0.36),
        box("seat", colour, _at(origin, dz=0.44), (0.46, 0.46, 0.09), 0.035),
        box("back", colour, _at(origin, dx=0.22, dz=0.74), (0.08, 0.42, 0.46), 0.035),
        box("spine", "vent_dark", _at(origin, dx=0.25, dz=0.52), (0.03, 0.06, 0.22), 0.008),
    ]
    return core.join(parts, name)


def beanbag(name, origin, colour="tee_coral"):
    parts = [
        ellipsoid("bag", colour, _at(origin, dz=0.26), (0.5, 0.5, 0.3), segments=24, rings=14),
        ellipsoid("top", colour, _at(origin, dy=0.12, dz=0.46), (0.34, 0.3, 0.2), segments=20, rings=12),
    ]
    return core.join(parts, name)


def plant(name, origin):
    parts = [core.lathe("pot", "pot_white", [(0.0, 0.0), (0.0, 0.14), (0.3, 0.19), (0.3, 0.15),
                                             (0.27, 0.15), (0.27, 0.0)], segments=20,
                        transform=core.Matrix.Translation(origin))]
    for i in range(7):
        a = math.radians(360 * i / 7 + 12)
        lean = 0.2 + 0.05 * (i % 3)
        parts.append(ellipsoid(f"leaf_{i}", "plant_green" if i % 2 else "plant_dark",
                               _at(origin, dx=lean * math.cos(a), dy=lean * math.sin(a),
                                   dz=0.62 + 0.11 * (i % 3)),
                               (0.11, 0.11, 0.27), segments=12, rings=8))
    parts.append(ellipsoid("leaf_top", "plant_green", _at(origin, dz=0.98), (0.12, 0.12, 0.3),
                           segments=12, rings=8))
    return core.join(parts, name)


def whiteboard(name, origin, width=1.3, height=0.85):
    """Wall-mounted. `origin` is the centre of its back. Shows a small neural-net doodle."""
    parts = [
        box("frame", "grey_mid", _at(origin, dy=-0.02), (width + 0.06, 0.04, height + 0.06), 0.012),
        box("board", "badge_white", _at(origin, dy=-0.035), (width, 0.02, height), 0.004),
        box("tray", "grey_mid", _at(origin, dy=-0.07, dz=-height / 2 - 0.02), (width * 0.6, 0.07, 0.02), 0.006),
    ]
    surface = -0.05
    layers = [(-0.4, (0.22, 0.0, -0.22)), (-0.05, (0.3, 0.1, -0.1, -0.3)), (0.3, (0.12, -0.12))]
    nodes = [[_at(origin, dx=x, dy=surface, dz=z) for z in zs] for x, zs in layers]
    for left, right in zip(nodes, nodes[1:]):
        for a in left:
            for b in right:
                parts.append(capsule("edge", "marker_blue", a, b, 0.006, segments=6))
    for layer, colour in zip(nodes, ("marker_red", "marker_green", "marker_red")):
        for point in layer:
            parts.append(cylinder("node", colour, _at(point, dy=0.006), 0.04, 0.012, axis="-Y", segments=16))
    parts += polyline("arrow", "marker_red",
                      [_at(origin, dx=0.42, dy=surface, dz=0.0), _at(origin, dx=0.56, dy=surface, dz=0.0)],
                      0.008)
    parts += polyline("question", "marker_red",
                      [_at(origin, dx=0.52, dy=surface, dz=0.3), _at(origin, dx=0.57, dy=surface, dz=0.34),
                       _at(origin, dx=0.6, dy=surface, dz=0.28), _at(origin, dx=0.56, dy=surface, dz=0.22),
                       _at(origin, dx=0.56, dy=surface, dz=0.17)], 0.008)
    return core.join(parts, name, crisp=True)


def door(name, origin, colour="door_teal"):
    """Door in a frame on the back wall, with a card reader showing red."""
    parts = [
        box("frame", "skirting", _at(origin, dy=-0.02, dz=1.04), (1.08, 0.06, 2.08), 0.012),
        box("leaf", colour, _at(origin, dy=-0.04, dz=1.0), (0.9, 0.06, 2.0), 0.015),
        box("window", "glass_blue|gloss", _at(origin, dy=-0.072, dz=1.5), (0.44, 0.012, 0.5), 0.03),
        capsule("handle", "grey_mid|metal", _at(origin, dx=0.3, dy=-0.1, dz=0.98),
                _at(origin, dx=0.3, dy=-0.1, dz=1.12), 0.02, segments=10),
        box("reader", "screen_dark", _at(origin, dx=0.74, dy=-0.03, dz=1.05), (0.12, 0.05, 0.2), 0.012),
        ellipsoid("reader_led", "led_red|emit", _at(origin, dx=0.74, dy=-0.06, dz=1.11),
                  (0.018, 0.01, 0.018), segments=8, rings=6),
    ]
    return core.join(parts, name, crisp=True)


def cardboard_boxes(name, origin):
    parts = []
    for i, (dx, dy, dz, size) in enumerate(((0.0, 0.0, 0.0, (0.5, 0.42, 0.36)),
                                            (0.42, 0.14, 0.0, (0.36, 0.36, 0.3)),
                                            (0.05, 0.02, 0.36, (0.38, 0.34, 0.26)))):
        centre = _at(origin, dx=dx, dy=dy, dz=dz + size[2] / 2)
        parts.append(box(f"box_{i}", "cardboard", centre, size, 0.012))
        parts.append(box(f"tape_{i}", "cardboard_tape", _at(centre, dz=size[2] / 2),
                         (size[0] * 1.002, 0.06, 0.006), 0.002))
    return core.join(parts, name, crisp=True)


def pizza_box(name, origin):
    parts = [
        box("box", "cardboard", _at(origin, dz=0.022), (0.36, 0.36, 0.044), 0.008),
        cylinder("logo", "pipe_red", _at(origin, dz=0.044), 0.1, 0.004),
    ]
    return core.join(parts, name, crisp=True)


def window(name, origin, width=1.3, height=1.0):
    """Wall-mounted window with daylight behind it. `origin` is the centre of its back."""
    parts = [
        box("frame", "skirting", _at(origin, dy=-0.025), (width + 0.14, 0.05, height + 0.14), 0.015),
        box("pane", "glass_blue|lit", _at(origin, dy=-0.05), (width, 0.02, height), 0.004),
        box("mullion", "skirting", _at(origin, dy=-0.06), (0.05, 0.03, height), 0.006),
        box("sill", "skirting", _at(origin, dy=-0.07, dz=-height / 2 - 0.07), (width + 0.2, 0.14, 0.04), 0.01),
    ]
    return core.join(parts, name, crisp=True)


def shelf_unit(name, origin, width=1.7, depth=0.42, height=1.8):
    """Open metal shelving with binders and boxes, its back against the wall."""
    parts = [box("back", "grey_mid", _at(origin, dy=depth / 2 - 0.01, dz=height / 2), (width, 0.02, height), 0.006)]
    for sx in (-1, 1):
        parts.append(box("side", "grey_light", _at(origin, dx=sx * (width / 2 - 0.02), dz=height / 2),
                         (0.04, depth, height), 0.01))
    levels = [0.1, 0.55, 1.0, 1.45, height - 0.02]
    for z in levels:
        parts.append(box("board", "grey_light", _at(origin, dz=z), (width, depth, 0.04), 0.01))
    binders = ("binder_coral", "binder_teal", "binder_yellow", "badge_white", "binder_teal", "binder_coral")
    for i, colour in enumerate(binders):
        parts.append(box("binder", colour, _at(origin, dx=-width / 2 + 0.16 + 0.085 * i, dy=-0.03, dz=1.02 + 0.17),
                         (0.07, depth * 0.7, 0.32 - 0.03 * (i % 2)), 0.008))
    parts.append(box("carton", "cardboard", _at(origin, dx=width * 0.22, dy=-0.02, dz=1.02 + 0.13),
                     (0.42, depth * 0.78, 0.26), 0.012))
    parts.append(box("carton", "cardboard", _at(origin, dx=-width * 0.2, dy=-0.02, dz=0.57 + 0.15),
                     (0.5, depth * 0.8, 0.3), 0.012))
    parts.append(box("case", "vent_dark", _at(origin, dx=width * 0.2, dy=-0.02, dz=0.57 + 0.1),
                     (0.46, depth * 0.8, 0.2), 0.02))
    parts.append(box("drum", "pipe_blue", _at(origin, dx=-width * 0.22, dy=-0.02, dz=0.12 + 0.17),
                     (0.36, depth * 0.8, 0.34), 0.03))
    parts.append(box("carton", "cardboard", _at(origin, dx=width * 0.2, dy=-0.02, dz=0.12 + 0.14),
                     (0.52, depth * 0.8, 0.28), 0.012))
    parts.append(box("spool", "hazard_yellow", _at(origin, dx=0.0, dy=-0.02, dz=1.47 + 0.09),
                     (0.3, depth * 0.6, 0.18), 0.04))
    return core.join(parts, name, crisp=True)


def storage_unit(name, centre, size, label="SPARES"):
    """A squat storage cabinet you can stand on. `centre` is the middle of the
    whole block and `size` its width, depth and height; the top is flat."""
    w, d, h = size
    front = centre[1] - d / 2
    parts = [
        box("body", "platform_lilac", _at(centre, dz=-0.005), (w, d, h - 0.01), 0.03),
        box("top", "grey_light", _at(centre, dz=h / 2 - 0.012), (w - 0.06, d - 0.06, 0.024), 0.008),
        box("plinth", "vent_dark", _at(centre, dz=-h / 2 + 0.04), (w + 0.02, d + 0.02, 0.08), 0.01),
    ]
    for sx in (-1, 1):
        x = centre[0] + sx * w * 0.24
        parts.append(box("door", "platform_lilac_dark", (x, front - 0.004, centre[2] - 0.08), (w * 0.44, 0.02, h * 0.62), 0.012))
        parts.append(capsule("handle", "grey_light", (x - sx * w * 0.16, front - 0.03, centre[2] - 0.18),
                             (x - sx * w * 0.16, front - 0.03, centre[2] + 0.02), 0.018, segments=8))
    parts.append(core.text("label", "badge_white", label, (centre[0], front - 0.004, centre[2] + h * 0.36), 0.13, depth=0.02))
    return core.join(parts, name, crisp=True)


def wall_clock(name, origin):
    """Wall-mounted. `origin` is the centre of its back."""
    parts = [
        cylinder("rim", "screen_dark", origin, 0.19, 0.04, axis="-Y", bevel=0.01),
        cylinder("face", "badge_white", _at(origin, dy=-0.035), 0.165, 0.012, axis="-Y"),
        capsule("hour", "screen_dark", _at(origin, dy=-0.052), _at(origin, dx=0.06, dy=-0.052, dz=0.06), 0.012, segments=6),
        capsule("minute", "screen_dark", _at(origin, dy=-0.052), _at(origin, dx=-0.02, dy=-0.052, dz=0.125), 0.009, segments=6),
    ]
    return core.join(parts, name, crisp=True)


def exit_sign(name, origin):
    """Lit sign over a door. `origin` is the centre of its back."""
    parts = [
        box("plate", "mat_green|lit", _at(origin, dy=-0.03), (0.66, 0.06, 0.24), 0.02),
        core.text("word", "badge_white", "EXIT", _at(origin, dy=-0.062), 0.15, depth=0.016),
    ]
    return core.join(parts, name, crisp=True)


def extinguisher(name, origin):
    """Wall-mounted. `origin` is on the wall, at the height of its middle."""
    parts = [
        box("bracket", "grey_mid", _at(origin, dy=-0.015), (0.18, 0.03, 0.3), 0.008),
        cylinder("tank", "valve_red", _at(origin, dy=-0.11, dz=-0.22), 0.075, 0.4, bevel=0.03),
        cylinder("neck", "screen_dark", _at(origin, dy=-0.11, dz=0.18), 0.03, 0.07),
        box("lever", "screen_dark", _at(origin, dx=0.03, dy=-0.11, dz=0.27), (0.12, 0.03, 0.03), 0.008),
        box("label", "badge_white", _at(origin, dy=-0.186, dz=-0.02), (0.08, 0.008, 0.12), 0.003),
    ]
    return core.join(parts, name, crisp=True)


def waste_bin(name, origin):
    """Open bin with screwed-up paper in it and beside it."""
    parts = [core.lathe("bin", "vent_dark", [(0.0, 0.0), (0.0, 0.13), (0.36, 0.17), (0.36, 0.15), (0.03, 0.115),
                                             (0.03, 0.0)], segments=18, transform=core.Matrix.Translation(origin))]
    for dx, dy, dz in ((0.02, 0.0, 0.34), (-0.05, 0.04, 0.31), (0.27, -0.1, 0.045), (0.2, 0.16, 0.04)):
        parts.append(ellipsoid("paper", "badge_white", _at(origin, dx=dx, dy=dy, dz=dz), (0.055, 0.05, 0.045),
                               segments=8, rings=6))
    return core.join(parts, name)


def noticeboard(name, origin, width=1.2, height=0.8):
    """Cork board with notes. `origin` is the centre of its back."""
    parts = [
        box("frame", "wood_light", _at(origin, dy=-0.02), (width + 0.08, 0.04, height + 0.08), 0.012),
        box("cork", "cardboard", _at(origin, dy=-0.035), (width, 0.02, height), 0.004),
    ]
    notes = ((-0.36, 0.16, "sticky_yellow", 0.2), (-0.08, 0.2, "badge_white", 0.26), (0.3, 0.12, "tee_coral", 0.2),
             (-0.3, -0.18, "badge_white", 0.3), (0.1, -0.16, "sticky_yellow", 0.2), (0.38, -0.2, "wall_teal", 0.18))
    for i, (dx, dz, colour, side) in enumerate(notes):
        parts.append(box(f"note_{i}", colour, _at(origin, dx=dx, dy=-0.047, dz=dz), (side, 0.006, side * 1.05), 0.002))
        parts.append(ellipsoid(f"pin_{i}", "valve_red", _at(origin, dx=dx, dy=-0.055, dz=dz + side * 0.42),
                               (0.016, 0.012, 0.016), segments=8, rings=6))
    return core.join(parts, name, crisp=True)


def poster(name, origin, lines, colour="tee_coral", width=0.7, height=0.9, size=0.1):
    """Framed poster with a few short lines of lettering. `origin` is the
    centre of its back."""
    parts = [
        box("frame", "screen_dark", _at(origin, dy=-0.012), (width + 0.06, 0.024, height + 0.06), 0.008),
        box("sheet", colour, _at(origin, dy=-0.022), (width, 0.012, height), 0.003),
    ]
    step = size * 1.45
    top = (len(lines) - 1) * step / 2
    for i, line in enumerate(lines):
        parts.append(core.text(f"line_{i}", "badge_white", line, _at(origin, dy=-0.03, dz=top - i * step), size,
                               depth=0.008))
    return core.join(parts, name, crisp=True)
