"""Parametric cartoon person: large head, small body, casual clothes.

One function builds the mesh, a humanoid skeleton and a few test animations.
The man and the woman share the skeleton; only the meshes differ. Bone names
follow Godot's SkeletonProfileHumanoid so library animations can be retargeted.

Facing -Y, so the character's left is +X.
"""

from __future__ import annotations

import math
from dataclasses import dataclass

from . import core


@dataclass
class PersonSpec:
    name: str
    height: float = 1.2
    head_ratio: float = 0.36  # head height as a share of total height
    build: str = "man"  # "man" or "woman": shoulder and hip shape
    hair_style: str = "short"  # "short", "bob" or "ponytail"
    skin: str = "skin_light"
    hair: str = "hair_brown"
    top: str = "tee_teal"
    bottom: str = "jeans_blue"
    shoes: str = "shoe_white"
    long_sleeves: bool = False


def build_person(spec: PersonSpec):
    """Returns (mesh_object, armature_object)."""
    H = spec.height
    hh = H * spec.head_ratio  # head height
    B = H - hh  # body height, floor to chin
    woman = spec.build == "woman"

    # ---- key heights and widths, as shares of body height
    ankle_z = 0.07 * B
    hip_z = 0.46 * B
    knee_z = (hip_z + ankle_z) / 2
    shoulder_z = 0.87 * B
    chest_z = 0.70 * B
    neck_z = 0.94 * B
    shoulder_w = 0.36 * B  # joint to joint; part of the shared skeleton, same for both
    hip_w = (0.36 if woman else 0.34) * B
    depth = 0.23 * B
    leg_x = 0.09 * B
    leg_r = 0.078 * B
    arm_r = 0.058 * B
    upper_arm = 0.20 * B
    lower_arm = 0.17 * B
    hand_r = 0.075 * B

    parts = []

    # ---- legs and feet
    for side, sx in (("Left", 1), ("Right", -1)):
        x = sx * leg_x
        parts.append(core.capsule(f"upper_leg_{side}", spec.bottom,
                                  (x, 0, hip_z), (x, 0, knee_z), leg_r * 1.05,
                                  bone=f"{side}UpperLeg", end_radius=leg_r))
        parts.append(core.capsule(f"lower_leg_{side}", spec.bottom,
                                  (x, 0, knee_z), (x, 0, ankle_z + 0.01 * B), leg_r,
                                  bone=f"{side}LowerLeg", end_radius=leg_r * 0.92))
        parts.append(core.rounded_box(f"foot_{side}", spec.shoes,
                                      (x, -0.055 * B, 0.0525 * B),
                                      (0.16 * B, 0.28 * B, 0.105 * B), 0.045 * B,
                                      bone=f"{side}Foot"))

    # ---- pelvis and torso
    parts.append(core.rounded_box("pelvis", spec.bottom, (0, 0, hip_z + 0.03 * B),
                                  (hip_w, depth * 0.98, 0.17 * B), 0.06 * B, bone="Hips"))
    torso_bottom = hip_z + 0.06 * B
    torso_top = 0.975 * B
    torso = core.rounded_box("torso", spec.top,
                             (0, 0, (torso_bottom + torso_top) / 2),
                             (shoulder_w + (0.035 if woman else 0.075) * B, depth,
                              torso_top - torso_bottom),
                             0.075 * B,
                             taper_top=0.96 if woman else 1.0,
                             taper_bottom=0.92 if woman else 0.86)
    core.weight_by_height(torso, [(hip_z + 0.08 * B, "Hips"),
                                  ((hip_z + chest_z) / 2, "Spine"),
                                  (shoulder_z, "Chest")])
    parts.append(torso)

    # ---- arms, in T-pose along X
    for side, sx in (("Left", 1), ("Right", -1)):
        shoulder_x = sx * shoulder_w / 2
        elbow_x = shoulder_x + sx * upper_arm
        wrist_x = elbow_x + sx * lower_arm
        sleeve_end = elbow_x if spec.long_sleeves else shoulder_x + sx * upper_arm * 0.55
        parts.append(core.capsule(f"sleeve_{side}", spec.top,
                                  (shoulder_x, 0, shoulder_z), (sleeve_end, 0, shoulder_z),
                                  arm_r * 1.25, bone=f"{side}UpperArm"))
        if not spec.long_sleeves:
            parts.append(core.capsule(f"upper_arm_{side}", spec.skin,
                                      (shoulder_x, 0, shoulder_z), (elbow_x, 0, shoulder_z),
                                      arm_r, bone=f"{side}UpperArm"))
        parts.append(core.capsule(f"lower_arm_{side}",
                                  spec.top if spec.long_sleeves else spec.skin,
                                  (elbow_x, 0, shoulder_z), (wrist_x, 0, shoulder_z),
                                  arm_r * (1.2 if spec.long_sleeves else 1.0),
                                  bone=f"{side}LowerArm",
                                  end_radius=arm_r * (1.1 if spec.long_sleeves else 0.9)))
        parts.append(core.ellipsoid(f"hand_{side}", spec.skin,
                                    (wrist_x + sx * hand_r * 0.7, 0, shoulder_z),
                                    (hand_r, hand_r * 0.85, hand_r * 0.75),
                                    bone=f"{side}Hand", segments=14, rings=8))

    # ---- neck and head
    parts.append(core.capsule("neck", spec.skin, (0, 0, neck_z - 0.02 * B),
                              (0, 0, B + 0.06 * hh), 0.085 * B, bone="Neck"))
    rx, ry, rz = 0.49 * hh, 0.46 * hh, 0.50 * hh
    head_c = (0.0, 0.0, B + rz)
    parts.append(core.ellipsoid("head", spec.skin, head_c, (rx, ry, rz), bone="Head",
                                segments=48, rings=24))

    def on_face(x: float, z: float, lift: float = 0.0) -> tuple[float, float, float]:
        """Point on the front of the head at offset (x, z) from the head centre,
        in head-height units, pushed out by `lift`."""
        px, pz = x * hh, z * hh
        inside = max(0.0, 1.0 - (px / rx) ** 2 - (pz / rz) ** 2)
        return (px, -ry * math.sqrt(inside) - lift * hh, head_c[2] + pz)

    for side, sx in (("L", 1), ("R", -1)):
        ex, ez = sx * 0.17, -0.04
        parts.append(core.ellipsoid(f"eye_{side}", "eye_dark", on_face(ex, ez, -0.006),
                                    (0.058 * hh, 0.03 * hh, 0.08 * hh), bone="Head",
                                    segments=16, rings=10))
        parts.append(core.ellipsoid(f"glint_{side}", "eye_white",
                                    on_face(ex + 0.018, ez + 0.03, 0.012),
                                    (0.018 * hh, 0.012 * hh, 0.02 * hh), bone="Head",
                                    segments=10, rings=6))
        brow = core.capsule(f"brow_{side}", spec.hair,
                            on_face(ex - sx * 0.055, ez + 0.135 + 0.012, 0.004),
                            on_face(ex + sx * 0.06, ez + 0.135, 0.004),
                            0.014 * hh, bone="Head", segments=8)
        parts.append(brow)
        parts.append(core.ellipsoid(f"ear_{side}", spec.skin,
                                    (sx * rx * 0.985, 0.03 * hh, head_c[2] - 0.06 * hh),
                                    (0.035 * hh, 0.065 * hh, 0.085 * hh), bone="Head",
                                    segments=12, rings=8))
    parts.append(core.ellipsoid("nose", spec.skin, on_face(0, -0.13, 0.012),
                                (0.04 * hh, 0.04 * hh, 0.035 * hh), bone="Head",
                                segments=12, rings=8))
    # A small smile: short capsule segments along an arc.
    smile = [(-0.085, -0.245), (-0.045, -0.268), (0.0, -0.276), (0.045, -0.268), (0.085, -0.245)]
    for i, (a, b) in enumerate(zip(smile, smile[1:])):
        parts.append(core.capsule(f"smile_{i}", "mouth", on_face(*a, 0.002), on_face(*b, 0.002),
                                  0.011 * hh, bone="Head", segments=8))

    # ---- hair: closed shapes that intersect the head, so the hairline is the
    # curve where the two surfaces meet.
    cz = head_c[2]
    if spec.hair_style == "short":
        parts.append(core.ellipsoid("hair_cap", spec.hair, (0, 0.10 * hh, cz + 0.10 * hh),
                                    (0.505 * hh, 0.465 * hh, 0.475 * hh), bone="Head",
                                    segments=48, rings=24))
        parts.append(core.ellipsoid("hair_quiff", spec.hair, (0.03 * hh, -0.15 * hh, cz + 0.405 * hh),
                                    (0.38 * hh, 0.31 * hh, 0.13 * hh), bone="Head",
                                    segments=20, rings=10))
    else:
        parts.append(core.ellipsoid("hair_cap", spec.hair, (0, 0.09 * hh, cz + 0.03 * hh),
                                    (0.565 * hh, 0.50 * hh, 0.555 * hh), bone="Head",
                                    segments=48, rings=24))
        parts.append(core.ellipsoid("hair_fringe", spec.hair, (-0.05 * hh, -0.17 * hh, cz + 0.36 * hh),
                                    (0.42 * hh, 0.33 * hh, 0.16 * hh), bone="Head",
                                    segments=20, rings=10))
        if spec.hair_style == "ponytail":
            parts.append(core.ellipsoid("hair_tie", spec.hair, (0, 0.56 * hh, cz + 0.22 * hh),
                                        (0.11 * hh, 0.11 * hh, 0.11 * hh), bone="Head",
                                        segments=14, rings=8))
            parts.append(core.capsule("hair_tail", spec.hair, (0, 0.66 * hh, cz + 0.16 * hh),
                                      (0, 0.74 * hh, cz - 0.30 * hh), 0.12 * hh, bone="Head",
                                      end_radius=0.05 * hh))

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


# Gate 0 blockouts: the same man and woman at three head sizes.
BLOCKOUT_HEAD_RATIOS = {"a": 0.42, "b": 0.36, "c": 0.30}


def export_blockout(build: str, option: str) -> None:
    """Build and export one Gate 0 blockout, e.g. ("woman", "b")."""
    args = core.parse_args()
    core.reset_scene()
    look = dict(hair_style="short", skin="skin_light", hair="hair_brown",
                top="tee_teal", bottom="jeans_blue", shoes="shoe_white")
    if build == "woman":
        look = dict(hair_style="bob", skin="skin_tan", hair="hair_black",
                    top="tee_coral", bottom="jeans_dark", shoes="shoe_white")
    spec = PersonSpec(name=f"blockout_{build}_{option}", build=build,
                      head_ratio=BLOCKOUT_HEAD_RATIOS[option], **look)
    _mesh, rig = build_person(spec)
    add_test_animations(rig)
    core.export_glb(args.out, animations=True)
