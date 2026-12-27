class_name Progress
extends RefCounted
## Which shifts of the week are finished, kept between runs in a small file
## beside the settings. The rota (`Rota`) shows it; a shift adds itself when
## its last job is ticked.
##
## A finished shift can be done again, the first unfinished one is today's,
## and the ones after it wait their turn. A shift is known by its scene's
## name ("server_room"), so the week can change its order and keep what was
## done. A file that is missing, damaged or written by someone else means a
## fresh week, never an error.

## Where progress is kept between runs.
const FILE: String = "user://progress.cfg"
const SECTION: String = "week"
const KEY: String = "done"
## A file bigger than this is not one this game wrote.
const MOST_BYTES: int = 4096

## The file progress is read from and saved to, or "" for neither: a test, a
## screenshot, a recording or a scripted run keeps the week to itself.
static var path: String = ""
## The shift that has just been finished for the first time, for the rota to
## stamp when it next opens. "" once it has.
static var fresh: String = ""

## The names of the finished shifts, in no order.
static var _done: Array[String] = []


## Called once as the game starts, with what came after `--` on the command
## line. `--done=2` shows the week after its first two shifts and keeps
## nothing. Otherwise progress is kept in `FILE` if `keep` is true: the same
## runs that keep the settings, but not one that is played by script
## (`--demo`), which would finish a shift nobody played.
static func begin(args: PackedStringArray, keep: bool) -> void:
	for arg: String in args:
		if arg.begins_with("--done="):
			pretend(arg.trim_prefix("--done=").to_int())
			return
	if keep and not args.has("--demo"):
		open(FILE)


## Starts keeping progress in `file`, with what an earlier run left there.
static func open(file: String) -> void:
	path = file
	fresh = ""
	_done = read(file)


## Shows the week as it is after its first `count` shifts, and keeps no file.
## For looking at the rota in a state: `-- --done=2`.
static func pretend(count: int) -> void:
	path = ""
	fresh = ""
	_done.clear()
	for index: int in clampi(count, 0, Shift.ORDER.size()):
		_done.append(name_of(Shift.ORDER[index]))


## What a shift is called in the file: its scene without folder or ending.
static func name_of(scene: String) -> String:
	return scene.get_file().get_basename()


static func is_done(scene: String) -> bool:
	return _done.has(name_of(scene))


## Marks a shift as finished and saves. Anything that is not one of the
## week's shifts (a test room) is left out.
static func finish(scene: String) -> void:
	if not Shift.ORDER.has(scene) or is_done(scene):
		return
	_done.append(name_of(scene))
	fresh = scene
	_save()


## How many of the week's shifts are finished.
static func count() -> int:
	var total: int = 0
	for scene: String in Shift.ORDER:
		if is_done(scene):
			total += 1
	return total


## The place in the week of the first shift not finished yet, which is the
## one to do next. After the last one it is the number of shifts.
static func today() -> int:
	for index: int in Shift.ORDER.size():
		if not is_done(Shift.ORDER[index]):
			return index
	return Shift.ORDER.size()


## True if the shift at that place in the week can be played: it is finished
## already, or it is today's.
static func is_open(index: int) -> bool:
	if index < 0 or index >= Shift.ORDER.size():
		return false
	return index <= today() or is_done(Shift.ORDER[index])


## The finished shifts a file names. It is read by hand and not by the
## engine's own reader, which reports a damaged file as an error: here a
## damaged file is only a fresh week.
static func read(file: String) -> Array[String]:
	var found: Array[String] = []
	if file == "" or not FileAccess.file_exists(file):
		return found
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(file)
	if bytes.size() > MOST_BYTES:
		return found
	var known: Array[String] = []
	for scene: String in Shift.ORDER:
		known.append(name_of(scene))
	for line: String in bytes.get_string_from_ascii().split("\n"):
		if not line.strip_edges().begins_with(KEY + "="):
			continue
		var value: String = line.strip_edges().trim_prefix(KEY + "=").replace('"', "")
		for word: String in value.split(","):
			var shift: String = word.strip_edges()
			if known.has(shift) and not found.has(shift):
				found.append(shift)
	return found


static func _save() -> void:
	if path == "":
		return
	var file: ConfigFile = ConfigFile.new()
	file.set_value(SECTION, KEY, ",".join(_done))
	file.save(path)
