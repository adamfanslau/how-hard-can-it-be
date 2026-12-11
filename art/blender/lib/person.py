"""Parametric cartoon person: large head, small body, casual and a bit nerdy.

One function builds the mesh, a humanoid skeleton and a few test animations.
The man and the woman share the skeleton; only the meshes differ. Bone names
follow Godot's SkeletonProfileHumanoid so library animations can be retargeted.

Facing -Y, so the character's left is +X.
"""

from __future__ import annotations

import math
from dataclasses import dataclass, replace

from . import core

# Approved at Gate 0 (option P-A): the head is 42% of total height.
HEAD_RATIO = 0.42


@dataclass
class PersonSpec:
    name: str
    height: float = 1.2
    head_ratio: float = HEAD_RATIO
    build: str = "man"  # "man" or "woman": torso and hip shape
    skin: str = "skin_light"
    # hair: "short", "side_part", "curly", "bob", "bun", "ponytail"
    hair_style: str = "short"
    hair: str = "hair_brown"
    cowlick: bool = False
    # glasses: "none", "round", "square"
    glasses: str = "none"
    frame: str = "frame_black"
    # top: "tee", "hoodie", "shirt"
    top_style: str = "tee"
    top: str = "tee_teal"
    top_dark: str = ""  # pocket and trim shade for hoodie and shirt
    emblem: str = ""  # tee print colour; empty for a plain tee
    pens: bool = False
    bottom: str = "jeans_blue"
    belt: str = ""
    socks: str = ""  # sock colour; trousers stop short of the ankle to show them
    shoes: str = "shoe_white"
    lanyard: str = ""  # lanyard colour; adds the temp badge
    backpack: str = ""
    headphones: str = ""


def build_person(spec: PersonSpec):
    """Returns (mesh_object, armature_object)."""
    H = spec.height
    hh = H * spec.head_ratio  # head height
    B = H - hh  # body height, floor to chin
    woman = spec.build == "woman"
    hoodie = spec.top_style == "hoodie"
    shirt = spec.top_style == "shirt"
    long_sleeves = hoodie

    # ---- key heights and widths, as shares of body height
    ankle_z = 0.07 * B
    hip_z = 0.46 * B
    knee_z = (hip_z + ankle_z) / 2
    shoulder_z = 0.87 * B
    chest_z = 0.70 * B
    neck_z = 0.94 * B
    shoulder_w = 0.36 * B  # joint to joint; part of the shared skeleton, same for both
    hip_w = (0.36 if woman else 0.34) * B
    depth = (0.25 if hoodie else 0.23) * B
    front = -depth / 2  # y of the flat front of the torso
    leg_x = 0.09 * B
    leg_r = 0.078 * B
    arm_r = 0.058 * B
    upper_arm = 0.20 * B
    lower_arm = 0.17 * B
    hand_r = 0.075 * B

    torso_stops = [(hip_z + 0.08 * B, "Hips"), ((hip_z + chest_z) / 2, "Spine"),
                   (shoulder_z, "Chest")]
    parts = []

    def on_torso(*objects):
        """Bind accessories the way the torso is bound, so they bend with it."""
        for obj in objects:
            core.weight_by_height(obj, torso_stops)
            parts.append(obj)

    # ---- legs and feet
    cuff_z = ankle_z + (0.10 * B if spec.socks else 0.01 * B)
    for side, sx in (("Left", 1), ("Right", -1)):
        x = sx * leg_x
        parts.append(core.capsule(f"upper_leg_{side}", spec.bottom,
                                  (x, 0, hip_z), (x, 0, knee_z), leg_r * 1.05,
                                  bone=f"{side}UpperLeg", end_radius=leg_r))
        parts.append(core.capsule(f"lower_leg_{side}", spec.bottom,
                                  (x, 0, knee_z), (x, 0, cuff_z), leg_r,
                                  bone=f"{side}LowerLeg", end_radius=leg_r * 0.92))
        if spec.socks:
            parts.append(core.capsule(f"sock_{side}", spec.socks,
                                      (x, 0, cuff_z + 0.02 * B), (x, 0, ankle_z), leg_r * 0.7,
                                      bone=f"{side}LowerLeg"))
        parts.append(core.rounded_box(f"foot_{side}", spec.shoes,
                                      (x, -0.055 * B, 0.0525 * B),
                                      (0.16 * B, 0.28 * B, 0.105 * B), 0.045 * B,
                                      bone=f"{side}Foot"))

    # ---- pelvis and torso
    parts.append(core.rounded_box("pelvis", spec.bottom, (0, 0, hip_z + 0.03 * B),
                                  (hip_w, 0.225 * B, 0.17 * B), 0.06 * B, bone="Hips"))
    if spec.belt:
        parts.append(core.rounded_box("belt", spec.belt, (0, 0, hip_z + 0.098 * B),
                                      (hip_w * 1.03, 0.235 * B, 0.04 * B), 0.012 * B,
                                      bone="Hips"))
    torso_bottom = hip_z + (0.02 if hoodie else 0.06) * B
    torso_top = 0.975 * B
    torso_extra = (0.035 if woman else 0.075) + (0.03 if hoodie else 0.0)
    torso = core.rounded_box("torso", spec.top,
                             (0, 0, (torso_bottom + torso_top) / 2),
                             (shoulder_w + torso_extra * B, depth, torso_top - torso_bottom),
                             0.075 * B,
                             taper_top=0.96 if woman else 1.0,
                             taper_bottom=(0.96 if hoodie else 0.92 if woman else 0.86))
    on_torso(torso)

    trim = spec.top_dark or spec.top
    if hoodie:
        parts.append(core.ellipsoid("hood", spec.top, (0, depth * 0.40, 0.935 * B),
                                    (0.19 * B, 0.11 * B, 0.12 * B), bone="Chest",
                                    segments=20, rings=12))
        on_torso(core.rounded_box("hoodie_pocket", trim, (0, front - 0.004 * B, hip_z + 0.15 * B),
                                  (0.25 * B, 0.02 * B, 0.11 * B), 0.008 * B))
        for sx in (1, -1):
            on_torso(*core.polyline(f"drawstring_{sx}", "eye_white",
                                    [(sx * 0.04 * B, front - 0.004 * B, 0.95 * B),
                                     (sx * 0.045 * B, front - 0.008 * B, 0.80 * B)], 0.009 * B))
    if shirt:
        for sx in (1, -1):
            on_torso(core.capsule(f"collar_{sx}", trim,
                                  (sx * 0.012 * B, front - 0.004 * B, 0.972 * B),
                                  (sx * 0.095 * B, front - 0.006 * B, 0.925 * B),
                                  0.024 * B, segments=10))
        for i in range(3):
            on_torso(core.ellipsoid(f"button_{i}", "eye_white",
                                    (0, front - 0.003 * B, (0.86 - 0.085 * i) * B),
                                    (0.011 * B, 0.006 * B, 0.011 * B), segments=8, rings=6))
        on_torso(core.rounded_box("shirt_pocket", trim, (0.105 * B, front - 0.003 * B, 0.80 * B),
                                  (0.09 * B, 0.012 * B, 0.075 * B), 0.004 * B))
    if spec.pens:
        for i, colour in enumerate(("pen_red", "pen_blue", "sock_yellow")):
            px = (0.08 + 0.025 * i) * B
            on_torso(core.capsule(f"pen_{i}", colour, (px, front - 0.012 * B, 0.80 * B),
                                  (px, front - 0.012 * B, 0.868 * B), 0.008 * B, segments=6))
    if spec.emblem:
        on_torso(core.rounded_box("emblem", spec.emblem, (0, front - 0.002 * B, 0.80 * B),
                                  (0.17 * B, 0.012 * B, 0.13 * B), 0.004 * B))
        on_torso(core.rounded_box("emblem_dot", "eye_white", (0, front - 0.005 * B, 0.80 * B),
                                  (0.07 * B, 0.012 * B, 0.055 * B), 0.004 * B))

    if spec.lanyard:
        badge_z = 0.615 * B
        for sx in (1, -1):
            on_torso(*core.polyline(f"lanyard_{sx}", spec.lanyard,
                                    [(sx * 0.085 * B, front * 0.35, 0.978 * B),
                                     (sx * 0.065 * B, front - 0.006 * B, 0.915 * B),
                                     (0, front - 0.012 * B, badge_z + 0.065 * B)], 0.008 * B))
        on_torso(core.rounded_box("badge", "badge_white", (0, front - 0.014 * B, badge_z),
                                  (0.095 * B, 0.010 * B, 0.125 * B), 0.003 * B))
        on_torso(core.rounded_box("badge_header", spec.lanyard,
                                  (0, front - 0.017 * B, badge_z + 0.04 * B),
                                  (0.095 * B, 0.010 * B, 0.036 * B), 0.003 * B))
        on_torso(core.rounded_box("badge_photo", "grey_mid",
                                  (-0.018 * B, front - 0.017 * B, badge_z - 0.022 * B),
                                  (0.036 * B, 0.010 * B, 0.045 * B), 0.003 * B))

    if spec.backpack:
        back = depth / 2
        on_torso(core.rounded_box("backpack", spec.backpack, (0, back + 0.075 * B, 0.71 * B),
                                  (0.31 * B, 0.16 * B, 0.38 * B), 0.055 * B))
        on_torso(core.rounded_box("backpack_pocket", "eye_white", (0, back + 0.16 * B, 0.64 * B),
                                  (0.18 * B, 0.02 * B, 0.12 * B), 0.008 * B))
        for sx in (1, -1):
            on_torso(*core.polyline(f"strap_{sx}", spec.backpack,
                                    [(sx * 0.125 * B, front - 0.004 * B, 0.60 * B),
                                     (sx * 0.125 * B, front - 0.006 * B, 0.90 * B),
                                     (sx * 0.125 * B, 0.0, 0.99 * B),
                                     (sx * 0.125 * B, back + 0.03 * B, 0.88 * B)], 0.02 * B))

    if spec.headphones:
        parts.append(core.ring("headphone_band", spec.headphones, (0, 0.02 * B, 0.985 * B),
                               0.16 * B, 0.135 * B, 0.017 * B, bone="Neck", plane="XY"))
        for sx in (1, -1):
            parts.append(core.ellipsoid(f"headphone_cup_{sx}", spec.headphones,
                                        (sx * 0.165 * B, -0.03 * B, 0.955 * B),
                                        (0.032 * B, 0.062 * B, 0.07 * B), bone="Neck",
                                        segments=14, rings=8))

    # ---- arms, in T-pose along X
    for side, sx in (("Left", 1), ("Right", -1)):
        shoulder_x = sx * shoulder_w / 2
        elbow_x = shoulder_x + sx * upper_arm
        wrist_x = elbow_x + sx * lower_arm
        sleeve_end = elbow_x if long_sleeves else shoulder_x + sx * upper_arm * 0.55
        parts.append(core.capsule(f"sleeve_{side}", spec.top,
                                  (shoulder_x, 0, shoulder_z), (sleeve_end, 0, shoulder_z),
                                  arm_r * 1.25, bone=f"{side}UpperArm"))
        if not long_sleeves:
            parts.append(core.capsule(f"upper_arm_{side}", spec.skin,
                                      (shoulder_x, 0, shoulder_z), (elbow_x, 0, shoulder_z),
                                      arm_r, bone=f"{side}UpperArm"))
        parts.append(core.capsule(f"lower_arm_{side}",
                                  spec.top if long_sleeves else spec.skin,
                                  (elbow_x, 0, shoulder_z), (wrist_x, 0, shoulder_z),
                                  arm_r * (1.2 if long_sleeves else 1.0),
                                  bone=f"{side}LowerArm",
                                  end_radius=arm_r * (1.1 if long_sleeves else 0.9)))
        parts.append(core.ellipsoid(f"hand_{side}", spec.skin,
                                    (wrist_x + sx * hand_r * 0.7, 0, shoulder_z),
                                    (hand_r, hand_r * 0.85, hand_r * 0.75),
                                    bone=f"{side}Hand", segments=14, rings=8))

    # ---- neck and head
    parts.append(core.capsule("neck", spec.skin, (0, 0, neck_z - 0.02 * B),
                              (0, 0, B + 0.06 * hh), 0.085 * B, bone="Neck"))
    rx, ry, rz = 0.49 * hh, 0.46 * hh, 0.50 * hh
    head_c = (0.0, 0.0, B + rz)
    cz = head_c[2]
    parts.append(core.ellipsoid("head", spec.skin, head_c, (rx, ry, rz), bone="Head",
                                segments=48, rings=24))

    def on_face(x: float, z: float, lift: float = 0.0) -> tuple[float, float, float]:
        """Point on the front of the head at offset (x, z) from the head centre,
        in head-height units, pushed out by `lift`."""
        px, pz = x * hh, z * hh
        inside = max(0.0, 1.0 - (px / rx) ** 2 - (pz / rz) ** 2)
        return (px, -ry * math.sqrt(inside) - lift * hh, cz + pz)

    eye_x, eye_z = 0.17, -0.04
    for side, sx in (("L", 1), ("R", -1)):
        ex = sx * eye_x
        parts.append(core.ellipsoid(f"eye_{side}", "eye_dark", on_face(ex, eye_z, -0.006),
                                    (0.058 * hh, 0.03 * hh, 0.08 * hh), bone="Head",
                                    segments=16, rings=10))
        parts.append(core.ellipsoid(f"glint_{side}", "eye_white",
                                    on_face(ex + 0.018, eye_z + 0.03, 0.012),
                                    (0.018 * hh, 0.012 * hh, 0.02 * hh), bone="Head",
                                    segments=10, rings=6))
        # Brows sit high and tilt up towards the middle: curious, slightly worried.
        brow_z = eye_z + (0.175 if spec.glasses != "none" else 0.14)
        parts.append(core.capsule(f"brow_{side}", spec.hair,
                                  on_face(ex - sx * 0.06, brow_z + 0.022, 0.004),
                                  on_face(ex + sx * 0.06, brow_z - 0.004, 0.004),
                                  0.015 * hh, bone="Head", segments=8))
        parts.append(core.ellipsoid(f"ear_{side}", spec.skin,
                                    (sx * rx * 0.985, 0.03 * hh, cz - 0.06 * hh),
                                    (0.035 * hh, 0.065 * hh, 0.085 * hh), bone="Head",
                                    segments=12, rings=8))
    parts.append(core.ellipsoid("nose", spec.skin, on_face(0, -0.13, 0.012),
                                (0.04 * hh, 0.04 * hh, 0.035 * hh), bone="Head",
                                segments=12, rings=8))
    # A small smile: short capsule segments along an arc.
    smile = [(-0.085, -0.245), (-0.045, -0.268), (0.0, -0.276), (0.045, -0.268), (0.085, -0.245)]
    parts += core.polyline("smile", "mouth", [on_face(x, z, 0.002) for x, z in smile],
                           0.011 * hh, bone="Head")

    # ---- glasses: a flat frame in front of the eyes, with arms back to the ears
    if spec.glasses != "none":
        square = spec.glasses == "square"
        half_w = (0.135 if square else 0.125) * hh
        half_h = (0.10 if square else 0.118) * hh
        tube = 0.017 * hh
        glass_y = -(ry + 0.028 * hh)
        glass_z = cz + eye_z * hh
        lens_x = (eye_x + 0.005) * hh
        for sx in (1, -1):
            parts.append(core.ring(f"lens_frame_{sx}", spec.frame, (sx * lens_x, glass_y, glass_z),
                                   half_w, half_h, tube, bone="Head",
                                   squareness=4.5 if square else 2.0))
            outer = sx * (lens_x + half_w)
            parts += core.polyline(f"temple_{sx}", spec.frame,
                                   [(outer, glass_y, glass_z + 0.02 * hh),
                                    (sx * 0.475 * hh, -0.22 * hh, glass_z + 0.02 * hh),
                                    (sx * 0.51 * hh, 0.04 * hh, glass_z + 0.01 * hh)],
                                   tube * 0.8, bone="Head")
        parts.append(core.capsule("bridge", spec.frame,
                                  (-(lens_x - half_w), glass_y, glass_z + 0.02 * hh),
                                  (lens_x - half_w, glass_y, glass_z + 0.02 * hh),
                                  tube * 0.9, bone="Head", segments=8))

    # ---- hair: closed shapes that intersect the head, so the hairline is the
    # curve where the two surfaces meet.
    def blob(name, centre, radii, segments=20, rings=10):
        parts.append(core.ellipsoid(name, spec.hair,
                                    (centre[0] * hh, centre[1] * hh, cz + centre[2] * hh),
                                    tuple(r * hh for r in radii), bone="Head",
                                    segments=segments, rings=rings))

    style = spec.hair_style
    if style in ("short", "side_part", "curly"):
        blob("hair_cap", (0, 0.10, 0.10), (0.505, 0.465, 0.475), 48, 24)
        if style == "short":
            blob("hair_quiff", (0.03, -0.15, 0.405), (0.38, 0.31, 0.13))
        elif style == "side_part":
            # Combed flat to one side, with a visible parting.
            blob("hair_sweep", (-0.10, -0.17, 0.39), (0.36, 0.30, 0.13))
            blob("hair_part", (0.27, -0.10, 0.40), (0.15, 0.27, 0.10))
        else:
            # A mop of curls: small balls over the top and back of the cap.
            index = 0
            for elevation, count in ((18, 10), (46, 8), (72, 4)):
                for i in range(count):
                    azimuth = 360.0 * (i + 0.5 * (elevation > 30)) / count
                    el, az = math.radians(elevation), math.radians(azimuth)
                    direction = (math.cos(el) * math.sin(az), -math.cos(el) * math.cos(az),
                                 math.sin(el))
                    index += 1
                    if direction[1] < -0.45 and elevation < 40:
                        continue  # keep the face clear
                    size = 0.135 + 0.02 * math.sin(index * 2.4)
                    blob(f"curl_{index}",
                         (direction[0] * 0.50, 0.10 + direction[1] * 0.46,
                          0.10 + direction[2] * 0.47),
                         (size, size, size * 0.92), 12, 8)
    else:
        if style == "bob":
            blob("hair_cap", (0, 0.09, 0.03), (0.565, 0.50, 0.555), 48, 24)
        else:  # bun and ponytail: hair pulled back, closer to the head
            blob("hair_cap", (0, 0.10, 0.08), (0.52, 0.475, 0.50), 48, 24)
        blob("hair_fringe", (-0.05, -0.17, 0.36), (0.42, 0.33, 0.16))
        if style == "ponytail":
            blob("hair_tie", (0, 0.56, 0.22), (0.11, 0.11, 0.11), 14, 8)
            parts.append(core.capsule("hair_tail", spec.hair, (0, 0.66 * hh, cz + 0.16 * hh),
                                      (0, 0.74 * hh, cz - 0.30 * hh), 0.12 * hh, bone="Head",
                                      end_radius=0.05 * hh))
        elif style == "bun":
            blob("hair_bun", (0, 0.30, 0.56), (0.19, 0.19, 0.17), 16, 10)
    if spec.cowlick:
        parts.append(core.capsule("cowlick", spec.hair, (0.05 * hh, 0.18 * hh, cz + 0.50 * hh),
                                  (0.10 * hh, 0.27 * hh, cz + 0.66 * hh), 0.035 * hh,
                                  bone="Head", end_radius=0.012 * hh, segments=8))

    mesh = core.join(parts, spec.name)

    # ---- skeleton
    bones = [
        ("Hips", None, (0, 0, hip_z + 0.02 * B), (0, 0, hip_z + 0.12 * B)),
        ("Spine", "Hips", (0, 0, hip_z + 0.12 * B), (0, 0, chest_z)),
        ("Chest", "Spine", (0, 0, chest_z), (0, 0, neck_z)),
        ("Neck", "Chest", (0, 0, neck_z), (0, 0, B)),
        ("Head", "Neck", (0, 0, B), (0, 0, H)),
    ]
    for side, sx in (("Left", 1), ("Right", -1)):
        shoulder_x = sx * shoulder_w / 2
        elbow_x = shoulder_x + sx * upper_arm
        wrist_x = elbow_x + sx * lower_arm
        bones += [
            (f"{side}Shoulder", "Chest", (sx * 0.04 * B, 0, shoulder_z), (shoulder_x, 0, shoulder_z)),
            (f"{side}UpperArm", f"{side}Shoulder", (shoulder_x, 0, shoulder_z), (elbow_x, 0, shoulder_z)),
            (f"{side}LowerArm", f"{side}UpperArm", (elbow_x, 0, shoulder_z), (wrist_x, 0, shoulder_z)),
            (f"{side}Hand", f"{side}LowerArm", (wrist_x, 0, shoulder_z),
             (wrist_x + sx * hand_r * 1.5, 0, shoulder_z)),
            (f"{side}UpperLeg", "Hips", (sx * leg_x, 0, hip_z), (sx * leg_x, 0, knee_z)),
            (f"{side}LowerLeg", f"{side}UpperLeg", (sx * leg_x, 0, knee_z), (sx * leg_x, 0, ankle_z)),
            (f"{side}Foot", f"{side}LowerLeg", (sx * leg_x, 0, ankle_z), (sx * leg_x, -0.16 * B, 0.02 * B)),
        ]
    armature = core.build_armature(f"{spec.name}_rig", bones)
    core.bind(mesh, armature)
    return mesh, armature


def add_test_animations(armature) -> None:
    """Idle, Wave and Shrug: enough to prove that animation survives the trip
    into Godot and the review board. Not final motion."""
    anim = core.Animator(armature)
    arms_down = {"LeftUpperArm": (0, 76, 0), "RightUpperArm": (0, -76, 0),
                 "LeftLowerArm": (0, 6, 0), "RightLowerArm": (0, -6, 0)}

    def pose(**extra):
        merged = dict(arms_down)
        merged.update(extra)
        return merged

    # Idle: two-second breathing loop.
    anim.begin("Idle")
    anim.key(1, pose())
    anim.key(31, pose(Spine=(-1.5, 0, 0), Head=(2.0, 0, 1.5),
                      LeftUpperArm=(0, 72, 0), RightUpperArm=(0, -72, 0)),
             offsets={"Hips": (0, 0, -0.006)})
    anim.key(61, pose())
    anim.end()

    # Wave: right arm up, forearm swings.
    anim.begin("Wave")
    anim.key(1, pose())
    up = dict(RightUpperArm=(0, 38, 0), Head=(0, -6, 0), Spine=(0, -2, 0))
    for frame, swing in ((12, 55), (22, 20), (32, 55), (42, 20), (52, 55)):
        anim.key(frame, pose(RightLowerArm=(0, swing, 0), **up))
    anim.key(66, pose())
    anim.end()

    # Shrug: shoulders up, forearms out, head tilts. "How hard can it be?"
    anim.begin("Shrug")
    anim.key(1, pose())
    shrug = pose(LeftShoulder=(0, -16, 0), RightShoulder=(0, 16, 0),
                 LeftUpperArm=(0, 58, 0), RightUpperArm=(0, -58, 0),
                 LeftLowerArm=(0, -82, 0), RightLowerArm=(0, 82, 0),
                 Head=(-4, 9, 0), Spine=(-2, 0, 0))
    anim.key(11, shrug, offsets={"Hips": (0, 0, 0.004)})
    anim.key(38, shrug, offsets={"Hips": (0, 0, 0.004)})
    anim.key(52, pose())
    anim.end()

    anim.finish()


# Gate 2, step 1: three nerdy looks each for the man and the woman. Every look
# wears the temp badge on a lanyard, which is the hero's one constant.
LOOKS: dict[tuple[str, int], PersonSpec] = {
    ("man", 1): PersonSpec(  # hoodie developer
        name="", build="man", skin="skin_light", hair_style="curly", hair="hair_brown",
        glasses="round", frame="frame_black",
        top_style="hoodie", top="hoodie_lilac", top_dark="hoodie_lilac_dark",
        bottom="jeans_blue", shoes="shoe_white", lanyard="lanyard_teal"),
    ("man", 2): PersonSpec(  # pens in the pocket
        name="", build="man", skin="skin_light", hair_style="side_part", hair="hair_ginger",
        cowlick=True, glasses="square", frame="frame_black",
        top_style="shirt", top="shirt_sky", top_dark="shirt_sky_dark", pens=True,
        bottom="chino_sand", belt="belt_brown", socks="sock_red", shoes="shoe_brown",
        lanyard="lanyard_coral"),
    ("man", 3): PersonSpec(  # print tee, backpack, headphones
        name="", build="man", skin="skin_brown", hair_style="short", hair="hair_black",
        glasses="round", frame="frame_tortoise",
        top_style="tee", top="tee_teal", emblem="tee_yellow",
        bottom="jeans_dark", shoes="shoe_white", lanyard="lanyard_coral",
        backpack="bag_coral", headphones="headphone_dark"),
    ("woman", 1): PersonSpec(  # hoodie developer
        name="", build="woman", skin="skin_tan", hair_style="bun", hair="hair_black",
        glasses="round", frame="frame_red",
        top_style="hoodie", top="hoodie_teal", top_dark="hoodie_teal_dark",
        bottom="jeans_dark", shoes="shoe_white", lanyard="lanyard_coral"),
    ("woman", 2): PersonSpec(  # pens in the pocket
        name="", build="woman", skin="skin_light", hair_style="ponytail", hair="hair_blonde",
        glasses="square", frame="frame_tortoise",
        top_style="shirt", top="shirt_mint", top_dark="shirt_mint_dark", pens=True,
        bottom="trouser_charcoal", belt="belt_brown", socks="sock_yellow", shoes="shoe_brown",
        lanyard="lanyard_teal"),
    ("woman", 3): PersonSpec(  # print tee, backpack, headphones
        name="", build="woman", skin="skin_brown", hair_style="bob", hair="hair_brown",
        glasses="round", frame="frame_black",
        top_style="tee", top="tee_coral", emblem="tee_yellow",
        bottom="jeans_blue", shoes="shoe_white", lanyard="lanyard_teal",
        backpack="bag_lilac", headphones="headphone_dark"),
}


def export_look(build: str, number: int) -> None:
    """Build and export one Gate 2 look, e.g. ("woman", 2)."""
    args = core.parse_args()
    core.reset_scene()
    spec = replace(LOOKS[(build, number)], name=f"look_{build}_{number}")
    _mesh, rig = build_person(spec)
    add_test_animations(rig)
    core.export_glb(args.out, animations=True)
