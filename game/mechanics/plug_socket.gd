class_name PlugSocket
extends Socket
## A wall socket for the plug of a cable. It is on while a plug is in it and
## that plug's cable is live. A plug whose cable is too short to get there
## does not go in.

var _watched: Cable


func _init() -> void:
	accepts = &"plug"
	_sound_in = &"plug_in"
	_sound_out = &"plug_out"


func _build() -> void:
	reach = 1.3
	add_child(Kit.blocker(Vector3(0.52, 0.56, 0.2), Vector3(0.0, 0.9, 0.0)))
	var model: Node3D = Kit.model("outlet")
	add_child(model)
	_lamp = Kit.lamp(model, "lamp", Lever.OFF_COLOUR)
	# The plug lies on its side, prongs to the wall, and stands out of it.
	_slot = Node3D.new()
	_slot.position = Vector3(0.0, 0.9, 0.36)
	_slot.rotation.x = -PI / 2.0
	add_child(_slot)


func is_on() -> bool:
	return item != null and (item as Plug).is_live()


func prompt_for(hero: Hero) -> String:
	if item == null and not _reaches(hero):
		return "The cable will not reach"
	return ("Put the %s in" if item == null else "Take the %s out") % accepts


func interact(hero: Hero) -> void:
	if item == null and not _reaches(hero):
		Sfx.play(&"cable_taut")
		hero.bubble(&"dots", 1.0)
		return
	super(hero)


## Where the cable comes down to the floor in front of the socket.
func foot() -> Vector3:
	return to_global(Vector3(0.0, 0.0, 0.3))


func _reaches(hero: Hero) -> bool:
	var plug: Plug = hero.carrying as Plug
	return plug == null or plug.cable.reaches(foot())


func _changed() -> void:
	var cable: Cable = (item as Plug).cable if item else null
	if cable != _watched:
		if _watched:
			_watched.state_changed.disconnect(_on_live_changed)
		_watched = cable
		if _watched:
			_watched.state_changed.connect(_on_live_changed)
	super()


func _on_live_changed(_on: bool) -> void:
	_changed()
