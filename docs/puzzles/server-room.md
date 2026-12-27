# Shift 1: the server room

Workplace: Clever Clogs AI (AI startup). Status: puzzle approved as a greybox at Gate M on 2026-12-13 (M-02); the room's art approved at Gate 4 on 2026-12-13 (E-02). A second stage, with the cable, was proposed on 2026-12-27 (PZ-1) and is not built: see the end.
Kind: machine start.

## Briefing

> Your job today is to "keep an eye on the servers". The servers are off. The whole team is at an
> offsite and Gary has left a sticky note: "It's easy, just turn it back on."

## Goal

Get the server rack running, then leave through the door, which only opens while the rack runs.

## Verbs

Push (the crate), jump (onto the crate, then the platform), carry (the fuse), use (fuse box,
breaker, crate button). Nothing else.

## The room

| Part | What it does |
|---|---|
| Server rack | Runs only while all three of its inputs are on. Running opens the exit door |
| Fuse box | On when the fuse is in it. Starts empty |
| Fuse | Starts on top of the storage platform, 1.2 m up: too high to jump to from the floor |
| Crate | 0.6 m high. Can be pushed, and stood on |
| Breaker | A lever. On or off |
| Cooling pedal | A floor plate. On only while something heavy is on it: the hero or the crate |
| Crate button | Sends the crate back to where it started |
| Exit door | Open while the rack runs |

A cable on the floor joins each input to the rack and the rack to the door. A cable lights up
when its input is on, so the player can see what is connected to what and what is still missing.

## The room's art

The room is drawn by `art/blender/env/server_room.py` and has to agree with the level
(`game/levels/server_room.tscn`): 9 by 7 metres, the doorway in the east wall, and the storage
unit exactly where the level's platform block is. Furniture stands against the walls: the desk,
beanbag and boxes on the west side, shelves and the cooling unit on the east. The floor between
the storage unit, the rack, the pedal, the crate button and the door is kept clear, because the
hero and the crate cross it in the solution. Every piece of furniture on the floor is solid.

## The "aha"

The crate has two jobs. First it is a step up to the fuse. Then it is a weight for the cooling
pedal, because the hero cannot stand on the pedal and walk out of the door at the same time.

## Solution

1. Push the crate next to the storage platform. Jump onto the crate, then onto the platform.
2. Pick up the fuse. Carry it to the fuse box and put it in. Its cable lights up.
3. Pull the breaker. Its cable lights up.
4. Stand on the cooling pedal: the rack starts and the door opens, but stepping off stops it.
5. Push the crate onto the pedal. The rack keeps running.
6. Walk out of the door.

Steps 2 to 5 can be done in any order, except that the fuse needs the crate first.

## Softlock check

| State the player can reach | Way back |
|---|---|
| Crate pushed into a corner or against a wall where it cannot be pushed out | Crate button returns it to its start |
| Crate on the pedal before the fuse is fetched | Push it off again, or use the crate button |
| Fuse dropped somewhere awkward, including on the platform | It can always be picked up again; the crate can always be brought back |
| Fuse put in, then taken out | Put it back in |
| Hero falls out of the room | Returned to the start automatically |
| Anything else | R restarts the shift |

Nothing in the room is used up, destroyed or locked by being used, so no order of actions can
make the goal unreachable.

## Checked by

`game/tests/test_server_room.gd` plays the solution above with scripted input and checks that the
shift completes.

## Second stage: the door is on a cable (PZ-1, approved 2026-12-27)

Built the same day as a plain addition for Adam to play: the water cooler is a block, and
there are no new sounds. Art follows when it plays well.

New part: the plug and its cable. This is where the game teaches it.

When the rack starts, the door stays shut, and a second sticky note lands on the job sheet:

> PS: the door runs off the rack now. I wound its cable round the water cooler so nobody
> trips. Twice, to be safe. G.

### What is added to the room

| Part | Where | What it does |
|---|---|---|
| Reel | Beside the rack | Its cable is live while the rack runs |
| Water cooler | Free-standing, between the rack and the door | Solid. The cable goes twice round it; the plug lies on the floor beside it |
| Door socket | Beside the exit door | On while the live cable's plug is in it. It, and no longer the rack, opens the door |

The cable is long enough to reach the socket only when it is not round the water cooler at all.
The water cooler is the one new piece of furniture. It stands clear of the crate's way.

### The "aha"

The cable lies where it was carried. To get more of it, carry the plug back the way it came:
twice round the water cooler, the other way.

What the player is likely to try first: pick up the plug and walk to the door. The cable goes
taut a metre and a half short, twangs, and holds the temp back. Walking round the water cooler
the wrong way winds a third turn on and stops even sooner, which shows the rule.

### Solution, after the first six steps (the temp no longer walks out at step 6)

7. Pick up the plug. Walk twice round the water cooler, unwinding the cable.
8. Carry the plug to the socket by the door and put it in. The door opens.
9. Walk out.

The cable can be unwound and plugged in before the rack runs. The door then opens the moment
the rack starts, and the second note is never needed.

### Softlock check

| State the player can reach | Way back |
|---|---|
| Cable wound further round the water cooler | Walk back round the other way. The cable only holds the temp back; it never traps |
| Plug put down anywhere | It can be picked up again |
| Plug in the socket while the rack is off | Nothing happens until the rack runs; the plug comes out again |
| Crate standing on the cable | The cable lies under a crate |

### As built

The cable is 7 m and starts in two laps round the water cooler (`Cable.lay`). Taken straight
to the door it stops more than a metre and a half short; `game/tests/test_server_room.gd`
checks that, the start, and that the second note waits for the rack. The first six steps did
not change. The water cooler is drawn in the room's model (`props.water_cooler`, 2026-12-27);
the level keeps a block of its size that is not shown.
