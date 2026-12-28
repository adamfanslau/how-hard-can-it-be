# Workflow

How this game gets made: Claude writes the code and produces the art, and Adam reviews and decides at
fixed gates. Nothing is built on art or design that has not passed its gate.

## Status

| Gate | State |
|---|---|
| Toolchain and pipeline proof | done 2026-12-11 |
| 0 Frame | approved 2026-12-11: F-01 The Temp, changed to tech workplaces; head size P-A (42%). See [gdd.md](gdd.md) |
| 1 Style | approved 2026-12-11: S-B, toon with outlines. See [art-bible.md](art-bible.md) |
| 2 Characters | approved: looks CH-M2 and CH-W2 and faces CH-F1 on 2026-12-11, the 14 animation clips (CH-A1) on 2026-12-13. Side characters not started |
| 3 Sprites and UI | approved, closed 2026-12-13: direction UI-B "Sticker" with the sticky notes of UI-A, open-licence fonts allowed; the screens in the game (UI-01), the sprites (UI-02), the logo (UI-03), and the glasses as app icon (AI-1). See [art-bible.md](art-bible.md) |
| 4 Environment | approved, closed 2026-12-13: the puzzle parts as models (E-01), the server room (E-02), the airlock room (E-03), the dish room and the dish as a machine (E-04), the street outside Clever Clogs AI (E-05); rooms lived-in, with clutter (E-A); no third-party filler for now; the company names Placebo Works and Upwards Space Agency. See [art-bible.md](art-bible.md) |
| M Mechanics | approved, closed 2026-12-13: movement, jump and camera (M-01); the parts kit and three greybox rooms: a machine start, [the server room](puzzles/server-room.md) (M-02); an escape, [the airlock](puzzles/airlock.md) (M-03); and both together with a goods lift, [the dish](puzzles/dish.md) (M-04) |
| 5 Vertical slice | plan approved 2026-12-13: the scope (V-01), shift 1 finished first (MI-1), the temp is dropped off by the agency's van (IN-A), effects made by script (SO-A) with two music tracks of Adam's own, played in turn. Built in four steps. Step 1 approved 2026-12-13: the music (A-01, made with Suno on its free plan, so non-commercial use only and credited on the title screen) and the 29 effects (A-02). Step 2 approved 2026-12-13: the arrival by van (B-01), the racks' start-up sequence (B-02), the joke for a wrong move (B-03), two van sounds. Step 3 approved 2026-12-13: the pause menu with two volumes (C-01), the hint as a PS on the staff note (C-02), the street behind the title screen (C-03). Step 4 approved 2026-12-13: the Mac build (D-01) and the Windows build (D-02), version 0.1.0. **Closed 2026-12-13 with a go for production.** Released on GitHub as v0.1.0 |
| Production | plan approved 2026-12-23, replacing the one of 2026-12-13: three releases, 0.1.1 (a signed Mac build), 0.2.0 (a richer look, better animation and handling) and 0.3.0 (new parts, deeper and more shifts, the rota). See [The next iteration](#the-next-iteration) |
| Signed Mac build | tools built 2026-12-23; waiting for Adam's Developer ID certificate. Planned as 0.1.1, overtaken by 0.2.0 and then by 0.3.0, so it goes out as 0.3.1 |
| 0.2.0 | released 2026-12-23 at Adam's request, the Mac build unsigned by his choice. Not yet tried: a gamepad, and this version on a Windows PC |
| 0.3.0 | released 2026-12-28 at Adam's request, the Mac build unsigned once more: there is still no Developer ID certificate. Not yet tried: a gamepad, this version on a Windows PC, and a first-time player |
| L The richer look | step 1 closed 2026-12-23: Adam set aside the three lighter variants (L-A, L-B, L-C) as too small a step and approved **L-D, the bold look**, with the two costly Forward+ extras left out. Step 2 closed the same day: the bold look in the airlock, the dish room, the street, the title and on the parts, and the Looks setting (L-R1 to L-R4, "let's go with your recommendations"). The look of Gate 1 is kept as the Simple setting. Step 3, the effects (L-F1), approved the same day ("L-F1 ok"). Gate L is closed |
| A Animation | closed 2026-12-23: **A-B** approved ("A-B ok, mirror is fine"): clips borrowed from KayKit's CC0 library, taken from a GitHub mirror, and a body that reacts. **A-D** approved the same day: push, carry and standing-with-a-box clips made from the library's walk. Pull, hold and climb clips came with Gate H |
| H Handling | step 1 closed 2026-12-23 ("let's go with your recommendations"): **H-1** take hold of a crate to push and pull, **H-2** pull up onto a low ledge and **H-3** a mark on what would be used are in the game. **H-4**, a camera that drifts behind, was turned down and removed. Camera speed and swapped camera keys were added to the pause menu the same day. Still to do: a gamepad tried by Adam |
| P New parts | closed 2026-12-27 ("P-1 ok, P-2 ok, P-3 ok, P-4 ok"): **P-1** conveyor, **P-2** valve and pipes, **P-3** plug and cable, **P-4** gears, each with its model, sounds and tests, in a plain room (`make parts`). None is in a shift yet |
| Puzzle designs | closed 2026-12-27 ("PZ-1 ok, PZ-2 ok, PZ-3 ok, N2-A, N3-A"): a second stage for each shift, teaching one new part: the server room and the cable (**PZ-1**), the airlock and valves (**PZ-2**), the dish and gears (**PZ-3**); the second shift at Clever Clogs AI is [**N2-A**, Sign for a parcel](puzzles/clever-clogs-2.md) (the conveyor), and the third is [**N3-A**, Working late](puzzles/clever-clogs-3.md) (a room that switches off). N2-B and N3-B were not chosen. With them: a second stage arrives as a second sticky note, and the week runs Clever Clogs AI's three shifts, then the airlock, then the dish |
| Second stages | closed 2026-12-27 ("ST-1 ok, ST-2 ok, ST-3 ok"): the three second stages stay as built, in plain blocks (**ST-1** server room, **ST-2** airlock, **ST-3** dish; the dish's gearbox stays on the back wall). `make stage-clips` records them |
| New rooms | closed 2026-12-27 ("NR-1 ok, NR-2 ok"): the two new shifts at Clever Clogs AI stay as built, in plain blocks: **NR-1** Sign for a parcel and **NR-2** Working late. They are shifts 2 and 3 of the week, which now has five (`Shift.ORDER`: server room, parcel, working late, airlock, dish). Two questions went unanswered and keep their state: Working late does not force its first step, and the assistant is still called Klomp. They were approved as plain blocks |
| Art of 0.3.0 | closed 2026-12-27 ("AR-1 ok, AR-2 ok, AR-3 ok, AR-4 ok"): all as made. **AR-1** the second stages' pieces (water cooler; fans and pressure panel; Pat's table, mug, gear box and the narrow gear board), **AR-2** goods-in and the cold room (room model, parcel, card rig), **AR-3** the late office (room model, cardboard Gary, the assistant's screen, a switched-off room shaded all over), **AR-4** four sounds (fan, panel, the assistant on and off). `make art-shots` records them |
| Rota | closed 2026-12-27 ("RO-B, weekdays, one at a time"): of the two layouts in the mock-up (`art/concepts/ui/rota.html`, `make rota-concepts`), **RO-B**, five cards with a picture of each room, was chosen over **RO-A**, a list. The shifts are named after weekdays, and open one at a time |
| Rota in the game | closed 2026-12-27 ("RG-1 ok, RG-2 ok"): as built. **RG-1** the rota screen (`game/ui/rota.gd`, `make run`, `make run DONE=2`), **RG-2** saved progress (`user://progress.cfg`) and what changed with it: Clock off at the end of a shift, Back to the rota in the pause menu, and keys 1 to 5 only under `make run`. `make rota-shots` records it |
| Credits | closed 2026-12-27 ("CR-1 ok"): as built, without a name or the repository's address. **CR-1** the credits screen, reached with C from the title (`game/ui/credits.gd`): who made what, the music, fonts and borrowed kits on one page, every licence in full on a second |
| Before 0.3.0 | overtaken by the release of 2026-12-28, which Adam asked for with two checks still open. Measured 2026-12-27: the downloads are 85.0 MB (Mac) and 126.7 MB (Windows), 6 MB more than 0.1.0 each; at full screen on the development Mac the busiest room, the server room, runs at 114 frames a second with the limit off, and the other four at 120 to 157. Still to do, both Adam's: the Windows build on a real PC, and a first-time player; a trial build of both systems is made into `build/trial/` for that, by hand, so that the kept release builds are not written over. `make check-builds` now also opens the build on the rota and on the licences |

The review board is a private page; its address is kept in the local file `.board.json`.

## How artwork is reviewed

There is one persistent **review board**: a private web page (a Claude artifact) rebuilt by
`make board` and republished at every gate. Its sections are `#pitch`, `#style`, `#characters`,
`#sprites`, `#environment` and `#levels`.

- **3D models** appear in an interactive viewer: orbit, zoom, play each animation, switch backdrop.
  The viewer loads the same `.glb` file the game uses.
- **2D art** (concept sheets, palettes, icons, UI mock-ups) is shown as SVG.
- **In-engine look** is shown as Godot screenshots and short MP4 clips of rooms and gameplay.
- **Every item has an id** such as `CH-01-b` and a status: proposed, approved or rework. Decisions
  are recorded in `tools/board/manifest.json`.

Game feel cannot be judged from a clip. For anything about controls, camera or puzzle flow, the
review is playing the build with `make run`.

Before anything reaches the board, Claude renders it, looks at the render and fixes what is wrong.

## The art pipeline

```
art/blender/<kind>/<name>.py      generator script (source of truth)
        │  blender --background
        ▼
build/models/<name>.glb           validated with gltf-validator
        │
        ├──► game/assets/models/<name>.glb     used by Godot, committed
        ├──► build/renders/<name>.png          8-angle turntable contact sheet
        └──► build/board/models/<name>.json    the same .glb, wrapped for the review board viewer

game/levels/<scene>.tscn
        │  godot (windowed, quits by itself)
        ├──► build/shots/<scene>.png
        └──► build/clips/<scene>.mp4
```

Original models are generated by script, so each one can be rebuilt, diffed and adjusted in review
("make the head 10% bigger") by changing a number. CC0 kits supply background furniture and clutter.

**Humanoid animation** is the riskiest art task. Both heroes use a standard humanoid skeleton so that
Godot's retargeting can apply clips from a CC0 animation library. Game-specific moves, such as the
comic fail, are authored by script on top.

## Gates

Two tracks run in parallel after Gate 0: art (Gates 1 to 4) and mechanics (Gate M). They meet at the
vertical slice.

### Gate 0: Frame

**Presented:** three story frames for the same game: who the hero is and why they keep ending up in
locked rooms with broken machines. Each has a logline, a list of locations, three sample puzzles and
one sample mission briefing for tone. Also the first proportion sketches of the man and the woman, as
SVG and as a rough 3D blockout.

**Decided:** the frame, and the head-to-body proportion. `docs/gdd.md` is seeded from the choice.

### Gate 1: Style

**Presented:** the same test room (the AI startup's server room, with both heroes in it) in three
looks. (The comparison scene has since become `game/levels/look_room.tscn`, the reference room for
the chosen look.) They vary
how far "cartoonish" is pushed against "realistic": edge treatment, colour saturation, material
detail and lighting. Also the palette, a scale chart and the UI font.

**Decided:** the look. It becomes `docs/art-bible.md` and a shared material and lighting library.

### Gate 2: Characters

**Presented, in narrowing steps:**

1. Looks: hair, glasses and casual outfit options for the man and the woman, as simple 3D models.
   (Planned as 2D silhouettes; done in 3D because the generator made that just as quick.)
2. 3D blockouts of the chosen ones.
3. Refined, rigged models with faces and expressions.
4. Animations: idle, walk, run, jump, fall, land, push, carry, pull lever, press button, shrug,
   celebrate, comic fail.

Recurring side characters go through a shorter version.

**Decided:** each narrowing step.

### Gate 3: Sprites and UI

**Presented:** HUD icons, mission cards, speech bubbles and emotes, button prompts, particle sprites,
the logo, the app icon and the character-select screen. All authored as SVG.

**Decided:** the icon set and the UI direction.

In two steps. First the direction: two or three mock-ups of the same screen and the same sheet of
parts, drawn as one HTML page in `art/concepts/ui/` and rendered by `make ui-concepts`. Then the full
set in the chosen direction, drawn as SVG by `art/sprites/build_sprites.py` (`make sprites`), and the
screens built in the game (`make ui-shots` photographs them).

### Gate 4: Environment

**Presented:** a room kit (walls, floors, doors, windows, stairs, furniture) and a machine kit
(panels, pipes, valves, levers, fuse boxes, gears, gauges, cables, conveyor). Shown as kit sheets,
beauty shots, and a fly-through clip of one finished room and one exterior.

**Decided:** the kits, and which CC0 pieces are acceptable as filler.

### Gate M: Mechanics

**Presented:** a playable greybox. Character controller (with coyote time and jump buffering), follow
camera with cutaway walls, push, carry, interact, machine parts wired together by signals, the
mission and objective system, and reset. Three rooms: one escape, one machine start, one combining
both.

**Decided:** whether it feels good to play.

### Gate 5: Vertical slice

**Presented:** one complete mission: intro gag, puzzle, the machine roaring into life, UI, sound,
character select, and exported `.dmg` and `.exe` builds.

**Decided:** go or no-go for production.

## Production loop

After the vertical slice, each mission follows the same loop:

1. One-page puzzle design in `docs/puzzles/`: goal, verbs used, the "aha", solution steps, and a
   softlock check.
2. Greybox level, with its solution written down as scripted input and a test that plays it, so a
   level that stops being solvable fails `make test`.
3. Adam plays it.
4. Art pass.
5. Review clip on the board.

## Puzzle rules

- Teach one mechanic alone, then combine it, then twist it.
- A machine must read clearly: what connects to what, and what state each part is in.
- Every level can be reset and can never be softlocked.
- A mission runs 6 to 10 minutes and has two or three things to work out (3 to 8 minutes until 0.3.0).
- A workplace's first shift teaches, its second combines, its third twists.
- Failure is slapstick (a puff of steam, a shrug, try again), never harm.
- An optional hint appears after a period of no progress.

## The next iteration

Approved by Adam on 2026-12-23, after he had played 0.1.0. His decisions: the Mac build is signed
(he has Apple's paid membership) and the Windows one is not, for now; the toon look stays and gets
richer, and CC0 textures, models and animation may now be used; puzzles get longer and harder,
handling smoother, and there are more kinds of parts. The game is nine shifts in the end, three
per workplace, Clever Clogs AI first, with a rota screen and saved progress.

| Release | What it is | Why in this order |
|---|---|---|
| **0.1.1** | The same game, with a Mac build that opens with a double click | Small, and proves the signing before anything depends on it |
| **0.2.0** | Looks and feels better: gates L, A and H, applied to everything that exists | No puzzle changes, so the scripted solutions and the tests are the safety net |
| **0.3.0** | More to solve: gate P, the three shifts deepened, two new shifts at Clever Clogs AI, the rota | New puzzles are built once, in the final look and with the final handling |

Placebo Works (0.4.0), Upwards Space Agency (0.5.0) and 1.0.0 follow and are not planned yet.

| Gate | I present | Adam decides |
|---|---|---|
| **L The richer look** | The server room in three variants beside today's: L-A surfaces (soft CC0 textures under the toon shading), L-B surfaces and light (window light, contact shadows, glow), L-C surfaces, light and life (moving screens, fans, CC0 furniture as clutter). Then the sprites and effects in the chosen one | The look. The art bible is rewritten, then every room, the street and the parts follow |
| **A Animation** | Clips that blend instead of cutting; today's hand-keyed clips beside clips from a CC0 library, on the same hero; the new clips (start and stop, turn, climb up, pick up, carry, strain) | Which version of each clip |
| **H Handling** | A gym to play in, each change switchable: pushing and pulling the crate, climbing up, jump height, what would be used shown before the key is pressed, the camera, a gamepad | What feels right |
| **P New parts** | Plug and cable, valve and pipes, gears, conveyor: each as a model, in a plain test room, with its test and sounds | Each part |

Then, per shift, the loop under Production below, with a target of 6 to 10 minutes and two or
three things to work out. Before 0.3.0: a credits screen, a frame-time check of the busiest room,
the download size against 0.1.0, and someone who has never seen the game playing it.

When gate L closes, two rules of the art bible change: detail may be textured as well as
modelled, and CC0 kits may fill a room. Each source keeps its licence file in `art/third_party/`
and gets a line in `CREDITS.md`.

## Release

A release is made by hand, on Adam's Mac, when Adam asks for one:

1. Set the version in `game/project.godot`.
2. `make release-mac export-win`, then `make check-builds SIGNED=1`.
3. Search both files for local paths and personal details, as for a commit.
4. `gh release create v<version>` with the two files, and their SHA-256 checksums in the notes.
5. Adam downloads the `.dmg` in a browser and opens it with a double click, and runs the `.exe`
   on a real Windows PC. Neither can be tried on the Mac that built them.

The first, v0.1.0, was made on 2026-12-13 without step 2's signing, and macOS refused to open it.
v0.2.0 was released on 2026-12-23 with the Mac build still unsigned, by Adam's choice on the day,
because the certificate had not been made yet. v0.3.0 followed on 2026-12-28, unsigned for the
same reason; the signed build is to follow as 0.3.1.

**The Mac build is signed and notarised** by `tools/sign_mac.sh` (`make release-mac`): it exports
the app, signs it with the Developer ID Application certificate it finds in the keychain, has Apple
check it, staples Apple's ticket to it, packs the `.dmg`, and does the same for the `.dmg`. The
ticket on the app means a copy dragged out of the `.dmg` opens without the internet. What it needs
on the Mac, once:

- a **Developer ID Application** certificate (Xcode, Settings, Accounts, Manage Certificates),
  which only a paid Apple Developer membership can make;
- a notarytool profile called `hhcib-notary`, stored with
  `xcrun notarytool store-credentials hhcib-notary` and an app-specific password.

No name, team id or password is in this repository, and none may be added: the certificate is
found in the keychain and the password stays there. `make export-mac` still makes an unsigned
build for trying out, and `SIGN_IDENTITY=- tools/sign_mac.sh <version>` rehearses every step that
needs no certificate. From macOS 15 an unsigned app can only be opened through System Settings,
Privacy & Security, Open Anyway.

**The Windows build is not signed,** by Adam's choice of 2026-12-23, so Windows shows "Windows
protected your PC" until More info, Run anyway is chosen. The routes found, for later:

| Route | Cost | Catch |
|---|---|---|
| Certum open-source certificate, key in their cloud | about 49 euro a year | Issued to a person after an identity check. The warning fades only as the certificate earns a reputation |
| Microsoft Store | free for an individual | Microsoft signs the package, so no warning at all, but the game is installed from the Store and reviewed; the `.exe` on GitHub stays unsigned |
| Azure Artifact Signing | about 10 dollars a month | Individuals only in the USA and Canada |
| SignPath Foundation | free for open source | Every part must be open source, which the Suno music is not, and builds must come from CI |

**On GitHub** a workflow (`.github/workflows/check.yml`) runs the lint and the tests on every
push. It builds nothing: signing needs the certificate, and that stays on the Mac.
