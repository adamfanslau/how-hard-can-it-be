"""Clips borrowed from a CC0 animation library, carried over to the heroes'
skeleton.

A library clip is read frame by frame on the library's own skeleton. For every
bone that has a counterpart, how far it has turned from its rest pose is found
in the room's axes, and the hero's bone is turned by the same amount from its
own rest pose. That works because both skeletons rest in a T-pose facing the
same way; the bones need not be the same length or lie the same way round.
The hips' travel is scaled by how high the hips are. The result is keyed with
the same animator as the hand-keyed clips, so it ends up as ordinary clips in
the hero's model.

The packs are in art/third_party/; see CREDITS.md.
"""

from __future__ import annotations

from pathlib import Path

import math

import bpy
from mathutils import Matrix

from . import core

PACKS = Path(__file__).resolve().parents[2] / "third_party"

# KayKit's Rig_Medium, by what its bones are called without the side.
KAYKIT = {
    "hips": "Hips", "spine": "Spine", "chest": "Chest", "head": "Head",
    "upperarm": "{}UpperArm", "lowerarm": "{}LowerArm", "wrist": "{}Hand",
    "upperleg": "{}UpperLeg", "lowerleg": "{}LowerLeg", "foot": "{}Foot",
}


def _pairs(source: bpy.types.Object, names: dict[str, str]) -> dict[str, str]:
    """Hero bone -> library bone. The side of a library bone is read from
    where it is, not from its name: +X is the left of a character facing -Y."""
    found = {}
    for bone in source.data.bones:
        stem = bone.name.split(".")[0]
        if stem not in names:
            continue
        x = (source.matrix_world @ bone.head_local).x
        found[names[stem].format("Left" if x > 0 else "Right")] = bone.name
    return found


def borrow(anim: core.Animator, pack: str, file: str, clips: dict[str, str],
           names: dict[str, str] = KAYKIT, lift_feet: tuple[str, ...] = (),
           arms_down: dict[str, float] | None = None,
           over: dict[str, Matrix] | None = None,
           add: dict[str, Matrix] | None = None) -> None:
    """Adds library clips to the hero: `clips` maps a clip in
    art/third_party/<pack>/<file> to the name it gets here. A clip named in
    `lift_feet` keeps the height of its feet above the floor (a jump); in the
    others the lowest foot is put on the floor. `arms_down` lowers the arms of
    a clip by so many degrees: the library's characters are wide and hold
    their arms well out, which the heroes need not.

    `over` and `add` make a new clip out of a library one, for what the
    library lacks: a walk with the arms holding a box. A hero bone in `over`
    takes that rotation instead of the library's, and one in `add` is turned
    by it on top of the library's. Both are written as a hand-keyed pose is
    (see moves.py), and what hangs from such a bone follows it."""
    over = over or {}
    add = add or {}
    scene = bpy.context.scene
    objects_before = set(bpy.data.objects)
    actions_before = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=str(PACKS / pack / file))
    added = [o for o in bpy.data.objects if o not in objects_before]
    source = next(o for o in added if o.type == "ARMATURE")
    actions = [a for a in bpy.data.actions if a not in actions_before]
    for track in list(source.animation_data.nla_tracks):
        source.animation_data.nla_tracks.remove(track)

    target = anim.arm
    pairs = _pairs(source, names)
    world = source.matrix_world
    turn_world = world.to_quaternion().to_matrix()
    rest = {hero: (turn_world @ source.data.bones[lib].matrix_local.to_3x3()).normalized()
            for hero, lib in pairs.items()}
    hips_rest = world @ source.data.bones[pairs["Hips"]].head_local
    hero_hips = target.data.bones["Hips"].head_local
    size = hero_hips.z / hips_rest.z
    feet = [pairs[f"{side}Foot"] for side in ("Left", "Right")]
    floor = min((world @ source.data.bones[f].tail_local).z for f in feet)
    order = [bone.name for bone in target.data.bones]  # parents come first

    for wanted, new_name in clips.items():
        action = next(a for a in actions if a.name == wanted or a.name.startswith(wanted + "_"))
        source.animation_data.action = action
        if getattr(action, "slots", None):
            source.animation_data.action_slot = action.slots[0]
        first, last = (int(round(f)) for f in action.frame_range)
        lower = math.radians((arms_down or {}).get(wanted, 0.0))
        anim.begin(new_name)
        for frame in range(first, last + 1):
            scene.frame_set(frame)
            theirs: dict[str, Matrix] = {}  # how far each bone has turned in the library
            turned: dict[str, Matrix] = {}  # and here, which differs below a changed bone
            rotations: dict[str, Matrix] = {}
            for name in order:
                parent = target.data.bones[name].parent
                their_parent = theirs[parent.name] if parent else Matrix.Identity(3)
                carried = turned[parent.name] if parent else Matrix.Identity(3)
                if name in pairs:
                    now = (turn_world @ source.pose.bones[pairs[name]].matrix.to_3x3()).normalized()
                    theirs[name] = now @ rest[name].inverted()
                    if lower and name.endswith("UpperArm"):
                        side = 1.0 if name.startswith("Left") else -1.0
                        theirs[name] = Matrix.Rotation(side * lower, 3, "Y") @ theirs[name]
                else:
                    theirs[name] = their_parent
                local = their_parent.inverted() @ theirs[name]
                if name in over:
                    local = over[name]
                if name in add:
                    local = add[name] @ local
                turned[name] = carried @ local
                rotations[name] = local
            hips_now = world @ source.pose.bones[pairs["Hips"]].head
            travel = (hips_now - hips_rest) * size
            lowest = min(min((world @ source.pose.bones[f].head).z,
                             (world @ source.pose.bones[f].tail).z) for f in feet)
            lift = max(lowest - floor, 0.0) * size if wanted in lift_feet else 0.0
            anim.key(frame - first + 1, rotations, offsets={"Hips": tuple(travel)},
                     plant=True, lift=lift)
        anim.end()
        print(f"[borrow] {wanted} -> {new_name}: {last - first + 1} frames")

    for obj in added:
        bpy.data.objects.remove(obj)
    for action in actions:
        bpy.data.actions.remove(action)
    scene.frame_set(1)
