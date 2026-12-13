extends GutTest
## Shared by the tests of the shifts: loads a level and plays its scripted
## solution faster than real time.

## A solution takes up to a minute of game time; run it faster than that.
const SPEED: float = 8.0
const STILL: Dictionary = {"move": Vector2.ZERO, "jump": false, "walk": false}

var _level: Node3D
var _hero: Hero


func load_level(scene: PackedScene) -> void:
	_level = scene.instantiate()
	add_child_autofree(_level)
	_hero = _level.get_node("Hero")
	_hero.autopilot = func() -> Dictionary: return STILL
	await wait_physics_frames(3)


func after_each() -> void:
	Autopilot.fast_forward(1.0)


## Steers the hero through `steps` and waits until the last one is done, or
## for `limit` seconds of game time. Returns true if it got to the end.
func play(steps: Array[Array], limit: float = 90.0) -> bool:
	var pilot: Autopilot = Autopilot.steer(_hero, steps)
	Autopilot.fast_forward(SPEED)
	var waited: float = 0.0
	while not pilot.is_finished() and waited < limit:
		await wait_physics_frames(30)
		waited += 0.5
	Autopilot.fast_forward(1.0)
	pilot.queue_free()
	_hero.autopilot = func() -> Dictionary: return STILL
	gut.p("hero ended at %s after %.1f seconds of play" % [_hero.position, waited])
	return pilot.is_finished()


## Plays the level's own SOLUTION.
func play_solution() -> bool:
	var steps: Array[Array] = []
	steps.assign(_level.get("SOLUTION"))
	return await play(steps)


func part(node_name: String) -> Node:
	return _level.get_node(node_name)
