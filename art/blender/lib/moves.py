"""The heroes' animation clips, keyed by hand on the shared skeleton.

A pose is written in plain terms (how far a leg swings forward, how much a knee
bends) and turned into bone rotations here. Walking poses are mirrored for the
other foot, and the feet are planted on the floor by the animator.

Angles are degrees. The character faces -Y; +X is its left.
"""

from __future__ import annotations

import math

from mathutils import Matrix

from . import borrow, core

# Clips that repeat. Every other clip plays once. The game reads this list from
# game/actors/hero.gd, which must match.
LOOPS = ("Idle", "Walk", "Run", "Fall", "Push", "Carry", "Idle_b", "Walk_b", "Run_b", "Fall_b",
         "Push_b", "Carry_b", "CarryIdle_b", "Pull_b", "Hold_b")

# Clips borrowed from KayKit's Character Animations (CC0) for the livelier
# movement proposed at Gate A: file -> {its clip: the name here}. A clip named
# <X>_b stands in for the hand-keyed <X> when the game runs with --moves=b.
BORROWED = {
    "Rig_Medium_General.glb": {"Idle_B": "Idle_b", "Interact": "Use_b", "PickUp": "PickUp_b"},
    "Rig_Medium_MovementBasic.glb": {
        "Walking_A": "Walk_b", "Running_A": "Run_b", "Jump_Start": "Jump_b",
        "Jump_Idle": "Fall_b", "Jump_Land": "Land_b",
    },
    "Rig_Medium_Simulation.glb": {"Cheering": "Celebrate_b", "Waving": "Wave_b"},
}

HANG = 76.0  # how far an arm drops from the T-pose to hang at the side
_FLIP = Matrix.Diagonal((-1.0, 1.0, 1.0))


def _turn(x: float = 0.0, y: float = 0.0, z: float = 0.0) -> Matrix:
    """Rotation about X, then Y, then Z, in fixed axes."""
    rx = Matrix.Rotation(math.radians(x), 3, "X")
    ry = Matrix.Rotation(math.radians(y), 3, "Y")
    rz = Matrix.Rotation(math.radians(z), 3, "Z")
    return rz @ ry @ rx


def arm(side: str, swing: float = 0.0, lower: float = HANG, elbow: float = 0.0,
        forearm_up: float = 0.0) -> dict[str, Matrix]:
    """`lower`: 0 is the T-pose, 76 hangs at the side, negative reaches up.
    `swing`: the lowered arm swung forward. `elbow`: the forearm bent forward.
    `forearm_up`: the forearm raised outwards, as in a shrug or a wave."""
    s = 1.0 if side == "Left" else -1.0
    return {
        f"{side}UpperArm": _turn(x=-swing) @ _turn(y=s * lower),
        f"{side}LowerArm": _turn(z=-s * elbow) @ _turn(y=s * (6.0 - forearm_up)),
    }


def leg(side: str, swing: float = 0.0, knee: float = 0.0, pitch: float = 0.0) -> dict[str, Matrix]:
    """`swing`: thigh forward. `knee`: bend. `pitch`: the foot against the
    floor, toes down positive, whatever the leg is doing."""
    return {
        f"{side}UpperLeg": _turn(x=-swing),
        f"{side}LowerLeg": _turn(x=knee),
        f"{side}Foot": _turn(x=pitch + swing - knee),
    }


def pose(hips=(0, 0, 0), spine=(0, 0, 0), chest=(0, 0, 0), head=(0, 0, 0),
         shrug: float = 0.0, left_arm: dict | None = None, right_arm: dict | None = None,
         left_leg: dict | None = None, right_leg: dict | None = None,
         arms: dict | None = None, legs: dict | None = None) -> dict[str, Matrix]:
    """A whole-body pose. `arms` and `legs` set both sides at once. A body part
    leans forward with positive x, tilts with y and turns left with positive z."""
    result = {"Hips": _turn(*hips), "Spine": _turn(*spine), "Chest": _turn(*chest),
              "Head": _turn(*head),
              "LeftShoulder": _turn(y=-shrug), "RightShoulder": _turn(y=shrug)}
    result.update(arm("Left", **(left_arm or arms or {})))
    result.update(arm("Right", **(right_arm or arms or {})))
    result.update(leg("Left", **(left_leg or legs or {})))
    result.update(leg("Right", **(right_leg or legs or {})))
    return result


def mirror(original: dict[str, Matrix]) -> dict[str, Matrix]:
    """The same pose with left and right swapped."""
    swapped = {}
    for bone, turn in original.items():
        if bone.startswith("Left"):
            bone = "Right" + bone[4:]
        elif bone.startswith("Right"):
            bone = "Left" + bone[5:]
        swapped[bone] = _FLIP @ turn @ _FLIP
    return swapped


def add_animations(armature, body_height: float) -> None:
    B = body_height
    # Heel and toe under each foot: what the animator keeps on the floor.
    ground = {f"{side}Foot": [(sx * 0.09 * B, 0.07 * B, 0.0), (sx * 0.09 * B, -0.19 * B, 0.0)]
              for side, sx in (("Left", 1), ("Right", -1))}
    anim = core.Animator(armature, ground_points=ground)
    stand = pose()

    # Idle: a two-second breath.
    anim.begin("Idle")
    anim.key(1, stand)
    anim.key(31, pose(spine=(-1.5, 0, 0), head=(2, 0, 1.5), arms=dict(lower=72)),
             offsets={"Hips": (0, 0, -0.004)})
    anim.key(61, stand)
    anim.end()

    # Walk: left foot lands, right leg passes, then the mirror image.
    contact = pose(hips=(3, 0, -6), spine=(2, 0, 9), head=(0, 0, -3),
                   left_leg=dict(swing=30, knee=5, pitch=-15),
                   right_leg=dict(swing=-25, knee=18, pitch=25),
                   left_arm=dict(swing=-22, elbow=12), right_arm=dict(swing=26, elbow=22))
    passing = pose(hips=(3, 2, 0), spine=(2, -2, 0),
                   left_leg=dict(swing=2, knee=6),
                   right_leg=dict(swing=12, knee=58, pitch=15),
                   left_arm=dict(swing=0, elbow=10), right_arm=dict(swing=4, elbow=14))
    anim.begin("Walk")
    for frame, step in ((1, contact), (5, passing), (9, mirror(contact)), (13, mirror(passing)),
                        (17, contact)):
        anim.key(frame, step, plant=True)
    anim.end()

    # Run: leaning in, elbows bent, both feet off the floor between steps.
    contact = pose(hips=(10, 0, -8), spine=(6, 0, 12), head=(-8, 0, -4),
                   left_leg=dict(swing=38, knee=22, pitch=-5),
                   right_leg=dict(swing=-30, knee=75, pitch=30),
                   left_arm=dict(swing=-45, elbow=80), right_arm=dict(swing=50, elbow=95))
    flight = pose(hips=(12, 0, 0), spine=(6, 0, 0), head=(-8, 0, 0),
                  left_leg=dict(swing=-28, knee=12, pitch=35),
                  right_leg=dict(swing=50, knee=85, pitch=10),
                  left_arm=dict(swing=10, elbow=85), right_arm=dict(swing=0, elbow=85))
    anim.begin("Run")
    for frame, step, lift in ((1, contact, 0.0), (4, flight, 0.035), (7, mirror(contact), 0.0),
                              (10, mirror(flight), 0.035), (13, contact, 0.0)):
        anim.key(frame, step, plant=True, lift=lift)
    anim.end()

    # Jump: spring out of a crouch and stretch, then start to tuck.
    anim.begin("Jump")
    anim.key(1, pose(hips=(12, 0, 0), legs=dict(swing=35, knee=70, pitch=10),
                     arms=dict(swing=-40, elbow=30)), plant=True)
    anim.key(4, pose(hips=(-4, 0, 0), spine=(-6, 0, 0), head=(-6, 0, 0),
                     legs=dict(swing=-8, knee=4, pitch=35), arms=dict(lower=-50, swing=15)))
    anim.key(12, pose(legs=dict(swing=25, knee=45, pitch=20), arms=dict(lower=-25, swing=15)))
    anim.end()

    # Fall: arms out, legs pedalling a little.
    falling = pose(spine=(6, 0, 4), head=(10, 0, 0),
                   left_leg=dict(swing=40, knee=70, pitch=15),
                   right_leg=dict(swing=-12, knee=38, pitch=25),
                   left_arm=dict(lower=-34, swing=10, elbow=55),
                   right_arm=dict(lower=-8, swing=-10, elbow=35))
    anim.begin("Fall")
    anim.key(1, falling)
    anim.key(7, mirror(falling))
    anim.key(13, falling)
    anim.end()

    # Land: drop into a deep crouch and stand up.
    anim.begin("Land")
    anim.key(1, pose(hips=(18, 0, 0), spine=(8, 0, 0), head=(-10, 0, 0),
                     legs=dict(swing=55, knee=100), arms=dict(lower=50, swing=20, elbow=20)),
             plant=True)
    anim.key(4, pose(hips=(12, 0, 0), spine=(5, 0, 0), legs=dict(swing=40, knee=72),
                     arms=dict(lower=60, swing=10, elbow=15)), plant=True)
    anim.key(11, stand, plant=True)
    anim.end()

    # Push: leaning hard into something heavy, taking slow steps.
    def pushing(left_leg: dict, right_leg: dict, dip: float) -> dict[str, Matrix]:
        return pose(hips=(8, 0, 0), spine=(18 + dip, 0, 0), chest=(8, 0, 0), head=(-22, 0, 0),
                    arms=dict(swing=112, elbow=14), left_leg=left_leg, right_leg=right_leg)

    contact = pushing(dict(swing=30, knee=30, pitch=0), dict(swing=-38, knee=10, pitch=30), 3)
    passing = pushing(dict(swing=4, knee=16, pitch=0), dict(swing=14, knee=62, pitch=10), 0)
    anim.begin("Push")
    for frame, step in ((1, contact), (6, passing), (11, mirror(contact)), (16, mirror(passing)),
                        (21, contact)):
        anim.key(frame, step, plant=True)
    anim.end()

    # Carry: a box held against the belly, leaning back, short steps.
    def carrying(left_leg: dict, right_leg: dict, sway: float) -> dict[str, Matrix]:
        return pose(hips=(0, 0, -sway), spine=(-7, 0, sway), head=(4, 0, 0),
                    arms=dict(lower=70, swing=18, elbow=88), left_leg=left_leg,
                    right_leg=right_leg)

    contact = carrying(dict(swing=22, knee=6, pitch=-10), dict(swing=-18, knee=14, pitch=18), 4)
    passing = carrying(dict(swing=2, knee=6), dict(swing=10, knee=46, pitch=10), 0)
    anim.begin("Carry")
    for frame, step in ((1, contact), (5, passing), (9, mirror(contact)), (13, mirror(passing)),
                        (17, contact)):
        anim.key(frame, step, plant=True)
    anim.end()

    # PullLever: reach up with the right hand, haul down with the whole body.
    reach = pose(spine=(-4, 0, 6), head=(-12, 0, 0),
                 right_arm=dict(swing=128, elbow=6), left_arm=dict(lower=66, swing=-10))
    pull = pose(hips=(8, 0, 0), spine=(6, 0, 4), head=(6, 0, 0),
                legs=dict(swing=24, knee=46), right_arm=dict(swing=52, elbow=42),
                left_arm=dict(lower=58, swing=-18, elbow=20))
    anim.begin("PullLever")
    anim.key(1, stand, plant=True)
    anim.key(8, reach, plant=True)
    anim.key(13, reach, plant=True)
    anim.key(19, pull, plant=True)
    anim.key(27, pull, plant=True)
    anim.key(38, stand, plant=True)
    anim.end()

    # PressButton: point, poke, withdraw.
    point = pose(spine=(4, 0, 10), head=(4, 0, -6), right_arm=dict(swing=78, elbow=10))
    poke = pose(spine=(10, 0, 15), head=(2, 0, -10), right_arm=dict(swing=84, elbow=0))
    anim.begin("PressButton")
    anim.key(1, stand)
    anim.key(7, point)
    anim.key(10, poke)
    anim.key(14, point)
    anim.key(24, stand)
    anim.end()

    # Shrug: shoulders up, forearms out, head tilted. "How hard can it be?"
    shrugging = pose(shrug=16, spine=(-2, 0, 0), head=(-4, 9, 0),
                     arms=dict(lower=58, forearm_up=88))
    anim.begin("Shrug")
    anim.key(1, stand)
    anim.key(11, shrugging, offsets={"Hips": (0, 0, 0.004)})
    anim.key(38, shrugging, offsets={"Hips": (0, 0, 0.004)})
    anim.key(52, stand)
    anim.end()

    # Wave: right arm up, forearm swinging.
    anim.begin("Wave")
    anim.key(1, stand)
    for frame, forearm in ((12, 61), (22, 26), (32, 61), (42, 26), (52, 61)):
        anim.key(frame, pose(spine=(0, -2, 0), head=(0, -6, 0),
                             right_arm=dict(lower=-38, forearm_up=forearm)))
    anim.key(66, stand)
    anim.end()

    # Celebrate: two hops with both arms in the air.
    crouch = pose(hips=(8, 0, 0), legs=dict(swing=30, knee=60), arms=dict(lower=40, swing=-15))
    up = pose(spine=(-5, 0, 0), head=(-10, 0, 0), legs=dict(swing=-5, knee=8, pitch=30),
              arms=dict(lower=-58, elbow=12))
    down = pose(hips=(5, 0, 0), head=(-6, 0, 0), legs=dict(swing=20, knee=40),
                arms=dict(lower=-48, elbow=25))
    cheer = pose(spine=(-4, 0, 0), head=(-10, 0, 0), arms=dict(lower=-60, elbow=10))
    anim.begin("Celebrate")
    anim.key(1, stand, plant=True)
    anim.key(6, crouch, plant=True)
    anim.key(11, up, plant=True, lift=0.10)
    anim.key(16, down, plant=True)
    anim.key(21, up, plant=True, lift=0.07)
    anim.key(26, down, plant=True)
    anim.key(32, cheer, plant=True)
    anim.key(42, cheer, plant=True)
    anim.key(52, stand, plant=True)
    anim.end()

    # Fail: a startled hop, then a slump and a slow shake of the head.
    jolt = pose(spine=(-8, 0, 0), head=(-12, 0, 0), shrug=14,
                left_leg=dict(swing=18, knee=34), right_leg=dict(swing=4, knee=20),
                arms=dict(lower=22, swing=10, elbow=35))

    def slump(look: float) -> dict[str, Matrix]:
        return pose(hips=(3, 0, 0), spine=(10, 0, 0), chest=(6, 0, 0), head=(9, 0, look),
                    shrug=-6, legs=dict(swing=10, knee=20), arms=dict(lower=84, swing=14))

    anim.begin("Fail")
    anim.key(1, stand, plant=True)
    anim.key(5, jolt, plant=True, lift=0.05)
    anim.key(10, jolt, plant=True)
    anim.key(20, slump(0), plant=True)
    for frame, look in ((28, 16), (35, -16), (42, 12), (49, 0)):
        anim.key(frame, slump(look), plant=True)
    anim.key(62, stand, plant=True)
    anim.end()

    # Climb: hands on the edge, a knee up, and stand. The game carries the
    # body up and onto the ledge while it plays.
    anim.begin("Climb")
    anim.key(1, pose(spine=(-4, 0, 0), head=(-14, 0, 0), arms=dict(swing=150, elbow=12),
                     left_leg=dict(swing=8, knee=14, pitch=30),
                     right_leg=dict(swing=-6, knee=20, pitch=30)))
    anim.key(6, pose(hips=(10, 0, 0), spine=(16, 0, 0), head=(-18, 0, 0),
                     arms=dict(swing=62, elbow=58),
                     left_leg=dict(swing=88, knee=104, pitch=10),
                     right_leg=dict(swing=-10, knee=24, pitch=35)))
    anim.key(10, pose(hips=(14, 0, 0), spine=(12, 0, 0), head=(-12, 0, 0),
                      arms=dict(lower=58, swing=24, elbow=30),
                      left_leg=dict(swing=62, knee=92), right_leg=dict(swing=40, knee=84)),
             plant=True)
    anim.key(14, stand, plant=True)
    anim.end()

    for file, clips in BORROWED.items():
        borrow.borrow(anim, "kaykit_animations", file, clips,
                      lift_feet=("Jump_Start", "Jump_Idle", "Cheering"),
                      arms_down={"Idle_B": 8, "Walking_A": 16, "Running_A": 10,
                                 "Jump_Start": 18, "Jump_Idle": 28, "Jump_Land": 14})

    # What the library lacks is made from what it has: its walk and its idle
    # with the arms and the lean of the hand-keyed clips above.
    still = Matrix.Identity(3)
    hands = {"LeftHand": still, "RightHand": still}
    holding = {**arm("Left", lower=70, swing=18, elbow=88),
               **arm("Right", lower=70, swing=18, elbow=88), **hands}
    shoving = {**arm("Left", swing=114, elbow=14), **arm("Right", swing=114, elbow=14), **hands}
    walk, idle = "Rig_Medium_MovementBasic.glb", "Rig_Medium_General.glb"
    borrow.borrow(anim, "kaykit_animations", walk, {"Walking_A": "Push_b"}, over=shoving,
                  add={"Spine": _turn(x=27), "Chest": _turn(x=10), "Head": _turn(x=-32)})
    borrow.borrow(anim, "kaykit_animations", walk, {"Walking_A": "Carry_b"}, over=holding,
                  add={"Spine": _turn(x=-7), "Head": _turn(x=5)})
    borrow.borrow(anim, "kaykit_animations", idle, {"Idle_B": "CarryIdle_b"}, over=holding,
                  add={"Spine": _turn(x=-5), "Head": _turn(x=4)})
    # Standing with the hands on a crate.
    borrow.borrow(anim, "kaykit_animations", idle, {"Idle_B": "Hold_b"}, over=shoving,
                  add={"Spine": _turn(x=16), "Chest": _turn(x=6), "Head": _turn(x=-20)})
    # Pulling: the library's walk backwards, leaning away from what is held.
    borrow.borrow(anim, "kaykit_animations", "Rig_Medium_MovementAdvanced.glb",
                  {"Walking_Backwards": "Pull_b"},
                  over={**arm("Left", swing=84, elbow=10), **arm("Right", swing=84, elbow=10),
                        **hands},
                  add={"Spine": _turn(x=-12), "Head": _turn(x=10)})
    anim.finish()
