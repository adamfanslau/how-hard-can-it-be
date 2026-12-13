class_name TickBox
extends Control
## A checklist box: empty, or green with a white tick.

const SIDE: float = 22.0

var done: bool = false:
	set = set_done


func _init() -> void:
	custom_minimum_size = Vector2(SIDE, SIDE)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func set_done(value: bool) -> void:
	done = value
	queue_redraw()


func _draw() -> void:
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
