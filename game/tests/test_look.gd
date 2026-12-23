extends GutTest
## The richer look of Gate L: surfaces, light and life are layers over the
## approved look, and the plain game is untouched by them.

const ROOM: String = "res://assets/models/env/server_room.glb"

var _level: ToonLook.Level


func before_each() -> void:
	_level = ToonLook.level
	# Each test starts from the plain look and asks for the layer it is about.
	ToonLook.level = ToonLook.Level.PLAIN


func after_each() -> void:
	ToonLook.level = _level


func test_the_game_shows_the_bold_look_unless_asked() -> void:
	assert_eq(_level, ToonLook.Level.BOLD, "L-D, chosen at Gate L")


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


func test_the_bold_look_keeps_what_a_thing_is_made_of_and_drops_the_two_tones() -> void:
	ToonLook.level = ToonLook.Level.BOLD
	var metal: StandardMaterial3D = _material("mat_rack_dark_metal-of-brushed")
	metal.metallic = 0.85
	ToonLook._restyle(metal)
	assert_almost_eq(metal.metallic, 0.85, 0.001, "metal stays metal")
	assert_almost_eq(metal.roughness, ToonLook.BOLD_ROUGH["brushed"], 0.001)
	assert_ne(metal.diffuse_mode, BaseMaterial3D.DIFFUSE_TOON)
	assert_not_null(metal.albedo_texture, "the surfaces of the lighter looks are kept")
	for kind: String in ToonLook.BOLD_ROUGH:
		assert_true(ToonLook.SURFACES.has(kind), "%s is not a surface" % kind)


func test_a_room_is_shut_off_from_the_sun_except_at_its_windows() -> void:
	var room: Node3D = (load(ROOM) as PackedScene).instantiate()
	add_child_autofree(room)
	var inward: Vector3 = RoomLight.enclose(room, Vector3(9.0, 3.0, 7.0))
	assert_almost_eq(inward, Vector3.RIGHT, Vector3.ONE * 0.01, "the windows are in the west wall")
	var blocks: Array[Node] = room.get_node("sun_shell").get_children()
	# A lid, three whole walls, and the west wall in five pieces round two windows.
	assert_eq(blocks.size(), 9)
	for block: MeshInstance3D in blocks:
		assert_eq(block.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		assert_eq(block.layers, RoomLight.SUN_ONLY, "the lamp overhead must not be shut out")
	var sun: Vector3 = RoomLight.sun_through(inward)
	assert_gt(sun.x, 0.5, "the sun shines in at the windows")
	assert_lt(sun.y, -0.3, "and down to the floor")


func test_a_change_of_look_starts_from_the_models_own_material() -> void:
	ToonLook.level = ToonLook.Level.BOLD
	var wood: StandardMaterial3D = _material("mat_wood_light-of-wood")
	var colour: Color = wood.albedo_color
	ToonLook._restyle(wood)
	assert_not_null(wood.albedo_texture)
	ToonLook.level = ToonLook.Level.PLAIN
	ToonLook._restyle(wood)
	assert_null(wood.albedo_texture, "the simple look has no surfaces")
	assert_eq(wood.albedo_color, colour, "nor their lifted colour")
	assert_eq(wood.diffuse_mode, BaseMaterial3D.DIFFUSE_TOON)
	wood.albedo_color = Color.RED
	ToonLook._restyle(wood)
	assert_eq(
		wood.albedo_color, Color.RED, "styled once for a look: a lamp keeps the colour it was given"
	)


func test_the_looks_setting_switches_between_bold_and_simple() -> void:
	ToonLook.set_simple(false)
	assert_eq(ToonLook.level, ToonLook.Level.BOLD)
	assert_false(ToonLook.is_simple())
	ToonLook.set_simple(true)
	assert_eq(ToonLook.level, ToonLook.Level.PLAIN)
	var menu: PauseMenu = PauseMenu.new()
	add_child_autofree(menu)
	var ids: Array = PauseMenu.ROWS.map(func(row: Dictionary) -> StringName: return row["id"])
	assert_has(ids, &"looks")
	assert_has(PauseMenu.ENDS, &"looks", "the shift starts again to show the other look")


func test_effects_play_once_and_clear_themselves_away() -> void:
	var host: Node3D = Node3D.new()
	add_child_autofree(host)
	var sparks: CPUParticles3D = Fx.sparks(host, Vector3(0.0, 1.0, 0.0), Color.WHITE, 6)
	assert_eq(sparks.get_parent(), host, "an effect is added to what set it off")
	assert_true(sparks.one_shot and sparks.emitting, "sparks go off once")
	assert_eq(sparks.amount, 6)
	assert_true(Fx.steam(host, Vector3.ZERO).one_shot, "so does steam")
	assert_true(Fx.dust(host, Vector3.ZERO).one_shot, "and dust")
	var ring: MeshInstance3D = Fx.ring(host, Vector3.ZERO, Color("3fb96b"), 0.8)
	assert_lt(ring.scale.x, 0.8, "a ring starts small")
	await wait_seconds(0.7)
	assert_false(is_instance_valid(ring), "and is gone when it has spread")


func test_sparks_and_rings_glow_only_in_the_bold_look() -> void:
	var host: Node3D = Node3D.new()
	add_child_autofree(host)
	var green: Color = Color("3fb96b")
	var plain: MeshInstance3D = Fx.ring(host, Vector3.ZERO, green)
	var plain_paint: StandardMaterial3D = (plain.mesh as TorusMesh).material
	assert_almost_eq(plain_paint.albedo_color.g, green.g, 0.01, "its own colour in the plain look")
	ToonLook.level = ToonLook.Level.BOLD
	var bold: MeshInstance3D = Fx.ring(host, Vector3.ZERO, green)
	var bold_paint: StandardMaterial3D = (bold.mesh as TorusMesh).material
	assert_gt(bold_paint.albedo_color.g, 1.0, "brighter than white in the bold look")
