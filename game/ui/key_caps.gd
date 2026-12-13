class_name KeyCaps
extends Node
## Makes a screen's key caps and keeps them showing the device the player
## last touched: keyboard keys, or gamepad buttons.

var pad: bool = false

var _caps: Array[PanelContainer] = []


func cap(action: StringName, side: float = 36.0) -> PanelContainer:
	var result: PanelContainer = UiKit.key_cap(action, side)
	UiKit.set_key_cap(result, pad)
	_caps.append(result)
	return result


func _input(event: InputEvent) -> void:
	var now: bool = pad
	if event is InputEventKey or event is InputEventMouseButton:
		now = false
	elif event is InputEventJoypadButton:
		now = true
	elif (
		event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5
	):
		now = true
	if now == pad:
		return
	pad = now
	for a_cap: PanelContainer in _caps:
		if is_instance_valid(a_cap):
			UiKit.set_key_cap(a_cap, pad)
