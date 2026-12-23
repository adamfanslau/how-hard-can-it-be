class_name Handling
extends RefCounted
## The changes to handling proposed at Gate H, each with its own switch. They
## are off in the game until Adam has chosen; the gym turns them all on.
## `-- --handling=all` after a scene turns them on there, or a list of them:
## `-- --handling=grab,climb`.

const ALL: Array[StringName] = [&"grab", &"climb", &"mark", &"drift"]

## Take hold of a crate with the interact key, to push it and to pull it.
static var grab: bool = _asked(&"grab")
## A jump that falls short of a low ledge ends in pulling up onto it.
static var climb: bool = _asked(&"climb")
## What the interact key would use is lined in yellow, and a ring on the
## floor shows where a carried thing would be put down.
static var mark: bool = _asked(&"mark")
## The camera drifts round behind the way the temp is going when left alone.
static var drift: bool = _asked(&"drift")


static func is_on(what: StringName) -> bool:
	match what:
		&"grab":
			return grab
		&"climb":
			return climb
		&"mark":
			return mark
		&"drift":
			return drift
	return false


static func turn(what: StringName, on: bool) -> void:
	match what:
		&"grab":
			grab = on
		&"climb":
			climb = on
		&"mark":
			mark = on
		&"drift":
			drift = on


static func turn_all(on: bool) -> void:
	for what: StringName in ALL:
		turn(what, on)


static func _asked(what: StringName) -> bool:
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("--handling="):
			var list: PackedStringArray = word.trim_prefix("--handling=").split(",")
			return list.has("all") or list.has(String(what))
	return false
