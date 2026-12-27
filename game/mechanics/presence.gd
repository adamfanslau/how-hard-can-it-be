class_name Presence
extends Powered
## The office assistant's eye on one room: on while somebody is in it.
## Somebody is the temp, anywhere in the room, or anything heavy on the
## room's mat: it cannot tell the two apart. While nobody is, the room is
## switched off: its floor goes dim, and whatever a level feeds from this
## part goes dead. A screen on the wall says what it has just done, and the
## lens of the camera beside it is lit while the room is. The origin is on
## the floor under the screen, which faces +z. The model is `eye`
## (art/blender/lib/parts.py), which draws the screen at `SCREEN_AT`.

enum Who { NOBODY, MAT, TEMP }

const SCREEN: Vector3 = Vector3(1.9, 0.8, 0.08)
const SCREEN_AT: float = 2.45
const AWAKE: Color = Color("1f9d8f")
const ASLEEP: Color = Color("1b2440")
const INK: Color = Color("fbf6ea")
const DIM: Color = Color(0.05, 0.07, 0.16, 0.6)
## The shade is a box of dark glass over the whole room, seen from outside:
## this tall, and this much smaller than the room all round, so that a glass
## wall's frame stays outside it.
const SHADE_TALL: float = 3.0
const SHADE_INSET: float = 0.08
## The sound of a room going off comes this long after the change, so that
## it follows the sound of the next room coming on.
const OFF_AFTER: float = 0.28

## The room's floor in the level's own space: its middle (x, z) and its size.
@export var room_at: Vector2 = Vector2.ZERO
@export var room_size: Vector2 = Vector2(6.0, 7.0)
## The part of that floor that is shaded while the room is off, where it is
## not all of it (a room that counts the corridor past its door as its own):
## its middle and its size. Left at zero, the whole room is shaded.
@export var shade_at: Vector2 = Vector2.ZERO
@export var shade_size: Vector2 = Vector2.ZERO
## The room's mat: a pressure plate.
@export var mat: NodePath
## What the room is called on the screen.
@export var room_name: String = "the office"
## What the screen says while only the mat keeps the room on.
@export var greeting: String = "Evening! Working late?"

var _who: Who = Who.NOBODY
var _mat: Node
var _words: Label3D
var _face: StandardMaterial3D
var _pupil: StandardMaterial3D
var _shade: StandardMaterial3D
var _fade: Tween


func _init() -> void:
	add_input(self)


func _ready() -> void:
	_mat = get_node_or_null(mat)
	var model: Node3D = Kit.model("eye")
	add_child(model)
	_face = Kit.lamp(model, "screen", AWAKE)
	_pupil = Kit.lamp(model, "pupil", AWAKE)
	_words = Label3D.new()
	_words.font = UiKit.display(600)
	_words.font_size = 56
	_words.pixel_size = 0.0025
	_words.modulate = INK
	_words.outline_size = 0
	_words.shaded = false
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.width = (SCREEN.x - 0.2) / _words.pixel_size
	_words.position = Vector3(0.0, SCREEN_AT, SCREEN.z + 0.01)
	add_child(_words)
	var over: Vector2 = room_size if shade_size == Vector2.ZERO else shade_size
	var middle: Vector2 = room_at if shade_size == Vector2.ZERO else shade_at
	var block: BoxMesh = BoxMesh.new()
	block.size = Vector3(over.x - SHADE_INSET * 2.0, SHADE_TALL, over.y - SHADE_INSET * 2.0)
	_shade = StandardMaterial3D.new()
	_shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shade.albedo_color = Color(DIM, 0.0)
	block.material = _shade
	var shade: MeshInstance3D = MeshInstance3D.new()
	shade.name = "shell_shade"
	shade.mesh = block
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.top_level = true
	add_child(shade)
	shade.global_transform = Transform3D(
		Basis.IDENTITY, Vector3(middle.x, SHADE_TALL / 2.0 + 0.01, middle.y)
	)
	_show(false)
	# Who is here at the start is seen once the whole level is ready.
	_settle.call_deferred()


func _settle() -> void:
	_who = who()
	set_input(self, _who != Who.NOBODY)
	_show(false)


func _physics_process(_delta: float) -> void:
	var now: Who = who()
	if now == _who:
		return
	var was_off: bool = _who == Who.NOBODY
	_who = now
	set_input(self, now != Who.NOBODY)
	_show(true)
	if not Sfx.settled():
		return
	if now == Who.NOBODY:
		get_tree().create_timer(OFF_AFTER).timeout.connect(Sfx.play.bind(&"presence_off"))
	elif was_off:
		Sfx.play(&"presence_on")


## Who keeps the room on at the moment.
func who() -> Who:
	for node: Node in get_tree().get_nodes_in_group(&"heavy"):
		if node is Hero and holds((node as Hero).global_position):
			return Who.TEMP
	if _mat and _mat.call(&"is_on"):
		return Who.MAT
	return Who.NOBODY


## True if a place on the floor is in this part's room.
func holds(place: Vector3) -> bool:
	return (
		absf(place.x - room_at.x) <= room_size.x / 2.0
		and absf(place.z - room_at.y) <= room_size.y / 2.0
	)


## What the screen says now.
func line() -> String:
	return _words.text


func _show(with_fade: bool) -> void:
	match _who:
		Who.TEMP:
			_words.text = "Somebody in %s. Lights on!" % room_name
		Who.MAT:
			_words.text = greeting
		Who.NOBODY:
			_words.text = "Nobody in %s. Lights off!" % room_name
	var off: bool = _who == Who.NOBODY
	Kit.shine(_face, ASLEEP if off else AWAKE)
	Kit.shine(_pupil, Lever.OFF_COLOUR if off else Lever.ON_COLOUR)
	var dim: float = DIM.a if off else 0.0
	if _fade:
		_fade.kill()
	if not with_fade:
		_shade.albedo_color.a = dim
		return
	_fade = create_tween()
	_fade.tween_property(_shade, "albedo_color:a", dim, 0.3)
