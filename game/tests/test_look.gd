extends GutTest
## The richer look of Gate L: surfaces, light and life are layers over the
## approved look, and the plain game is untouched by them.

const ROOM: String = "res://assets/models/env/server_room.glb"

var _level: ToonLook.Level


func before_each() -> void:
	_level = ToonLook.level


func after_each() -> void:
	ToonLook.level = _level


func test_the_game_shows_the_plain_look_unless_asked() -> void:
	assert_eq(_level, ToonLook.Level.PLAIN)


func test_every_surface_has_its_tile_and_the_generators_know_the_same_kinds() -> void:
	for kind: String in ToonLook.SURFACES:
		assert_true(ResourceLoader.exists(ToonLook.TILE % kind), "no tile for %s" % kind)
	var core: String = FileAccess.get_file_as_string("res://../art/blender/lib/core.py")
	if core.is_empty():
		pending("the generators are not beside the game here")
		return
	var line: String = core.get_slice("SURFACES = {", 1).get_slice("}", 0)
	var kinds: Array[String] = []
	for word: String in line.split(","):
		kinds.append(word.strip_edges().trim_prefix('"').trim_suffix('"'))
	kinds.sort()
	var ours: Array[String] = []
	ours.assign(ToonLook.SURFACES.keys())
	ours.sort()
	assert_eq(kinds, ours, "SURFACES in core.py and in toon_look.gd")


func test_a_surface_is_laid_over_its_colour_only_in_the_richer_look() -> void:
	var plain: StandardMaterial3D = _material("mat_wood_light-of-wood")
	ToonLook._restyle(plain)
	assert_null(plain.albedo_texture, "the plain look has no textures")

	ToonLook.level = ToonLook.Level.SURFACES
	var wood: StandardMaterial3D = _material("mat_wood_light-of-wood")
	ToonLook._restyle(wood)
	assert_not_null(wood.albedo_texture)
	assert_true(wood.uv1_triplanar, "laid by position: the models have no texture coordinates")
	var lifted: Color = wood.albedo_color
	ToonLook._restyle(wood)
	assert_eq(wood.albedo_color, lifted, "a shared material is not lifted twice")

	var paint: StandardMaterial3D = _material("mat_wood_light")
	ToonLook._restyle(paint)
	assert_null(paint.albedo_texture, "a colour called wood is not made of wood")


func test_shade_goes_under_what_stands_on_the_floor() -> void:
	var standing: MeshInstance3D = _box(Vector3(1.0, 0.8, 0.6), 0.4)
	var hanging: MeshInstance3D = _box(Vector3(1.0, 0.8, 0.1), 1.6)
	var rug: MeshInstance3D = _box(Vector3(2.0, 0.016, 2.0), 0.008)
	var look: StandardMaterial3D = RoomLight._shade_look()
	for mesh: MeshInstance3D in [standing, hanging, rug]:
		RoomLight._shade(mesh, mesh.get_aabb(), RoomLight.SHADE_REACH, false, look)
	assert_eq(standing.get_child_count(), 1)
	assert_eq(hanging.get_child_count(), 0, "nothing under a thing on the wall")
	assert_eq(rug.get_child_count(), 0, "nor under a thing that lies flat")
	var shade: MeshInstance3D = standing.get_child(0)
	assert_almost_eq(shade.get_aabb().size.x, 1.0 + RoomLight.SHADE_REACH * 2.0, 0.001)


func test_a_lit_lamp_is_brighter_than_white_only_in_the_richer_looks() -> void:
	assert_eq(ToonLook.lamp(Machine.RUNNING), Machine.RUNNING, "the plain look leaves lamps alone")
	ToonLook.level = ToonLook.Level.LIGHT
	assert_gt(ToonLook.lamp(Machine.RUNNING).g, 1.0, "a lit lamp glows")
	assert_eq(ToonLook.lamp(Machine.DEAD), Machine.DEAD, "a dead light must still look dead")


func test_kit_pieces_are_in_the_room_only_in_the_richest_look() -> void:
	assert_eq(await _kit_pieces(), 0, "the plain game shows no kit furniture")
	ToonLook.level = ToonLook.Level.LIFE
	assert_gt(await _kit_pieces(), 0)


func _kit_pieces() -> int:
	var room: GreyboxRoom = GreyboxRoom.new()
	room.art = load(ROOM)
	add_child_autofree(room)
	await get_tree().process_frame
	var count: int = 0
	for node: Node in room.find_children("*_kit_*", "", true, false):
		if not node.is_queued_for_deletion():
			count += 1
	return count


func _material(material_name: String) -> StandardMaterial3D:
	var result: StandardMaterial3D = StandardMaterial3D.new()
	result.resource_name = material_name
	result.albedo_color = Color("e2b987")
	return result


func _box(size: Vector3, centre_height: float) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var result: MeshInstance3D = MeshInstance3D.new()
	result.mesh = mesh
	result.position.y = 0.0
	# A room's pieces carry their place in the mesh itself: do the same.
	var moved: ArrayMesh = ArrayMesh.new()
	var arrays: Array = mesh.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in points.size():
		points[i].y += centre_height
	arrays[Mesh.ARRAY_VERTEX] = points
	moved.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	result.mesh = moved
	add_child_autofree(result)
	return result
