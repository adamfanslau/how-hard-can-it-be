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
        box("body", "rack_dark|metal+brushed", _at(origin, dz=height / 2 + 0.03), (width, depth, height), 0.025),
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
    parts = [box("top", "wood_light|wood", _at(origin, dz=height - 0.025), (depth, length, 0.05), 0.012)]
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
        box("seat", f"{colour}|fabric", _at(origin, dz=0.44), (0.46, 0.46, 0.09), 0.035),
        box("back", f"{colour}|fabric", _at(origin, dx=0.22, dz=0.74), (0.08, 0.42, 0.46), 0.035),
        box("spine", "vent_dark", _at(origin, dx=0.25, dz=0.52), (0.03, 0.06, 0.22), 0.008),
    ]
    return core.join(parts, name)


def beanbag(name, origin, colour="tee_coral"):
    parts = [
        ellipsoid("bag", f"{colour}|fabric", _at(origin, dz=0.26), (0.5, 0.5, 0.3), segments=24, rings=14),
        ellipsoid("top", f"{colour}|fabric", _at(origin, dy=0.12, dz=0.46), (0.34, 0.3, 0.2), segments=20, rings=12),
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
        parts.append(box(f"box_{i}", "cardboard|cardboard", centre, size, 0.012))
        parts.append(box(f"tape_{i}", "cardboard_tape", _at(centre, dz=size[2] / 2),
                         (size[0] * 1.002, 0.06, 0.006), 0.002))
    return core.join(parts, name, crisp=True)


def pizza_box(name, origin):
    parts = [
        box("box", "cardboard|cardboard", _at(origin, dz=0.022), (0.36, 0.36, 0.044), 0.008),
        cylinder("logo", "pipe_red", _at(origin, dz=0.044), 0.1, 0.004),
    ]
    return core.join(parts, name, crisp=True)


def window(name, origin, width=1.3, height=1.0, glass="glass_blue|lit"):
    """Wall-mounted window. `origin` is the centre of its back. Indoors it has
    daylight behind it; seen from the street, give it a darker `glass`."""
    parts = [
        box("frame", "skirting", _at(origin, dy=-0.025), (width + 0.14, 0.05, height + 0.14), 0.015),
        box("pane", glass, _at(origin, dy=-0.05), (width, 0.02, height), 0.004),
        box("mullion", "skirting", _at(origin, dy=-0.06), (0.05, 0.03, height), 0.006),
        box("sill", "skirting", _at(origin, dy=-0.07, dz=-height / 2 - 0.07), (width + 0.2, 0.14, 0.04), 0.01),
    ]
    return core.join(parts, name, crisp=True)


def shelf_unit(name, origin, width=1.7, depth=0.42, height=1.8):
    """Open metal shelving with binders and boxes, its back against the wall."""
    parts = [box("back", "grey_mid|brushed", _at(origin, dy=depth / 2 - 0.01, dz=height / 2), (width, 0.02, height), 0.006)]
    for sx in (-1, 1):
        parts.append(box("side", "grey_light|brushed", _at(origin, dx=sx * (width / 2 - 0.02), dz=height / 2),
                         (0.04, depth, height), 0.01))
    levels = [0.1, 0.55, 1.0, 1.45, height - 0.02]
    for z in levels:
        parts.append(box("board", "grey_light", _at(origin, dz=z), (width, depth, 0.04), 0.01))
    binders = ("binder_coral", "binder_teal", "binder_yellow", "badge_white", "binder_teal", "binder_coral")
    for i, colour in enumerate(binders):
        parts.append(box("binder", colour, _at(origin, dx=-width / 2 + 0.16 + 0.085 * i, dy=-0.03, dz=1.02 + 0.17),
                         (0.07, depth * 0.7, 0.32 - 0.03 * (i % 2)), 0.008))
    parts.append(box("carton", "cardboard|cardboard", _at(origin, dx=width * 0.22, dy=-0.02, dz=1.02 + 0.13),
                     (0.42, depth * 0.78, 0.26), 0.012))
    parts.append(box("carton", "cardboard|cardboard", _at(origin, dx=-width * 0.2, dy=-0.02, dz=0.57 + 0.15),
                     (0.5, depth * 0.8, 0.3), 0.012))
    parts.append(box("case", "vent_dark", _at(origin, dx=width * 0.2, dy=-0.02, dz=0.57 + 0.1),
                     (0.46, depth * 0.8, 0.2), 0.02))
    parts.append(box("drum", "pipe_blue", _at(origin, dx=-width * 0.22, dy=-0.02, dz=0.12 + 0.17),
                     (0.36, depth * 0.8, 0.34), 0.03))
    parts.append(box("carton", "cardboard|cardboard", _at(origin, dx=width * 0.2, dy=-0.02, dz=0.12 + 0.14),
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
        box("frame", "wood_light|wood", _at(origin, dy=-0.02), (width + 0.08, 0.04, height + 0.08), 0.012),
        box("cork", "cardboard|cardboard", _at(origin, dy=-0.035), (width, 0.02, height), 0.004),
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


# ------------------------------------------------------------------ the lab


def lab_bench(name, origin, length=2.4, depth=0.7, height=0.9, colour="platform_lilac"):
    """Cupboards under a steel worktop, running along Y with the user at +X."""
    front = depth / 2
    parts = [
        box("body", "unit_white", _at(origin, dz=height / 2 - 0.02), (depth - 0.04, length, height - 0.06), 0.015),
        box("top", "grey_light", _at(origin, dz=height - 0.025), (depth, length + 0.04, 0.05), 0.012),
        box("kick", "vent_dark", _at(origin, dx=0.02, dz=0.04), (depth - 0.1, length - 0.04, 0.08), 0.006),
    ]
    doors = max(2, round(length / 0.6))
    each = length / doors
    for i in range(doors):
        y = -length / 2 + each * (i + 0.5)
        parts.append(box(f"door_{i}", colour, _at(origin, dx=front - 0.012, dy=y, dz=height / 2 - 0.02),
                         (0.02, each - 0.05, height - 0.3), 0.01))
        parts.append(capsule(f"handle_{i}", "grey_mid", _at(origin, dx=front + 0.012, dy=y - 0.1, dz=height - 0.26),
                             _at(origin, dx=front + 0.012, dy=y + 0.1, dz=height - 0.26), 0.012, segments=6))
    return core.join(parts, name, crisp=True)


def _flask(tag, at, liquid, scale=1.0):
    """A conical flask with something bright in it."""
    k = scale
    glass = core.lathe(f"{tag}_glass", "glass_blue|gloss",
                       [(0.0, 0.0), (0.0, 0.085 * k), (0.02 * k, 0.09 * k), (0.15 * k, 0.03 * k), (0.23 * k, 0.03 * k),
                        (0.235 * k, 0.038 * k), (0.235 * k, 0.0)], segments=14, transform=core.Matrix.Translation(at))
    drink = core.lathe(f"{tag}_liquid", liquid,
                       [(0.004, 0.0), (0.004, 0.091 * k), (0.022 * k, 0.096 * k), (0.085 * k, 0.066 * k), (0.085 * k, 0.0)],
                       segments=14, transform=core.Matrix.Translation(at))
    return [glass, drink]


def glassware(name, origin):
    """Three flasks and a rack of test tubes, for a worktop."""
    parts = _flask("a", _at(origin, dy=-0.3), "tee_coral")
    parts += _flask("b", _at(origin, dx=0.07, dy=-0.08), "led_green", 0.8)
    parts += _flask("c", _at(origin, dx=-0.06, dy=0.1), "pipe_blue", 1.15)
    parts.append(box("rack", "wood_light|wood", _at(origin, dy=0.4, dz=0.05), (0.09, 0.3, 0.1), 0.01))
    for i, colour in enumerate(("tee_yellow", "tee_coral", "hoodie_lilac", "led_green")):
        parts.append(cylinder(f"tube_{i}", colour, _at(origin, dy=0.295 + 0.07 * i, dz=0.03), 0.017, 0.15, segments=10,
                              bevel=0.008))
    return core.join(parts, name)


def coating_drum(name, origin):
    """The pill-coating drum: a tilted drum on a cabinet, pills in a tray."""
    parts = [
        box("cabinet", "unit_white", _at(origin, dz=0.36), (0.9, 0.8, 0.72), 0.03),
        box("plinth", "vent_dark", _at(origin, dz=0.04), (0.84, 0.74, 0.08), 0.01),
        box("panel", "screen_dark", _at(origin, dx=-0.2, dy=-0.405, dz=0.44), (0.34, 0.02, 0.2), 0.008),
        ellipsoid("lamp", "led_amber|emit", _at(origin, dx=-0.29, dy=-0.42, dz=0.48), (0.03, 0.014, 0.03), segments=10,
                  rings=6),
        box("dial", "grey_light", _at(origin, dx=-0.14, dy=-0.42, dz=0.44), (0.14, 0.012, 0.1), 0.006),
        box("tray", "grey_light", _at(origin, dx=0.24, dy=-0.5, dz=0.5), (0.3, 0.22, 0.03), 0.01),
    ]
    tilt = core.place(_at(origin, dy=0.06, dz=0.74), rotation=(math.radians(52), 0, 0))
    parts.append(core.lathe("drum", "tee_coral", [(0.0, 0.0), (0.0, 0.2), (0.1, 0.36), (0.42, 0.36), (0.55, 0.24),
                                                  (0.55, 0.2), (0.43, 0.31), (0.12, 0.31), (0.04, 0.0)],
                            segments=20, transform=tilt))
    parts.append(core.lathe("mouth", "screen_dark", [(0.44, 0.0), (0.44, 0.29), (0.45, 0.29), (0.45, 0.0)], segments=20,
                            transform=tilt))
    for i, (dx, dy, colour) in enumerate(((0.16, -0.52, "tee_yellow"), (0.24, -0.47, "tee_coral"),
                                          (0.3, -0.54, "hoodie_lilac"), (0.22, -0.56, "badge_white"),
                                          (0.33, -0.46, "led_green"))):
        parts.append(ellipsoid(f"pill_{i}", colour, _at(origin, dx=dx, dy=dy, dz=0.53), (0.03, 0.02, 0.016), segments=10,
                               rings=6))
    return core.join(parts, name)


def wall_cabinet(name, origin, width=1.2, height=0.7, depth=0.3):
    """Glass-fronted cupboard with bottles. `origin` is the centre of its back."""
    parts = [
        box("carcass", "unit_white", _at(origin, dy=-depth / 2), (width, depth, height), 0.015),
        box("inside", "grey_light", _at(origin, dy=-depth - 0.002), (width - 0.1, 0.01, height - 0.1), 0.004),
        box("shelf", "unit_white", _at(origin, dy=-depth - 0.008), (width - 0.1, 0.012, 0.03), 0.004),
        box("mullion", "unit_white", _at(origin, dy=-depth - 0.01), (0.04, 0.014, height - 0.1), 0.004),
    ]
    bottles = ((-0.44, "tee_coral"), (-0.3, "pipe_blue"), (-0.16, "tee_yellow"), (0.14, "led_green"),
               (0.28, "hoodie_lilac"), (0.42, "tee_coral"))
    for i, (dx, colour) in enumerate(bottles):
        for row, dz in enumerate((0.03, -height / 2 + 0.07)):
            tall = 0.2 - 0.03 * ((i + row) % 3)
            parts.append(box(f"bottle_{i}_{row}", colour if (i + row) % 2 else "badge_white",
                             _at(origin, dx=dx * width / 1.2, dy=-depth - 0.012, dz=dz + tall / 2),
                             (0.09, 0.012, tall), 0.006))
    return core.join(parts, name, crisp=True)


def gauge(name, origin, needle=40.0, label=""):
    """Wall dial. `origin` is the centre of its back; `needle` is degrees from
    straight up, positive clockwise as you look at it."""
    parts = [
        cylinder("rim", "screen_dark", origin, 0.2, 0.05, axis="-Y", bevel=0.012),
        cylinder("face", "badge_white", _at(origin, dy=-0.045), 0.17, 0.012, axis="-Y"),
    ]
    for i, colour in enumerate(("led_green", "led_green", "led_amber", "led_red")):
        a = math.radians(-60 + 40 * i)
        parts.append(ellipsoid(f"mark_{i}", colour, _at(origin, dx=0.125 * math.sin(a), dy=-0.058, dz=0.125 * math.cos(a)),
                               (0.03, 0.006, 0.03), segments=10, rings=6))
    a = math.radians(needle)
    parts.append(capsule("needle", "valve_red", _at(origin, dy=-0.064),
                         _at(origin, dx=0.11 * math.sin(a), dy=-0.064, dz=0.11 * math.cos(a)), 0.012, segments=6))
    parts.append(ellipsoid("hub", "screen_dark", _at(origin, dy=-0.066), (0.025, 0.012, 0.025), segments=10, rings=6))
    if label:
        parts.append(core.text("label", "screen_dark", label, _at(origin, dy=-0.01, dz=-0.3), 0.09, depth=0.012))
    return core.join(parts, name, crisp=True)


def air_shower(name, origin, width=1.5, height=1.5):
    """A wall panel of air nozzles. `origin` is the centre of its back."""
    parts = [
        box("panel", "grey_light", _at(origin, dy=-0.03), (width, 0.06, height), 0.02),
        box("lamp_plate", "screen_dark", _at(origin, dy=-0.065, dz=height / 2 - 0.12), (0.5, 0.02, 0.12), 0.008),
        ellipsoid("lamp", "led_green|emit", _at(origin, dx=-0.15, dy=-0.078, dz=height / 2 - 0.12), (0.035, 0.012, 0.035),
                  segments=10, rings=6),
        ellipsoid("lamp_off", "led_off", _at(origin, dx=0.15, dy=-0.078, dz=height / 2 - 0.12), (0.035, 0.012, 0.035),
                  segments=10, rings=6),
    ]
    for col in range(3):
        for row in range(3):
            at = _at(origin, dx=(col - 1) * width * 0.3, dy=-0.06, dz=height / 2 - 0.42 - row * (height - 0.62) / 2)
            parts.append(cylinder(f"nozzle_{col}_{row}", "vent_dark", at, 0.085, 0.07, axis="-Y", segments=16, bevel=0.015))
            parts.append(cylinder(f"hole_{col}_{row}", "screen_dark", _at(at, dy=-0.066), 0.05, 0.008, axis="-Y",
                                  segments=16))
    return core.join(parts, name, crisp=True)


def coat_hooks(name, origin, coats=("badge_white", "badge_white", "shirt_sky")):
    """A rail of hooks with lab coats on them. `origin` is on the wall, at the rail."""
    width = 0.5 * len(coats) + 0.2
    parts = [box("rail", "wood_light|wood", _at(origin, dy=-0.015), (width, 0.03, 0.1), 0.01)]
    for i, colour in enumerate(coats):
        x = (i - (len(coats) - 1) / 2) * 0.5
        parts.append(capsule(f"hook_{i}", "grey_mid", _at(origin, dx=x, dy=-0.03), _at(origin, dx=x, dy=-0.1, dz=0.02),
                             0.012, segments=6))
        parts.append(core.rounded_box(f"coat_{i}", colour, _at(origin, dx=x, dy=-0.1, dz=-0.44), (0.36, 0.1, 0.84),
                                      0.04, segments=2, taper_top=0.75))
        for sx in (-1, 1):
            parts.append(capsule(f"sleeve_{i}_{sx}", colour, _at(origin, dx=x + sx * 0.14, dy=-0.1, dz=-0.1),
                                 _at(origin, dx=x + sx * 0.2, dy=-0.1, dz=-0.55), 0.05, segments=8))
        parts.append(box(f"pocket_{i}", "grey_light", _at(origin, dx=x + 0.07, dy=-0.152, dz=-0.6), (0.1, 0.006, 0.1),
                         0.003))
    return core.join(parts, name)


def pedal_bin(name, origin, colour="tee_yellow", overflowing=False):
    """A lidded bin; one that is `overflowing` has its lid up and paper on top."""
    parts = [
        cylinder("body", colour, origin, 0.17, 0.46, segments=18, bevel=0.03),
        cylinder("foot", "vent_dark", origin, 0.175, 0.04, segments=18),
        box("pedal", "vent_dark", _at(origin, dy=-0.19, dz=0.02), (0.1, 0.08, 0.02), 0.006),
    ]
    if overflowing:
        parts.append(cylinder("lid", "grey_light", _at(origin, dy=0.2, dz=0.44), 0.17, 0.03, axis="-Y", segments=18,
                              bevel=0.01))
        for dx, dy, dz in ((0.0, 0.0, 0.48), (0.07, -0.04, 0.51), (-0.06, 0.03, 0.53), (0.01, 0.02, 0.57),
                           (0.24, -0.16, 0.045), (-0.2, -0.22, 0.04)):
            parts.append(ellipsoid("paper", "badge_white", _at(origin, dx=dx, dy=dy, dz=dz), (0.06, 0.055, 0.048),
                                   segments=8, rings=6))
    else:
        parts.append(cylinder("lid", "grey_light", _at(origin, dz=0.46), 0.175, 0.03, segments=18, bevel=0.01))
    return core.join(parts, name)


def step_bench(name, centre, size, colour="shirt_mint"):
    """A solid bench you sit on to swap shoes, with a row of cubbyholes.
    `centre` is the middle of the block; it runs along Y and opens to -X."""
    w, d, h = size
    parts = [
        box("body", colour + "_dark", _at(centre, dz=-0.02), (w, d, h - 0.04), 0.02),
        box("seat", colour, _at(centre, dz=h / 2 - 0.02), (w + 0.03, d + 0.03, 0.04), 0.012),
    ]
    holes = 3
    for i in range(holes):
        y = (i - (holes - 1) / 2) * d / holes
        parts.append(box(f"hole_{i}", "screen_dark", _at(centre, dx=-w / 2 + 0.004, dy=y, dz=-0.04),
                         (0.02, d / holes - 0.08, h * 0.5), 0.008))
        parts.append(box(f"shoe_{i}", ("shoe_white", "tee_coral", "shoe_white")[i],
                         _at(centre, dx=-w / 2 - 0.004, dy=y, dz=-0.04 - h * 0.16), (0.02, 0.2, 0.09), 0.008))
    return core.join(parts, name, crisp=True)


# --------------------------------------------------------- mission control


def console(name, origin, length=2.6, depth=0.8, height=0.74):
    """A mission-control desk running along Y, the user at +X: a row of small
    screens at the back, buttons on the top, and one big red button."""
    back = -depth / 2
    parts = [
        box("body", "night_blue", _at(origin, dz=height / 2), (depth, length, height), 0.03),
        box("top", "grey_light", _at(origin, dx=0.03, dz=height + 0.01), (depth, length + 0.04, 0.04), 0.012),
        box("riser", "night_blue", _at(origin, dx=back + 0.12, dz=height + 0.25), (0.2, length, 0.46), 0.03),
        box("kick", "vent_dark", _at(origin, dx=0.04, dz=0.04), (depth - 0.1, length - 0.06, 0.08), 0.006),
    ]
    screens = max(2, round(length / 0.85))
    each = length / screens
    for i in range(screens):
        y = -length / 2 + each * (i + 0.5)
        parts.append(box(f"screen_{i}", "screen_blue|lit", _at(origin, dx=back + 0.226, dy=y, dz=height + 0.26),
                         (0.012, each - 0.14, 0.32), 0.004))
        points = [_at(origin, dx=back + 0.236, dy=y - each * 0.3 + each * 0.1 * k,
                      dz=height + 0.26 + 0.09 * math.sin(k * 1.3 + i)) for k in range(7)]
        parts += polyline(f"trace_{i}", "badge_white", points, 0.008, segments=6)
        for k, colour in enumerate(("led_green", "led_amber", "tee_coral", "badge_white", "led_green")):
            parts.append(box(f"key_{i}_{k}", colour, _at(origin, dx=-0.02 + 0.09 * (k % 2), dy=y - 0.2 + 0.1 * k,
                                                         dz=height + 0.04), (0.06, 0.06, 0.03), 0.01))
    parts.append(cylinder("launch_base", "hazard_yellow", _at(origin, dx=0.24, dy=length / 2 - 0.3, dz=height + 0.03),
                          0.1, 0.03, segments=16, bevel=0.008))
    parts.append(cylinder("launch", "valve_red", _at(origin, dx=0.24, dy=length / 2 - 0.3, dz=height + 0.05), 0.07, 0.06,
                          segments=16, bevel=0.025))
    return core.join(parts, name, crisp=True)


def wall_screen(name, origin, width=3.2, height=1.6):
    """The big screen of a control room: a map, and an orbit drawn across it.
    `origin` is the centre of its back."""
    parts = [
        box("frame", "screen_dark", _at(origin, dy=-0.03), (width + 0.12, 0.06, height + 0.12), 0.02),
        box("screen", "night_blue|lit", _at(origin, dy=-0.064), (width, 0.01, height), 0.004),
    ]
    lands = ((-0.34, 0.14, 0.2, 0.2), (-0.27, -0.2, 0.1, 0.2), (0.02, 0.16, 0.13, 0.14), (0.05, -0.12, 0.11, 0.2),
             (0.25, 0.14, 0.2, 0.18), (0.34, -0.24, 0.1, 0.08))
    for i, (dx, dz, rx, rz) in enumerate(lands):
        parts.append(ellipsoid(f"land_{i}", "door_teal", _at(origin, dx=dx * width, dy=-0.068, dz=dz * height),
                               (rx * width / 2, 0.006, rz * height / 2), segments=12, rings=6))
    orbit = [_at(origin, dx=-width * 0.46 + width * 0.92 * k / 16, dy=-0.078,
                 dz=height * 0.3 * math.sin(k / 16 * math.tau)) for k in range(17)]
    parts += polyline("orbit", "led_amber|emit", orbit, 0.016, segments=6)
    parts.append(ellipsoid("craft", "badge_white", orbit[11], (0.05, 0.02, 0.05), segments=10, rings=6))
    parts.append(ellipsoid("home", "tee_coral|emit", _at(origin, dx=-0.3 * width, dy=-0.078, dz=0.1 * height),
                           (0.04, 0.016, 0.04), segments=10, rings=6))
    return core.join(parts, name, crisp=True)


def rocket_model(name, origin, height=1.7):
    """A display model of a rocket on a stand."""
    k = height / 1.7
    body = [(0.0, 0.0), (0.0, 0.16), (0.05, 0.2), (0.95, 0.2), (1.02, 0.19)]
    nose = [(1.02, 0.19), (1.2, 0.15), (1.36, 0.08), (1.44, 0.0)]
    lift = core.Matrix.Translation(_at(origin, dz=0.24 * k))
    scale = core.Matrix.Scale(k, 4)
    parts = [
        cylinder("stand", "vent_dark", origin, 0.3 * k, 0.06 * k, segments=18, bevel=0.015),
        cylinder("post", "grey_mid", _at(origin, dz=0.06 * k), 0.05 * k, 0.2 * k, segments=10),
        core.lathe("body", "badge_white", body + [(1.02, 0.0)], segments=18, transform=lift @ scale),
        core.lathe("nose", "tee_coral", nose + [(1.02, 0.0)], segments=18, transform=lift @ scale),
        core.lathe("band", "tee_coral", [(0.62, 0.0), (0.62, 0.205), (0.72, 0.205), (0.72, 0.0)], segments=18,
                   transform=lift @ scale),
        cylinder("nozzle", "vent_dark", _at(origin, dz=0.14 * k), 0.12 * k, 0.12 * k, segments=14),
        ellipsoid("window", "screen_blue|lit", _at(origin, dy=-0.19 * k, dz=(0.24 + 0.86) * k),
                  (0.07 * k, 0.03 * k, 0.07 * k), segments=12, rings=8),
    ]
    for i in range(3):
        a = math.radians(90 + 120 * i)
        fin = box(f"fin_{i}", "tee_coral", (0.27 * k, 0, 0.2 * k), (0.2 * k, 0.03 * k, 0.36 * k), 0.012)
        fin.data.transform(core.Matrix.Translation(_at(origin, dz=0.24 * k)) @ core.Matrix.Rotation(a, 4, "Z"))
        parts.append(fin)
    return core.join(parts, name)


def clock_row(name, origin, labels=("EARTH", "MOON", "LUNCH"), gap=0.9):
    """Wall clocks side by side, each with a label under it. `origin` is the
    centre of the middle clock's back."""
    hands = ((0.06, 0.06, -0.02, 0.125), (-0.07, 0.04, 0.09, -0.09), (0.0, 0.085, 0.0, 0.125))
    parts = []
    for i, label in enumerate(labels):
        at = _at(origin, dx=(i - (len(labels) - 1) / 2) * gap)
        hx, hz, mx, mz = hands[i % len(hands)]
        parts += [
            cylinder(f"rim_{i}", "screen_dark", at, 0.19, 0.04, axis="-Y", bevel=0.01),
            cylinder(f"face_{i}", "badge_white", _at(at, dy=-0.035), 0.165, 0.012, axis="-Y"),
            capsule(f"hour_{i}", "screen_dark", _at(at, dy=-0.052), _at(at, dx=hx, dy=-0.052, dz=hz), 0.012, segments=6),
            capsule(f"minute_{i}", "screen_dark", _at(at, dy=-0.052), _at(at, dx=mx, dy=-0.052, dz=mz), 0.009,
                    segments=6),
            core.text(f"label_{i}", "screen_dark", label, _at(at, dy=-0.012, dz=-0.32), 0.12, depth=0.016),
        ]
    return core.join(parts, name, crisp=True)


def railing(name, start, end, height=1.0, colour="hazard_yellow"):
    """A handrail from `start` to `end` (two points on the floor it stands on)."""
    (x0, y0, z0), (x1, y1, _) = start, end
    length = math.hypot(x1 - x0, y1 - y0)
    posts = max(2, round(length / 0.9) + 1)
    parts = []
    for i in range(posts):
        t = i / (posts - 1)
        parts.append(cylinder(f"post_{i}", colour, (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, z0), 0.03, height,
                              segments=10))
    for level in (height, height * 0.55):
        parts += polyline(f"rail_{level}", colour, [(x0, y0, z0 + level), (x1, y1, z0 + level)], 0.03, segments=10)
    return core.join(parts, name)


def vending_machine(name, origin, colour="tee_coral"):
    """Snack machine, its back to the wall."""
    w, d, h = 0.95, 0.8, 1.9
    front = -d / 2
    parts = [
        box("body", colour, _at(origin, dz=h / 2 + 0.02), (w, d, h), 0.035),
        box("plinth", "vent_dark", _at(origin, dz=0.03), (w * 0.94, d * 0.94, 0.06), 0.01),
        box("window", "screen_dark", _at(origin, dx=-0.13, dy=front - 0.004, dz=1.18), (0.58, 0.02, 1.2), 0.012),
        box("tray", "screen_dark", _at(origin, dx=-0.13, dy=front - 0.004, dz=0.3), (0.58, 0.02, 0.2), 0.012),
        box("flap", "grey_mid", _at(origin, dx=-0.13, dy=front - 0.016, dz=0.3), (0.5, 0.012, 0.13), 0.006),
        box("keypad", "grey_light", _at(origin, dx=0.31, dy=front - 0.006, dz=1.3), (0.2, 0.02, 0.32), 0.01),
        box("slot", "screen_dark", _at(origin, dx=0.31, dy=front - 0.018, dz=1.02), (0.12, 0.01, 0.03), 0.004),
    ]
    snacks = ("tee_yellow", "led_green", "pipe_blue", "badge_white", "hoodie_lilac", "tee_yellow", "badge_white",
              "led_green", "pipe_blue", "tee_yellow", "hoodie_lilac", "badge_white")
    for i, snack in enumerate(snacks):
        col, row = i % 3, i // 3
        parts.append(box(f"snack_{i}", snack, _at(origin, dx=-0.31 + 0.18 * col, dy=front - 0.016, dz=1.62 - 0.27 * row),
                         (0.12, 0.012, 0.17), 0.012))
        parts.append(box(f"shelf_{i}", "grey_mid", _at(origin, dx=-0.31 + 0.18 * col, dy=front - 0.016,
                                                       dz=1.52 - 0.27 * row), (0.16, 0.012, 0.02), 0.004))
    return core.join(parts, name, crisp=True)


# ---------------------------------------------------------------- outdoors


def tree(name, origin, height=3.4):
    """Street tree: a trunk and a few round clumps of leaves."""
    k = height / 3.4
    parts = [cylinder("trunk", "belt_brown", origin, 0.13 * k, 1.7 * k, segments=10)]
    clumps = ((0.0, 0.0, 2.5, 0.95), (0.55, 0.1, 2.15, 0.62), (-0.5, -0.15, 2.2, 0.66), (0.1, -0.3, 3.0, 0.6),
              (-0.15, 0.35, 2.9, 0.55))
    for i, (dx, dy, dz, r) in enumerate(clumps):
        parts.append(ellipsoid(f"leaves_{i}", "plant_green" if i % 2 == 0 else "plant_dark",
                               _at(origin, dx=dx * k, dy=dy * k, dz=dz * k), (r * k, r * k, r * 0.9 * k), segments=14,
                               rings=10))
    return core.join(parts, name)


def bench(name, origin, length=1.6):
    """Park bench facing -Y."""
    parts = []
    for i in range(3):
        parts.append(box(f"seat_{i}", "wood_light|wood", _at(origin, dy=-0.16 + 0.16 * i, dz=0.45), (length, 0.13, 0.04), 0.012))
    for i in range(2):
        parts.append(box(f"back_{i}", "wood_light|wood", _at(origin, dy=0.22, dz=0.62 + 0.17 * i), (length, 0.04, 0.13), 0.012))
    for sx in (-1, 1):
        x = sx * (length / 2 - 0.15)
        parts.append(box(f"leg_{sx}", "vent_dark", _at(origin, dx=x, dy=0.0, dz=0.22), (0.06, 0.44, 0.44), 0.012))
        parts.append(box(f"upright_{sx}", "vent_dark", _at(origin, dx=x, dy=0.24, dz=0.6), (0.06, 0.05, 0.5), 0.012))
    return core.join(parts, name, crisp=True)


def lamp_post(name, origin, height=3.8):
    parts = [
        cylinder("foot", "vent_dark", origin, 0.14, 0.3, segments=12, bevel=0.03),
        cylinder("pole", "vent_dark", origin, 0.055, height, segments=10),
    ]
    parts += polyline("arm", "vent_dark", [_at(origin, dz=height - 0.05), _at(origin, dy=-0.7, dz=height + 0.1)], 0.045,
                      segments=8)
    parts.append(ellipsoid("lamp", "led_amber|lit", _at(origin, dy=-0.78, dz=height - 0.02), (0.2, 0.26, 0.12),
                           segments=12, rings=8))
    return core.join(parts, name)


def bike_rack(name, origin, hoops=3):
    """Hoops to lock a bike to, in a row along X, with one bike left there."""
    parts = []
    for i in range(hoops):
        x = (i - (hoops - 1) / 2) * 0.8
        parts += polyline(f"hoop_{i}", "grey_mid", [_at(origin, dx=x, dy=-0.35), _at(origin, dx=x, dy=-0.35, dz=0.75),
                                                    _at(origin, dx=x, dy=0.35, dz=0.75), _at(origin, dx=x, dy=0.35)],
                          0.03, segments=8)
    # The bike leans on the first hoop, pointing along Y.
    x = -(hoops - 1) / 2 * 0.8 + 0.12
    wheel = 0.33
    turn = core.Matrix.Translation(_at(origin, dx=x)) @ core.Matrix.Rotation(math.radians(90), 4, "Z")
    bike = [ring(f"wheel_{i}", "tyre", (sx * 0.5, 0, wheel), wheel, wheel, 0.03, segments=20, tube_segments=6)
            for i, sx in enumerate((-1, 1))]
    frame = [(-0.5, 0, wheel), (-0.1, 0, wheel), (0.32, 0, 0.82), (-0.22, 0, 0.8), (-0.5, 0, wheel)]
    bike += polyline("frame", "tee_coral", frame, 0.022, segments=6)
    bike += polyline("seat_tube", "tee_coral", [(-0.1, 0, wheel), (-0.26, 0, 0.9)], 0.022, segments=6)
    bike += polyline("fork", "tee_coral", [(0.5, 0, wheel), (0.3, 0, 0.98)], 0.022, segments=6)
    bike += polyline("bars", "vent_dark", [(0.3, -0.22, 0.98), (0.3, 0.22, 0.98)], 0.02, segments=6)
    bike.append(box("saddle", "vent_dark", (-0.27, 0, 0.93), (0.24, 0.1, 0.05), 0.02))
    for obj in bike:
        obj.data.transform(turn)
    return core.join(parts + bike, name)


def sandwich_board(name, origin, lines, colour="hazard_yellow"):
    """A pavement sign facing -Y."""
    parts = [
        box("board", colour, _at(origin, dy=-0.03, dz=0.62), (0.8, 0.05, 1.0), 0.02),
        box("back", "vent_dark", _at(origin, dy=0.2, dz=0.56), (0.76, 0.04, 1.0), 0.02),
    ]
    for sx in (-1, 1):
        parts.append(box(f"foot_{sx}", "vent_dark", _at(origin, dx=sx * 0.33, dy=0.09, dz=0.06), (0.06, 0.4, 0.06), 0.012))
    step = 0.19
    top = 0.62 + (len(lines) - 1) * step / 2
    for i, line in enumerate(lines):
        parts.append(core.text(f"line_{i}", "screen_dark", line, _at(origin, dy=-0.06, dz=top - i * step), 0.13,
                               depth=0.012))
    return core.join(parts, name, crisp=True)


def van(name, origin, colour="hazard_yellow", lettering="THE AGENCY"):
    """A small van parked along X, its near side facing -Y and its nose at +X."""
    length, width, height = 3.9, 1.75, 1.75
    side = -width / 2
    parts = [
        box("body", colour, _at(origin, dx=-0.45, dz=0.38 + height / 2), (length - 0.9, width, height), 0.12),
        box("cab", colour, _at(origin, dx=1.3, dz=0.38 + 0.56), (1.3, width - 0.02, 1.12), 0.12),
        box("screen", "screen_dark", _at(origin, dx=1.12, dz=1.68), (0.5, width - 0.2, 0.62), 0.06),
        box("stripe", "screen_dark", _at(origin, dx=-0.45, dy=side - 0.004, dz=0.74), (length - 1.0, 0.02, 0.14), 0.006),
        box("door_line", "screen_dark", _at(origin, dx=0.62, dy=side - 0.004, dz=1.25), (0.02, 0.02, 1.4), 0.004),
        box("handle", "grey_light", _at(origin, dx=0.48, dy=side - 0.012, dz=1.2), (0.14, 0.02, 0.04), 0.008),
        box("bumper_front", "vent_dark", _at(origin, dx=1.95, dz=0.5), (0.12, width - 0.1, 0.2), 0.04),
        box("bumper_back", "vent_dark", _at(origin, dx=-1.98, dz=0.5), (0.1, width - 0.1, 0.2), 0.04),
        core.text("name", "screen_dark", lettering, _at(origin, dx=-0.6, dy=side - 0.012, dz=1.5), 0.34, depth=0.02),
    ]
    for sy in (-1, 1):
        parts.append(box(f"window_{sy}", "screen_dark", _at(origin, dx=1.22, dy=sy * (width / 2 - 0.004), dz=1.36),
                         (0.62, 0.03, 0.36), 0.03))
        parts.append(ellipsoid(f"light_{sy}", "led_amber|lit", _at(origin, dx=1.94, dy=sy * 0.55, dz=0.86),
                               (0.04, 0.13, 0.1), segments=10, rings=6))
        for sx in (-1.25, 1.2):
            at = _at(origin, dx=sx, dy=sy * (width / 2 - 0.02) - (0.2 if sy > 0 else 0.0), dz=0.36)
            parts.append(cylinder(f"wheel_{sx}_{sy}", "tyre", at, 0.36, 0.2, axis="Y", segments=18, bevel=0.05))
            hub = _at(origin, dx=sx, dy=sy * (width / 2 + 0.01) - (0.03 if sy > 0 else 0.0), dz=0.36)
            parts.append(cylinder(f"hub_{sx}_{sy}", "grey_light", hub, 0.16, 0.03, axis="Y" if sy > 0 else "-Y",
                                  segments=12))
    return core.join(parts, name)


def water_cooler(name, origin):
    """An office water cooler, 0.3 m square and 1.3 m tall: a white stand
    with two taps and a blue bottle upside down on top."""
    parts = [
        box("stand", "unit_white", _at(origin, dz=0.46), (0.3, 0.3, 0.88), 0.03),
        box("plinth", "vent_dark", _at(origin, dz=0.03), (0.28, 0.28, 0.06), 0.008),
        box("recess", "vent_dark", _at(origin, dy=-0.146, dz=0.62), (0.22, 0.012, 0.2), 0.006),
        box("tray", "grey_light", _at(origin, dy=-0.17, dz=0.51), (0.2, 0.06, 0.02), 0.006),
        box("collar", "grey_light", _at(origin, dz=0.915), (0.22, 0.22, 0.03), 0.01),
        core.lathe("bottle", "pipe_blue|gloss",
                   [(0.0, 0.0), (0.0, 0.05), (0.05, 0.055), (0.1, 0.12), (0.34, 0.125), (0.37, 0.1), (0.37, 0.0)],
                   segments=18, transform=core.Matrix.Translation(_at(origin, dz=0.93))),
        core.ring("rib", "shirt_sky", _at(origin, dz=1.14), 0.127, 0.127, 0.008, plane="XY", segments=20),
    ]
    for side, colour in ((-1, "pipe_blue"), (1, "valve_red")):
        parts.append(box("tap", colour, _at(origin, dx=side * 0.05, dy=-0.165, dz=0.68), (0.035, 0.04, 0.05), 0.008))
    # A stack of paper cups on the side.
    parts.append(cylinder("cups", "badge_white", _at(origin, dx=0.165, dy=-0.06, dz=0.52), 0.03, 0.2, segments=10,
                          bevel=0.006))
    return core.join(parts, name, crisp=True)


def side_table(name, centre, size, card=""):
    """A small square table. `centre` is the middle of the whole block and
    `size` its width, depth and height; the top is flat. `card` is lettering
    for a folded card standing at its back corner, one line for each word."""
    w, d, h = size
    top = centre[2] + h / 2
    parts = [box("top", "wood_light|wood", (centre[0], centre[1], top - 0.025), (w, d, 0.05), 0.012)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            parts.append(box("leg", "badge_white", (centre[0] + sx * (w / 2 - 0.06), centre[1] + sy * (d / 2 - 0.06),
                                                    centre[2] - 0.025), (0.05, 0.05, h - 0.05), 0.008))
    parts.append(box("shelf", "wood_light|wood", (centre[0], centre[1], centre[2] - h * 0.2), (w - 0.1, d - 0.1, 0.03), 0.008))
    if card:
        at = (centre[0] + w / 2 - 0.2, centre[1] + d / 2 - 0.07, top)
        parts.append(box("card", "sticky_yellow", (at[0], at[1], at[2] + 0.085), (0.34, 0.02, 0.17), 0.004))
        lines = card.split()
        for i, line in enumerate(lines):
            z = at[2] + 0.085 + 0.055 * ((len(lines) - 1) / 2 - i)
            parts.append(core.text("word", "screen_dark", line, (at[0], at[1] - 0.012, z), 0.05, depth=0.008))
    return core.join(parts, name, crisp=True)


def parts_box(name, origin, label="GEARS", label_turn=0.0):
    """An open cardboard box lying on its side, as if tipped out, 0.5 m wide.
    Its open end faces -Y. The lettering on top is read from the open end, or
    from `label_turn` degrees round from it."""
    w, d, h = 0.5, 0.42, 0.36
    parts = [
        box("bottom", "cardboard|cardboard", _at(origin, dz=0.012), (w, d, 0.024), 0.006),
        box("top", "cardboard|cardboard", _at(origin, dz=h - 0.012), (w, d, 0.024), 0.006),
        box("back", "cardboard|cardboard", _at(origin, dy=d / 2 - 0.012, dz=h / 2), (w, 0.024, h), 0.006),
        box("flap", "cardboard_tape", _at(origin, dy=-d / 2 - 0.1, dz=0.008), (w - 0.04, 0.2, 0.012), 0.004),
        box("tape", "cardboard_tape", _at(origin, dz=h + 0.001), (0.07, d, 0.004), 0.001),
    ]
    for sx in (-1, 1):
        parts.append(box("side", "cardboard|cardboard", _at(origin, dx=sx * (w / 2 - 0.012), dz=h / 2), (0.024, d, h), 0.006))
    # The lettering lies on the top, to be read from the front.
    word = core.text("label", "screen_dark", label, (0, 0, 0), 0.1, depth=0.008)
    word.data.transform(core.Matrix.Translation(_at(origin, dz=h + 0.004))
                        @ core.Matrix.Rotation(math.radians(label_turn), 4, "Z")
                        @ core.Matrix.Rotation(-math.pi / 2, 4, "X"))
    parts.append(word)
    return core.join(parts, name, crisp=True)


def coat_stand(name, origin):
    """A coat stand, 1.7 m tall, with a coat and a hat left on it."""
    parts = [
        cylinder("foot", "vent_dark", origin, 0.2, 0.04, segments=16, bevel=0.012),
        cylinder("pole", "wood_light|wood", origin, 0.025, 1.7, segments=10),
        ellipsoid("knob", "wood_light|wood", _at(origin, dz=1.7), (0.045, 0.045, 0.045), segments=10, rings=6),
    ]
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        parts.append(capsule(f"hook_{i}", "wood_light|wood", _at(origin, dz=1.5),
                             _at(origin, dx=0.14 * math.cos(a), dy=0.14 * math.sin(a), dz=1.6), 0.014, segments=6))
    # The coat hangs on the side towards the room, the hat on the hook behind.
    parts.append(box("coat", "jeans_dark|fabric", _at(origin, dx=-0.09, dy=-0.1, dz=1.12), (0.28, 0.12, 0.8), 0.05))
    parts.append(box("collar", "jeans_blue|fabric", _at(origin, dx=-0.09, dy=-0.1, dz=1.52), (0.2, 0.13, 0.08), 0.03))
    parts.append(cylinder("hat_brim", "hair_brown|fabric", _at(origin, dx=0.11, dy=0.11, dz=1.6), 0.13, 0.016,
                          segments=14))
    parts.append(cylinder("hat", "hair_brown|fabric", _at(origin, dx=0.11, dy=0.11, dz=1.6), 0.08, 0.09, segments=14,
                          bevel=0.02))
    return core.join(parts, name, crisp=True)


def shutter(name, origin, width=2.4, height=2.3):
    """A roller shutter in a wall, shut: where deliveries come in. `origin`
    is the middle of its foot, against the wall."""
    parts = [
        box("frame", "vent_dark", _at(origin, dy=-0.02, dz=height / 2), (width + 0.2, 0.04, height + 0.1), 0.01),
        box("housing", "grey_mid", _at(origin, dy=-0.09, dz=height + 0.1), (width + 0.24, 0.18, 0.24), 0.03),
        box("foot", "hazard_yellow", _at(origin, dy=-0.05, dz=0.05), (width, 0.05, 0.1), 0.01),
    ]
    slats = int(height / 0.14)
    for i in range(slats):
        parts.append(box("slat", "grey_light|brushed", _at(origin, dy=-0.045, dz=0.17 + i * (height - 0.14) / slats),
                         (width, 0.04, (height - 0.14) / slats - 0.015), 0.012))
    parts.append(box("handle", "vent_dark", _at(origin, dy=-0.075, dz=0.32), (0.3, 0.03, 0.04), 0.01))
    return core.join(parts, name, crisp=True)


def floor_bay(name, centre, size, label="", colour="hazard_yellow"):
    """A bay painted on the floor: a rectangle of line, with a word inside
    it, read from the front. Nothing to trip over."""
    (x, y), (w, d) = centre, size
    line = 0.07
    parts = [
        box("near", colour, (x, y - d / 2, 0.004), (w + line, line, 0.006), 0.001),
        box("far", colour, (x, y + d / 2, 0.004), (w + line, line, 0.006), 0.001),
        box("left", colour, (x - w / 2, y, 0.004), (line, d, 0.006), 0.001),
        box("right", colour, (x + w / 2, y, 0.004), (line, d, 0.006), 0.001),
    ]
    if label:
        word = core.text("label", colour, label, (0, 0, 0), 0.16, depth=0.006)
        word.data.transform(core.Matrix.Translation((x, y - d / 2 - 0.2, 0.004)) @ core.Matrix.Rotation(-math.pi / 2, 4, "X"))
        parts.append(word)
    return core.join(parts, name)

