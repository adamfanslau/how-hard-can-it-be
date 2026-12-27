# A second shift at Clever Clogs AI: two ideas

Workplace: Clever Clogs AI. Status: Adam chose **N2-A, Sign for a parcel**, on 2026-12-27. N2-B was
not chosen and is kept here for the record. Built as a plain room on 2026-12-27 and
approved by Adam the same day (NR-1): it is shift 2 of the week (`make run SHIFT=2`). See "As built"
below. Its art was made on 2026-12-27 and waits for Adam's review.

Its place in the week: a workplace's second shift combines what the first one taught. By now
the player knows the crate as a step and as a weight, the fuse, the breaker, the pedal, and the
cable that lies where it was carried.

Both ideas are a machine start, and in both the door opens while the machine runs.

## N2-A: Sign for a parcel (Claude's pick)

New part: the conveyor.

> Your job today is to "sign for a parcel". The parcel is forty kilos of graphics cards, and it
> goes in the cold room. Gary's note says: "It's easy, just pop it on the belt."

### The room

Two rooms side by side: goods-in, where the temp starts, and the cold room with the machine.

| Part | Where | What it does |
|---|---|---|
| Parcel | Goods-in | A crate. It can be pushed, pulled and stood on |
| Belt | Through a low hatch in the wall between the rooms | Carries what is on it, either way. The hatch is too low for the temp |
| Belt handles | Cold room | One runs the belt, one turns it round. There are none in goods-in |
| Scale | Goods-in, under the belt's near end | A pedal. The door between the rooms is open while something heavy is on it |
| Reel | Goods-in | Mains power. Its cable is too short to reach the machine through the door |
| Fuse | Cold room, on a high shelf | Needs a step |
| Card rig | Cold room | Runs while its fuse is in, its plug is in, and the parcel is on its loading plate |

### The two things to work out

1. **The doorstop can follow you.** The parcel on the scale holds the door open. Walk through,
   pull the belt's handle, and the parcel comes through the wall after you. The door shuts
   behind it, and that no longer matters.
2. **The parcel is not the only thing that can ride.** The cable is too short by the door. Put
   the plug on the belt too: it comes through the hatch, trailing its cable the short way.

Then the parcel does its two old jobs: a step up to the fuse, and the weight on the plate.

What the player is likely to try first: stand on the scale (the door opens, and shuts when they
step off), then carry the plug through the door (it stops a few steps inside).

### Solution

1. Push the parcel onto the belt's end, over the scale. The door opens.
2. Pick up the plug and put it on the belt behind the parcel.
3. Walk through the door. Pull the belt's handle: the parcel arrives, then the plug.
4. Push the parcel under the shelf, climb up, take the fuse and put it in the rig.
5. Put the plug in the rig's socket.
6. Push the parcel onto the loading plate. The rig starts and the way out opens.

### Softlock check

| State the player can reach | Way back |
|---|---|
| In the cold room, door shut | Turn the belt round and send the parcel back onto the scale: the door opens |
| Parcel or plug stopped in the hatch | The belt runs both ways and never puts a thing down out of its own reach |
| Parcel stuck in a corner | It can be pulled. Each room also has a button: the one in goods-in returns it to its start, the one in the cold room to the belt's end |
| Temp in goods-in with the parcel in the cold room (by running out as the door shuts) | The button in goods-in returns the parcel to its start |

### As built (plain room, 2026-12-27)

`game/levels/parcel.tscn`, with `parcel.gd` (its `SOLUTION`) and `game/tests/test_parcel.gd`.
`make run SHIFT=2` plays it; `make art-shots` records it. It was approved as blocks, the
parts' own models and a glass wall.

Its art (2026-12-27, for review): the room is `art/blender/env/goods_in.py`, goods-in with a
roller shutter, a bay painted on the floor for the parcel and a rail for the barrier, and
the cold room with a floor of its own colour and the fuse cabinet. The parcel is a crate
shown as a taped cardboard box (`Crate.model`), and the card rig is a machine model, `rig`:
two rows of graphics cards in an open frame.

What differs from the page above, each for a reason found while building:

- **The plug goes on the belt ahead of the parcel,** not behind it. The parcel stands on the
  belt's very end to be on the scale, so there is no belt behind it. Either order works: the
  belt now queues what it carries, so nothing is run into the thing ahead of it.
- **The cable stops the temp before the door,** not a few steps inside. A cable lying through
  the doorway would be under the door when it shuts. A low barrier in goods-in makes the way
  round to the door longer, and the reel stands beside the hatch.
- **The job sheet has a fifth line,** "Get the parcel into the cold room", so that the hints
  follow where the player has got to.
- **The wall between the rooms is glass,** so the socket, the handles and the fuse can be seen
  from goods-in.
- **The fuse is on a cabinet in the corner,** as in the first shift, and far enough back that
  it cannot be had with a jump from the floor.
- **The loading plate is by the way out,** and the parcel is pulled onto it: after its job as a
  step it stands against the wall.
- **The parcel's two buttons** are as designed. A crate called to a place where another one
  stands now sends that one back to its own start first, and a crate that has fallen out of a
  room comes back: found in the next room, where there are two.

### What it needs

A new room and its art, a button that returns the crate to a place of its choosing, and the
conveyor carrying the plug with its cable, which the part does and no test covers yet.

## N2-B: Three cables, four sockets

No new part: cables only, and more of them.

> Your job today is to "plug the rig back in". There are three cables. Gary's note says: "It's
> easy, they only fit one way. Do NOT unplug the coffee machine."

### The room

One room. Four sockets round the walls: rig A, rig B, the chiller, and the coffee machine. Three
reels, each fixed where it stands, with a short, a medium and a long cable. Desks and cabinets
stand between them. At the start the long cable is in the coffee machine.

The machine runs while rig A, rig B and the chiller are plugged in.

### The two things to work out

1. **Unplug the coffee machine.** Three sockets are needed and only two cables are free. The
   note says not to. The coffee machine sighs and goes dark, and nothing else happens.
2. **Which cable goes where.** The short one reaches only rig A. The medium one reaches rig A
   and rig B. The long one reaches rig B and, by one way round the cabinets only, the chiller.
   Whoever puts the medium cable in the nearest socket finds the short one has nowhere to go.

### Softlock check

Every plug comes out again and every cable can be walked back. There is nothing else in the room.

### What it needs

A new room and its art, a coffee machine, and nothing new in code.

## The two side by side

| | N2-A Sign for a parcel | N2-B Three cables, four sockets |
|---|---|---|
| Kind of thinking | Moving things through a room: what can go where, and in what order | Working it out on the spot: which cable can reach what |
| Teaches | The conveyor | Nothing new; goes deeper into the cable |
| Uses from before | Crate as step and weight, fuse, pedal and door, cable | Cable |
| Risk | The most to build; the belt carrying a plug has to feel fair | Can be solved by trying every combination |
| If it is not chosen | The conveyor waits for a later workplace (Placebo Works has one in its plan) | The idea suits the data centre, which is all cables |

I would take N2-A: it is the only place in this release where the conveyor would be taught, it
has two separate moments of working something out, and it is funnier to watch.
