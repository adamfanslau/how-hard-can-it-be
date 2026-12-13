# Shift 1: the server room

Workplace: Clever Clogs AI (AI startup). Status: puzzle approved as a greybox at Gate M on 2026-12-13 (M-02); the room's art approved at Gate 4 on 2026-12-13 (E-02).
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
