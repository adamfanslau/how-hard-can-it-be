class_name GreyboxRoom
extends Node3D
## A plain room: a floor and four walls, with an optional doorway. A wall is
## hidden whenever the camera is behind it, so the room is always seen as a
## cutaway. Hidden walls still stop the hero. The origin is the middle of the floor.

enum Wall { NONE, NORTH, EAST, SOUTH, WEST }

const THICKNESS: float = 0.2

## Inside width (x), height and depth (z), in metres.
@export var size: Vector3 = Vector3(9.0, 3.0, 7.0)
@export var doorway: Wall = Wall.NONE
## Where along the wall the doorway is, measured from the wall's middle.
@export var doorway_at: float = 0.0
@export var doorway_size: Vector2 = Vector2(1.2, 2.0)
@export var floor_colour: Color = Color("bcc6d6")
@export var wall_colour: Color = Color("f4f1ea")
## The room's model (art/blender/env). With one, this node draws nothing of
## its own and only keeps the hero in. The model's objects named
## shell_<side>_... or prop_<side>_... hide with the wall on that side.
@export var art: PackedScene

## The model's objects that belong to each wall, by side: "north", "east" ...
var _dressing: Dictionary = {}

## Each wall with the direction that points into the room.
var _walls: Array[Array] = []


func _ready() -> void:
	var floor_size: Vector3 = Vector3(size.x + THICKNESS * 2.0, THICKNESS, size.z + THICKNESS * 2.0)
	add_child(_slab(floor_size, floor_colour, Vector3(0.0, -THICKNESS / 2.0, 0.0)))
	if art:
		_dress()
	_add_wall(Wall.NORTH, Vector3(0, 0, -1), size.x)
	_add_wall(Wall.SOUTH, Vector3(0, 0, 1), size.x)
	_add_wall(Wall.EAST, Vector3(1, 0, 0), size.z)
	_add_wall(Wall.WEST, Vector3(-1, 0, 0), size.z)


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	for entry: Array in _walls:
		var wall: Node3D = entry[0]
		var inward: Vector3 = entry[1]
		wall.visible = (camera.global_position - wall.global_position).dot(inward) > 0.0
		for node: Node3D in _dressing.get(entry[2], []):
			node.visible = wall.visible


## Builds the wall on one side. `outward` points from the room's middle to the
## wall; `length` is how long the wall is.
func _add_wall(side: Wall, outward: Vector3, length: float) -> void:
	var wall: Node3D = Node3D.new()
	wall.name = "shell_wall_%s" % Wall.keys()[side].to_lower()
	var half_depth: float = (size.z if outward.z != 0.0 else size.x) / 2.0
	wall.position = outward * (half_depth + THICKNESS / 2.0)
	add_child(wall)
	_walls.append([wall, -outward, Wall.keys()[side].to_lower()])
	var along: Vector3 = Vector3(absf(outward.z), 0.0, absf(outward.x))
	if side != doorway or side == Wall.NONE:
		_add_piece(wall, along, -length / 2.0 - THICKNESS, length / 2.0 + THICKNESS, 0.0, size.y)
		return
	var left: float = doorway_at - doorway_size.x / 2.0
	var right: float = doorway_at + doorway_size.x / 2.0
	_add_piece(wall, along, -length / 2.0 - THICKNESS, left, 0.0, size.y)
	_add_piece(wall, along, right, length / 2.0 + THICKNESS, 0.0, size.y)
	_add_piece(wall, along, left, right, doorway_size.y, size.y)


## One slab of wall, from `from` to `to` along the wall and `low` to `high` up it.
func _add_piece(
	wall: Node3D, along: Vector3, from: float, to: float, low: float, high: float
) -> void:
	var across: Vector3 = Vector3(along.z, 0.0, along.x)
	var slab: Vector3 = along * (to - from) + across * THICKNESS + Vector3.UP * (high - low)
	var centre: Vector3 = along * (from + to) / 2.0 + Vector3.UP * (low + high) / 2.0
	wall.add_child(_slab(slab, wall_colour, centre))


## A piece of the plain room, or only its collider when the art is shown.
func _slab(slab: Vector3, colour: Color, centre: Vector3) -> StaticBody3D:
	return Kit.blocker(slab, centre) if art else Greybox.solid(slab, colour, centre)


## Shows the room's model, and sorts its objects by the wall they go with.
## `-- --tidy` on the command line leaves out everything named clutter.
func _dress() -> void:
	var model: Node3D = art.instantiate()
	add_child(model)
	ToonLook.apply(model, ToonLook.OUTLINE_PROP)
	ToonLook.dress_room(model, size)
	var tidy: bool = OS.get_cmdline_user_args().has("--tidy")
	for node: Node in model.get_children():
		var words: PackedStringArray = String(node.name).split("_")
		if tidy and words.has("clutter"):
			node.queue_free()
		elif words.has("kit") and ToonLook.level < ToonLook.Level.LIFE:
			# Pieces from a CC0 kit are part of the richer look only, for now.
			node.queue_free()
		elif words.size() > 1 and node is Node3D and Wall.keys().has(words[1].to_upper()):
			if not _dressing.has(words[1]):
				_dressing[words[1]] = []
			_dressing[words[1]].append(node)
