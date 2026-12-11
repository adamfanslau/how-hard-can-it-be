extends GutTest
## Checks the heroes' expressions and the look that is applied to models.

const HERO_MODELS: Array[String] = [
	"res://assets/models/characters/hero_man.glb",
	"res://assets/models/characters/hero_woman.glb",
]
const ROOM_MODEL: String = "res://assets/models/env/startup_server_room.glb"


func test_hero_faces_have_every_expression() -> void:
	for path: String in HERO_MODELS:
		var mesh: MeshInstance3D = HeroFace.find_face_mesh(_instantiate(path))
		assert_not_null(mesh, "%s has a face mesh with blend shapes" % path)
		if mesh == null:
			continue
		for shape: StringName in HeroFace.EXPRESSIONS + [HeroFace.BLINK]:
			assert_ne(mesh.find_blend_shape_by_name(shape), -1, "%s has %s" % [path, shape])


func test_face_shows_one_expression_at_a_time() -> void:
	var face: HeroFace = _face_on(_instantiate(HERO_MODELS[0]))
	face.show_expression(&"Happy", 0.0)
	assert_eq(face.weight(&"Happy"), 1.0, "Happy is fully on")
	face.show_expression(&"Worried", 0.0)
	assert_eq(face.weight(&"Happy"), 0.0, "Happy is off again")
	assert_eq(face.weight(&"Worried"), 1.0, "Worried is fully on")
	face.show_expression(HeroFace.NEUTRAL, 0.0)
	for shape: StringName in HeroFace.EXPRESSIONS:
		assert_eq(face.weight(shape), 0.0, "%s is off when neutral" % shape)


func test_face_ignores_an_unknown_expression() -> void:
	var face: HeroFace = _face_on(_instantiate(HERO_MODELS[0]))
	face.show_expression(&"Happy", 0.0)
	face.show_expression(&"Furious", 0.0)
	assert_eq(face.expression, &"Happy", "the expression did not change")
	assert_eq(face.weight(&"Happy"), 1.0, "Happy is still on")


func test_look_outlines_props_and_heroes_but_not_walls_or_faces() -> void:
	var room: Node = _instantiate(ROOM_MODEL)
	ToonLook.apply(room)
	var outlined: int = 0
	for mesh: MeshInstance3D in ToonLook._mesh_instances(room):
		var in_shell: bool = _under_shell(mesh, room)
		assert_eq(mesh.material_overlay == null, in_shell, "outline on %s" % mesh.get_path())
		outlined += 0 if in_shell else 1
	assert_gt(outlined, 0, "the room has outlined props")

	var hero: Node = _instantiate(HERO_MODELS[0])
	ToonLook.apply(hero, ToonLook.OUTLINE_HERO)
	for mesh: MeshInstance3D in ToonLook._mesh_instances(hero):
		var is_face: bool = mesh == HeroFace.find_face_mesh(hero)
		assert_eq(mesh.material_overlay == null, is_face, "outline on %s" % mesh.name)


func _under_shell(node: Node, root: Node) -> bool:
	var current: Node = node
	while current != root:
		if String(current.name).begins_with(ToonLook.SHELL_PREFIX):
			return true
		current = current.get_parent()
	return false


func _face_on(hero: Node) -> HeroFace:
	var face: HeroFace = HeroFace.new()
	face.blinks = false
	hero.add_child(face)
	return face


func _instantiate(path: String) -> Node:
	var packed: PackedScene = load(path)
	assert_not_null(packed, "%s loads" % path)
	var node: Node = packed.instantiate()
	add_child_autofree(node)
	return node
