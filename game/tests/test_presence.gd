extends GutTest
## The part that says whether a room is occupied: by the temp, or by
## anything heavy on the room's mat.

const HERO: PackedScene = preload("res://actors/hero.tscn")
const PRESENCE: PackedScene = preload("res://mechanics/presence.tscn")
const PLATE: PackedScene = preload("res://mechanics/pressure_plate.tscn")
const CRATE: PackedScene = preload("res://mechanics/crate.tscn")
const STILL: Dictionary = {"move": Vector2.ZERO, "jump": false, "walk": false}

var _room: Node3D
var _temp: Hero
var _mat: PressurePlate
var _eye: Presence


func before_each() -> void:
	_room = Node3D.new()
	add_child_autofree(_room)
	_room.add_child(Greybox.solid(Vector3(20.0, 0.2, 20.0), Color.WHITE, Vector3(0.0, -0.1, 0.0)))
	_temp = HERO.instantiate()
	_temp.autopilot = func() -> Dictionary: return STILL
	_temp.position = Vector3(6.0, 0.0, 0.0)
	_room.add_child(_temp)
	_mat = PLATE.instantiate()
	_mat.name = "Mat"
	_mat.position = Vector3(-1.0, 0.0, 1.0)
	_room.add_child(_mat)
	_eye = PRESENCE.instantiate()
	_eye.room_at = Vector2(0.0, 0.0)
	_eye.room_size = Vector2(6.0, 6.0)
	_eye.mat = NodePath("../Mat")
	_eye.room_name = "the lab"
	_eye.greeting = "Hello, crate!"
	_room.add_child(_eye)
	await wait_physics_frames(4)


func test_an_empty_room_is_off() -> void:
	assert_false(_eye.is_on())
	assert_eq(_eye.who(), Presence.Who.NOBODY)
	assert_eq(_eye.line(), "Nobody in the lab. Lights off!")


func test_the_temp_in_the_room_switches_it_on_and_leaving_switches_it_off() -> void:
	watch_signals(_eye)
	_temp.position = Vector3(2.0, 0.0, -2.0)
	await wait_physics_frames(3)
	assert_true(_eye.is_on())
	assert_eq(_eye.line(), "Somebody in the lab. Lights on!")
	assert_signal_emitted_with_parameters(_eye, "state_changed", [true])
	_temp.position = Vector3(3.3, 0.0, 0.0)
	await wait_physics_frames(3)
	assert_false(_eye.is_on(), "a step past the room's edge")
	assert_eq(_eye.line(), "Nobody in the lab. Lights off!")


func test_something_heavy_on_the_mat_will_do_for_somebody() -> void:
	var crate: Crate = CRATE.instantiate()
	crate.position = Vector3(-1.0, 0.0, 1.0)
	_room.add_child(crate)
	await wait_physics_frames(6)
	assert_true(_eye.is_on())
	assert_eq(_eye.who(), Presence.Who.MAT)
	assert_eq(_eye.line(), "Hello, crate!")
	_temp.position = Vector3(1.0, 0.0, 0.0)
	await wait_physics_frames(3)
	assert_eq(_eye.who(), Presence.Who.TEMP, "the temp counts first")
	crate.send(Vector3(8.0, 0.0, 8.0))
	_temp.position = Vector3(6.0, 0.0, 0.0)
	await wait_physics_frames(6)
	assert_false(_eye.is_on(), "off again with the mat bare and the temp gone")


func test_a_heavy_thing_in_the_room_but_off_the_mat_does_not_count() -> void:
	var crate: Crate = CRATE.instantiate()
	crate.position = Vector3(1.5, 0.0, -1.5)
	_room.add_child(crate)
	await wait_physics_frames(6)
	assert_false(_eye.is_on())
