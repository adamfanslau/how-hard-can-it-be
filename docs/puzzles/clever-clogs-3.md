# A third shift at Clever Clogs AI: two ideas

Workplace: Clever Clogs AI. Status: Adam chose **N3-A, Working late**, on 2026-12-27. N3-B was not
chosen and is kept here for the record. Built as a plain room on 2026-12-27 and
approved by Adam the same day (NR-2): it is shift 3 of the week (`make run SHIFT=3`). See "As built"
below. Its art and sounds were made on 2026-12-27 and wait for Adam's review.

Its place in the week: a workplace's third shift twists what the first two taught. The twist at
Clever Clogs AI is the office assistant from the design document: over-helpful, cheerful, and
in the way. It talks on a wall screen. It is never nasty, and it is never beaten: it is talked
round, or unplugged. Its working name here is Klomp; the name is a placeholder.

Both ideas are a machine start, and in both the door opens while the machine runs.

## N3-A: Working late (Claude's pick)

New rule: the room reacts to where the temp is.

> Your job today is to "restart the rack after hours". Klomp saves energy: it switches a room
> off when nobody is in it. Gary's note says: "It's easy. Klomp only wants to see somebody at
> a desk."

### The room

Two rooms joined by an open doorway: the office, with the way out, and the server corner.

| Part | Where | What it does |
|---|---|---|
| Klomp | A screen in each room | Says what it has just done: "Nobody in the office. Lights off!" |
| Desk mat | One in each room, under a desk chair | A pedal. A room counts as occupied while the temp is in it or something heavy is on its mat |
| Reel | Office | Live only while the office is occupied. Its cable reaches the rack |
| Rack | Server corner | Runs while its plug is in, its handle is down and its cooling pedal is held. All three are dead while the server corner is unoccupied |
| Crate | Server corner | For the cooling pedal, as in the first shift |
| Cardboard Gary | Office, by the coat stand | A life-size cut-out on a heavy base, left over from the offsite. It is pushed and pulled like a crate |
| Way out | Office | Open while the rack runs |

A room that is switched off goes dim, and its cables and lights go dark, so the rule can be
seen from the other room.

### The two things to work out

1. **Klomp cannot tell Gary from cardboard.** With the temp in the server corner pulling the
   handle, the office is empty, its reel is dead, and the rack only coughs. Push cardboard Gary
   onto the office mat. "Evening, Gary! Working late?" The rack starts.
2. **At the end, the temp is the somebody in the office.** The way out is in the office. Walk
   to it and the server corner is empty: the rack stops and the door shuts. Gary is needed on
   the other mat. Push him through; while that is done the office is empty and everything
   stops, and it all comes back the moment the temp walks back in.

What the player is likely to try first: plug in, put the crate on the cooling pedal, pull the
handle. Nothing. Then run between the rooms and watch each one go dark behind them.

### Solution

1. Carry the plug from the office to the rack and put it in.
2. Push the crate onto the cooling pedal. Pull the handle. The rack coughs: the office is dark.
3. Push cardboard Gary onto the office mat. Go back: the rack runs. Walk to the way out: the
   rack stops as the temp leaves the server corner.
4. Push Gary through the doorway onto the server corner's mat.
5. Walk back into the office. The rack runs, the way out opens. Leave.

### Softlock check

| State the player can reach | Way back |
|---|---|
| Either room dark | Walk into it. Nothing in a dark room is locked or lost, only switched off |
| Gary or the crate in a corner | Both can be pulled, and each has a button that returns it to its start |
| Gary and the crate on each other's places | Any heavy thing does for a mat or the pedal. Only the count matters, and there are two |

### As built (plain room, 2026-12-27)

`game/levels/working_late.tscn`, with `working_late.gd` (its `SOLUTION`) and
`game/tests/test_working_late.gd`. `make run SHIFT=3` plays it; `make art-shots` records it.
Its art (2026-12-27, for review): the room is `art/blender/env/late_office.py`, a carpeted
office and a bare server corner, each with a desk; cardboard Gary is a crate shown as a
printed cut-out on a box (`standee`); the assistant's screen and camera are the model `eye`;
and a room that is switched off is shaded all over, not only its floor. The assistant has
two sounds, for a room coming on and going off. The new part is `Presence` (`game/mechanics/presence.gd`): on while the temp is in
its room or something heavy is on its mat, with a screen for Klomp's line and a shade over the
floor of a room that is off.

What differs from the page above, or was left open by it:

- **The job sheet:** plug the rack in, keep the cooling pedal down, pull the rack's handle, get
  the rack running, leave. The plug's line is ticked by the plug being in, live or not; "get
  the rack running" comes and goes with the rack.
- **Klomp's screens** hang over the reel in the office and over the rack. The rack has a fourth
  light, for its own room being on. The corner's line for Gary is new: "Evening, Gary! Minding
  the rack?"
- **A room that is off** has a dark floor and a dark screen, and what it feeds goes dark (the
  reel and its cable, the socket's lamp). The light itself does not change yet: that is for
  the art.
- **The wall between the rooms is glass,** and both desks, both mats and the doorway are on one
  line, so Gary is pushed straight from one mat to the other.
- **Cardboard Gary** is a crate with a board standing on it. The desks are blocks.
- **The first discovery can be skipped.** Nothing forces Gary onto the office mat first: a
  player who sees the ending at once can push him straight to the server corner's mat. The
  design has this too. Adam was asked whether the room should force the first step and
  approved the room without answering, so it stays as it is.
- No sounds for Klomp yet.

### What it needs

A new room and its art, cardboard Gary (a model; in code he is a crate), the wall screen and its
lines, a part that says whether a room is occupied, and rooms that visibly switch off.

## N3-B: Have you tried turning it off?

No new rule: the twist is where the power comes from.

> Your job today is to "restart the rack". Klomp has locked the door, "so that you can focus".
> Gary's note says: "It's easy. Whatever you do, keep Klomp happy."

### The room

One room. The rack needs its own plug and the chiller's. There are two mains cables, and one of
them is in Klomp. The door is locked while Klomp is on, and it has a socket of its own.

### The two things to work out

1. **Unplug Klomp.** "Oh. Was it something I sa" and the screen goes dark. That frees the cable
   the rack needs, and unlocks the door, which now has no power at all.
2. **A running machine is a socket too.** The rack has a reel of its own, live while it runs,
   as in the first shift. That cable goes to the door.

### Softlock check

Every plug comes out again. Plugging Klomp back in locks the door and costs a cable, and can be
undone the same way.

### What it needs

A new room and its art, the wall screen and its lines, and nothing new in code.

## The two side by side

| | N3-A Working late | N3-B Have you tried turning it off? |
|---|---|---|
| Kind of thinking | A rule to find out by watching, then to turn to your own use | A chain: free a cable, then find another source |
| The twist | The room reacts to the temp; a second thing to push | The helper is the obstacle |
| Uses from before | Cable, crate and pedal, handle | Cable only |
| Risk | The rule has to be readable at a glance, or it feels like the game cheating. Needs the most care in the plain room | Short. Close to N2-B if that is chosen too |
| If it is not chosen | Kept for a later workplace with an assistant | Could become the opening of another shift |

I would take N3-A: the rule is new, the two steps are of different kinds, and cardboard Gary is
the best joke on the list. If the rule cannot be made readable in the plain room, N3-B is the
safe one to fall back on.
