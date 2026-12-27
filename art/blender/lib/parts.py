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
    dish      body, light_0 .. light_3, spin (the mast; turns while the machine runs),
              head (the bowl, which the game tips about the top of the mast)

    belt_mid  frame (one metre of rails)  belt_end  frame (the plate at an end)
    belt_post body, lamp, arrow (turns to point the way the belt runs)
    valve     base, wheel (turns about its own axle), arrow (turns on top, and is the valve's lamp)
    plug      body (takes its cable's colour), prongs
    outlet    body, lamp                  reel     body, drum (the cable's colour), lamp
    gear_small, gear_medium, gear_large: one object each, lying flat, tooth 0 towards +X
    gear_board body                       peg      one object
    gear_drive body, lamp                 gear_goal body, arrow (clockwise, seen from the front), lamp
    gear_board_21: the board at 2.1 m wide, for where the usual 3.2 m does not fit
    fan       body, spin (the blades, about the axle that points to the front), needle (its
              dial's hand, drawn straight up), lamp
    balance   body, lamp_left, lamp_right, sign (the two bars of an equals sign),
              stroke (the bar that strikes it through)
    mug: one object
    rig       body, light_0 .. light_3, spin (the roof fan), as the rack
    parcel, standee: one object each, the size of a crate (the game shows them as crates)
    eye       body, screen (the game writes on it and changes its colour), pupil (the lens beside it)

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
    mast high above it, the dish. The mast is `spin`, standing on the model's
    own vertical axis so the game can turn it, and the bowl is `head`, which
    the game tips about the top of the mast (3.3 m up: `Machine.HUB`)."""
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
    mast = [
        cylinder("mast", "grey_light", (0, 0, tall + 0.1), 0.075, hub - tall - 0.1, segments=14),
        ellipsoid("joint", "vent_dark", (0, 0, hub), (0.17, 0.17, 0.17), segments=14, rings=10),
    ]
    tilt = core.place((0, 0, hub), rotation=(math.radians(38), 0, 0))
    bowl = [core.lathe("bowl", "badge_white", [(0.06, 0.0), (0.08, 0.25), (0.14, 0.5), (0.25, 0.75), (0.4, 0.95),
                                                      (0.43, 0.95), (0.29, 0.75), (0.18, 0.5), (0.12, 0.25),
                                                      (0.1, 0.0)], segments=28, transform=tilt),
            core.lathe("rim", "tee_coral", [(0.39, 0.93), (0.39, 0.99), (0.45, 0.99), (0.45, 0.93)], segments=28,
                       transform=tilt)]
    focus = (0.0, 0.0, 0.95)
    struts = []
    for i in range(3):
        a = math.radians(90 + 120 * i)
        struts += core.polyline(f"strut_{i}", "grey_mid", [(0.7 * math.cos(a), 0.7 * math.sin(a), 0.24), focus], 0.016,
                                segments=6)
    struts.append(cylinder("horn", "tee_coral", (0, 0, 0.86), 0.07, 0.16, segments=12, bevel=0.02))
    for obj in struts:
        obj.data.transform(tilt)
    core.join(mast, "spin")
    core.join(bowl + struts, "head")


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


# ------------------------------------------------------------------ the belt

BELT_WIDTH = 1.0


def belt_mid():
    """One metre of a floor conveyor's rails. The belt itself is drawn by the
    game, because it moves. It runs along X."""
    parts = [box("bed", DARK, (0, 0, 0.008), (1.0, BELT_WIDTH + 0.04, 0.016), 0.004)]
    for sy in (-1, 1):
        y = sy * (BELT_WIDTH / 2 + 0.05)
        parts.append(box("rail", METAL, (0, y, 0.035), (1.0, 0.07, 0.07), 0.012))
        parts.append(box("stripe", "hazard_yellow", (0, y, 0.071), (0.5, 0.072, 0.006), 0.002))
        for i in range(4):
            parts.append(cylinder("roller", "vent_dark", (-0.375 + 0.25 * i, y + sy * 0.03, 0.035), 0.022, 0.012,
                                  axis="Y" if sy > 0 else "-Y", segments=10))
    core.join(parts, "frame", crisp=True)


def belt_end():
    """The plate where a conveyor ends, drawn for the +X end."""
    parts = [
        box("comb", "hazard_yellow", (0.07, 0, 0.012), (0.14, BELT_WIDTH + 0.04, 0.024), 0.006),
        box("lip", DARK, (0.15, 0, 0.008), (0.04, BELT_WIDTH + 0.04, 0.016), 0.004),
    ]
    for sy in (-1, 1):
        y = sy * (BELT_WIDTH / 2 + 0.05)
        parts.append(box("cap", "vent_dark", (0.07, y, 0.04), (0.16, 0.09, 0.08), 0.02))
    for i in range(-3, 4):
        parts.append(box("tooth", DARK, (0.02, i * 0.14, 0.024), (0.07, 0.05, 0.006), 0.002))
    core.join(parts, "frame", crisp=True)


def belt_post():
    """The conveyor's control post: a lamp, and an arrow on top that points
    the way the belt runs (+X as drawn)."""
    parts = [
        box("foot", "vent_dark", (0, 0, 0.03), (0.3, 0.3, 0.06), 0.015),
        core.rounded_box("column", DARK, (0, 0, 0.36), (0.2, 0.2, 0.6), 0.03, taper_top=0.9),
        box("band", "hazard_yellow", (0, 0, 0.2), (0.21, 0.21, 0.06), 0.01),
        cylinder("dial", METAL, (0, 0, 0.66), 0.17, 0.03, bevel=0.008),
        cylinder("lamp_ring", "vent_dark", (0, -0.1, 0.45), 0.06, 0.02, axis="-Y"),
    ]
    core.join(parts, "body", crisp=True)
    core.join([ellipsoid("lamp", "led_red", (0, -0.115, 0.45), (0.045, 0.03, 0.045), segments=14, rings=8)], "lamp")
    head = [(0.15, 0.0), (0.03, 0.1), (0.03, 0.04), (-0.13, 0.04), (-0.13, -0.04), (0.03, -0.04), (0.03, -0.1)]
    core.join([core.prism("arrow", "hazard_yellow", head, 0.03, 0.006, core.place((0, 0, 0.69)))], "arrow")


# ------------------------------------------------------------------ the valve


def valve():
    """A valve on a short length of pipe, on a pedestal. The pipe runs along X
    at 0.55 m, with a third port at the back. The wheel faces the front and
    turns about (0, -0.24, 0.55); the arrow on top turns about the vertical, and
    the game colours it: it is the valve's lamp."""
    high = 0.55
    parts = [
        box("foot", "vent_dark", (0, 0, 0.03), (0.44, 0.36, 0.06), 0.015),
        core.rounded_box("column", DARK, (0, 0, 0.26), (0.24, 0.22, 0.4), 0.03, taper_top=0.85),
        box("band", "hazard_yellow", (0, 0, 0.16), (0.25, 0.23, 0.06), 0.01),
        cylinder("pipe", "pipe_blue", (-0.3, 0, high), 0.085, 0.6, axis="X", segments=18),
        cylinder("branch", "pipe_blue", (0, 0, high), 0.085, 0.24, axis="Y", segments=18),
        ellipsoid("bulb", "pipe_blue", (0, 0, high), (0.15, 0.15, 0.15), segments=18, rings=12),
        cylinder("stem", METAL, (0, 0, high), 0.035, 0.24, axis="-Y", segments=12),
        cylinder("neck", "pipe_blue", (0, 0, high), 0.06, 0.2, segments=14),
        cylinder("dial", "screen_dark", (0, 0, high + 0.19), 0.15, 0.025, bevel=0.006),
    ]
    for sx in (-1, 1):
        parts.append(cylinder("flange", METAL, (sx * 0.3 - 0.02, 0, high), 0.12, 0.04, axis="X", segments=18,
                              bevel=0.008))
    parts.append(cylinder("flange_back", METAL, (0, 0.22, high), 0.12, 0.04, axis="Y", segments=18, bevel=0.008))
    core.join(parts, "base", crisp=True)
    rim = core.ring("rim", "valve_red", (0, -0.24, high), 0.2, 0.2, 0.03, plane="XZ", segments=28)
    spokes = []
    for i in range(4):
        a = math.radians(45 + 90 * i)
        spokes += core.polyline(f"spoke_{i}", "valve_red", [(0, -0.24, high), (0.19 * math.cos(a), -0.24,
                                                                                high + 0.19 * math.sin(a))], 0.02)
    hub = cylinder("hub", METAL, (0, -0.21, high), 0.05, 0.07, axis="-Y", segments=14, bevel=0.01)
    # A knob on the rim, so that a turn can be seen.
    knob = ellipsoid("grip", "badge_white", (0, -0.27, high + 0.2), (0.04, 0.04, 0.04), segments=12, rings=8)
    core.join([rim, *spokes, hub, knob], "wheel")
    head = [(0.14, 0.0), (0.04, 0.085), (0.04, 0.032), (-0.12, 0.032), (-0.12, -0.032), (0.04, -0.032), (0.04, -0.085)]
    core.join([core.prism("arrow", "hazard_yellow", head, 0.028, 0.006, core.place((0, 0, high + 0.215)))], "arrow")


# ------------------------------------------------------------------ plug and cable


def plug():
    """A fat plug, standing on the end its cable leaves by, prongs up. 0.34 m tall."""
    core.join([
        core.rounded_box("grip", "tee_coral", (0, 0, 0.165), (0.2, 0.13, 0.17), 0.035, taper_bottom=0.8),
        box("ridge", "tee_coral", (0, 0, 0.13), (0.215, 0.14, 0.022), 0.008),
    ], "body")
    core.join([
        cylinder("boot", "screen_dark", (0, 0, 0), 0.05, 0.09, segments=14, bevel=0.012),
        box("face", "badge_white", (0, 0, 0.252), (0.17, 0.1, 0.012), 0.004),
        box("prong_l", METAL, (-0.045, 0, 0.295), (0.03, 0.014, 0.085), 0.005),
        box("prong_r", METAL, (0.045, 0, 0.295), (0.03, 0.014, 0.085), 0.005),
    ], "prongs", crisp=True)


def outlet():
    """A big wall socket. The plug goes in at (0, -0.12, 0.9), prongs to the wall."""
    parts = [
        box("case", METAL, (0, 0, 0.9), (0.52, 0.2, 0.56), 0.03),
        box("plate", "badge_white", (0, -0.098, 0.9), (0.34, 0.02, 0.3), 0.02),
        box("slot_l", "screen_dark", (-0.045, -0.107, 0.9), (0.034, 0.008, 0.1), 0.003),
        box("slot_r", "screen_dark", (0.045, -0.107, 0.9), (0.034, 0.008, 0.1), 0.003),
        box("sticker", "hazard_yellow", (-0.17, -0.102, 1.1), (0.11, 0.008, 0.11), 0.004),
        cylinder("conduit", "vent_dark", (0.16, 0.03, 0.0), 0.035, 0.64),
        cylinder("lamp_ring", "vent_dark", (0.12, -0.085, 1.1), 0.06, 0.025, axis="-Y"),
    ]
    parts += core.polyline("bolt", "screen_dark", [(-0.158, -0.108, 1.13), (-0.182, -0.108, 1.098),
                                                   (-0.16, -0.108, 1.102), (-0.184, -0.108, 1.07)], 0.007)
    core.join(parts, "body", crisp=True)
    core.join([ellipsoid("lamp", "led_red", (0.12, -0.105, 1.1), (0.045, 0.03, 0.045), segments=14, rings=8)], "lamp")


def reel():
    """Where a cable comes from: a drum of it on a stand. The cable leaves at
    the front, at (0, -0.24, 0.05)."""
    parts = [
        box("foot", "vent_dark", (0, 0, 0.03), (0.56, 0.44, 0.06), 0.015),
        cylinder("axle", METAL, (-0.26, 0, 0.36), 0.035, 0.52, axis="X", segments=12),
        box("spout", "vent_dark", (0, -0.2, 0.06), (0.16, 0.1, 0.1), 0.02),
        cylinder("lamp_ring", "vent_dark", (0.245, -0.12, 0.2), 0.05, 0.02, axis="X"),
    ]
    for sx in (-1, 1):
        parts.append(box("cheek", DARK, (sx * 0.22, 0, 0.3), (0.05, 0.3, 0.5), 0.02))
        parts.append(cylinder("flange", "hazard_yellow", (sx * 0.175 - 0.0125, 0, 0.36), 0.25, 0.025, axis="X",
                              segments=24, bevel=0.006))
    core.join(parts, "body", crisp=True)
    turns = [cylinder(f"turn_{i}", "tee_coral", (-0.16 + 0.04 * i, 0, 0.36), 0.19 - 0.006 * (i % 2), 0.04, axis="X",
                      segments=20, bevel=0.012) for i in range(8)]
    core.join(turns, "drum")
    core.join([ellipsoid("lamp", "led_red", (0.262, -0.12, 0.2), (0.025, 0.04, 0.04), segments=14, rings=8)], "lamp")


# ------------------------------------------------------------------ gears

# The pitch of every gear's teeth along its rim, so that any two mesh: a gear
# of pitch radius r has round(2 pi r / TOOTH) teeth.
TOOTH = 2 * math.pi * 0.15 / 12
GEARS = {"gear_small": (0.15, "tee_yellow"), "gear_medium": (0.25, "tee_coral"), "gear_large": (0.35, "tee_teal")}
GEAR_THICK = 0.07


def gear(name: str):
    """A gear lying flat on the floor, its teeth round the vertical axis and
    the middle of tooth 0 pointing along +X."""
    radius, colour = GEARS[name]
    teeth = round(2 * math.pi * radius / TOOTH)
    pitch = 2 * math.pi / teeth
    tip, root = radius + 0.026, radius - 0.03
    outline = []
    for i in range(teeth):
        a = i * pitch
        for r, part in ((root, -0.3), (tip, -0.15), (tip, 0.15), (root, 0.3)):
            outline.append((r * math.cos(a + part * pitch), r * math.sin(a + part * pitch)))
    parts = [
        core.prism("wheel", colour, outline, GEAR_THICK, 0.008),
        cylinder("web", "screen_dark", (0, 0, GEAR_THICK - 0.004), root - 0.035, 0.008, segments=32),
        cylinder("hub", METAL, (0, 0, GEAR_THICK - 0.004), 0.06, 0.03, segments=18, bevel=0.008),
        cylinder("bore", "screen_dark", (0, 0, GEAR_THICK + 0.02), 0.03, 0.008, segments=12),
    ]
    # Spokes in the gear's own colour over the dark web, and one white dot,
    # so that the eye can follow a turn.
    spokes = 3 if radius < 0.2 else 5
    for i in range(spokes):
        a = math.radians(90) + i * 2 * math.pi / spokes
        length = root - 0.035
        parts.append(_slab(f"spoke_{i}", colour, a, 0.04, length, 0.05, GEAR_THICK))
    parts.append(cylinder("dot", "badge_white", ((root - 0.075) * math.cos(0.0), 0.0, GEAR_THICK + 0.004),
                          0.028, 0.008, segments=12))
    core.join(parts, name, crisp=True)


def _slab(name, colour, angle, start, end, width, base):
    """A flat bar lying from `start` to `end` metres out from the vertical
    axis, in the direction `angle`."""
    middle = (start + end) / 2
    transform = core.Matrix.Rotation(angle, 4, "Z") @ core.Matrix.Translation((middle, 0, base + 0.002))
    obj = box(name, colour, (0, 0, 0), (end - start, width, 0.01), 0.003)
    obj.data.transform(transform)
    return obj


def gear_board(size=(3.2, 1.5), foot=0.3):
    """The board gears are hung on: a dark panel in a light frame, against a
    wall. Its face is at y = -0.04."""
    w, h = size
    mid = foot + h / 2
    parts = [
        box("panel", "night_blue", (0, 0, mid), (w, 0.08, h), 0.02),
        box("frame_top", METAL, (0, 0, foot + h + 0.03), (w + 0.12, 0.14, 0.07), 0.02),
        box("frame_low", METAL, (0, 0, foot - 0.03), (w + 0.12, 0.14, 0.07), 0.02),
        box("stripe", "hazard_yellow", (0, -0.035, foot + 0.07), (w - 0.06, 0.02, 0.05), 0.006),
    ]
    for sx in (-1, 1):
        parts.append(box("frame_side", METAL, (sx * (w / 2 + 0.03), 0, mid), (0.07, 0.14, h + 0.13), 0.02))
        parts.append(box("leg", "vent_dark", (sx * (w / 2 - 0.3), 0, foot / 2 - 0.03), (0.12, 0.12, foot - 0.06), 0.02))
        parts.append(box("shoe", "vent_dark", (sx * (w / 2 - 0.3), 0, 0.025), (0.3, 0.3, 0.05), 0.012))
    core.join(parts, "body", crisp=True)


def peg():
    """A peg for one gear, standing out of the board towards the front. Its
    origin is where it meets the board."""
    core.join([
        cylinder("plate", "grey_mid", (0, 0, 0), 0.075, 0.016, axis="-Y", segments=18, bevel=0.004),
        cylinder("pin", METAL, (0, 0, 0), 0.026, 0.125, axis="-Y", segments=12, bevel=0.008),
        cylinder("tip", "hazard_yellow", (0, -0.117, 0), 0.027, 0.012, axis="-Y", segments=12, bevel=0.004),
    ], "peg", crisp=True)


def gear_drive():
    """The motor that turns the first gear: a box below it, on the board, with
    a shaft up to the gear's middle, which is the origin."""
    parts = [
        box("motor", "hazard_yellow", (0, -0.07, -0.52), (0.36, 0.16, 0.24), 0.03),
        box("grille", "screen_dark", (-0.07, -0.152, -0.52), (0.14, 0.01, 0.15), 0.004),
        box("shaft", "vent_dark", (0, -0.02, -0.25), (0.07, 0.04, 0.5), 0.012),
        cylinder("boss", "vent_dark", (0, 0, 0), 0.09, 0.03, axis="-Y", segments=18, bevel=0.006),
        cylinder("pin", METAL, (0, 0, 0), 0.026, 0.125, axis="-Y", segments=12, bevel=0.008),
        cylinder("lamp_ring", "vent_dark", (0.1, -0.145, -0.52), 0.05, 0.02, axis="-Y"),
    ]
    core.join(parts, "body", crisp=True)
    core.join([ellipsoid("lamp", "led_red", (0.1, -0.165, -0.52), (0.038, 0.026, 0.038), segments=14, rings=8)], "lamp")


def gear_goal():
    """What the last gear has to turn: a ring round it with an arrow that
    shows which way (clockwise as drawn, seen from the front) and a lamp.
    The gear's middle is the origin."""
    reach = 0.47
    parts = [
        core.ring("ring", METAL, (0, -0.012, 0), reach, reach, 0.022, plane="XZ", segments=40),
        cylinder("boss", "vent_dark", (0, 0, 0), 0.09, 0.03, axis="-Y", segments=18, bevel=0.006),
        cylinder("pin", METAL, (0, 0, 0), 0.026, 0.125, axis="-Y", segments=12, bevel=0.008),
        cylinder("lamp_ring", "vent_dark", (0, -0.01, -reach), 0.06, 0.03, axis="-Y"),
    ]
    core.join(parts, "body", crisp=True)
    core.join([ellipsoid("lamp", "led_red", (0, -0.045, -reach), (0.045, 0.03, 0.045), segments=14, rings=8)], "lamp")
    # The arrow: an arc over the top, from upper left round to upper right.
    arc = [(reach * math.cos(math.radians(a)), -0.02, reach * math.sin(math.radians(a))) for a in range(150, 44, -15)]
    pieces = core.polyline("arc", "hazard_yellow", arc, 0.03, segments=8)
    end = math.radians(36)
    along = (math.sin(end), 0.0, -math.cos(end))  # clockwise, at the arc's end
    out = (math.cos(end), 0.0, math.sin(end))
    tip_at = (reach * math.cos(end), -0.02, reach * math.sin(end))
    head = []
    for back, wide in ((-0.11, 0.085), (-0.11, -0.085), (0.06, 0.0)):
        head.append(tuple(tip_at[k] + along[k] * back + out[k] * wide for k in range(3)))
    pieces += core.polyline("head", "hazard_yellow", [head[0], head[2], head[1], head[0]], 0.03, segments=8)
    core.join(pieces, "arrow")


# Where the fan's blades and its dial's hand turn: `Fan.HUB` and `Fan.DIAL` in the game.
FAN_HUB = (0.0, -0.27, 0.36)
FAN_DIAL = (0.11, -0.1, 0.8)


def fan():
    """A fan on the end of a pipe: a squat white unit, 0.5 wide, 0.4 deep and
    0.66 tall, with its blades in a round cowl on the front and a dial and a
    lamp on top."""
    hx, hy, hz = FAN_HUB
    dx, dy, dz = FAN_DIAL
    body = [
        box("case", "unit_white", (0, 0, 0.35), (0.5, 0.4, 0.62), 0.04),
        box("plinth", "vent_dark", (0, 0, 0.03), (0.46, 0.36, 0.06), 0.01),
        cylinder("cowl", "vent_dark", (hx, -0.19, hz), 0.225, 0.06, axis="-Y", segments=28, bevel=0.012),
        cylinder("well", "screen_dark", (hx, -0.245, hz), 0.195, 0.008, axis="-Y", segments=28),
        core.ring("guard", METAL, (hx, hy - 0.03, hz), 0.215, 0.215, 0.014, plane="XZ", segments=32),
        box("stripe", "pipe_blue", (0, -0.202, 0.635), (0.44, 0.012, 0.03), 0.004),
        # The dial's housing, on a short neck.
        box("neck", "vent_dark", (dx, -0.03, 0.69), (0.07, 0.06, 0.08), 0.01),
        cylinder("dial_rim", "screen_dark", (dx, 0.0, dz), 0.115, 0.085, axis="-Y", segments=24, bevel=0.012),
        cylinder("dial_face", "badge_white", (dx, -0.082, dz), 0.095, 0.008, axis="-Y", segments=24),
        cylinder("lamp_ring", "vent_dark", (-0.13, 0, 0.655), 0.075, 0.025, segments=18, bevel=0.006),
    ]
    for i, colour in enumerate(("vent_dark", "vent_dark", "pipe_blue", "pipe_blue", "pipe_blue")):
        a = math.radians(-70 + 35 * i)
        body.append(ellipsoid(f"mark_{i}", colour, (dx + 0.07 * math.sin(a), -0.092, dz + 0.07 * math.cos(a)),
                              (0.014, 0.004, 0.014), segments=8, rings=5))
    for side in (-1, 1):
        body.append(box("slot", "vent_dark", (side * 0.252, 0.02, 0.36), (0.012, 0.22, 0.03), 0.004))
        body.append(box("slot", "vent_dark", (side * 0.252, 0.02, 0.44), (0.012, 0.22, 0.03), 0.004))
    core.join(body, "body", crisp=True)
    core.join([
        box("blade_x", METAL, (hx, hy, hz), (0.36, 0.02, 0.085), 0.008),
        box("blade_z", METAL, (hx, hy, hz), (0.085, 0.02, 0.36), 0.008),
        cylinder("hub", "hazard_yellow", (hx, hy + 0.012, hz), 0.055, 0.05, axis="-Y", segments=16, bevel=0.012),
    ], "spin")
    core.join([
        capsule("hand", "valve_red", (dx, dy, dz - 0.012), (dx, dy, dz + 0.074), 0.011, segments=6),
        ellipsoid("pin", "screen_dark", (dx, dy - 0.004, dz), (0.02, 0.01, 0.02), segments=10, rings=6),
    ], "needle")
    core.join([ellipsoid("lamp", "led_off", (-0.13, 0, 0.685), (0.058, 0.058, 0.045), segments=16, rings=8)], "lamp")


def balance(labels=("LAB", "LOCK"), height=1.1):
    """A wall panel that compares two things: a lamp for each, with its name
    under it, and an equals sign between them that can be struck through. The
    middle of the board is `height` up; it is 0.9 wide and 0.5 tall."""
    body = [
        box("rim", "vent_dark", (0, 0.012, height), (0.98, 0.05, 0.58), 0.03),
        box("board", "badge_white", (0, -0.012, height), (0.9, 0.05, 0.5), 0.02),
    ]
    for side, label in zip((-1, 1), labels):
        body.append(box("well", "screen_dark", (side * 0.3, -0.036, height + 0.045), (0.2, 0.012, 0.3), 0.012))
        body.append(core.text("name", "screen_dark", label, (side * 0.3, -0.04, height - 0.18), 0.075, depth=0.012))
    for corner in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
        body.append(cylinder("screw", METAL, (corner[0] * 0.415, -0.036, height + corner[1] * 0.215), 0.014, 0.008,
                             axis="-Y", segments=8))
    core.join(body, "body", crisp=True)
    for side, tag in ((-1, "left"), (1, "right")):
        core.join([box("lamp", "led_off", (side * 0.3, -0.046, height + 0.045), (0.15, 0.03, 0.25), 0.014)],
                  f"lamp_{tag}")
    core.join([box("bar", "led_off", (0, -0.046, height + 0.045 + dz), (0.2, 0.03, 0.05), 0.012)
               for dz in (0.06, -0.06)], "sign")
    stroke = box("stroke", "led_off", (0, 0, 0), (0.05, 0.03, 0.34), 0.012)
    stroke.data.transform(core.Matrix.Translation((0, -0.056, height + 0.045)) @ core.Matrix.Rotation(0.5, 4, "Y"))
    core.join([stroke], "stroke")


def mug():
    """A mug of tea, 11 cm tall, its handle towards +X."""
    core.join([
        core.lathe("cup", "tee_coral|gloss", [(0.0, 0.0), (0.0, 0.04), (0.006, 0.046), (0.11, 0.05), (0.11, 0.042),
                                              (0.012, 0.038), (0.012, 0.0)], segments=16),
        cylinder("tea", "belt_brown", (0, 0, 0.09), 0.04, 0.006, segments=16),
        core.ring("handle", "tee_coral|gloss", (0.062, 0, 0.056), 0.026, 0.03, 0.009, plane="XZ", segments=14),
    ], "mug")


def rig(size=(2.4, 2.0, 0.8), lights=4):
    """The machine of shift 2: an open frame with two rows of graphics cards,
    a power supply, a status panel on top and the rack's roof fan. One light
    per input; the game hides the ones it does not need."""
    w, h, d = size
    front = -d / 2
    top = 1.42
    frame = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            frame.append(box("post", METAL, (sx * (w / 2 - 0.04), sy * (d / 2 - 0.04), top / 2), (0.07, 0.07, top), 0.012))
    for z in (0.06, 0.72, top - 0.03):
        frame.append(box("deck", "rack_dark|metal+brushed", (0, 0, z), (w - 0.04, d - 0.06, 0.05), 0.012))
    for row, z in enumerate((0.27, 0.93)):
        for i in range(6):
            x = -w / 2 + 0.26 + i * (w - 0.52) / 5
            shroud = ("tee_teal", "tee_coral")[(i + row) % 2]
            frame.append(box("card", "screen_dark", (x, front + 0.2, z + 0.02), (0.32, 0.16, 0.32), 0.02))
            frame.append(box("shroud", shroud, (x, front + 0.115, z + 0.02), (0.3, 0.02, 0.3), 0.012))
            frame.append(box("bracket", METAL, (x - 0.165, front + 0.2, z + 0.02), (0.012, 0.18, 0.34), 0.004))
            for dz in (-0.07, 0.07):
                frame.append(cylinder("fan", "rack_dark", (x, front + 0.106, z + 0.02 + dz), 0.062, 0.012, axis="-Y",
                                      segments=14))
                frame.append(cylinder("boss", METAL, (x, front + 0.096, z + 0.02 + dz), 0.022, 0.008, axis="-Y",
                                      segments=10))
            frame.append(ellipsoid("led", "led_off", (x + 0.12, front + 0.1, z + 0.15), (0.014, 0.008, 0.014),
                                   segments=8, rings=6))
    # The loom: one fat cable drooping along each row of cards.
    for z in (0.5, 1.16):
        points = [(-w / 2 + 0.2 + i * (w - 0.4) / 12, front + 0.24, z + 0.04 * math.cos(i * math.pi)) for i in range(13)]
        frame += core.polyline("loom", "hazard_yellow", points, 0.018, segments=6)
    # The status panel stands on the frame, in the same place as the rack's.
    panel_x = -w * 0.34 + 0.3 * (lights - 1) / 2
    frame.append(box("panel_back", "rack_dark|metal+brushed", (0, 0.05, 1.63), (w - 0.04, d * 0.6, 0.42), 0.025))
    frame.append(box("panel", "screen_dark", (panel_x, front - 0.035, 1.61), (0.3 * lights + 0.12, 0.05, 0.32), 0.02))
    frame.append(box("panel_rim", METAL, (panel_x, front - 0.02, 1.61), (0.3 * lights + 0.18, 0.04, 0.38), 0.02))
    frame.append(box("panel_arm", METAL, (panel_x, front + 0.12, 1.61), (0.3 * lights, 0.28, 0.1), 0.02))
    frame.append(core.text("name", "badge_white", "CARD RIG", (w * 0.31, -0.19, 1.63), 0.12, depth=0.02))
    roof = h - 0.16
    frame.append(cylinder("fan_well", "vent_dark", (0, 0.05, roof - 0.01), 0.31, 0.05, segments=24, bevel=0.012))
    core.join(frame, "body", crisp=True)
    for i in range(lights):
        core.join([box("light", "led_off", (-w * 0.34 + 0.3 * i, front - 0.068, 1.61), (0.17, 0.05, 0.17), 0.012)],
                  f"light_{i}")
    # The roof fan stands on the model's own vertical axis, so the game can turn it.
    core.join([
        box("blade_x", METAL, (0, 0, roof + 0.075), (0.54, 0.1, 0.022), 0.008),
        box("blade_y", METAL, (0, 0, roof + 0.075), (0.1, 0.54, 0.022), 0.008),
        cylinder("hub", "hazard_yellow", (0, 0, roof + 0.04), 0.075, 0.07, segments=16, bevel=0.015),
    ], "spin")


def parcel(size=(0.8, 0.6, 0.8)):
    """A cardboard parcel the size of a crate: taped both ways, with an
    address label and a red sticker on the front and on the top."""
    w, h, d = size
    parts = [
        box("body", "cardboard|cardboard", (0, 0, h / 2), (w, d, h), 0.02),
        box("tape_x", "cardboard_tape", (0, 0, h / 2), (w + 0.006, 0.09, h + 0.006), 0.01),
        box("tape_y", "cardboard_tape", (0, 0, h / 2), (0.09, d + 0.006, h + 0.006), 0.01),
        box("label", "badge_white", (-0.2, -d / 2 - 0.003, h * 0.6), (0.24, 0.006, 0.17), 0.002),
        box("sticker", "valve_red", (0.2, -d / 2 - 0.003, h * 0.34), (0.3, 0.006, 0.12), 0.002),
        core.text("word", "badge_white", "FRAGILE", (0.2, -d / 2 - 0.007, h * 0.34), 0.06, depth=0.006),
        box("top_label", "badge_white", (0.2, -0.2, h + 0.002), (0.24, 0.17, 0.006), 0.002),
    ]
    for i in range(3):
        parts.append(box("line", "screen_dark", (-0.2, -d / 2 - 0.007, h * 0.6 + 0.045 - 0.04 * i),
                         (0.18 - 0.04 * i, 0.004, 0.012), 0.001))
        parts.append(box("line", "screen_dark", (0.2, -0.2 + 0.045 - 0.04 * i, h + 0.006),
                         (0.18 - 0.04 * i, 0.012, 0.004), 0.001))
    # Two arrows on the front: this way up.
    for x in (-0.3, -0.1):
        parts.append(box("shaft", "screen_dark", (x, -d / 2 - 0.004, h * 0.22), (0.03, 0.006, 0.12), 0.002))
        parts += core.polyline("head", "screen_dark", [(x - 0.045, -d / 2 - 0.004, h * 0.26),
                                                      (x, -d / 2 - 0.004, h * 0.36),
                                                      (x + 0.045, -d / 2 - 0.004, h * 0.26)], 0.012, segments=6)
    core.join(parts, "parcel", crisp=True)


def standee(size=(0.8, 0.6, 0.8)):
    """Cardboard Gary: a life-size cut-out of a member of staff, printed on
    cardboard and standing on a box the size of a crate. He waves."""
    w, h, d = size
    chest = h + 0.52
    upright = core.Matrix.Rotation(math.pi / 2, 4, "X")
    outline = [(-0.3, -0.52), (0.3, -0.52), (0.3, 0.0), (0.34, 0.26), (0.13, 0.36)]
    outline += [(0.26 * math.cos(math.radians(a)), 0.6 + 0.26 * math.sin(math.radians(a))) for a in range(-60, 241, 20)]
    outline += [(-0.13, 0.36), (-0.34, 0.26), (-0.3, 0.0)]
    parts = [
        box("base", "cardboard|cardboard", (0, 0, h / 2), (w, d, h), 0.02),
        box("tape", "cardboard_tape", (0, 0, h / 2), (0.09, d + 0.006, h + 0.006), 0.01),
        core.prism("board", "cardboard|cardboard", outline, 0.04, bevel=0.004,
                   transform=core.Matrix.Translation((0, 0.02, chest)) @ upright),
        box("strut", "cardboard|cardboard", (0, 0.16, h + 0.3), (0.2, 0.26, 0.03), 0.006),
        # What is printed on it.
        box("shirt", "shirt_sky", (0, -0.022, chest - 0.1), (0.52, 0.006, 0.66), 0.004),
        box("collar", "badge_white", (0, -0.025, chest + 0.24), (0.3, 0.006, 0.08), 0.004),
        box("tie", "valve_red", (0, -0.027, chest + 0.02), (0.08, 0.006, 0.4), 0.004),
        ellipsoid("face", "skin_light", (0, -0.022, chest + 0.6), (0.215, 0.008, 0.215), segments=20, rings=8),
        ellipsoid("hair", "hair_brown", (0, -0.026, chest + 0.76), (0.2, 0.008, 0.075), segments=16, rings=6),
        ellipsoid("eye_l", "eye_dark", (-0.085, -0.03, chest + 0.63), (0.022, 0.006, 0.028), segments=8, rings=6),
        ellipsoid("eye_r", "eye_dark", (0.085, -0.03, chest + 0.63), (0.022, 0.006, 0.028), segments=8, rings=6),
        core.ring("glass_l", "frame_black", (-0.085, -0.03, chest + 0.63), 0.065, 0.06, 0.008, plane="XZ", segments=16),
        core.ring("glass_r", "frame_black", (0.085, -0.03, chest + 0.63), 0.065, 0.06, 0.008, plane="XZ", segments=16),
        box("bridge", "frame_black", (0, -0.03, chest + 0.64), (0.05, 0.008, 0.014), 0.003),
        box("badge", "badge_white", (0.15, -0.027, chest - 0.02), (0.1, 0.006, 0.13), 0.004),
    ]
    smile = [(0.11 * math.sin(math.radians(a)), -0.03, chest + 0.56 - 0.07 * math.cos(math.radians(a)))
             for a in range(-60, 61, 20)]
    parts += core.polyline("smile", "mouth", smile, 0.009, segments=6)
    # The arm that waves: its own piece of board, with a hand at the end.
    arm = box("arm", "cardboard|cardboard", (0, 0, 0.2), (0.14, 0.04, 0.5), 0.02)
    sleeve = box("sleeve", "shirt_sky", (0, -0.022, 0.15), (0.12, 0.006, 0.36), 0.004)
    hand = ellipsoid("hand", "skin_light", (0, -0.022, 0.42), (0.075, 0.008, 0.09), segments=12, rings=6)
    for piece in (arm, sleeve, hand):
        piece.data.transform(core.Matrix.Translation((0.3, 0.0, chest + 0.2)) @ core.Matrix.Rotation(0.6, 4, "Y"))
    parts += [arm, sleeve, hand]
    core.join(parts, "standee", crisp=True)


# How high the middle of the assistant's screen is, and its width and height: `Presence` in the game.
EYE_AT = 2.45
EYE_SIZE = (1.9, 0.8)


def eye():
    """The office assistant's eye on a room: a wide screen high on the wall
    and, beside it, a camera with one lens. The game writes on the
    screen. Its back is against the wall at y = 0."""
    w, h = EYE_SIZE
    # The camera is beside the screen, not under it: a tall machine may stand below.
    lens_at = (w / 2 + 0.26, -0.2, EYE_AT)
    core.join([
        box("rim", "screen_dark", (0, -0.035, EYE_AT), (w + 0.1, 0.07, h + 0.1), 0.03),
        box("bracket", "vent_dark", (w / 2 + 0.1, -0.03, EYE_AT), (0.16, 0.06, 0.1), 0.01),
        box("pod", "unit_white", (lens_at[0], -0.1, EYE_AT), (0.26, 0.2, 0.26), 0.06),
        cylinder("lens_ring", "screen_dark", (lens_at[0], -0.19, EYE_AT), 0.085, 0.03, axis="-Y", segments=18,
                 bevel=0.008),
        box("grille", "vent_dark", (lens_at[0], -0.201, EYE_AT - 0.105), (0.1, 0.006, 0.02), 0.002),
    ], "body", crisp=True)
    core.join([box("screen", "screen_dark", (0, -0.07, EYE_AT), (w - 0.04, 0.02, h - 0.04), 0.008)], "screen")
    core.join([ellipsoid("pupil", "led_off", (lens_at[0], lens_at[1] - 0.012, lens_at[2]), (0.055, 0.022, 0.055),
                         segments=14, rings=8)], "pupil")


BUILDERS = {"fuse": fuse, "fuse_box": fuse_box, "lever": lever, "button": button, "pedal": pedal,
            "crate": crate, "door": door, "lift": lift, "rack": rack, "dish": dish, "exit_mat": exit_mat,
            "belt_mid": belt_mid, "belt_end": belt_end, "belt_post": belt_post, "valve": valve,
            "plug": plug, "outlet": outlet, "reel": reel, "gear_board": gear_board, "peg": peg,
            "gear_drive": gear_drive, "gear_goal": gear_goal,
            "gear_board_21": lambda: gear_board(size=(2.1, 1.5)),
            "fan": fan, "balance": balance, "mug": mug,
            "rig": rig, "parcel": parcel, "standee": standee, "eye": eye,
            **{name: (lambda name=name: gear(name)) for name in GEARS}}


def build(name: str) -> None:
    """Called by the one-line scripts in art/blender/props/."""
    args = core.parse_args()
    core.reset_scene()
    BUILDERS[name]()
    core.export_glb(args.out, apply_modifiers=True)
