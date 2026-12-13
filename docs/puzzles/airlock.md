# Shift 2: the airlock

Workplace: Placebo Works (pharma lab; working name). Status: puzzle approved as a greybox at Gate M on 2026-12-13 (M-03); the room's art is in review at Gate 4 (E-03).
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
