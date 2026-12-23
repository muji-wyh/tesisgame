extends SceneTree
## Auto Collect follows the same saved everyday Pip level as the header.

const Fixture = preload("res://tests/godot/player_flow_fixture.gd")
const Medal = preload("res://scripts/medal_progress.gd")
const Growth = preload("res://scripts/growth_state.gd")

var checks := 0
var failures := 0
var directory := ""
var app


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func settle() -> void:
	for frame in range(5):
		await process_frame


func _make_app() -> void:
	directory = "user://word-jelly-pip-unlock-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	check(DirAccess.make_dir_recursive_absolute(directory) == OK, "Pip unlock integration uses isolated progress")
	var words: Array = JSON.parse_string(FileAccess.get_file_as_string("res://words.json"))
	var mastered: Array[String] = []
	var streaks: Dictionary = {}
	for index in range(Growth.level_threshold(2)):
		mastered.append(str(words[index].id))
		streaks[str(words[index].id)] = Growth.MASTERY_STREAK
	var saved := ConfigFile.new()
	for key in ["version", "level", "age", "streaks", "mastered_words", "receipts"]:
		saved.set_value("growth", key, {"version": Growth.VERSION, "level": 2, "age": 0,
			"streaks": streaks, "mastered_words": mastered, "receipts": []}[key])
	check(saved.save(directory + "/growth.cfg") == OK, "Startup loads a real three-word Lv2 mastery history")
	app = load("res://scenes/main.tscn").instantiate()
	Fixture.install(app, directory)
	app.medal_progress = Medal.new(directory + "/medals.cfg", directory + "/legacy.cfg")
	app._presentation.path = directory + "/presentation.cfg"
	app._presentation.muted = true
	app._presentation.save_preferences()
	root.add_child(app)
	await settle()
	app.audio.set_muted(true)
	app.set_process(false)
	app._word_jelly.set_process(false)


func _assert_level(expected: int, context: String) -> void:
	var state: Dictionary = app._word_jelly.game.snapshot()
	var button: Dictionary = app._word_jelly.collect_button.snapshot()
	check(state.pip_level == expected and state.auto_collect_unlocked == (expected >= 3)
		and state.auto_collect_unlock_level == 3 and button.pip_level == expected and button.locked == (expected < 3),
		context + ": model and button receive the active ready Pip level")


func _everyday_unlock() -> void:
	check(app.growth.ready and app.growth.level == 2 and app.growth.snapshot().lifetime_mastered == 3,
		"The startup Pip level comes from durable mastery")
	_assert_level(2, "Startup before entering Jelly Words")
	Fixture.enter_mode(app, "word_jelly")
	await settle()
	var round_id: String = app._round_id
	_assert_level(2, "A new everyday Jelly Words round")
	app._show_collection()
	app._choose_age_band("12")
	check(app._catalog_age == 12 and app.growth.level == 2, "Browsing an older vocabulary does not change earned Pip level")
	_assert_level(2, "Older-age vocabulary preview")
	app._hide_collection()
	var next_words: Array[String] = []
	for word: Dictionary in app.data.words:
		if not app.growth.is_mastered(str(word.id)):
			next_words.append(str(word.id))
		if next_words.size() == Growth.level_threshold(3) - Growth.level_threshold(2):
			break
	for attempt in range(2):
		app._record_growth("unlock-practice-%d" % attempt, next_words, true)
	_assert_level(2, "Practice without earned mastery")
	app._show_mode_menu()
	app._record_growth("unlock-earned", next_words, true)
	check(app.growth.snapshot().lifetime_mastered == 5 and app.growth.level == 3 and app.growth.age == 0,
		"Five durably mastered words earn Lv3 independently of Pip's age")
	_assert_level(3, "A mastery update while the round is paused")
	check(app._word_jelly.game.paused and app._word_jelly.collect_button.disabled,
		"Unlocking while Home is open does not resume the paused game")
	Fixture.enter_mode(app, "word_jelly")
	await settle()
	check(app._round_id == round_id and not app._word_jelly.game.paused, "Continue resumes the same unlocked round")
	_assert_level(3, "Resuming the unlocked round")
	check(app.new_round(1234, false, "", "word_jelly"), "An unlocked player can start a fresh Jelly Words round")
	_assert_level(3, "Fresh-round configuration")
	app.growth.ready = false
	app._refresh_growth()
	_assert_level(0, "Unavailable everyday progress")
	app._retry_storage()
	await settle()
	check(app.growth.ready and app.growth.level == 3, "Retry reloads the earned level from its saved mastery")
	_assert_level(3, "Everyday progress recovery")


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1000, 800)
	await _make_app()
	await _everyday_unlock()
	app.audio.halt()
	app.queue_free()
	await settle()
	for file in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(file))
	DirAccess.remove_absolute(directory)
	print("Word Jelly Pip unlock flow: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
