extends GutTest
## Checks that generated models arrive in Godot with what the game relies on:
## a skeleton with humanoid bone names and the expected animation clips.

const HERO_MODELS: Array[String] = [
	"res://assets/models/characters/blockout_man_b.glb",
	"res://assets/models/characters/blockout_woman_b.glb",
]
const REQUIRED_BONES: Array[String] = [
	"Hips",
	"Spine",
	"Chest",
	"Neck",
	"Head",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftHand",
	"RightUpperArm",
	"RightLowerArm",
	"RightHand",
	"LeftUpperLeg",
	"LeftLowerLeg",
	"LeftFoot",
	"RightUpperLeg",
	"RightLowerLeg",
	"RightFoot",
]
const REQUIRED_CLIPS: Array[String] = ["Idle", "Wave", "Shrug"]


func test_hero_models_have_humanoid_skeleton() -> void:
	for path: String in HERO_MODELS:
		var hero: Node = _instantiate(path)
		var skeleton: Skeleton3D = _find(hero, "Skeleton3D") as Skeleton3D
		assert_not_null(skeleton, "%s has a Skeleton3D" % path)
		if skeleton == null:
			continue
		for bone: String in REQUIRED_BONES:
			assert_ne(skeleton.find_bone(bone), -1, "%s has bone %s" % [path, bone])


func test_hero_models_have_test_clips() -> void:
	for path: String in HERO_MODELS:
		var hero: Node = _instantiate(path)
		var player: AnimationPlayer = _find(hero, "AnimationPlayer") as AnimationPlayer
		assert_not_null(player, "%s has an AnimationPlayer" % path)
		if player == null:
			continue
		for clip: String in REQUIRED_CLIPS:
			assert_true(player.has_animation(clip), "%s has clip %s" % [path, clip])


func test_man_and_woman_share_a_skeleton() -> void:
	var man: Skeleton3D = _find(_instantiate(HERO_MODELS[0]), "Skeleton3D") as Skeleton3D
	var woman: Skeleton3D = _find(_instantiate(HERO_MODELS[1]), "Skeleton3D") as Skeleton3D
	assert_eq(man.get_bone_count(), woman.get_bone_count(), "same number of bones")
	for index: int in man.get_bone_count():
		assert_eq(man.get_bone_name(index), woman.get_bone_name(index), "bone %d name" % index)
		assert_almost_eq(
			man.get_bone_rest(index).origin,
			woman.get_bone_rest(index).origin,
			Vector3.ONE * 0.0001,
			"bone %s rest position" % man.get_bone_name(index)
		)


func _instantiate(path: String) -> Node:
	var packed: PackedScene = load(path)
	assert_not_null(packed, "%s loads" % path)
	var node: Node = packed.instantiate()
	add_child_autofree(node)
	return node


func _find(node: Node, type_name: String) -> Node:
	if node.is_class(type_name):
		return node
	for child: Node in node.get_children():
		var found: Node = _find(child, type_name)
		if found:
			return found
	return null
