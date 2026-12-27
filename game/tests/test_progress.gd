extends GutTest
## Progress through the week: which shifts are open, and what is kept between
## runs in a small file that may be missing or damaged.

const SAVED: String = "user://test_progress.cfg"


func before_each() -> void:
	Progress.pretend(0)


func after_each() -> void:
	Progress.pretend(0)
	if FileAccess.file_exists(SAVED):
		DirAccess.remove_absolute(SAVED)


func _write(bytes: PackedByteArray) -> void:
	var file: FileAccess = FileAccess.open(SAVED, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func test_a_week_starts_with_only_the_first_shift_open() -> void:
	assert_eq(Progress.count(), 0)
	assert_eq(Progress.today(), 0, "Monday is today")
	assert_true(Progress.is_open(0))
	for index: int in range(1, Shift.ORDER.size()):
		assert_false(Progress.is_open(index), "shift %d waits its turn" % (index + 1))
	assert_false(Progress.is_open(-1))
	assert_false(Progress.is_open(Shift.ORDER.size()), "there is no shift after the last")


func test_finishing_a_shift_opens_the_next() -> void:
	Progress.finish(Shift.ORDER[0])
	assert_true(Progress.is_done(Shift.ORDER[0]))
	assert_eq(Progress.fresh, Shift.ORDER[0], "the rota is told which one is new")
	assert_eq(Progress.today(), 1)
	assert_true(Progress.is_open(0), "a finished shift can be done again")
	assert_true(Progress.is_open(1))
	assert_false(Progress.is_open(2))
	Progress.fresh = ""
	Progress.finish(Shift.ORDER[0])
	assert_eq(Progress.count(), 1, "finishing it again counts once")
	assert_eq(Progress.fresh, "", "and is nothing new")
	for scene: String in Shift.ORDER:
		Progress.finish(scene)
	assert_eq(Progress.count(), Shift.ORDER.size())
	assert_eq(Progress.today(), Shift.ORDER.size(), "after the last shift nothing is next")
	assert_true(Progress.is_open(Shift.ORDER.size() - 1))


func test_a_shift_done_out_of_turn_stays_done() -> void:
	Progress.finish(Shift.ORDER[2])
	assert_eq(Progress.today(), 0, "the first unfinished shift is still today's")
	assert_true(Progress.is_open(2), "and the one that was done can be done again")
	assert_false(Progress.is_open(1))


func test_only_the_shifts_of_the_week_count() -> void:
	Progress.finish("res://levels/gym.tscn")
	Progress.finish("")
	assert_eq(Progress.count(), 0)
	assert_eq(Progress.fresh, "")


func test_progress_is_kept_between_runs() -> void:
	Progress.open(SAVED)
	assert_eq(Progress.count(), 0, "no file yet: a fresh week")
	Progress.finish(Shift.ORDER[0])
	Progress.finish(Shift.ORDER[1])
	assert_true(FileAccess.file_exists(SAVED), "it is written when a shift ends")
	Progress.pretend(0)
	assert_eq(Progress.count(), 0)
	Progress.open(SAVED)
	assert_eq(Progress.count(), 2, "the next run finds the two shifts done")
	assert_eq(Progress.today(), 2)
	assert_eq(Progress.fresh, "", "and nothing is new to it")


func test_nothing_is_written_without_a_file_to_keep_it_in() -> void:
	assert_eq(Progress.path, "", "a test keeps no file")
	Progress.finish(Shift.ORDER[0])
	assert_false(FileAccess.file_exists(Progress.FILE.replace("progress", "test_progress")))
	assert_false(FileAccess.file_exists(SAVED))


func test_a_damaged_file_is_a_fresh_week() -> void:
	var rubbish: Array[PackedByteArray] = [
		PackedByteArray(),
		"not a settings file at all".to_utf8_buffer(),
		"[week]\n\ndone=42\n".to_utf8_buffer(),
		'[week]\ndone=["a", {"b": [\n'.to_utf8_buffer(),
		'done="no_such_room,,  ,../../etc"\n'.to_utf8_buffer(),
		PackedByteArray([0, 255, 254, 10, 100, 111, 110, 101, 61, 0, 200, 13, 10, 0]),
	]
	for bytes: PackedByteArray in rubbish:
		_write(bytes)
		Progress.open(SAVED)
		assert_eq(Progress.count(), 0, "nothing is done")
		assert_eq(Progress.today(), 0, "and Monday is today")
	var huge: PackedByteArray = 'done="server_room"\n'.to_utf8_buffer()
	huge.resize(Progress.MOST_BYTES + 1)
	_write(huge)
	Progress.open(SAVED)
	assert_eq(Progress.count(), 0, "a file too big to be ours is left alone")


func test_a_file_is_read_for_the_shifts_it_knows() -> void:
	_write('[week]\n\ndone="parcel,no_such_room,server_room,parcel"\n'.to_utf8_buffer())
	Progress.open(SAVED)
	assert_eq(Progress.count(), 2, "the two real shifts, each once")
	assert_true(Progress.is_done(Shift.ORDER[0]))
	assert_true(Progress.is_done(Shift.ORDER[1]))
	Progress.finish(Shift.ORDER[2])
	assert_eq(Progress.read(SAVED).size(), 3, "and the file is written clean")


func test_how_a_run_starts_decides_what_is_kept() -> void:
	Progress.begin(["--windowed", "--done=2"], true)
	assert_eq(Progress.count(), 2, "--done shows the week part done")
	assert_eq(Progress.path, "", "and keeps nothing")
	Progress.begin(["--done=99"], true)
	assert_eq(Progress.count(), Shift.ORDER.size(), "no more than the week has")
	Progress.pretend(0)
	Progress.begin(["--demo"], true)
	assert_eq(Progress.path, "", "a shift played by script is not kept")
	Progress.begin([], false)
	assert_eq(Progress.path, "", "nor a run that keeps no settings")
