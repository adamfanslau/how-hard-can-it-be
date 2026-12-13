class_name Greybox
extends RefCounted
## Plain coloured boxes for greybox rooms and puzzle parts, in the game's look.
## Greybox pieces get no outline: growing a sharp-edged box splits it at the corners.


static func material(colour: Color) -> StandardMaterial3D:
	var result: StandardMaterial3D = StandardMaterial3D.new()
	result.albedo_color = colour
	result.roughness = 1.0
	result.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	result.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	return result


## A box mesh centred on `at`. Pass a material to share it and recolour it later.
static func box(
	size: Vector3, colour: Color, at: Vector3 = Vector3.ZERO, shared: StandardMaterial3D = null
) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = shared if shared else material(colour)
	var result: MeshInstance3D = MeshInstance3D.new()
	result.mesh = mesh
	result.position = at
	return result


static func collider(size: Vector3, at: Vector3 = Vector3.ZERO) -> CollisionShape3D:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var result: CollisionShape3D = CollisionShape3D.new()
	result.shape = shape
	result.position = at
	return result


## A box you can bump into and stand on, centred on `at`.
static func solid(size: Vector3, colour: Color, at: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var result: StaticBody3D = StaticBody3D.new()
	result.position = at
	result.add_child(box(size, colour))
	result.add_child(collider(size))
	return result
