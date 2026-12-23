"""The puzzle parts: everything in a room that the hero uses or that reacts.

One builder per part, each matching a script in game/mechanics/. A part is
built standing on the origin and facing -Y (which is +Z, towards the camera,
in the game). The pieces that move or change colour are separate objects with
fixed names; the game finds them by name, so do not rename them:

    lever     base, handle, knob          button   base, cap
    fuse_box  body, lamp                  pedal    frame, pad, feet
    door      frame, panel, lamp          lift     body, edge
    rack      body, light_0 .. light_3    fuse, crate, exit_mat: one object
    rack      body, light_0 .. light_3, spin (the roof fan; turns while the machine runs)
    dish      body, light_0 .. light_3, spin (turns while the machine runs)

The sizes are the default sizes of the parts in the game. Change both together.
"""

from __future__ import annotations

import math

from . import core, props
from .core import box, capsule, cylinder, ellipsoid

DARK = "rack_dark"
METAL = "grey_light"


def fuse():
    """A fat glass fuse, 0.36 m tall, standing on its base."""
    parts = [
        cylinder("cap_low", METAL, (0, 0, 0), 0.115, 0.075, bevel=0.015),
        cylinder("glass", "hazard_yellow|gloss", (0, 0, 0.07), 0.088, 0.22),
        cylinder("cap_high", METAL, (0, 0, 0.285), 0.115, 0.075, bevel=0.015),
        box("label", "badge_white", (0, -0.086, 0.18), (0.09, 0.012, 0.12), 0.004),
    ]
    parts += core.polyline("bolt", "screen_dark", [(0.012, -0.094, 0.225), (-0.014, -0.094, 0.178),
                                                   (0.014, -0.094, 0.182), (-0.012, -0.094, 0.135)], 0.007)
    core.join(parts, "fuse", crisp=True)


def fuse_box():
    """Wall cabinet with a slot for one fuse. The fuse stands at (0, -0.2, 0.54)."""
    parts = [
        box("case", METAL, (0, 0, 0.75), (0.7, 0.24, 0.9), 0.03),
        box("recess", "screen_dark", (0, -0.113, 0.72), (0.4, 0.03, 0.56), 0.012),
        box("shelf", "grey_mid", (0, -0.17, 0.515), (0.3, 0.16, 0.05), 0.012),
        box("clip", "grey_mid", (0, -0.14, 0.955), (0.26, 0.09, 0.04), 0.01),
        box("sticker", "hazard_yellow", (-0.25, -0.122, 1.08), (0.13, 0.008, 0.13), 0.004),
        box("door", "grey_mid", (0.365, -0.27, 0.75), (0.03, 0.4, 0.84), 0.01),
        cylinder("conduit", "vent_dark", (0.22, 0.04, 0.0), 0.035, 0.32),
        cylinder("lamp_ring", "vent_dark", (0, -0.1, 1.1), 0.085, 0.03, axis="-Y"),
    ]
    parts += core.polyline("bolt", "screen_dark", [(-0.235, -0.128, 1.115), (-0.262, -0.128, 1.078),
                                                   (-0.238, -0.128, 1.082), (-0.265, -0.128, 1.045)], 0.008)
    core.join(parts, "body", crisp=True)
    core.join([ellipsoid("lamp", "led_red", (0, -0.13, 1.1), (0.062, 0.04, 0.062), segments=16, rings=10)], "lamp")


def lever():
    """Pedestal with a big handle. The handle turns about (0, -0.14, 0.8)."""
    parts = [
        box("foot", "vent_dark", (0, 0, 0.03), (0.46, 0.32, 0.06), 0.015),
        box("column", DARK, (0, 0, 0.5), (0.36, 0.22, 1.0), 0.03),
        box("band", "hazard_yellow", (0, 0, 0.36), (0.37, 0.23, 0.07), 0.01),
        box("plate", METAL, (0, -0.108, 0.8), (0.26, 0.02, 0.36), 0.01),
        box("slot", "screen_dark", (0, -0.117, 0.8), (0.07, 0.012, 0.28), 0.006),
        cylinder("axle", "vent_dark", (-0.07, -0.14, 0.8), 0.045, 0.14, axis="X"),
    ]
    core.join(parts, "base", crisp=True)
    core.join([capsule("rod", METAL, (0, -0.14, 0.8), (0, -0.14, 1.2), 0.03, segments=12)], "handle")
    core.join([ellipsoid("knob", "led_red", (0, -0.14, 1.24), (0.088, 0.088, 0.088), segments=18, rings=12)],
              "knob")


def button():
    """Pedestal with a fat button on top. The cap dips when pressed."""
    parts = [
        box("foot", "vent_dark", (0, 0, 0.03), (0.5, 0.5, 0.06), 0.015),
        core.rounded_box("column", DARK, (0, 0, 0.35), (0.4, 0.4, 0.7), 0.035, taper_top=0.9),
        box("band", "hazard_yellow", (0, 0, 0.22), (0.41, 0.41, 0.06), 0.01),
        cylinder("collar", METAL, (0, 0, 0.69), 0.17, 0.045, bevel=0.012),
    ]
    core.join(parts, "base", crisp=True)
    core.join([cylinder("cap", "hazard_yellow", (0, 0, 0.72), 0.125, 0.08, bevel=0.03)], "cap")


def pedal(size=1.0):
    """Floor plate. The pad sinks while something heavy stands on it."""
    rim = size + 0.16
    parts = [box("frame", DARK, (0, 0, 0.01), (rim, rim, 0.02), 0.006)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            parts.append(box("corner", "hazard_yellow", (sx * (rim / 2 - 0.07), sy * (rim / 2 - 0.07), 0.012),
                             (0.14, 0.14, 0.022), 0.006))
    core.join(parts, "frame", crisp=True)
    core.join([box("pad", "led_red", (0, 0, 0.035), (size, size, 0.05), 0.014)], "pad", crisp=True)
    feet = []
    for sx in (-1, 1):
        feet.append(ellipsoid("sole", "badge_white", (sx * 0.15, 0.03, 0.058), (0.085, 0.16, 0.006),
                              segments=16, rings=6))
        feet.append(ellipsoid("heel", "badge_white", (sx * 0.15, -0.2, 0.058), (0.065, 0.07, 0.006),
                              segments=14, rings=6))
    core.join(feet, "feet")


def crate(size=(0.8, 0.6, 0.8)):
    """A wooden crate to push and stand on. `size` is width, height, depth."""
    w, h, d = size
    rail = 0.07
    parts = [box("body", "wood_light|wood", (0, 0, h / 2), (w - 0.04, d - 0.04, h - 0.04), 0.01)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            parts.append(box("post", "crate_rail|wood", (sx * (w - rail) / 2, sy * (d - rail) / 2, h / 2),
                             (rail, rail, h), 0.012))
    for z in (rail / 2, h - rail / 2):
        for sy in (-1, 1):
            parts.append(box("rail_x", "crate_rail|wood", (0, sy * (d - rail) / 2, z), (w, rail, rail), 0.012))
        for sx in (-1, 1):
            parts.append(box("rail_y", "crate_rail|wood", (sx * (w - rail) / 2, 0, z), (rail, d, rail), 0.012))
    for sy in (-1, 1):
        parts.append(box("slat", "crate_rail|wood", (0, sy * (d / 2 - 0.012), h / 2), (w - 0.1, 0.024, 0.09), 0.008))
    for sx in (-1, 1):
        parts.append(box("slat", "crate_rail|wood", (sx * (w / 2 - 0.012), 0, h / 2), (0.024, d - 0.1, 0.09), 0.008))
    core.join(parts, "crate", crisp=True)


def door(size=(1.2, 2.0, 0.16)):
    """Sliding door in its frame. The panel sinks into the floor to open."""
    w, h, t = size
    panel = [
        box("leaf", "door_teal", (0, 0, h / 2), (w, t, h), 0.02),
        box("window", "glass_blue|gloss", (0, 0, h * 0.72), (w * 0.42, t + 0.02, h * 0.24), 0.03),
        box("stripe", "hazard_yellow", (0, 0, 0.16), (w * 0.998, t + 0.012, 0.12), 0.006),
        box("groove", "hoodie_teal_dark", (0, 0, h * 0.45), (w * 0.998, t + 0.008, 0.03), 0.004),
    ]
    core.join(panel, "panel", crisp=True)
    post = 0.12
    frame = [
        box("lintel", METAL, (0, 0, h + 0.07), (w + post * 2 + 0.04, 0.3, 0.14), 0.02),
        box("sign", "screen_dark", (0, 0, h + 0.07), (0.5, 0.32, 0.1), 0.01),
    ]
    for sx in (-1, 1):
        frame.append(box("post", METAL, (sx * (w / 2 + post / 2 + 0.01), 0, (h + 0.02) / 2),
                         (post, 0.3, h + 0.02), 0.02))
    core.join(frame, "frame", crisp=True)
    core.join([box("lamp", "led_red", (0, 0, h + 0.2), (0.34, 0.2, 0.14), 0.05)], "lamp")


def lift(size=(2.0, 2.0), depth=2.0):
    """Goods lift: a column whose top is the platform, flush with the floor
    when down. The origin is the middle of its top."""
    w, d = size
    parts = [
        box("column", DARK, (0, 0, -depth / 2 - 0.03), (w - 0.08, d - 0.08, depth - 0.06), 0.02),
        box("deck", METAL, (0, 0, -0.03), (w, d, 0.06), 0.012),
        box("tread", "grey_mid", (0, 0, 0.003), (w - 0.5, d - 0.5, 0.012), 0.004),
    ]
    for i in range(-2, 3):
        parts.append(box("rib", METAL, (i * (w - 0.7) / 5, 0, 0.012), (0.06, d - 0.62, 0.012), 0.004))
    core.join(parts, "body", crisp=True)
    edge = []
    for sy in (-1, 1):
        edge.append(box("edge_x", "led_off", (0, sy * (d / 2 - 0.08), 0.006), (w - 0.04, 0.12, 0.014), 0.005))
    for sx in (-1, 1):
        edge.append(box("edge_y", "led_off", (sx * (w / 2 - 0.08), 0, 0.006), (0.12, d - 0.28, 0.014), 0.005))
    core.join(edge, "edge")


def rack(size=(2.4, 2.0, 0.8), lights=4):
    """The machine of shift 1: three server racks with a status panel. One
    light per input; the game hides the ones it does not need."""
    w, h, d = size
    each = w / 3
    blanks = ("led_off",) * 8
    cabinets = [props.server_rack(f"rack_{i}", ((i - 1) * each, 0, 0), leds=blanks,
                                  width=each - 0.03, depth=d - 0.04, height=h - 0.06) for i in range(3)]
    front = -d / 2
    panel_x = -w * 0.34 + 0.3 * (lights - 1) / 2
    cabinets.append(box("panel", "screen_dark", (panel_x, front - 0.035, 1.61), (0.3 * lights + 0.12, 0.05, 0.32), 0.02))
    cabinets.append(box("panel_rim", METAL, (panel_x, front - 0.02, 1.61), (0.3 * lights + 0.18, 0.04, 0.38), 0.02))
    top = h - 0.06
    cabinets.append(cylinder("fan_well", "vent_dark", (0, 0, top - 0.01), 0.31, 0.05, segments=24, bevel=0.012))
    core.join(cabinets, "body", crisp=True)
    for i in range(lights):
        core.join([box("light", "led_off", (-w * 0.34 + 0.3 * i, front - 0.068, 1.61), (0.17, 0.05, 0.17), 0.012)],
                  f"light_{i}")
    # The cooling fan on the roof, on the model's own vertical axis so the game can turn it.
    core.join([
        box("blade_x", "grey_light", (0, 0, top + 0.075), (0.54, 0.1, 0.022), 0.008),
        box("blade_y", "grey_light", (0, 0, top + 0.075), (0.1, 0.54, 0.022), 0.008),
        cylinder("hub", "hazard_yellow", (0, 0, top + 0.04), 0.075, 0.07, segments=16, bevel=0.015),
    ], "spin")


def dish(size=(2.4, 2.0, 0.8), lights=4):
    """The machine of shift 3: a control cabinet with a status panel and, on a
    mast high above it, the dish. The dish and its mast are one piece, `spin`,
    standing on the model's own vertical axis so the game can turn it."""
    w, _, d = size
    front = -d / 2
    tall = 1.0
    panel_x = -w * 0.34 + 0.3 * (lights - 1) / 2
    cabinet = [
        box("cabinet", "unit_white", (0, 0, tall / 2 + 0.03), (w, d - 0.04, tall), 0.035),
        box("plinth", "vent_dark", (0, 0, 0.04), (w * 0.96, d * 0.9, 0.08), 0.01),
        box("panel", "screen_dark", (panel_x, front - 0.015, 0.72), (0.3 * lights + 0.12, 0.05, 0.32), 0.02),
        box("screen_rim", "screen_dark", (w * 0.27, front - 0.012, 0.66), (0.78, 0.04, 0.46), 0.02),
        box("screen", "screen_blue|lit", (w * 0.27, front - 0.034, 0.66), (0.68, 0.01, 0.36), 0.004),
        box("grille", "vent_dark", (0, front - 0.004, 0.25), (w * 0.8, 0.02, 0.16), 0.008),
        cylinder("collar", "grey_mid", (0, 0, tall + 0.03), 0.2, 0.1, segments=18, bevel=0.02),
    ]
    wave = [(w * 0.27 - 0.28 + 0.07 * i, front - 0.042, 0.66 + 0.1 * math.sin(i * 1.1)) for i in range(9)]
    cabinet += core.polyline("wave", "badge_white", wave, 0.012, segments=6)
    core.join(cabinet, "body", crisp=True)
    for i in range(lights):
        core.join([box("light", "led_off", (-w * 0.34 + 0.3 * i, front - 0.048, 0.72), (0.17, 0.05, 0.17), 0.012)],
                  f"light_{i}")

    hub = 3.3
    turning = [
        cylinder("mast", "grey_light", (0, 0, tall + 0.1), 0.075, hub - tall - 0.1, segments=14),
        ellipsoid("joint", "vent_dark", (0, 0, hub), (0.17, 0.17, 0.17), segments=14, rings=10),
    ]
    tilt = core.place((0, 0, hub), rotation=(math.radians(38), 0, 0))
    turning.append(core.lathe("bowl", "badge_white", [(0.06, 0.0), (0.08, 0.25), (0.14, 0.5), (0.25, 0.75), (0.4, 0.95),
                                                      (0.43, 0.95), (0.29, 0.75), (0.18, 0.5), (0.12, 0.25),
                                                      (0.1, 0.0)], segments=28, transform=tilt))
    turning.append(core.lathe("rim", "tee_coral", [(0.39, 0.93), (0.39, 0.99), (0.45, 0.99), (0.45, 0.93)], segments=28,
                              transform=tilt))
    focus = (0.0, 0.0, 0.95)
    struts = []
    for i in range(3):
        a = math.radians(90 + 120 * i)
        struts += core.polyline(f"strut_{i}", "grey_mid", [(0.7 * math.cos(a), 0.7 * math.sin(a), 0.24), focus], 0.016,
                                segments=6)
    struts.append(cylinder("horn", "tee_coral", (0, 0, 0.86), 0.07, 0.16, segments=12, bevel=0.02))
    for obj in struts:
        obj.data.transform(tilt)
    core.join(turning + struts, "spin")


def exit_mat(size=(1.6, 2.0)):
    """The way out: a green mat with a white tick."""
    w, d = size
    parts = [
        box("mat", "mat_green", (0, 0, 0.011), (w, d, 0.022), 0.008),
        box("inset", "led_green", (0, 0, 0.014), (w - 0.24, d - 0.24, 0.022), 0.006),
    ]
    parts += core.polyline("tick", "badge_white", [(-0.3, -0.02, 0.026), (-0.08, -0.26, 0.026), (0.34, 0.3, 0.026)],
                           0.045)
    core.join(parts, "exit_mat")


BUILDERS = {"fuse": fuse, "fuse_box": fuse_box, "lever": lever, "button": button, "pedal": pedal,
            "crate": crate, "door": door, "lift": lift, "rack": rack, "dish": dish, "exit_mat": exit_mat}


def build(name: str) -> None:
    """Called by the one-line scripts in art/blender/props/."""
    args = core.parse_args()
    core.reset_scene()
    BUILDERS[name]()
    core.export_glb(args.out, apply_modifiers=True)
