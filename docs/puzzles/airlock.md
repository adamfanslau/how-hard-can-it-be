# Shift 4: the airlock

Workplace: Placebo Works (pharma lab). Status: puzzle approved as a greybox at Gate M on 2026-12-13 (M-03); the room's art approved at Gate 4 on 2026-12-13 (E-03). A second stage, with valves, was proposed on 2026-12-27 (PZ-2) and is not built: see the end.
Kind: escape.

## Briefing

> You only came in to empty the bins. Now you are on the wrong side of the airlock, and it has one
> rule: its two doors are never open at the same time. Brenda's note says: "It's easy, just walk
> through."

## Goal

Get out through the outer door.

## Verbs

Push (the crate), jump (over the bench), use (the inner door's handle). Nothing is carried.

## The room

Two halves: the lab, where the hero starts, and the airlock, with the way out.

| Part | What it does |
|---|---|
| Inner door | Between the lab and the airlock. Open while its handle is pulled down |
| Inner door handle | A lever on the lab wall, far from the door |
| Outer door | The way out. Open only while its pedal is held down and the inner door is shut |
| Outer door pedal | A floor plate in the airlock. On only while something heavy is on it |
| Crate | Starts in the lab. Fits through the inner door; cannot get over the bench |
| Step-over bench | A low wall with a bench on each side. The hero can climb over it either way |
| Crate button | In the lab. Sends the crate back to where it started |

Cables on the floor show what feeds the outer door: one from the pedal, and one from the inner
door that is lit only while the inner door is shut.

## The room's art

The room is drawn by `art/blender/env/airlock.py` and has to agree with the level
(`game/levels/airlock.tscn`): 10 by 6 metres, the doorway in the east wall, the partition at
x = 0.5 and the two benches. The lab's furniture stands against its west and south walls; the
airlock has nothing on its floor but a bin in the corner. The crate's way along the south side,
through the inner door and onto the pedal, is kept clear.

One thing the art adds to the puzzle: above its 1.2 m of solid panel the partition is glazed, up
to door height, everywhere except at the benches. The glass is solid, so the top of the wall can
no longer be walked along. The solution does not use it, and its test still passes.

## The "aha"

The crate has to go in through the inner door, but the outer door will not open until that door is
shut again, and its handle is on the lab side. So shut the door behind the crate and go in the
other way, over the bench.

What the player is likely to try first: climb into the airlock and stand on the pedal. The outer
door opens, and shuts again when they step off. So something has to stay on the pedal.

## Solution

1. Pull the inner door's handle. The inner door opens.
2. Push the crate through the inner door and onto the pedal. The outer door stays shut, because
   the inner door is open.
3. Go back into the lab and pull the handle again. The inner door shuts and the outer door opens.
4. Climb over the bench into the airlock.
5. Walk out.

## Softlock check

| State the player can reach | Way back |
|---|---|
| In the airlock with the inner door shut | Over the bench, from either side |
| Crate stuck against a wall or in a corner, in either half | Crate button in the lab returns it to its start |
| Crate left in the inner doorway | The door will not close on it: push it on, or use the crate button |
| Hero standing in a doorway when the door should shut | The door waits until the doorway is clear |
| Anything else | R restarts the shift |

Nothing is used up or locked by being used.

## Checked by

`game/tests/test_airlock.gd` plays the solution with scripted input, and checks the interlock and
the shortcut that must not work (standing on the pedal, then running for the door).

## Second stage: the pressure (PZ-2, approved 2026-12-27)

Built the same day as a plain addition for Adam to play: the fans and the panel are blocks,
and there are no new sounds. Art follows when it plays well.

New part: the valve and its pipes. This is where the game teaches them.

With the crate on the pedal and the inner door shut, the outer door still does not open, and a
second sticky note lands on the job sheet:

> PS: the outer door also wants the pressure the same on both sides. It's easy, there's a
> wheel. B.

### What is added to the room

| Part | Where | What it does |
|---|---|---|
| Mains valve | Lab, on the north wall under the WASH HANDS poster | Open at the start. Lets air into the pipes |
| Diverter | Airlock, against the partition | Sends the air out of its side, straight through the partition to the lab's fan, or on, to the airlock's fan. It has no shut position |
| Two fans | The lab's against the partition, the airlock's under the PRESSURE gauge | A fan runs while air reaches it, and a lamp on it is lit. A gauge of its own comes with the art |
| Pressure panel | Beside the outer door | A lamp for each side and a sign between them: not equal in red, equal in green. Equal is the outer door's third input |

Pipes run along the floor from the mains valve through the partition to the diverter, and from
there to each fan. Bands move along a pipe while it carries air, so the way it goes can be read.

### The "aha"

One supply and a diverter: only one fan can ever run. The two sides cannot both be high. They
can both be low: shut the mains.

What the player is likely to try first: the wheel Brenda mentions, the one in the airlock. It
swaps which fan runs, and the sign stays red. The mains valve is on the lab side, so the answer
is one more trip over the bench.

### Solution, after step 4 (the temp is in the airlock, and the outer door is still shut)

5. Climb back over the bench into the lab. Shut the mains valve: both fans stop, the sign turns
   green, and the outer door opens.
6. Climb over the bench again and walk out.

The valve can be shut at any time. A player who has understood the panel can shut it on the way
past at step 3 and save the trip.

### Softlock check

| State the player can reach | Way back |
|---|---|
| Mains shut, opened again, in any order with the doors | A valve turns both ways, as often as wanted. Nothing else depends on the air |
| Diverter either way | It only decides which fan runs |
| In the airlock, needing the mains valve | Over the bench, as before |

### As built

`Fan` and `Balance` (the panel: on while its two sides agree) are new parts. The second note comes when the pedal is down and the inner door shut. The first four
steps did not change; `game/tests/test_airlock.gd` checks that one fan runs whichever way the
diverter points, and that the outer door wants the pressure too. Their art was made on
2026-12-27 and waits for Adam's review: a fan has its blades in a cowl, a lamp, and a dial
whose hand swings over as it speeds up; the panel has a lamp and a name for each side (LAB,
LOCK) and an equals sign that is struck through while they differ. A fan whirrs while it
runs and the panel chimes when its sides come to agree.
