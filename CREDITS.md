# Credits

## Engine and tools

- [Godot Engine](https://godotengine.org/), MIT licence.
- [GUT](https://github.com/bitwes/Gut) (Godot Unit Test), MIT licence, vendored in `game/addons/gut`.
- [Blender](https://www.blender.org/), used to generate the models. Not distributed with the game.

## Fonts

The game's lettering uses three fonts under the SIL Open Font Licence 1.1. They are in
`game/assets/fonts/`, unmodified apart from the file name, each with its licence file beside it. The
licence files are included in exported builds.

| Font | Copyright | Used for |
|---|---|---|
| [Fredoka](https://github.com/hafontia/Fredoka-One) | The Fredoka Project Authors | Headings, buttons, key caps, the logo |
| [Figtree](https://github.com/erikdkennedy/figtree) | The Figtree Project Authors | Text |
| [Caveat](https://github.com/googlefonts/caveat) | The Caveat Project Authors | Handwritten notes from staff |

The logo and the reaction bubbles contain letter shapes from Fredoka, turned into outlines by
`art/sprites/build_sprites.py`.

Signs and labels in the 3D models are also Fredoka. Blender cannot pick a weight from a variable
font, so `art/blender/fonts/fredoka-semibold.ttf` is a modified copy: the same font fixed at weight
600 by `make model-font`, under the same licence, which is beside it. It is used to build the models
and is not part of the game.

## Music

The two tracks in `game/assets/audio/music/` ("Level Up!", parts 1 and 2) were made with
[Suno](https://suno.com/) by the game's author, on Suno's free plan.

**They are not open source and are not covered by this repository's licences.** Under Suno's terms
for the free plan, Suno owns the tracks and allows them to be used for non-commercial purposes
only, with credit to Suno. They are here because this game is free and non-commercial. If you fork
or reuse this project, do not sell, monetise or relicense the music: replace it. The game runs
without the files.

The game credits them on its title screen: "Music made with Suno".

## Other third-party assets

Only CC0 assets are used. Each kit is kept in `art/third_party/` with its licence file.

| Asset | Author | Licence | Used for |
|---|---|---|---|
| _none yet_ | | | |
