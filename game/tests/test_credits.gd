extends GutTest
## The credits: everyone whose work is in the game is named, and the
## licences can be read.

const CREDITS: PackedScene = preload("res://ui/credits.tscn")
const TITLE: PackedScene = preload("res://ui/title.tscn")


func _credits() -> Credits:
	var credits: Credits = CREDITS.instantiate()
	add_child_autofree(credits)
	return credits


func _says(screen: Node, words: String) -> bool:
	for label: Node in screen.find_children("*", "Label", true, false):
		if (label as Label).text.contains(words):
			return true
	return false


func test_every_font_in_the_game_is_credited() -> void:
	var fonts: Array[String] = []
	for file: String in DirAccess.get_files_at("res://assets/fonts"):
		if file.ends_with(".ttf"):
			fonts.append(file.get_basename())
	fonts.sort()
	var credited: Array[String] = []
	credited.assign(Credits.FONTS.keys())
	credited.sort()
	assert_eq(credited, fonts, "the credits name the fonts that are there, and no others")


func test_everything_borrowed_is_credited() -> void:
	var folder: String = ProjectSettings.globalize_path("res://").path_join("../art/third_party")
	var kits: Array[String] = []
	kits.assign(DirAccess.get_directories_at(folder))
	kits.sort()
	assert_gt(kits.size(), 0, "the borrowed kits are in the repository")
	var credited: Array[String] = []
	credited.assign(Credits.BORROWED.keys())
	credited.sort()
	assert_eq(credited, kits, "the credits name every kit in art/third_party, and no others")


func test_the_credits_say_who_and_what() -> void:
	var credits: Credits = _credits()
	await wait_physics_frames(2)
	assert_false(credits.is_on_licences(), "it opens on the credits")
	for line: String in Credits.FONTS.values() + Credits.BORROWED.values():
		assert_true(_says(credits, line), "it says: %s" % line)
	assert_true(_says(credits, Title.MUSIC_CREDIT), "the music's credit, as its terms ask")
	assert_true(_says(credits, "Claude"))
	assert_true(_says(credits, "Godot Engine"))
	assert_true(_says(credits, Title.version().to_upper()), "and which version this is")


func test_the_licences_are_there_in_full() -> void:
	var text: String = Credits.licence_text()
	assert_true(text.contains(Engine.get_license_text()), "the engine's own licence")
	for work: Dictionary in Engine.get_copyright_info():
		assert_true(text.contains(work["name"]), "%s is named" % work["name"])
	for licence: String in Engine.get_license_info():
		assert_true(text.contains(Engine.get_license_info()[licence]), "%s in full" % licence)
	assert_true(text.contains("SIL OPEN FONT LICENSE"), "and the fonts' licence")
	for font: String in Credits.FONTS:
		assert_true(FileAccess.file_exists(Credits.FONT_LICENCES % font))
		assert_true(text.contains("The %s Project Authors" % font.capitalize()))


func test_the_keys_turn_the_page_scroll_and_leave() -> void:
	var credits: Credits = _credits()
	await wait_physics_frames(2)
	watch_signals(credits)
	var press: InputEventAction = InputEventAction.new()
	press.pressed = true
	press.action = &"interact"
	credits._unhandled_input(press)
	assert_true(credits.is_on_licences(), "the use key turns to the licences")
	await wait_physics_frames(4)
	credits.scroll(300.0)
	assert_almost_eq(credits.scrolled(), 300.0, 1.0, "which scroll")
	credits.scroll(-9000.0)
	assert_eq(credits.scrolled(), 0.0, "and stop at the top")
	credits._unhandled_input(press)
	assert_false(credits.is_on_licences(), "and back to the credits")
	press.action = &"quit"
	credits._unhandled_input(press)
	assert_signal_emitted(credits, "left")


func test_the_title_leads_to_the_credits() -> void:
	var title: Title = TITLE.instantiate()
	add_child_autofree(title)
	await wait_physics_frames(2)
	watch_signals(title)
	var press: InputEventAction = InputEventAction.new()
	press.pressed = true
	press.action = &"credits"
	title._unhandled_input(press)
	assert_signal_emitted(title, "credits_asked")
	assert_true(ResourceLoader.exists(Title.CREDITS))
	assert_eq(Title.screen_asked(["--mute", "--screen=credits"]), Title.CREDITS)
	assert_eq(Title.screen_asked(["--screen=rota"]), Title.ROTA, "a build can be opened on either")
	assert_eq(Title.screen_asked(["--screen=nowhere"]), "")
	assert_eq(Controls.glyph(&"credits"), "C")
	assert_eq(Controls.glyph(&"credits", true), "Y")
