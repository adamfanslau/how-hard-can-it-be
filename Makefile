# Recipes use bash (PIPESTATUS); on Linux make's own default is not bash.
SHELL   := /bin/bash
GODOT   ?= godot
BLENDER ?= blender
SCENE   ?= res://levels/test_room.tscn
VARIANTS ?= p a b c d
# The bold look's extras (corner shade, a floor that mirrors) need the Forward+
# renderer; the game's own is Mobile. PLUS=1 asks for them.
PLUS_FLAGS := --rendering-method forward_plus
# The game's version, set in one place: the project file. Builds are named after it.
VERSION := $(shell sed -n 's/^config\/version="\(.*\)"/\1/p' game/project.godot)

# Every generator script outside lib/ is one asset: art/blender/characters/placeholder.py -> characters/placeholder
GENERATORS := $(shell find art/blender -mindepth 2 -name '*.py' -not -path 'art/blender/lib/*' 2>/dev/null | sort)
NAMES      := $(patsubst art/blender/%.py,%,$(GENERATORS))

export GODOT BLENDER

.PHONY: art-shots rota-concepts rota-photos rota-shots help setup asset assets model-font renders sprites textures sounds import shot clip look-shots move-clips shift-clips ui-concepts puzzle-plans ui-shots env-shots slice-clips look-variants look-rooms move-variants handling-clips effect-shots part-clips board run outside gym parts trace test lint format export-mac export-win release-mac check-builds clean

help:
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F ':.*## ' '{printf "  %-14s %s\n", $$1, $$2}'

setup: ## Check every tool is installed and print versions
	@tools/check_tools.sh

asset: ## Build one model: make asset NAME=characters/placeholder
	@test -n "$(NAME)" || (echo "usage: make asset NAME=characters/placeholder" && exit 1)
	@tools/build_asset.sh $(NAME)

assets: ## Rebuild every generated model
	@for n in $(NAMES); do tools/build_asset.sh $$n || exit 1; done

model-font: ## Cut the semi-bold Fredoka that model lettering uses from the game's variable font
	@uv run --quiet --with fonttools fonttools varLib.instancer game/assets/fonts/fredoka.ttf \
		wght=600 wdth=100 --no-recalc-timestamp -o art/blender/fonts/fredoka-semibold.ttf

renders: ## Turntable contact sheets into build/renders/
	@for n in $(NAMES); do tools/render_asset.sh $$n || exit 1; done

sprites: ## Redraw every 2D sprite (icons, bubbles, logo, app icon) and the review sheet
	@uv run --quiet --with fonttools python3 art/sprites/build_sprites.py
	@tools/render_page.sh build/concepts/ui/sheet.html build/concepts/ui/sheet.png 1280 860
	@rsvg-convert -w 1024 -h 1024 game/assets/sprites/app_icon.svg -o game/assets/sprites/app_icon_1024.png

textures: ## Make the surface tiles (wood, carpet, plaster ...) from the CC0 sources in art/third_party/ into game/assets/textures/
	@uv run --quiet --with pillow --with numpy python3 tools/build_textures.py

sounds: ## Make every sound effect from art/audio/build_sounds.py into game/assets/audio/sfx/
	@uv run --quiet --with numpy python3 art/audio/build_sounds.py

import: ## Let Godot import new or changed assets
	@$(GODOT) --headless --path game --import >/dev/null 2>&1 || true

shot: import ## Screenshot a scene: make shot SCENE=res://levels/test_room.tscn
	@tools/capture.sh shot $(SCENE)

clip: import ## Short MP4 of a scene: make clip SCENE=res://levels/test_room.tscn
	@tools/capture.sh clip $(SCENE)

look-shots: import ## The reference room in the game's look, and every expression of both heroes
	@NAME=look_room SECONDS_ARG=3.2 tools/capture.sh shot res://levels/look_room.tscn
	@NAME=look_room SECONDS_ARG=8 tools/capture.sh clip res://levels/look_room.tscn
	@NAME=look_faces SCENE_ARGS="--close" SECONDS_ARG=10 tools/capture.sh clip res://levels/look_room.tscn
	@mkdir -p build/shots/faces
	@$(GODOT) --path game --windowed --resolution 480x480 -s res://dev/face_shots.gd -- "$(CURDIR)/build/shots/faces" 2>&1 | grep -E "ERROR|faces\]"

move-clips: import ## Every animation clip on both heroes, and a scripted run round the gym
	@NAME=moves_reel SECONDS_ARG=29 tools/capture.sh clip res://dev/reel.tscn
	@NAME=gym_demo SCENE_ARGS="--demo" SECONDS_ARG=26 tools/capture.sh clip res://levels/gym.tscn

shift-clips: import ## A screenshot of every shift, and a clip of its scripted solution
	@NAME=server_room SECONDS_ARG=1.0 SCENE_ARGS="--no-card" tools/capture.sh shot res://levels/server_room.tscn
	@NAME=server_room_demo SCENE_ARGS="--demo" SECONDS_ARG=64 tools/capture.sh clip res://levels/server_room.tscn
	@NAME=parcel SECONDS_ARG=1.0 SCENE_ARGS="--no-card" tools/capture.sh shot res://levels/parcel.tscn
	@NAME=parcel_demo SCENE_ARGS="--demo" SECONDS_ARG=56 tools/capture.sh clip res://levels/parcel.tscn
	@NAME=working_late SECONDS_ARG=1.0 SCENE_ARGS="--no-card" tools/capture.sh shot res://levels/working_late.tscn
	@NAME=working_late_demo SCENE_ARGS="--demo" SECONDS_ARG=68 tools/capture.sh clip res://levels/working_late.tscn
	@NAME=airlock SECONDS_ARG=1.0 SCENE_ARGS="--no-card" tools/capture.sh shot res://levels/airlock.tscn
	@NAME=airlock_demo SCENE_ARGS="--demo" SECONDS_ARG=46 tools/capture.sh clip res://levels/airlock.tscn
	@NAME=dish SECONDS_ARG=1.0 SCENE_ARGS="--no-card" tools/capture.sh shot res://levels/dish.tscn
	@NAME=dish_demo SCENE_ARGS="--demo" SECONDS_ARG=62 tools/capture.sh clip res://levels/dish.tscn

ui-concepts: import ## The UI directions of Gate 3, each over a game screenshot and as a sheet of parts
	@NAME=ui_base SECONDS_ARG=16 SCENE_ARGS="--demo --no-hud" tools/capture.sh shot res://levels/server_room.tscn
	@for d in a b c; do for v in game sheet; do \
		tools/render_page.sh "art/concepts/ui/directions.html?d=$$d&v=$$v" build/concepts/ui/ui_$${d}_$$v.png || exit 1; \
	done; done

rota-concepts: import ## The rota screen of 0.3.0 as two layouts, over stills of the five rooms and the street
	@NAME=bold_outside_play SECONDS_ARG=1.5 tools/capture.sh shot res://levels/outside.tscn
	@mkdir -p build/shots/faces
	@$(GODOT) --path game --windowed --resolution 480x480 -s res://dev/face_shots.gd -- "$(CURDIR)/build/shots/faces" 2>&1 | grep -E "ERROR|faces\]"
	@for r in $(WEEK); do \
		NAME=rota_$$r SECONDS_ARG=1.0 SCENE_ARGS="--no-hud --room=res://levels/$$r.tscn --at=0" tools/capture.sh shot res://dev/tour.tscn || exit 1; \
	done
	@for l in a b; do tools/render_page.sh "art/concepts/ui/rota.html?l=$$l" build/concepts/ui/rota_$$l.png || exit 1; done

rota-photos: import ## The pictures of the rooms on the rota's cards, into game/assets/photos/: run it when a room's art changes
	@mkdir -p game/assets/photos
	@for r in $(WEEK); do \
		NAME=rota_$$r SECONDS_ARG=1.0 SCENE_ARGS="--no-hud --room=res://levels/$$r.tscn --at=0" tools/capture.sh shot res://dev/tour.tscn || exit 1; \
		magick build/shots/rota_$$r.png -gravity center -crop 1056x720+0+0 +repage -resize 616x420 -quality 86 -strip game/assets/photos/$$r.jpg || exit 1; \
	done
	@$(MAKE) --no-print-directory import
	@echo "[photos] $(words $(WEEK)) rooms -> game/assets/photos/"

rota-shots: import ## The rota as it is in the game, with none, two, three and all five shifts done, and a clip of a stamp coming down
	@for n in 0 2 3 5; do \
		NAME=ui_rota_$$n SECONDS_ARG=1.6 SCENE_ARGS="--done=$$n" tools/capture.sh shot res://ui/rota.tscn || exit 1; \
	done
	@NAME=rota_demo SECONDS_ARG=11 tools/capture.sh clip res://dev/rota_demo.tscn

puzzle-plans: ## The puzzle designs of 0.3.0 as floor plans, for choosing before anything is built
	@for p in server airlock dish n2a n2b n3a n3b; do \
		tools/render_page.sh "art/concepts/puzzles/plans.html?p=$$p" build/concepts/puzzles/plan_$$p.png || exit 1; \
	done

ui-shots: import ## The screens as they are in the game: title, credits, licences, job sheet, play, end of shift, pause menu, a hint
	@NAME=ui_title SECONDS_ARG=2.2 tools/capture.sh shot res://ui/title.tscn
	@cp build/shots/ui_title.png build/shots/ui_title_credits.png
	@NAME=ui_credits SECONDS_ARG=1.6 tools/capture.sh shot res://ui/credits.tscn
	@NAME=ui_licences SECONDS_ARG=2.0 SCENE_ARGS="--licences" tools/capture.sh shot res://ui/credits.tscn
	@NAME=ui_card SECONDS_ARG=1.2 tools/capture.sh shot res://levels/server_room.tscn
	@NAME=server_room_demo SCENE_ARGS="--demo" SECONDS_ARG=64 tools/capture.sh clip res://levels/server_room.tscn
	@ffmpeg -y -loglevel error -ss 19.2 -i build/clips/server_room_demo.mp4 -frames:v 1 build/shots/ui_play.png
	@ffmpeg -y -loglevel error -ss 39.5 -i build/clips/server_room_demo.mp4 -frames:v 1 build/shots/ui_done.png
	@echo "[shot] frames of the demo -> build/shots/ui_play.png, ui_done.png"
	@NAME=ui_pause SECONDS_ARG=1.8 SCENE_ARGS="--no-card --paused" tools/capture.sh shot res://levels/server_room.tscn
	@NAME=ui_hint SECONDS_ARG=1.6 SCENE_ARGS="--no-card --hint" tools/capture.sh shot res://levels/server_room.tscn

# The shifts in the order they are played.
WEEK := server_room parcel working_late airlock dish
# The rooms that have their art, which is all of them: stills and flights are made of these.
SHIFTS := $(WEEK)
# A level photographed from a camera of its own (game/dev/close_up.gd).
CLOSE_UP := $(GODOT) --path game --windowed --resolution 1280x720 -s res://dev/close_up.gd --
CLOSE_ARGS := --no-card --no-hud --mute

env-shots: import ## Gate 4: the parts kit sheet, and stills, a camera flight and the solution clip of every room and the street
	@NAME=env_kit SIZE_ARG=2560x1440 SECONDS_ARG=3.0 tools/capture.sh shot res://dev/kit_sheet.tscn
	@magick build/shots/env_kit.png -crop 2360x920+100+190 +repage -resize 1600x build/shots/env_kit.png
	@for r in $(SHIFTS); do \
		NAME=env_$${r}_play SECONDS_ARG=1.0 SCENE_ARGS="--no-card" tools/capture.sh shot res://levels/$$r.tscn || exit 1; \
		for t in 0 9 13 17 21 25; do \
			NAME=env_$${r}_$$t SECONDS_ARG=1.0 SCENE_ARGS="--no-hud --room=res://levels/$$r.tscn --at=$$t" tools/capture.sh shot res://dev/tour.tscn || exit 1; \
		done; \
		NAME=env_$${r}_tour SECONDS_ARG=28 SCENE_ARGS="--no-hud --room=res://levels/$$r.tscn" tools/capture.sh clip res://dev/tour.tscn || exit 1; \
	done
	@NAME=env_outside_play SECONDS_ARG=1.5 tools/capture.sh shot res://levels/outside.tscn
	@for t in 0 6 11 16 21 26; do \
		NAME=env_outside_$$t SECONDS_ARG=1.0 SCENE_ARGS="--room=res://levels/outside.tscn --at=$$t" tools/capture.sh shot res://dev/tour.tscn || exit 1; \
	done
	@NAME=env_outside_tour SECONDS_ARG=28 SCENE_ARGS="--room=res://levels/outside.tscn" tools/capture.sh clip res://dev/tour.tscn
	@NAME=server_room_demo SCENE_ARGS="--demo" SECONDS_ARG=64 tools/capture.sh clip res://levels/server_room.tscn
	@NAME=airlock_demo SCENE_ARGS="--demo" SECONDS_ARG=46 tools/capture.sh clip res://levels/airlock.tscn
	@NAME=dish_demo SCENE_ARGS="--demo" SECONDS_ARG=62 tools/capture.sh clip res://levels/dish.tscn

slice-clips: import ## Gate 5: the title, the arrival and the server room's start-up as clips, and stills from them
	@NAME=title SECONDS_ARG=10 tools/capture.sh clip res://ui/title.tscn
	@NAME=arrival SECONDS_ARG=13 tools/capture.sh clip res://levels/arrival.tscn
	@NAME=server_room_demo SCENE_ARGS="--demo" SECONDS_ARG=64 tools/capture.sh clip res://levels/server_room.tscn
	@ffmpeg -y -loglevel error -ss 1.6 -i build/clips/arrival.mp4 -frames:v 1 build/shots/slice_arrival_van.png
	@ffmpeg -y -loglevel error -ss 3.8 -i build/clips/arrival.mp4 -frames:v 1 build/shots/slice_arrival_left.png
	@ffmpeg -y -loglevel error -ss 8.9 -i build/clips/arrival.mp4 -frames:v 1 build/shots/slice_arrival_sign.png
	@ffmpeg -y -loglevel error -ss 23.7 -i build/clips/server_room_demo.mp4 -frames:v 1 build/shots/slice_sputter.png
	@ffmpeg -y -loglevel error -ss 38.7 -i build/clips/server_room_demo.mp4 -frames:v 1 build/shots/slice_start.png
	@ffmpeg -y -loglevel error -ss 40.2 -i build/clips/server_room_demo.mp4 -frames:v 1 build/shots/slice_running.png

look-variants: import ## Gate L: the server room in today's look (p), the three richer ones (a, b, c) and the bold one (d). VARIANTS="b c" does some of them
	@for v in $(VARIANTS); do \
		NAME=look_$${v}_play SECONDS_ARG=1.0 SCENE_ARGS="--no-card --no-hud --look=$$v" tools/capture.sh shot res://levels/server_room.tscn || exit 1; \
		for t in 9 13 17; do \
			NAME=look_$${v}_$$t SECONDS_ARG=1.0 SCENE_ARGS="--no-hud --room=res://levels/server_room.tscn --at=$$t --look=$$v" tools/capture.sh shot res://dev/tour.tscn || exit 1; \
		done; \
		NAME=look_$${v}_running SECONDS_ARG=35.0 SCENE_ARGS="--demo --no-card --no-hud --look=$$v" tools/capture.sh shot res://levels/server_room.tscn || exit 1; \
		NAME=look_$${v}_tour SECONDS_ARG=28 SCENE_ARGS="--no-hud --room=res://levels/server_room.tscn --look=$$v" tools/capture.sh clip res://dev/tour.tscn || exit 1; \
	done
	@NAME=look_dplus_play SECONDS_ARG=1.0 GODOT_FLAGS="$(PLUS_FLAGS)" SCENE_ARGS="--no-card --no-hud --look=d" tools/capture.sh shot res://levels/server_room.tscn
	@NAME=look_dplus_running SECONDS_ARG=35.0 GODOT_FLAGS="$(PLUS_FLAGS)" SCENE_ARGS="--demo --no-card --no-hud --look=d" tools/capture.sh shot res://levels/server_room.tscn

look-rooms: import ## Gate L, step 2: the bold look in the other rooms, on the street, on the title and on the parts
	@for r in airlock dish; do \
		NAME=bold_$${r}_play SECONDS_ARG=1.0 SCENE_ARGS="--no-card --no-hud" tools/capture.sh shot res://levels/$$r.tscn || exit 1; \
		for t in 9 17; do \
			NAME=bold_$${r}_$$t SECONDS_ARG=1.0 SCENE_ARGS="--no-hud --room=res://levels/$$r.tscn --at=$$t" tools/capture.sh shot res://dev/tour.tscn || exit 1; \
		done; \
		NAME=bold_$${r}_tour SECONDS_ARG=28 SCENE_ARGS="--no-hud --room=res://levels/$$r.tscn" tools/capture.sh clip res://dev/tour.tscn || exit 1; \
	done
	@NAME=bold_outside_play SECONDS_ARG=1.5 tools/capture.sh shot res://levels/outside.tscn
	@for t in 6 16; do \
		NAME=bold_outside_$$t SECONDS_ARG=1.0 SCENE_ARGS="--room=res://levels/outside.tscn --at=$$t" tools/capture.sh shot res://dev/tour.tscn || exit 1; \
	done
	@NAME=bold_outside_tour SECONDS_ARG=28 SCENE_ARGS="--room=res://levels/outside.tscn" tools/capture.sh clip res://dev/tour.tscn
	@NAME=bold_title SECONDS_ARG=2.0 tools/capture.sh shot res://ui/title.tscn
	@NAME=bold_kit SIZE_ARG=2560x1440 SECONDS_ARG=3.0 tools/capture.sh shot res://dev/kit_sheet.tscn
	@magick build/shots/bold_kit.png -crop 2360x920+100+190 +repage -resize 1600x build/shots/bold_kit.png

move-variants: import ## Gate A: the gym run with the hand-keyed and the lively movement, pose sheets, and shift 1 solved by script
	@NAME=moves_today SCENE_ARGS="--demo --moves=a --look=p" SECONDS_ARG=26 tools/capture.sh clip res://levels/gym.tscn
	@NAME=moves_lively SCENE_ARGS="--demo --look=p" SECONDS_ARG=26 tools/capture.sh clip res://levels/gym.tscn
	@$(GODOT) --path game --windowed --resolution 300x380 -s res://dev/move_shots.gd -- $(CURDIR)/build/shots/moves_b man >/dev/null 2>&1
	@cd build/shots/moves_b && for c in Walk Walk_b Run Run_b Idle_b Jump_b Fall_b Land_b Use_b PickUp_b Celebrate_b Wave_b Push Push_b Carry Carry_b CarryIdle_b; do \
		magick $${c}_0.png $${c}_1.png $${c}_2.png $${c}_3.png $${c}_4.png +append row_$$c.png; done \
		&& magick row_Walk.png row_Walk_b.png row_Run.png row_Run_b.png row_Idle_b.png row_Jump_b.png -append ../moves_sheet.png \
		&& magick row_Fall_b.png row_Land_b.png row_Use_b.png row_PickUp_b.png row_Celebrate_b.png row_Wave_b.png -append ../moves_sheet_2.png \
		&& magick row_Push.png row_Push_b.png row_Carry.png row_Carry_b.png row_CarryIdle_b.png -append ../moves_sheet_3.png
	@ffmpeg -y -loglevel error -ss 6 -i build/clips/moves_today.mp4 -frames:v 1 build/shots/moves_today.png
	@ffmpeg -y -loglevel error -ss 6 -i build/clips/moves_lively.mp4 -frames:v 1 build/shots/moves_lively.png
	@NAME=bold_demo SCENE_ARGS="--demo --no-card" SECONDS_ARG=58 tools/capture.sh clip res://levels/server_room.tscn

handling-clips: import ## Gate H: the gym run that shows taking hold of a crate, the mark on what would be used and pulling up, with stills from it
	@NAME=handling SCENE_ARGS="--demo-handling" SECONDS_ARG=27 tools/capture.sh clip res://levels/gym.tscn
	@ffmpeg -y -loglevel error -ss 6.2 -i build/clips/handling.mp4 -frames:v 1 build/shots/handling_grab.png
	@ffmpeg -y -loglevel error -ss 11.8 -i build/clips/handling.mp4 -frames:v 1 build/shots/handling_ring.png
	@ffmpeg -y -loglevel error -ss 13.8 -i build/clips/handling.mp4 -frames:v 1 build/shots/handling_mark.png
	@for t in 19.1 19.3 19.5 19.7; do ffmpeg -y -loglevel error -ss $$t -i build/clips/handling.mp4 -frames:v 1 -vf scale=640:-1 build/shots/handling_climb_$$t.png; done
	@cd build/shots && magick handling_climb_19.1.png handling_climb_19.3.png handling_climb_19.5.png handling_climb_19.7.png +append handling_climb.png
	@$(GODOT) --path game --windowed --resolution 300x380 -s res://dev/move_shots.gd -- $(CURDIR)/build/shots/moves_b man >/dev/null 2>&1
	@cd build/shots/moves_b && for c in Hold_b Pull_b Climb; do \
		magick $${c}_0.png $${c}_1.png $${c}_2.png $${c}_3.png $${c}_4.png +append row_$$c.png; done \
		&& magick row_Hold_b.png row_Pull_b.png row_Climb.png -append ../moves_sheet_4.png

effect-shots: import ## Gate L, step 3: shift 1 solved by script, and stills of its effects (sparks, ring, steam, ticks, the end)
	@NAME=bold_demo SCENE_ARGS="--demo --no-card" SECONDS_ARG=58 tools/capture.sh clip res://levels/server_room.tscn
	@ffmpeg -y -loglevel error -ss 16.5 -i build/clips/bold_demo.mp4 -frames:v 1 build/shots/fx_fuse.png
	@ffmpeg -y -loglevel error -ss 35.1 -i build/clips/bold_demo.mp4 -frames:v 1 build/shots/fx_start.png
	@ffmpeg -y -loglevel error -ss 35.4 -i build/clips/bold_demo.mp4 -frames:v 1 build/shots/fx_steam.png
	@ffmpeg -y -loglevel error -ss 50.3 -i build/clips/bold_demo.mp4 -frames:v 1 build/shots/fx_done.png

part-clips: import ## Gate P: the room of new parts solved by script, and stills of each part before and after
	@NAME=parts_demo SCENE_ARGS="--demo" SECONDS_ARG=58 tools/capture.sh clip res://levels/parts_room.tscn
	@for v in all belt valves cable gears; do \
		NAME=parts_$${v}_off SCENE_ARGS="--view=$$v" SECONDS_ARG=1.5 tools/capture.sh shot res://levels/parts_room.tscn || exit 1; \
		NAME=parts_$${v}_on SCENE_ARGS="--view=$$v --solved" SECONDS_ARG=6 tools/capture.sh shot res://levels/parts_room.tscn || exit 1; \
	done

art-shots: import ## The art of 0.3.0: close-ups of the second stages' new pieces, and for the two new rooms stills, a camera flight and the solution clip
	@mkdir -p build/shots
	@$(CLOSE_UP) res://levels/server_room.tscn $(CURDIR)/build/shots/art_cooler.png $(CLOSE_ARGS) --eye=1.2,1.9,1.6 --at=1.7,0.6,-1.4 2>&1 | grep "\[shot\]"
	@$(CLOSE_UP) res://levels/airlock.tscn $(CURDIR)/build/shots/art_fan.png $(CLOSE_ARGS) --eye=-1.7,1.3,1.1 --at=-0.05,0.45,0.1 2>&1 | grep "\[shot\]"
	@$(CLOSE_UP) res://levels/airlock.tscn $(CURDIR)/build/shots/art_panel.png $(CLOSE_ARGS) --eye=3.3,1.5,0.5 --at=4.93,1.1,-0.3 --fov=40 2>&1 | grep "\[shot\]"
	@$(CLOSE_UP) res://levels/dish.tscn $(CURDIR)/build/shots/art_table.png $(CLOSE_ARGS) --eye=4.6,3.1,1.0 --at=5.1,2.35,-0.4 --fov=40 2>&1 | grep "\[shot\]"
	@$(CLOSE_UP) res://levels/dish.tscn $(CURDIR)/build/shots/art_gears.png $(CLOSE_ARGS) --eye=-0.9,2.5,2.0 --at=-0.9,0.6,-2.6 2>&1 | grep "\[shot\]"
	@$(CLOSE_UP) res://levels/parcel.tscn $(CURDIR)/build/shots/art_rig.png $(CLOSE_ARGS) --eye=2.4,1.9,0.3 --at=4.4,1.0,-3.1 2>&1 | grep "\[shot\]"
	@$(CLOSE_UP) res://levels/parcel.tscn $(CURDIR)/build/shots/art_parcel.png $(CLOSE_ARGS) --eye=-3.2,1.6,0.9 --at=-4.9,0.5,-1.3 2>&1 | grep "\[shot\]"
	@$(CLOSE_UP) res://levels/working_late.tscn $(CURDIR)/build/shots/art_gary.png $(CLOSE_ARGS) --eye=3.4,1.7,-0.2 --at=5.4,1.0,-2.5 2>&1 | grep "\[shot\]"
	@$(CLOSE_UP) res://levels/working_late.tscn $(CURDIR)/build/shots/art_eye.png $(CLOSE_ARGS) --eye=0.9,2.0,0.4 --at=0.7,2.3,-3.4 --fov=40 2>&1 | grep "\[shot\]"
	@$(CLOSE_UP) res://levels/working_late.tscn $(CURDIR)/build/shots/art_lights_off.png $(CLOSE_ARGS) --demo --after=13 --eye=-3.0,7.6,9.6 --at=0.2,0.2,0.4 2>&1 | grep "\[shot\]"
	@for r in parcel working_late; do \
		NAME=env_$${r}_play SECONDS_ARG=1.0 SCENE_ARGS="--no-card" tools/capture.sh shot res://levels/$$r.tscn || exit 1; \
		for t in 0 9 13 17 21 25; do \
			NAME=env_$${r}_$$t SECONDS_ARG=1.0 SCENE_ARGS="--no-hud --room=res://levels/$$r.tscn --at=$$t" tools/capture.sh shot res://dev/tour.tscn || exit 1; \
		done; \
		NAME=env_$${r}_tour SECONDS_ARG=28 SCENE_ARGS="--no-hud --room=res://levels/$$r.tscn" tools/capture.sh clip res://dev/tour.tscn || exit 1; \
	done
	@NAME=parcel_demo SCENE_ARGS="--demo" SECONDS_ARG=56 tools/capture.sh clip res://levels/parcel.tscn
	@NAME=working_late_demo SCENE_ARGS="--demo" SECONDS_ARG=68 tools/capture.sh clip res://levels/working_late.tscn
	@ffmpeg -y -loglevel error -ss 27 -i build/clips/parcel_demo.mp4 -frames:v 1 build/shots/art_parcel_played.png
	@ffmpeg -y -loglevel error -ss 45 -i build/clips/working_late_demo.mp4 -frames:v 1 build/shots/art_late_played.png

stage-clips: shift-clips ## The second stages of the three shifts: the end of each solution clip, stills from it, and the dish with its gears hung wrongly and rightly
	@ffmpeg -y -loglevel error -ss 35 -i build/clips/server_room_demo.mp4 -t 27 -c:v libx264 -crf 20 -pix_fmt yuv420p -c:a aac build/clips/stage2_server.mp4
	@ffmpeg -y -loglevel error -ss 13 -i build/clips/airlock_demo.mp4 -t 28 -c:v libx264 -crf 20 -pix_fmt yuv420p -c:a aac build/clips/stage2_airlock.mp4
	@ffmpeg -y -loglevel error -ss 30 -i build/clips/dish_demo.mp4 -t 27 -c:v libx264 -crf 20 -pix_fmt yuv420p -c:a aac build/clips/stage2_dish.mp4
	@ffmpeg -y -loglevel error -ss 39 -i build/clips/server_room_demo.mp4 -frames:v 1 build/shots/stage2_server_shut.png
	@ffmpeg -y -loglevel error -ss 45 -i build/clips/server_room_demo.mp4 -frames:v 1 build/shots/stage2_server_unwind.png
	@ffmpeg -y -loglevel error -ss 21 -i build/clips/airlock_demo.mp4 -frames:v 1 build/shots/stage2_airlock_shut.png
	@ffmpeg -y -loglevel error -ss 25.5 -i build/clips/airlock_demo.mp4 -frames:v 1 build/shots/stage2_airlock_wheel.png
	@ffmpeg -y -loglevel error -ss 31 -i build/clips/airlock_demo.mp4 -frames:v 1 build/shots/stage2_airlock_mains.png
	@ffmpeg -y -loglevel error -ss 46.5 -i build/clips/dish_demo.mp4 -frames:v 1 build/shots/stage2_dish_board.png
	@$(GODOT) --path game --windowed --resolution 1280x720 -s res://dev/dish_gears.gd -- $(CURDIR)/build/shots/stage2_dish --no-card --no-hud --mute 2>&1 | grep "\[shot\]"

board: ## Assemble the review board into build/board/
	@python3 tools/board/build_board.py

run: import ## Run the game in full screen from the title, or a shift by its place in the week or its name: make run SHIFT=2, make run SHIFT=dish (WINDOW=1 for a window, DONE=2 for the rota as it is after two shifts, with nothing saved, TIDY=1 for rooms without clutter, LOOK=p for the simple look, PLUS=1 for the bold look's extras, MOVES=a for the hand-keyed movement)
	@$(GODOT) --path game $(if $(PLUS),$(PLUS_FLAGS)) $(if $(SHIFT),res://levels/$(if $(filter 1 2 3 4 5,$(SHIFT)),$(word $(SHIFT),$(WEEK)),$(SHIFT)).tscn) $(if $(WINDOW)$(TIDY)$(LOOK)$(MOVES)$(DONE),-- $(if $(WINDOW),--windowed) $(if $(DONE),--done=$(DONE)) $(if $(TIDY),--tidy) $(if $(LOOK),--look=$(LOOK)) $(if $(MOVES),--moves=$(MOVES)))

outside: import ## Walk about on the street outside Clever Clogs AI (WINDOW=1 for a window)
	@$(GODOT) --path game res://levels/outside.tscn $(if $(WINDOW),-- --windowed)

gym: import ## Run the plain test room for trying movement (MOVES=a for the hand-keyed movement)
	@$(GODOT) --path game res://levels/gym.tscn $(if $(MOVES),-- --moves=$(MOVES))

parts: import ## Run the plain room for trying the new parts of Gate P: conveyor, valves, cable, gears (WINDOW=1 for a window)
	@$(GODOT) --path game res://levels/parts_room.tscn $(if $(WINDOW),-- --windowed)

trace: import ## Play a level's scripted solution headless and print what happens: make trace SCENE=res://levels/server_room.tscn
	@$(GODOT) --headless --path game -s res://dev/trace_run.gd -- $(SCENE)

test: import ## Run GUT tests headless
	@mkdir -p build
	@$(GODOT) --headless --path game -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit 2>&1 | tee build/test.log; \
		status=$${PIPESTATUS[0]}; \
		if grep -q "Ignoring script\|Parse Error" build/test.log; then \
			echo "[test] a test file did not load: it was left out, which is a failure"; exit 1; \
		fi; exit $$status

lint: ## gdlint and gdformat --check
	@gdlint $$(find game -name '*.gd' -not -path 'game/addons/*')
	@gdformat --check $$(find game -name '*.gd' -not -path 'game/addons/*')

format: ## Reformat GDScript in place
	@gdformat $$(find game -name '*.gd' -not -path 'game/addons/*')

export-mac: import ## Build an unsigned macOS .dmg into build/export/mac/, named after the version. For trying out, not for release
	@mkdir -p build/export/mac
	@$(GODOT) --headless --path game --export-release "macOS" ../build/export/mac/HowHardCanItBe-$(VERSION).dmg >build/export/mac/export.log 2>&1 || (cat build/export/mac/export.log; exit 1)
	@echo "[export] build/export/mac/HowHardCanItBe-$(VERSION).dmg"

export-win: import ## Build the Windows .exe into build/export/win/, named after the version
	@mkdir -p build/export/win
	@$(GODOT) --headless --path game --export-release "Windows Desktop" ../build/export/win/HowHardCanItBe-$(VERSION).exe >build/export/win/export.log 2>&1 || (cat build/export/win/export.log; exit 1)
	@echo "[export] build/export/win/HowHardCanItBe-$(VERSION).exe"

release-mac: ## The Mac build for a release: signed with the Developer ID in the keychain and notarised by Apple (takes minutes)
	@tools/sign_mac.sh $(VERSION)

check-builds: ## Check both builds' contents, icon and version, and launch the Mac one (a window opens twice). SIGNED=1 insists on a notarised Mac build
	@tools/check_build.sh $(VERSION) $(if $(SIGNED),--signed)

clean: ## Remove build outputs
	@rm -rf build
