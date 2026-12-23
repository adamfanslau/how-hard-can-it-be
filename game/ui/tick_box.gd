class_name TickBox
extends Control
## A checklist box: empty, or green with a white tick. When it is ticked it
## swells for a moment and throws off a few rays.

const SIDE: float = 22.0
const POP_SECONDS: float = 0.45
const RAYS: int = 8

var done: bool = false:
	set = set_done

## How far the pop has got, 0 to 1; 1 is over.
var _pop: float = 1.0


func _init() -> void:
	custom_minimum_size = Vector2(SIDE, SIDE)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func set_done(value: bool) -> void:
	var ticked: bool = value and not done
	done = value
	if ticked and is_inside_tree():
		_pop = 0.0
		create_tween().tween_method(_set_pop, 0.0, 1.0, POP_SECONDS)
	queue_redraw()


## True while the box is swelling after being ticked.
func is_popping() -> bool:
	return _pop < 1.0


func _set_pop(value: float) -> void:
	_pop = value
	queue_redraw()


func _draw() -> void:
	var middle: Vector2 = Vector2(SIDE, SIDE) / 2.0
	if _pop < 1.0:
		# Rays fly out and thin away.
		var fade: Color = Color(UiKit.GREEN, 1.0 - _pop)
		for ray: int in RAYS:
			var way: Vector2 = Vector2.from_angle(TAU * ray / RAYS)
			var near: float = SIDE * (0.7 + 0.9 * _pop)
			draw_line(middle + way * near, middle + way * (near + 7.0 * (1.0 - _pop)), fade, 3.0)
		var swell: float = 1.0 + 0.4 * sin(_pop * PI)
		draw_set_transform(middle * (1.0 - swell), 0.0, Vector2(swell, swell))
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiKit.GREEN if done else UiKit.WHITE
	style.border_color = UiKit.NAVY
	style.set_border_width_all(3)
	style.set_corner_radius_all(7)
	style.anti_aliasing = true
	draw_style_box(style, Rect2(Vector2.ZERO, Vector2(SIDE, SIDE)))
	if done:
		var tick: PackedVector2Array = [Vector2(6.0, 11.5), Vector2(9.8, 15.0), Vector2(16.0, 7.5)]
		draw_polyline(tick, UiKit.WHITE, 3.0, true)
