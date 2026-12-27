# Shift 3: the dish

Workplace: Upwards Space Agency. Status: puzzle approved as a greybox at Gate M on 2026-12-13 (M-04); the room's art approved at Gate 4 on 2026-12-13 (E-04). A second stage, with gears, was proposed on 2026-12-27 (PZ-3) and is not built: see the end.
Kind: machine start and escape combined.

## Briefing

> Your job today is to "point the dish at the sky". The dish is upstairs. The goods lift runs off
> a fuse. There is one fuse. Pat's note says: "It's easy. The fuse does both."

## Goal

Get the dish running, then leave through the door, which only opens while the dish runs.

## Verbs

Push (the crate), jump (the stairs), carry (the fuse), use (fuse boxes, handles). All four verbs
from the first two shifts, plus one new part: the goods lift.

## The room

A ground floor and an upper deck 1.8 m up. Stairs lead to the deck; the hero can climb them, the
crate cannot.

| Part | Where | What it does |
|---|---|---|
| Goods lift | Beside the deck | Up while it has power and its handle is pulled; otherwise down. Carries whatever is on it |
| Lift fuse box | Ground floor | Powers the lift while the fuse is in it. The fuse starts here |
| Lift handle | Ground floor, in reach of the lift's edge | A lever. On or off |
| Dish | Deck | Runs while all three of its inputs are on. Running opens the exit door |
| Dish fuse box | Deck | Starts empty |
| Start handle | Deck | A lever |
| Brake pedal | Deck | A floor plate. On only while something heavy is on it |
| Crate | Ground floor | Heavy enough for the pedal. Needs the lift to get upstairs |
| Crate button | Ground floor | Sends the crate back to where it started |
| Exit door | Ground floor | Open while the dish runs |

## The room's art

The room is drawn by `art/blender/env/dish.py` and has to agree with the level
(`game/levels/dish.tscn`): 11 by 7 metres and 4.2 high, the doorway in the east wall, the deck
and the two steps. Furniture stands against the west and north walls of the ground floor. The
floor between the crate, the lift, the foot of the deck and the door is kept clear, and so is the
whole deck: the only thing added up there is a handrail on the stretch of edge nobody needs to
step off.

The dish is a `Machine` with the model `dish`: a cabinet with the status lights, and the dish on
a mast above the walls. It turns while the machine runs.

## The "aha"

There is one fuse and two fuse boxes. The dish needs the fuse, but the moment the fuse leaves the
lift's box the lift is dead, and the crate has not gone up yet. So the order matters: use the lift
for the crate first, then rob the lift of its fuse and carry it up the stairs.

What the player is likely to try first: take the fuse straight up to the dish. Then the pedal
needs a weight, the crate cannot climb the stairs, and the lift no longer works. Nothing is lost:
the fuse comes out again and goes back downstairs.

## Solution

1. Push the crate onto the lift. Pull the lift handle: the lift goes up with the crate.
2. Go up (ride the lift, or take the stairs). Push the crate off the lift, along the deck and onto
   the brake pedal.
3. Go down. Take the fuse out of the lift's fuse box. The lift sinks.
4. Carry the fuse up the stairs and put it in the dish's fuse box.
5. Pull the start handle. The dish runs and the exit door opens.
6. Jump down and walk out.

## Softlock check

| State the player can reach | Way back |
|---|---|
| Crate stuck in a corner, on either level, or badly placed on the lift | Crate button returns it to its start on the ground floor |
| Fuse in the dish, crate still downstairs | Take the fuse out again and carry it back to the lift's box |
| Fuse put down anywhere, on either level | It can always be picked up: the stairs never stop working |
| Lift up, hero and crate both downstairs | The lift handle is on the ground floor |
| Hero on the deck or the lift with no way down | Jump: a fall does no harm |
| Something under the lift | Nothing can get under it: the lift is a solid block that rises out of the floor |
| Hero falls out of the room | Returned to the start automatically |
| Anything else | R restarts the shift |

Nothing is used up or locked by being used.

## Checked by

`game/tests/test_dish.gd` plays the solution with scripted input, and checks that the lift carries
the hero and the crate and stops when its fuse is taken.

## Second stage: point it at the sky (PZ-3, proposed 2026-12-27, not built)

New part: gears. This is where the game teaches them.

The dish starts, and the door stays shut. The dish is pointing at the car park. A second
sticky note lands on the job sheet:

> PS: it has to point UP. The gearbox is under the deck. Two of the wheels are in the box. I
> have been using the big one as a coaster. P.

### What is added to the room

| Part | Where | What it does |
|---|---|---|
| Gear board | Ground floor, on the side of the deck | The motor's wheel on the left, the dish's wheel on the right, three pegs between. The motor turns while the dish runs |
| Two medium gears | In a box on the floor by the board | Carried one at a time |
| The large gear | Upstairs, on the dish's cabinet | The same |
| The dish's head | On its mast | Tips up to the sky while its wheel turns the right way, down to the car park while it turns the other way, and stays where it is while the wheels stand still. Up is the door's second input |

The two lower pegs take the medium gears and join the motor to the dish through both. The
upper peg takes the large gear, which reaches from the motor's wheel to the dish's by itself.

### The "aha"

Every wheel turns its neighbour the other way. The two medium gears fit so neatly that they
must be right, and they turn the dish backwards. One wheel in between turns it the right way:
the big one, alone.

What the player is likely to try first: hang the two gears from the box. The dish nods down at
the car park. Then fetch the big one and add it: now three wheels touch each other in a ring,
nothing can turn, and the gearbox grinds and stops. The way out is to take wheels off, which is
the last thing anyone tries.

### Solution, after step 5 (the dish runs, and the door is still shut)

6. Take the large gear from the dish's cabinet and jump down with it.
7. Hang it on the upper peg, with the two lower pegs empty. The dish tips up and the door opens.
8. Walk out.

The gears can be hung before the dish runs. They turn only once it does.

### Softlock check

| State the player can reach | Way back |
|---|---|
| Any gear on any peg | A gear comes off a peg as easily as it went on. A gear that would foul another will not go on, and the prompt says so |
| Three gears in a ring, jammed | Nothing breaks. Take one off |
| A gear put down anywhere, on either level | It can be picked up; the stairs always work |
| Dish pointing down | It follows its wheel. Nothing stays where it was left |

### What has to be made

The dish's head that tips (model and the machine's script), a box for the gears, the second
note, three hints, and the exact places of the pegs, checked by a test that tries every way of
hanging the three gears. The first five steps and their test do not change.
