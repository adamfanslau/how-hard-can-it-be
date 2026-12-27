# Game design

The working design for How Hard Can It Be? It records what has been decided at the review gates and
grows with each one. Open questions are marked as such.

## Premise

You are a temp. A staffing agency sends you to a different high-tech workplace every day: an AI
startup, a space agency, a pharma lab. You have no idea how any of it works. Nobody is there to ask,
and the handover note is never enough.

Every shift ends the same way: with you in front of a locked door or a dead machine, saying "how hard
can it be?"

Decided at Gate 0 on 2026-12-11 (frame F-01, "The Temp", changed at Adam's request from everyday
workplaces to tech workplaces).

## The hero

- A man and a woman; the player picks one at the start. Same skeleton, same animations.
- Slightly cartoonish, with a very large head: 42% of total height, about 2.4 heads tall (Gate 0,
  option P-A). Total height 1.2 m.
- Casually dressed and visibly nerdy: glasses always, and a temp badge on a lanyard at every
  workplace. The badge is the hero's one constant.
- The man (Gate 2, look CH-M2): ginger side parting with a cowlick, square black glasses, sky-blue
  short-sleeved shirt with pens in the pocket, sand chinos, red socks, coral lanyard.
- The woman (Gate 2, look CH-W2): blonde high ponytail, square tortoiseshell glasses, mint
  short-sleeved shirt with pens in the pocket, charcoal trousers, yellow socks, teal lanyard.
- Both are defined in `art/blender/lib/person.py` (`HEROES`).
- Expressions (Gate 2, CH-F1): neutral, happy, surprised, puzzled, worried,
  determined and "oops", plus blinking. Speech is shown in bubbles; there is no lip movement.
- Personality: curious, optimistic, entirely unqualified. Reacts with shrugs rather than panic.

## Structure

- One mission is one shift at one workplace. From release 0.3.0 a shift takes 6 to 10 minutes and has
  two or three things to work out, not one (decided with the plan of 2026-12-23; the first three
  shifts were built for 3 to 8 minutes and one idea each).
- The game is nine shifts in the end, three per workplace. A workplace's first shift teaches its
  new parts one at a time, the second combines what is known, and the third twists it.
- A longer shift comes in two stages. When the first jobs are ticked, a second sticky note lands on
  the job sheet ("PS…") with what the first one left out. Nothing is locked before it arrives
  (decided 2026-12-27 with the puzzle designs).
- The week's order: the three shifts at Clever Clogs AI, then the airlock, then the dish
  (decided 2026-12-27).
- A shift starts with a short briefing: the agency's job sheet and whatever note the absent staff
  left behind. The note is where the jokes and the first hint live.
- A shift ends when the door opens or the machine runs.

## Workplaces

All company names are invented. Real organisations' names and logos are not used: NASA's, for
example, need NASA's permission before they can appear in a product.

| Workplace | Name | What is there to break and fix |
|---|---|---|
| AI startup office | Clever Clogs AI | Server room, GPU racks, cooling loop, an over-helpful office assistant, beanbags |
| Space agency mission control | Upwards Space Agency | Consoles, fuel valves, gantry arm, the launch button |
| Pharma lab clean room | Placebo Works | Airlock, pressure fans, pill-coating drum, conveyor, centrifuge |
| Data centre | not named yet | Raised floor, cable trays, cold aisle doors, backup generator |
| Robot warehouse | not named yet | Conveyors, sorting arms, charging docks, a very long shelf |
| Quantum computing lab | not named yet | The chandelier-shaped fridge, helium lines, a room that must stay very cold |

The order and the final list are open. The first workplace built will be the AI startup.

## Puzzles

Two kinds, often combined in one shift:

- **Escape:** get out of, or into, a room.
- **Start-up:** get a machine running.

Verbs: walk, jump, push, pull, carry, plug in, press, turn, flip. Machine parts: fuses, breakers,
valves, levers, gears, belts, cables, gauges, fans.

Sample puzzles (not yet designed in detail):

- **AI startup.** The office assistant has locked the server room "for efficiency". Get the GPU rack
  running again: three power cables for four sockets, a cooling loop plumbed backwards, and breakers
  that only hold in the right order.
- **Space agency.** Launch is in ten minutes and mission control is empty. Open the fuel valves in
  sequence, swing the gantry arm clear and find the key for the launch button. It is in the vending
  machine.
- **Pharma lab.** The clean-room airlock will not open until the pressure on both sides matches.
  Balance three fans and one leaky vent, then get the pill-coating drum turning with the belt on the
  right pulleys.

The rules every puzzle follows are in [workflow.md](workflow.md#puzzle-rules). The designs, one page
each, are in [puzzles/](puzzles/).

## Tone

Sample briefing:

> Shift 3: Clever Clogs AI. Your job today is to "keep an eye on the servers". The servers are off.
> So is the air conditioning. The whole team is at an offsite and Gary has left a sticky note:
> "It's easy, just turn it back on."

- The joke is the gap between how simple the note says it is and how complicated the machine is.
- Tech culture is teased gently: jargon, sticky notes, offsites, machines with names.
- Nobody is hurt, nothing is destroyed for good, and nobody is the villain. Not even Gary.

## Not chosen

Kept for reference in case parts are wanted later.

- F-02 The House-sitter: an inventor aunt's house, one chore per mission.
- F-03 The Wrong Door: lost behind the scenes of a museum, with a cheerful audio guide as narrator.
- Head sizes P-B (36%) and P-C (30%).
