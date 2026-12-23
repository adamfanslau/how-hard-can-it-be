# Art bible

How the game looks, and the rules that keep every model and room looking like part of the same game.
It records what was approved at the review gates. If something here and a model disagree, the model
is wrong.

## The look: toon with outlines

Approved at Gate 1 on 2026-12-11 (option S-B, chosen over S-A "flat and bright" and S-C "soft and
solid").

- **Two tones per colour.** Every surface has a lit tone and a shade tone, with a clean edge between
  them. No gloss, no metal shine, no soft gradients.
- **A dark line round every object.** The line is dark navy (`#1B2440`), never black.
  - Furniture and machines: 12 mm.
  - Heroes: 9 mm.
  - No line on floors and walls, and none on the eyes, brows and mouth.
- **Lights glow in their own colour.** LEDs, screens and windows stay bright in shade.
- **Lighting is simple:** one sun with a crisp shadow, plus even white fill light. No coloured lamps.
- **Background** outside a cutaway room is pale sky blue (`#CFEAF5`).

### The bold look

Approved at Gate L on 2026-12-23 (L-D), after three lighter variants were found too small a step.
It keeps the dark line and the palette, and replaces the two rules above about tones and lighting:

- **Light behaves like light.** A room is closed to the sun except at its windows, where it comes
  in low and warm as bright patches, with a faint beam and dust above them. A lamp overhead lights
  the room evenly and gives everything one soft shadow. Shade is a little cooler than light.
- **Things that are lit light the room.** A desk lamp, the biggest screens and signs, and above
  all a running machine throw their own colour on what is near them. A machine starting up should
  change the mood of its room.
- **Surfaces say what they are made of.** Wood, carpet, fabric, plaster, terrazzo, cardboard and
  brushed metal carry a quiet grey pattern over their palette colour, and catch the light as that
  material would: a polished floor and dark metal shine, carpet and plaster do not. Puzzle parts
  stay plain, apart from the crate, so that they stand out.
- **Soft tones, not two.** Colour runs smoothly from light to shade. The line still draws the shape.
- **Far things go slightly out of focus,** as in a photograph of a model.
- **Rooms have life:** sky and roofs in the windows, plants that stir, screens that are on, small
  lights flickering on a running rack.
- **Background** outside a cutaway room is a sky that deepens upwards from the same pale blue.
- **Effects are small and quick,** and say that something happened: little stars where a thing
  connects or switches on, a ring spreading on the floor where a thing is pressed, puffs of
  steam from a machine, dust under what is dragged. They use the sprites' own drawing (white
  with the navy line), last about half a second, and never hide a part's state.
- **The simple look** is the look of Gate 1 exactly as it was, kept as the Looks setting in the
  pause menu for a computer the bold look is too much for. Nothing may be readable only in the
  bold look: a part's state must show in both.

The look is implemented once, in `game/look/toon_look.gd` (`ToonLook`). Levels call it; they do not
set up their own materials or lights. The reference scene is `game/levels/look_room.tscn`, captured
by `make look-shots`.

It runs on Godot's light Mobile renderer.

Known weakness: thin parts such as cables and pens get a line as thick as the part. To be tuned when
the machine kit is made (Gate 4), probably with a finer line for thin parts.

## Colour

- All colours come from `art/blender/lib/palette.py`. A generator never invents a colour.
- Saturated and friendly. Walls are light (cream, mint, sky); machines are dark (navy racks) or
  bright (coral, yellow, teal), so they stand out from the room.
- Things the player can use should be the brightest objects in the room. Red means stopped or
  wrong, green means running, yellow means "look here".

## Shape

- Cartoonish but believable: real-world furniture and machines at real-world sizes, with chunky,
  simplified forms and rounded edges.
- Detail is modelled, not painted on: a screen is a coloured panel, a label is modelled lettering.
  The only image textures are the grey surface tiles of the bold look, which say what a thing is
  made of and never draw detail.
- Machines must read at a glance: what is connected to what, and what state each part is in.

## Scale

| Thing | Size |
|---|---|
| Hero | 1.2 m tall |
| Desk | 0.74 m high |
| Door, server rack | 2.0 m high |
| Ceiling | 3.0 m |

The hero is deliberately small next to the machines.

## Characters

- Head is 42% of total height (Gate 0, option P-A). The constant is `HEAD_RATIO` in
  `art/blender/lib/person.py`.
- The heroes are the man (CH-M2) and the woman (CH-W2), approved at Gate 2 step 1. Both wear square
  glasses, a short-sleeved shirt with pens in the pocket, and the temp badge on a lanyard.
- Mitten hands: a palm, a block of fingers and a thumb.
- **Faces** (approved at Gate 2 step 3, CH-F1): dot eyes with a white glint, brows that sit above the
  glasses, a simple mouth. Expressions are blend shapes made by `art/blender/lib/face.py`:
  Happy, Surprised, Puzzled, Worried, Determined, Oops, and Blink. The game shows them through
  `game/actors/hero_face.gd` (`HeroFace`).

## Animation

Approved at Gate 2 step 4 (CH-A1) on 2026-12-13.

- Clips are keyed by script in `art/blender/lib/moves.py`, pose by pose, on the shared skeleton, so
  the man and the woman always have the same set.
- **Since Gate A (A-B, approved 2026-12-23)** the everyday clips (idle, walk, run, jump, land,
  cheer, wave, reaching out) are borrowed from a CC0 library made for big-headed characters and
  carried over to that skeleton, and the body reacts on top of them: it leans into a run, banks in
  a turn, stretches in a jump and squashes on landing, turns its head to what could be used,
  glances about when standing, and kicks up dust. Pushing and carrying are the library's walk
  with the arms and the lean keyed on top, so the legs move the same way in all of them. Clips
  with a joke in them (shrug, fail) stay hand-keyed.
- Snappy and readable rather than realistic: few poses, clear silhouettes, no long wind-ups. A jump
  starts the moment the button is pressed.
- Failure is slapstick: a startled hop, a slump, a shake of the head. Never pain.
- Each clip is paired with an expression by the game, not baked into the clip.

## Rooms and parts

Approved at Gate 4 on 2026-12-13: parts E-01, the server room E-02, lived-in rooms E-A, the
airlock E-03, the dish room E-04 and the street E-05.

- **A room is a cutaway box**: floor, four walls, no ceiling. A wall, and whatever hangs on it,
  disappears when the camera is behind it.
- **One accent wall** in the workplace's colour; the others white with a thin stripe of the
  accent. The floor is pale grey with tile lines. Teal for Clever Clogs AI, lilac for
  Placebo Works and blue for Upwards Space Agency. An accent has to stay a clear colour
  in shadow: orange was tried for the space agency and turned brown.
- **Machines along the back wall, furniture along the sides, the middle of the floor clear.** What
  the player needs is never behind furniture.
- **Puzzle parts are darker and bolder than furniture**: navy bodies with a yellow band, so they
  stand out from a room in pastels.
- **A part's state is a colour.** Red or grey: off. Yellow: power is on its way (a live cable, a
  machine's input, a lift's edge). Green: on, running, open. Nothing relies on red against green
  alone: a lever also moves, a pedal sinks, a door opens, a fuse is in the box or is not.
- **Rooms are lived-in.** Clutter tells the joke (a poster, pizza on the desk) and stays out of
  the way: against a wall or in a corner. A room can still be shown without it (`-- --tidy`).
- **Almost everything is made by the project's own scripts.** Since 2026-12-23 a room may also
  have a few pieces from a CC0 kit as clutter (a lamp, books, a cactus), brought in by its
  generator and given the game's shading and line. Never a puzzle part, and never the bulk of a
  room.
- Lettering on walls and signs is short, in capitals, and in Fredoka, the typeface of the logo.
- **Outdoors:** pastel buildings with darker blue windows, a pale pavement,
  a dark road. The agency's van is yellow, like everything on screen that can be pressed.

## The screen

Chosen at Gate 3 on 2026-12-13: direction UI-B "Sticker", with the sticky notes of UI-A. The rules
are implemented in `game/ui/ui_kit.gd`; the sprites are drawn by `art/sprites/build_sprites.py`.

- **Panels** are the 3D look flattened: a flat fill, the same navy line the models have (4 px on a
  1280 x 720 screen), round corners and a hard navy shadow down and to the right. No gradients, no
  blur, no transparency.
- **Yellow means you can press it:** key caps and anything picked. Green is done or go. Teal and
  lilac are for the strips that head a panel.
- **Notes from staff are yellow sticky notes** in handwriting, a little crooked. Nothing else on
  the screen is handwritten or tilted, except the end-of-shift sign.
- **Where things sit:** the checklist top left with the staff note under it, what the hero carries
  top right, the prompt bottom centre, reminders of keys bottom left. The middle of the screen
  belongs to the room.
- **Icons** are drawn on a 48-unit grid with a 3.6-unit navy line, round ends, and at most three
  fills: white, yellow for the part you use, sky for housings.
- **The hero reacts in bubbles** beside the head: a question mark, an exclamation mark, "ha!".

## Lettering

Three typefaces, all under the SIL Open Font Licence (see `CREDITS.md`):

| Typeface | Used for |
|---|---|
| Fredoka, semibold and bold | Headings, buttons, key caps, the logo |
| Figtree, semibold | Anything to read: the checklist, briefings |
| Caveat, bold | Notes from staff only |

Text on the screen is never smaller than 13 px on a 1280 x 720 screen.

## Sound

Approved at Gate 5, step 1, on 2026-12-13 (A-01 the music, A-02 the effects); the two van sounds
at step 2.

- **The music leads; the effects answer it.** Two tracks play in turn, below the level of the
  effects. Tuned effects use the notes of C, the key of both tracks, and keep to the fifth and the
  octave, so that they fit whatever the music is doing.
- **A sound says what happened, briefly.** Most effects are shorter than a third of a second.
  Going up means on, taken, done; going down means off, put back.
- **What goes on is quiet.** A crate scraping and a machine humming last as long as the thing
  does, so they sit under the music. The machine starting is the loudest sound in the game.
- **Nothing harsh or alarming.** No sirens, buzzers or alarms: a wrong move fizzes and sighs.
- **Everything is made by the project's own script**, `art/audio/build_sounds.py`, where one
  table sets every level.
