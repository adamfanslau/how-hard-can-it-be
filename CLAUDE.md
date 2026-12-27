# How Hard Can It Be?

A 3D puzzle-platformer for macOS (`.dmg`) and Windows (`.exe`). An ordinary, casually dressed
person gets out of locked rooms and switches on absurdly complicated machines. Claude writes the code
and makes the art; Adam reviews and decides at each gate.

## Pillars

Every design and art choice is checked against these.

- **Light and funny.** The joke is an ordinary person against a ridiculous machine. Humour comes from
  the situation, the machines and the hero's reactions, never from cruelty.
- **Colourful.** Saturated, friendly palette. No grim or grey-brown rooms.
- **Non-violent.** No enemies, weapons, injury or death. Failure is slapstick: a puff of steam, a
  shrug, try again.
- **Fair puzzles.** A level can always be reset and can never be softlocked. A machine must read
  clearly: what connects to what, and what state each part is in.
- **Lightweight.** Small download, runs on modest laptops.

## Direction (decided 2026-12-11)

The design document is [docs/gdd.md](docs/gdd.md). In short:

- **Premise:** the hero is a temp, sent by an agency to a different high-tech workplace every shift
  (AI startup, space agency, pharma lab, data centre). Company names are invented; no real
  organisation's name or logo is used.
- **Hero:** a man and a woman, slightly cartoonish, casually dressed and visibly nerdy: glasses, and
  a temp badge on a lanyard. Very large head, 42% of total height. The player picks one at the
  start. Both share one skeleton and one animation set.
- **Look:** toon shading with a dark outline round every object (Gate 1, option S-B). The rules are
  in [docs/art-bible.md](docs/art-bible.md).
- **World:** cartoonish but realistic rooms, buildings and outdoor areas. Real-world proportions and
  furnishings (server rooms, control rooms, labs, open-plan offices), stylised. No toy or fantasy look.
- **Puzzles:** escape the room, or get the machine running: fuses, valves, levers, gears, wiring,
  gauges, things to carry and plug in.
- **Level format:** one mission per compact 3D location. Rooms are cutaways (near walls hidden or
  fading), third-person hero, follow camera the player can swing.
- **Missions** run 6 to 10 minutes from release 0.3.0, with two or three things to work out (the
  first three were built for 3 to 8). Teach one mechanic alone, then combine, then twist.

## Stack

| Tool | Version | Role |
|---|---|---|
| Godot | 4.7.2 (GDScript, Mobile renderer) | Engine, editor, command-line export |
| Blender | 5.2 LTS | Headless model generation, rigging, glTF export, renders |
| gdtoolkit | 4.x | `gdlint`, `gdformat` |
| GUT | vendored in `game/addons/gut` | Unit tests for puzzle logic |
| Node 22 | `tools/package.json` | glTF validation and optimisation |
| ImageMagick, librsvg, ffmpeg | any recent | Contact sheets, SVG to PNG, clips |

Do not upgrade Godot or Blender casually. A version change is its own commit, with all assets rebuilt
and all tests rerun.

## Commands

Run from the repo root.

| Command | Does |
|---|---|
| `make setup` | Checks every tool is installed and prints versions |
| `make asset NAME=characters/hero_man` | Runs one Blender generator, validates the `.glb`, copies it into `game/assets/models/` |
| `make assets` | Rebuilds every generated model |
| `make renders` | Turntable contact sheets for every model into `build/renders/` |
| `make shot SCENE=res://levels/test_room.tscn` | Godot screenshot into `build/shots/` |
| `make clip SCENE=…` | Short MP4 of a scene into `build/clips/` |
| `make look-shots` | Shot and clips of the reference room `levels/look_room.tscn`, and a photo of every hero expression into `build/shots/faces/` |
| `make move-clips` | Clips of every animation on both heroes (`dev/reel.tscn`), and a scripted run round the gym |
| `make sounds` | Makes every sound effect (`art/audio/build_sounds.py`) into `game/assets/audio/sfx/`, and a table of their measurements into `build/sounds/` |
| `make textures` | Makes the surface tiles (`tools/build_textures.py`) from the CC0 photographs in `art/third_party/ambientcg/` into `game/assets/textures/` |
| `make look-variants` | Gate L: stills from four fixed views and a flight of the server room in the plain look, the three steps between and the bold one (`VARIANTS="p d"` for some) |
| `make look-rooms` | Gate L, step 2: stills and a flight of the airlock, the dish room and the street in the bold look, the title, and the parts sheet |
| `make move-variants` | Gate A: the gym run with the hand-keyed and the lively movement, pose sheets of the borrowed clips, and shift 1 solved by script |
| `make sprites` | Redraws every 2D sprite (icons, bubbles, particles, logo, app icon) into `game/assets/sprites/`, and a sheet of them into `build/concepts/ui/` |
| `make shift-clips` | A screenshot of every shift and a clip of its scripted solution |
| `make ui-concepts` | Renders the UI direction mock-ups in `art/concepts/ui/` to PNG in `build/concepts/ui/`, over a fresh screenshot of the game without its HUD |
| `make rota-concepts` | Renders the two layouts of the rota screen (`art/concepts/ui/rota.html`) to PNG in `build/concepts/ui/`, over fresh stills of the five rooms and the street |
| `make rota-photos` | Takes the pictures of the rooms that the rota's cards show, into `game/assets/photos/`. Run it when a room's art changes |
| `make rota-shots` | Screenshots of the rota in the game with none, two, three and all five shifts done, and a clip of a stamp coming down (`dev/rota_demo.tscn`) |
| `make puzzle-plans` | Renders the puzzle designs of 0.3.0 as floor plans (`art/concepts/puzzles/plans.html`) to PNG in `build/concepts/puzzles/` |
| `make ui-shots` | Screenshots of the real screens: title, credits, licences, job sheet, play, end of shift, pause menu, a hint |
| `make slice-clips` | Gate 5: a clip of the title screen, of the arrival and of shift 1's scripted solution, and stills taken from them |
| `make board` | Assembles the review board into `build/board/` for publishing |
| `make env-shots` | The parts kit sheet (`dev/kit_sheet.tscn`), and for every room and the street: stills, a camera flight (`dev/tour.tscn`) and the solution clip |
| `make run` | Runs the game from the title screen, in full screen (Z for a window); `make run SHIFT=2` goes straight into a shift by its place in the week (1 to 5), `SHIFT=dish` by its scene's name, `DONE=2` shows the rota as it is after two shifts and saves nothing, `TIDY=1` leaves out the rooms' clutter, `LOOK=p` shows the simple look (`a`, `b`, `c` the steps between), `PLUS=1` adds the bold look's costly extras, `MOVES=a` shows the hand-keyed movement |
| `make outside` | Runs `levels/outside.tscn`, the street outside Clever Clogs AI, to walk about on |
| `make gym` | Runs `levels/gym.tscn`, a plain room with a crate, a fuse and a lever for trying movement and handling (`MOVES=a` for the hand-keyed movement) |
| `make parts` | Runs `levels/parts_room.tscn`, a plain room with the four new parts of Gate P, each with something small to do (R starts it again) |
| `make part-clips` | Gate P: that room solved by script, and stills of each part before and after |
| `make art-shots` | The art of 0.3.0: close-ups of the second stages' new pieces (`dev/close_up.gd`, which photographs a level from a camera given on the command line), and for the two new rooms (`levels/parcel.tscn`, `levels/working_late.tscn`) stills, a camera flight and the solution clip |
| `make stage-clips` | The second stages of the three shifts: the end of each solution clip, stills from it, and the dish with its gears hung wrongly and rightly (`dev/dish_gears.gd`) |
| `make effect-shots` | Gate L, step 3: shift 1 solved by script, and stills of its effects |
| `make handling-clips` | Gate H: the gym's scripted run of the handling, stills from it, and pose sheets of its clips |
| `make trace SCENE=res://levels/server_room.tscn` | Plays a level's scripted solution headless and prints where the hero and crate are twice a second. For finding out why a solution fails. A tool script like it (`-s`) names none of the game's classes and loads what it needs when it runs: it is compiled before the autoloads exist, so a class it named would fail at the first `Sfx`, and the run would hang |
| `make test` | GUT tests, headless. Fails if a test file does not load: GUT would only leave it out |
| `make lint` | `gdlint` and `gdformat --check` (`make format` rewrites) |
| `make export-mac` / `make export-win` | Builds `HowHardCanItBe-<version>.dmg` and `.exe` into `build/export/`. The `.dmg` is unsigned: for trying out, never for a release |
| `make release-mac` | The Mac build for a release (`tools/sign_mac.sh`): signed with the Developer ID in the keychain, notarised by Apple, ticket stapled. Takes minutes and needs the internet |
| `make check-builds` | Checks both builds' contents, icon and version, and launches the Mac app: at its title screen, on the rota, on the licences, then playing shift 1 by script (a window opens four times). `SIGNED=1` fails unless the Mac build is the notarised one |

## Layout

```
docs/        workflow.md (the gates), gdd.md, art-bible.md, puzzles/<mission>.md
game/        Godot project
  actors/    hero, side characters
  look/      the toon look: materials, outlines, lighting
  levels/    one scene per mission, plus test rooms
  mechanics/ reusable puzzle parts (button, lever, door, valve, fuse box …), one scene each
  missions/  mission and objective resources, and the tracker that watches them
  ui/        UiKit (the 2D look), HUD, title screen, rota, saved progress, credits
  audio/     Sfx and Music, the two autoloads that play sound
  dev/       capture and debug scripts, left out of exported builds
  assets/    models/ sprites/ fonts/ textures/ photos/ audio/   (models, sprites, textures and photos are build outputs, see below)
  tests/     GUT tests, left out of exported builds
art/
  blender/   Python generators: lib/ shared helpers, characters/, props/, env/
  sprites/   build_sprites.py, which draws every 2D sprite as SVG
  audio/     build_sounds.py, which makes every sound effect
  concepts/  mock-ups made to choose a direction
  third_party/  CC0 kits, each with its licence file
tools/       asset build, texture, render, capture and signing scripts; board/ is the review page source
build/       gitignored: renders, shots, clips, exports, assembled board
```

## Asset pipeline

- **Models are code.** Every original model is produced by a script in `art/blender/`. Change the
  script and rebuild; never hand-edit a `.glb`. There are no `.blend` files in the repo.
- **Both the script and its `.glb` are committed**, so the Godot project opens without Blender.
- **Look before showing.** After generating a model or scene, render it, open the image and fix what
  looks wrong. Adam should never be the first to see a render.
- **Units and axes:** metres. In Blender, Z is up and a character faces -Y, with its left at +X.
  The exporter turns that into Y up and facing +Z, which is how it arrives in Godot. Hero height
  1.2 m; doors 2.0 m.
- **Shared look:** colours come from `art/blender/lib/palette.py`. Do not invent colours in a
  generator.
- **Humanoid skeleton:** heroes use bone names that map to Godot's `SkeletonProfileHumanoid`, so
  clips from CC0 animation libraries can be retargeted. The man and the woman share one skeleton:
  joint positions are identical and only the meshes differ. `game/tests/test_pipeline.gd` checks it.
- **Characters are built by `art/blender/lib/person.py`** from a `PersonSpec` (hair, glasses, top,
  accessories, colours). The two heroes are the `HEROES` entries there; `characters/hero_man.py`
  and `hero_woman.py` only export them. The approved head ratio is the `HEAD_RATIO` constant.
- **Rooms are one `.glb` each**, built in `art/blender/env/` from the shell in
  `art/blender/lib/room.py` (floor, walls, doorway, one accent colour per workplace) and the
  furniture builders in `art/blender/lib/props.py`. The game reads meaning from object names: `shell_…` is floor and
  walls (no outline) and `prop_…` everything else; a second word of `north`, `east`, `south` or
  `west` makes the object hide with that wall; `clutter` anywhere in the name leaves it out of the
  tidy room; `col_…-colonly` becomes an invisible collider. A level shows its room by setting
  `GreyboxRoom.art`, and must agree with it on size, doorway and anything the hero stands on.
- **Puzzle parts are models too**, drawn by `art/blender/lib/parts.py` (one stub per part in
  `art/blender/props/`). The pieces a part moves or recolours have fixed names, listed at the top
  of `parts.py`; the part's script finds them through `Kit` (`game/mechanics/kit.gd`). A part's
  collider is made in its script, not taken from the model, so changing a model never changes
  how a puzzle plays. A machine's model may have a piece called `spin`, which turns while it
  runs, and lights that go green one after another as it starts.
- **Lettering in a model** comes from `core.text`, which uses `art/blender/fonts/fredoka-semibold.ttf`:
  the game's Fredoka fixed at weight 600 by `make model-font`, because Blender reads only the
  lightest weight of a variable font.
- **The outdoor scene** is `art/blender/env/street.py`, shown by `game/levels/outside.tscn`. It is
  not a shift: no HUD and no mission. `game/levels/arrival.tscn` (`Arrival`) plays the opening on
  the same street: the agency's van drops the temp off, and the scene hands over to shift 1. The
  title screen's Clock in leads there; any key skips it. The title screen (`game/ui/title.gd`)
  shows the same street behind its menu, without the van.
- **The look is applied in Godot, in one place:** `game/look/toon_look.gd`. A level calls
  `ToonLook.environment()`, `ToonLook.light(sun)` and `ToonLook.apply(model, width)`; it does not
  set up its own materials. Change the look there and in the art bible together.
- **The game shows the bold look, chosen at Gate L (L-D) on 2026-12-23; the look of Gate 1 is
  kept as the simple one.** `ToonLook.level` is BOLD, or PLAIN with the Looks setting in the
  pause menu (kept in `user://settings.cfg` by `Sfx.set_simple_looks`, and shown when the scene
  is loaded again). `-- --look=p` after a scene asks for the plain look, and `a` (SURFACES), `b`
  (LIGHT), `c` (LIFE) for the layers in between, which exist only as steps on the way: each adds
  to the one before. The plain look must stay exactly as it was approved, and a part's state
  must read in both. A material is styled once for a look (`ToonLook._restyle`) and starts from
  the model's own values when the look changes. What each layer is:
  - *Surfaces:* a material may say what it is made of, one of `core.SURFACES`, as a flag after
    the colour: `"wood_light|wood"`, `"rack_dark|metal+brushed"`. It ends the material's name
    (`mat_wood_light-of-wood`), and `ToonLook` lays the grey tile of that kind over the colour by
    position, because the models have no texture coordinates. The kinds are in two places that
    must match: `SURFACES` in `art/blender/lib/core.py` and in `toon_look.gd`. Puzzle parts stay
    plain, apart from the crate, so that they stand out.
  - *Light:* `game/look/room_light.gd` (`RoomLight`): soft shade under what stands on the floor,
    daylight at every piece named `…window…` with dust in it. A lamp that is lit glows: a part
    sets a lamp's colour with `Kit.shine(material, colour)`, never `albedo_color` directly.
  - *Life:* `game/look/room_life.gd` (`RoomLife`) and the shaders beside it: sky in the windows,
    plants that stir, a screen that is on, a rack's small lights flickering while it runs
    (`RoomLife.activity`, driven by `Machine`). Things are found by the names and material names
    the generators gave them.
  - *Bold:* the light itself changes. `RoomLight.enclose` shuts a room off from the sun with a lid and walls that
    only cast shadow (on the layer `SUN_ONLY`), with a hole at every window, and `ToonLook`
    turns the sun to shine in at them; a second light, `Overhead`, lights the room evenly and
    casts everything's shadow, and does not see that layer. Materials drop the two tones and
    keep the model's own roughness and metal (`BOLD_ROUGH` sets it by surface). A lamp and a
    running machine (`RoomLife.spill`) light what is near them, and so do the three biggest
    screens or signs of a room (`RoomLife._glows`): no more, because the Mobile renderer lets
    eight lights fall on one mesh and the floor is one mesh. A room without windows has no sun at
    all. Out of doors the sun is the light. It runs on the Mobile renderer.
    With `--rendering-method forward_plus` (`PLUS=1`) it adds worked-out corner shade and a
    mirroring floor, at about half the frame rate: measure before relying on either.
  `ToonLook.dress_room` and `dress_part` add the layers; `GreyboxRoom` and `Kit.model` call them.
  Keep nothing that holds a material or texture in a static variable: the engine reports it as
  a leak when the game quits, and `tools/check_build.sh` treats that as an error.
- **A piece from a CC0 kit** is brought into a room's model by its generator with
  `core.kit(name, pack, piece, at, turn, scale)`, from `art/third_party/<pack>/`. It keeps the
  kit's own texture and gets the game's shading and line like everything else. A piece with
  `kit` in its name is left out of the simple look. It has no collider of its own: stand
  it on something that is already in the way, or add a `solid`.
- **A hero's face is a second mesh,** `<name>_face`, with one blend shape per expression. The
  expressions are the `EXPRESSIONS` table in `art/blender/lib/face.py`; `game/actors/hero_face.gd`
  shows them. Adding one means adding it in both, and `game/tests/test_hero_face.gd` checks they
  match. A face part that an expression hides is sunk inside the head, never deleted, because
  every expression must have the same vertices.
- **Animation clips are keyed by script** in `art/blender/lib/moves.py`, in plain terms (leg swing,
  knee bend) that it turns into bone rotations. Ask the animator to `plant` a pose and it puts the
  lowest foot on the floor. The list of looping clips is in two places that must match: `LOOPS`
  there and `LOOPING` in `game/actors/hero.gd`.
- **Clips can be borrowed from a CC0 animation library** (`art/blender/lib/borrow.py`): the
  library's clip is read on its own skeleton and each bone's turn from rest is given to the
  hero's bone, so it becomes an ordinary clip in the hero's model. Both skeletons must rest in a
  T-pose. The table is `BORROWED` in `moves.py`; a clip named `<X>_b` stands in for the
  hand-keyed `<X>`. The library files are in `art/third_party/kaykit_animations/`. What the
  library lacks is made from what it has: `borrow(…, over=…, add=…)` takes a library clip and
  replaces or adds to the turn of some bones with a hand-keyed pose, which is how the pushing
  and carrying clips are its walk with other arms and a lean. A change to `borrow` must leave
  the clips that are already approved exactly as they were.
- **The temp moves the lively way, chosen at Gate A (A-B) on 2026-12-23.** `Hero.lively` is true
  unless the scene is run with `-- --moves=a`, which shows the hand-keyed movement it replaced.
  `Hero.current_clip()` names a clip by the hand-keyed one it is or stands in for. Lively, the
  hero plays the `_b` clips (`Hero._clip`) and
  puts its model under a `HeroMotion` (`game/actors/hero_motion.gd`), which leans, banks,
  squashes and stretches, turns the head to `Hero.focus` and kicks up dust. `HeroMotion` only
  moves the model: it must never change where the hero is or what it collides with, so that
  every `SOLUTION` plays the same with it on or off.
- **To check poses,** `game/dev/move_shots.gd` photographs five moments of every clip, and
  `game/dev/face_shots.gd` every expression.
- **Material flags** go after the colour name in a generator: `"steel|metal"`, `|gloss`, `|emit`
  (glows), `|lit` (glows faintly). The flag ends up in the material's name, where Godot can read it.
- **Sprites are code too.** `art/sprites/build_sprites.py` draws every icon, reaction bubble,
  particle, the logo and the app icon as SVG into `game/assets/sprites/`, which Godot imports
  directly. Change the drawing there and run `make sprites`; never edit a generated `.svg`. Godot's
  SVG importer reads plain attributes only: no CSS, `<use>`, `<text>` or filters. Lettering in a
  sprite is turned into outlines by the script. An icon is drawn on a 48-unit grid.
- **Sound effects are code too.** `art/audio/build_sounds.py` makes each one from arithmetic (no
  recordings) as a WAV in `game/assets/audio/sfx/`; its `SOUNDS` table sets every sound's level, so
  the balance is in one place. Tuned notes are in C, the key of the music. Change a sound there and
  run `make sounds`. The list is in three places that must match: `SOUNDS` there, `SOUNDS` in
  `game/audio/sfx.gd`, and the review board's manifest; a test checks the first two.
- **Claude cannot hear.** A sound is checked by its numbers (`build/sounds/sounds.json`) and by a
  spectrogram, and a clip by the loudness of its recording. Say so when presenting sound: Adam is
  always the first to listen.
- **The music** is two tracks Adam made with Suno on its free plan, in `game/assets/audio/music/`.
  Suno owns them and allows non-commercial use with credit, so they are outside the repository's
  licences (`CREDITS.md`, `LICENSE-ART.md`), the title screen credits Suno, and the game must run
  without them. If the game is ever sold, the music has to be replaced first. A track's tags are
  stripped before it is committed: Suno writes the account name into them.
- **Mock-ups** for choosing a direction are an HTML page in `art/concepts/`, turned into PNG by
  `tools/render_page.sh` (headless Chrome). A mock-up may load web fonts; the game may not.
- **Third-party assets:** CC0 only, with one exception Adam agreed to on 2026-12-13: fonts under
  the SIL Open Font Licence. A font goes in `game/assets/fonts/` with its licence file beside it as
  `<name>-OFL.txt` (a test checks this), and exports include those files. Anything else: keep the
  kit's licence file beside it in `art/third_party/`. Either way, add a line to `CREDITS.md`
  and to the credits screen (`Credits.FONTS`, `Credits.BORROWED`) in the same commit. Nothing with unclear terms goes in a public repo.

## Review gates

The full workflow is in [docs/workflow.md](docs/workflow.md). The rules that bind every session:

- **Nothing is built on unapproved art or design.** Gates: 0 Frame, 1 Style, 2 Characters,
  3 Sprites and UI, 4 Environment, M Mechanics, 5 Vertical slice.
- **Review happens on the review board**, a private Claude artifact assembled by `make board` and
  republished at each gate. Its address is in `.board.json`, which is local and not committed; the
  status of each gate is in `docs/workflow.md`.
- **The board host serves no `.glb` files.** `make board` wraps each model as base64 in a `.json`
  file, and the viewer decodes it. Publish every file in `build/board/`, in replace mode so files
  from earlier gates do not pile up.
- **Every review item has an id** (`F-01`, `P-B`, `CH-01-b`) and a status: proposed, approved or
  rework. The board's text and statuses live in `tools/board/manifest.json`. Record Adam's decision
  there and, when a gate closes, in `docs/workflow.md`.
- **Present options, not a single answer,** at the narrowing steps, and say which one you would pick.

## Code conventions

- GDScript with static types everywhere (`var speed: float = 4.0`, typed function signatures).
- `snake_case` files, functions and variables; `PascalCase` classes and node names.
- One reusable puzzle part is one scene plus one script in `game/mechanics/`. Parts talk through
  signals (`activated`, `deactivated`, `state_changed`), never by reaching into each other's nodes.
  A level wires parts together; a part knows nothing about the level.
- **The parts kit** (`game/mechanics/`): anything that can be on or off has `is_on()` and emits
  `state_changed(on)`. `Powered` parts (door, machine) run while their inputs are on; a `Wire`
  node joins a source to a `Powered` target and draws the floor cable that lights up. Things the
  hero can use extend `Interactable`; things that hold a pressure plate down are in the group
  `heavy`. Rooms are a `GreyboxRoom`, whose walls hide when the camera is behind them. A
  `GreyboxBlock` with `shown` off is a collider only, for where the room's model draws the thing;
  a `Machine` shows the model named in `model` (`rack`, `rig`, `dish`), or a plain block without one.
  A wire with `inverted` set carries its signal while its source is off (an interlock). A
  `Powered` part that takes time to switch (a `Door` waits for a clear doorway) reports its real
  state with `is_on()` and what its inputs ask for with `is_powered()`.
- **The parts of Gate P** (approved 2026-12-27; the cable, the valves and the gears are in the
  second stages of the three shifts, the conveyor in `levels/parcel.tscn`;
  `levels/parts_room.tscn` shows them and `game/tests/test_parts.gd` checks them):
  - `Conveyor`, a `Powered`: while on, it carries crates, loose carryables and the hero along
    its own x (`Hero.ride`). A wire to its child `Reverse` turns it round. It never moves a
    thing out of its own reach, so turned round it always fetches the thing back. What it
    carries queues: a thing is never run into the one ahead of it. It asks a loose thing
    first (`Carryable.can_lie_at`), so a plug is not carried past the end of its cable.
  - `Valve`, a `Powered` whose inputs are pipes (with none it is on the mains). Open, it is on;
    a `diverter` shut sends the same out of its child `Branch`, a `Port`. `Pipe` is a `Wire`
    drawn as a pipe, with bands that run from source to target while it carries.
  - `Cable` is the reel; it makes its own `Plug`, a `Carryable`, as its child `Plug`. The cable
    bends round what does not move (`Cable._follow`), counts its length round the bends and
    holds the hero back through `Carryable.restrain`. `PlugSocket` is a `Socket` that is on
    while a live cable's plug is in it.
  - `GearBoard`, a `Powered` (with no inputs its motor always runs): `Gear`s, which are
    `Carryable`s, hang on its `GearPeg`s. Gears that touch turn each other the opposite way;
    the board is on while the last gear turns the way `goal_clockwise` says. A peg stands on
    the floor in front of the board, so two pegs must not be one above the other.
  What the second stages added: `Cable.lay` is the bends a cable starts with (the server
  room's is wound round the water cooler); `GearBoard.width` draws the board narrower, and
  `stand_spread` sets the places its pegs are used from further apart than the pegs;
  `Machine.tip(degrees)` tips a model's `head` about `Machine.HUB` (the dish's bowl); `Fan`
  and `Balance` (on while its two sides agree). A `GearBoard` shows the model drawn at its
  width if there is one (`gear_board_21`), or the usual one squeezed.
  What the two new rooms added: `GlassWall` is a see-through wall along its own z with
  openings cut from the floor up (a doorway, a hatch too low for the temp). `Presence` is
  on while the temp is in its room or something heavy is on its mat, shows a line on a wall
  screen and shades a room that is off (a box of dark glass over the whole room, which
  works because the camera is always outside and above it); a level feeds what should die with the
  room from it (`Cable.live_from`, a hidden wire to a machine). `Crate.send(place)` puts a
  crate somewhere; a crate standing there goes back to its own start first, and a crate
  that falls out of a room comes back. Keep a button that calls a crate further from the
  place it calls it to than the temp can reach plus the crate's width, so that it never
  lands on the temp. A `Crate` is shown as the model named in `model`, any drawn at a
  crate's size (`crate`, `parcel`, `standee`). A job that should be ticked by something that is no part (the parcel
  being in the cold room) watches a bare `Powered` node that the level's script feeds.
  A part of a part that the hero uses is a `Handle` (the valve's wheel), and a second way out
  for a wire or pipe is a `Port` or a `Powered` child, made in `_init` so that a wire that is
  ready first can find it.
- **A script never names its own class** (`Pipe.along(…)` inside `pipe.gd`): depending on the
  order scripts load in, the engine then does not let go of them when the game quits, and
  reports dozens of leaks. Call the function by its bare name there.
- **A part's starting state is read deferred,** after the whole level is ready (`Wire`,
  `MissionTracker`). Read it at that moment, never pass a value captured in `_ready`: a part that
  settles into its start state later (a fuse box that starts filled) would be overwritten.
- **A shift is a level whose script extends `Shift`** (`game/levels/shift.gd`), which sets up the
  look, HUD and mission, and handles restart and clocking off. The order of play is `Shift.ORDER`
  (decided 2026-12-27: the three shifts at Clever Clogs AI, then the airlock, then the dish), and
  a mission's `number` is its place in it; `WEEK` in the Makefile is the same list. A shift's
  mission is the file `<level>_mission.tres` beside its scene, which is where the rota finds it.
  Keys 1 to 5 jump to a shift only when the game is run from the editor (`make run`): a build
  has no such keys.
- **The rota** (`game/ui/rota.gd`, `Rota`; layout RO-B, chosen and approved as built 2026-12-27) is the screen between
  the title and a shift: a `RotaCard` for each day of the week, Monday to Friday. A finished
  shift is stamped and can be done again, the first unfinished one is today's, and the rest are
  shut until the one before is done. The title's Clock in leads to it; a finished shift's Clock
  off and the pause menu's Back to the rota lead back; Escape there goes to the title. Monday
  goes by way of the arrival until it has been finished once. A card's picture is
  `game/assets/photos/<level>.jpg`, taken by `make rota-photos`; its day is `RotaCard.DAYS`; the
  agency's note is `Rota.NOTES`, one for each number of shifts done. A new shift needs all
  three, and a test says so. The street behind it and behind the title is `StreetBackdrop`.
- **Progress through the week is `Progress`** (`game/ui/progress.gd`, static): which shifts are
  finished, by their scenes' names, written to `user://progress.cfg` the moment a shift's last
  job is ticked (`Shift` calls `Progress.finish`). It is kept on the same terms as the
  settings, and not at all in a run played by script (`-- --demo`): a test, a screenshot or a
  recording neither reads nor writes the file (`Progress.path` is empty). `-- --done=2` shows
  the week after its first two shifts and keeps nothing. The file is read by hand, not by
  `ConfigFile`, so that a damaged one is a fresh week and not an error in the log.
- **The credits** (`game/ui/credits.gd`, `Credits`) are reached from the title screen with C.
  The first page names who and what the game is made of; the second is every licence in full:
  the engine's, those of the work inside the engine (asked of the engine itself, so they follow
  its version) and the fonts'. `Credits.FONTS` and `Credits.BORROWED` are keyed by the font
  files' names and by the folders in `art/third_party/`, and a test compares them: a new font
  or kit needs its line there, as it needs one in `CREDITS.md`.
- Mission objectives are data (`Resource` files), not code in the level script: a `Mission` holds
  `Objective`s, each naming a level node to watch. `MissionTracker` reports progress and `Hud`
  shows it. The mission also holds what the job sheet says: shift number, workplace, briefing and
  the note a member of staff left. An objective holds its `hints`: when nothing has been ticked
  off for `Hud.HINT_AFTER` seconds of play, the HUD adds the next one to the staff note as a PS
  (then a PPS), for the first job not done. `Mission.hint_order` changes which job comes first
  where the checklist's order would mislead (the dish).
- **A shift may have a second stage** (decided 2026-12-27). `Mission.second_when` names the node
  whose switching on brings a second sticky note (`second_note`, `second_from`), and an
  `Objective` marked `late` is left off the job sheet, and out of the hints, until then.
  `MissionTracker` emits `second_stage` once; the `Hud` shows the note and the new lines.
  Nothing is locked before the note comes: a late job done early is simply ticked when it
  appears.
- **The 2D look is in one place:** `game/ui/ui_kit.gd` (`UiKit`), the UI-B "Sticker" direction
  chosen at Gate 3: white panels with the navy line and a hard shadow, yellow for what can be
  pressed, staff notes as yellow sticky notes in handwriting. A screen is built in code from
  UiKit's pieces and sets no colours or fonts itself. Its colours match `build_sprites.py`.
- **Key caps come from `KeyCaps.cap(action)`,** never from a letter typed into a label: they show
  the keyboard key or the gamepad button, whichever the player last touched.
- **A container undoes the rotation of its children.** To tilt something inside one, wrap it with
  `UiKit.tilted`.
- **An effect is asked for beside the sound it goes with:** `Fx` (`game/look/fx.gd`) has
  `sparks`, `steam`, `dust` and `ring`, each added to the part at a place in the part's own
  space, played once and freed. A part asks only when `Sfx.settled()`, so that nothing goes
  off while a level puts its parts in their starting states. A box on the job sheet pops when
  it is ticked (`TickBox`).
- **A sound is asked for by name:** `Sfx.play(&"lever_on")`, from the part that makes it. `Sfx`
  (`game/audio/sfx.gd`, an autoload) keeps a new scene silent for its first moments, while parts
  settle into their starting states; a scene's own first sound must come after `Sfx.SETTLE`. A
  sound that lasts as long as something does (a crate being pushed, a machine running) is a
  player from `Sfx.loop`, started and stopped by its owner.
- **Music is the `Music` autoload:** its tracks take turns, and it is not restarted by a change of
  scene. The tracks stop dead at their ends, so the next one comes in under the last
  `Music.BLEND` seconds of the one playing while that fades away (`-- --music-at=50` starts
  the first track that far in, to check a handover without waiting for it). It mixes on its own bus, below the effects (`Sfx.MUSIC_DB`).
  Nothing plays in a headless run, under a tool script, or with `-- --mute`.
- **A machine's big moments belong to `Shift`,** not to the level: when a `Machine` starts, the
  camera draws back and trembles (`FollowCamera.pull_back`, `shake`), the room flashes brighter and
  the temp is pleased. When a handle is pulled and the machine still lacks something, the machine
  coughs (`Machine.sputter`: a fizz, a puff of steam, the `sputtered` signal) and the temp shrugs.
- **The Looks row of the pause menu** switches between the bold and the simple look and starts
  the shift again, because a room is dressed for its look when it is loaded.
- **Every shift has the pause menu** (`game/ui/pause_menu.gd`, added by `Shift`): the `pause`
  action stops the tree and puts it up. It changes settings itself and reports the rows that end
  the shift with `chosen`, which `Shift` acts on. It lets the game go on only once the key that
  pressed the row is up, or the temp would jump. Anything that must work while paused sets
  `process_mode` to always.
- **The camera's two settings,** how fast it swings and whether its keys are swapped, are
  `Sfx.camera_speed` and `Sfx.camera_swapped`, set from the pause menu with `Sfx.set_camera`
  and read by `FollowCamera.swing()`.
- **The two volumes** are `Sfx.level(bus)` and `Sfx.set_level(bus, steps)`, 0 to `Sfx.STEPS`,
  kept in `user://settings.cfg`. A test, a screenshot or a recording neither reads nor writes
  that file (`Sfx.settings_path` is empty), so clips are always at the mixed levels.
- **What carries over between scenes** is in `Session` (static variables): the hero that was
  picked, and which shift has already shown its job sheet (the rota forgets it, so a shift
  entered from there opens with its sheet).
- **The hero reacts with a bubble:** `Hero.bubble(kind)`, or an emote whose expression has one in
  `Hero.BUBBLES`. While a card is on screen the HUD sets `Hero.input_locked`.
- **Every shift has a `SOLUTION`**: a constant list of `Autopilot` steps (`goto`, `use`, `wait` …)
  that solves it, and a test that plays it and checks its dead ends (the tests extend
  `game/tests/shift_test.gd`). Running the scene with `-- --demo` plays it on screen;
  `-- --no-card` skips the job sheet and `-- --no-hud` hides the whole HUD, for screenshots, as
  do `-- --paused` (the pause menu up) and `-- --hint` (a hint on the note);
  `-- --tidy` leaves out the room's clutter.
- **To run physics faster than real time,** in a test or tool, call `Autopilot.fast_forward(times)`.
  Never set `Engine.time_scale` alone: that lengthens the physics step, and a level can then pass
  in the test and fail on screen.
- **Handling, chosen at Gate H on 2026-12-23.** A `CrateGrip` on every crate lets the hero
  take hold of it with the interact key (`Hero.grip`); it then goes only along that line,
  forward to push and back to pull, until the key or a jump lets go. Walking into a crate
  still pushes it. A jump that falls short of an edge no higher than a crate above the floor
  the hero left ends in pulling up (`Hero._look_for_ledge`); it must never reach what a full
  jump could not. `FocusMark` lines `Hero.focus` in yellow and shows where a carried thing
  would be put down. Every shift's `SOLUTION` must still pass:
  `game/tests/test_handling.gd` checks that. A camera that turns by itself was tried and
  turned down (H-4): do not bring it back unasked.
- Puzzle logic that can be tested without rendering gets a GUT test.
- The hero is `game/actors/hero.tscn` (`Hero`). It reads input through `Controls`, which registers
  the input actions in code, or from its `autopilot` callable, which is how tests and the demo
  clip steer it. Movement numbers are the constants at the top of `hero.gd`.
- `make lint` and `make test` pass before every commit. After adding a script with a new
  `class_name`, run `make import` first, or scripts that use it fail to load.
- **The game starts in full screen;** Z or F11 switches to a window and back. That is done by
  `game/ui/window_keys.gd`, an autoload, and not by the project setting, because the engine's
  `--windowed` flag does not override that setting. It leaves the window alone for a tool script
  (`-s`), a recording (`--write-movie`) or `-- --windowed` after the scene, so anything that
  captures must use one of those, as `tools/capture.sh` does.
- **The version is set in one place:** `config/version` in `game/project.godot`. The builds are
  named after it, both carry it, and the title screen shows it. Their icon is
  `app_icon_1024.png`, made from the SVG by `make sprites`.
- **A build cannot be told which scene to open.** `-- --shift=2` after the app's name starts it in
  that shift, and `-- --screen=rota` or `--screen=credits` on that screen (the title screen reads
  them), and `-- --demo --windowed --mute` work as they do with
  the editor. `tools/check_build.sh` uses them, with `--write-movie`, to see a build run.
- A recorded clip keeps the game's sound.
- **A frame rate measured with `--print-fps` is for the whole screen,** not for the size given
  with `--resolution`: the game goes to full screen unless `--windowed` comes after the scene's
  `--`. On this Mac that is 3024 by 1890 pixels.
- Capturing a screenshot or clip opens a Godot window for a few seconds. That is expected: Godot
  cannot render without one. The window must stay visible: while it is hidden or covered, game
  time crawls and a capture that waits for a moment in the game looks stuck.

## Puzzle design

Each mission starts as a one-page design in `docs/puzzles/` before any level is built: goal, verbs
used, the "aha", solution steps, and a softlock check (for every state the player can reach, how do
they get back or reset?). Then greybox, playtest by Adam, art pass, review clip.

## Git

- Public repository: no secrets, keys, tokens or personal details in any file or commit.
- Commit with the machine's configured git identity. Do not override the author.
- A release goes out only when Adam asks for one. The steps are under Release in
  [docs/workflow.md](docs/workflow.md). Before uploading, search both build files for local paths
  and personal details, as for a commit.
- **Signing leaves nothing in the repository.** The Mac certificate is found in the keychain by
  its kind, and the notary password is in the keychain profile `hhcib-notary`, which Adam stored
  himself. Never write the certificate's name, the team id, an Apple ID or a password into a
  file, a preset, a commit or a log that is kept. `game/export_presets.cfg` holds no identity.
- Every push runs the lint and the tests on GitHub (`.github/workflows/check.yml`). The Godot
  version there must match the one in the Stack table.
