extends SceneTree

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + message)


func settle() -> void:
	for frame in range(5):
		await process_frame


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(480, 800)
	var directory := "user://six-modes-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(directory)
	var app = load("res://scenes/main.tscn").instantiate()
	app.medal_progress = load("res://scripts/medal_progress.gd").new(directory + "/medals.cfg", directory + "/legacy.cfg")
	app._presentation.path = directory + "/presentation.cfg"
	preload("res://tests/godot/player_flow_fixture.gd").install(app, directory)
	root.add_child(app)
	await settle()
	check(app._mode_menu_open(), "A fresh game starts on the dedicated homepage")
	check(app.MODES.keys() == ["word_jelly"], "Jelly Words is the sole active game mode")
	check(app._mode_buttons.size() == 1, "Home shows one game card for Jelly Words")
	for retired: String in ["quest", "learn", "match", "memory", "pop", "phrase", "jelly"]:
		check(app.find_child("Mode_" + retired, true, false) == null,
			"Retired mode %s creates no Home card" % retired)
	for prop: String in ["_quest", "_lesson", "_memory", "_pop", "_phrase", "_jelly", "_voice_button", "hint_button", "grid", "_round_celebration", "_single_result"]:
		check(not app.get_property_list().any(func(property: Dictionary) -> bool: return property.name == prop),
			"Retired property %s is not created on the main UI" % prop)
	check(FileAccess.file_exists("res://scripts/icon_button.gd"), "Toolbar controls share drawn icons")
	preload("res://tests/godot/player_flow_fixture.gd").enter_mode(app, "word_jelly")
	await settle()
	check(app.collection_button == app._growth_button and app._growth_button.level_label.text == "Lv0"
		and app._growth_button.size.x >= 44 and app._growth_button.size.y >= 44
		and app._growth_button.get_global_rect().encloses(app._growth_bar.get_global_rect()),
		"The separate level-progress entry keeps a readable badge and a full touch target")
	check(app._mode_buttons.all(func(button: Button) -> bool: return not button.is_visible_in_tree()),
		"Gameplay keeps all mode choices on the separate homepage")
	check(app.find_children("*", "Label", true, false).all(func(label: Label) -> bool:
		return not label.is_visible_in_tree() or not label.text in ["Pip and Words", app.model.adventure_name]),
		"The play screen has no redundant brand or topic headings")
	var active_round_id: String = app._round_id
	for removed_mode in ["learn", "quest", "match", "memory", "pop", "phrase", "jelly"]:
		app.choose_mode(removed_mode)
		check(app._mode_id == "word_jelly" and app._round_id == active_round_id,
			"A stale " + removed_mode + " mode request leaves the current Jelly Words round unchanged")
	for removed_mode in ["learn", "quest", "match", "memory", "pop", "phrase", "jelly"]:
		check(app.new_round(23, false, "", removed_mode) and app._mode_id == "word_jelly"
			and app._word_jelly.is_visible_in_tree(),
			"A stale " + removed_mode + " round request falls back to a playable Jelly Words round")
	app._show_error("The game data could not load.")
	await settle()
	check(app._message.is_visible_in_tree() and app._message.size.x >= 200,
		"Removing the footer does not remove a readable fatal-error message")
	app.audio.halt()
	await create_timer(0.1).timeout
	app.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory + "/" + filename)
	DirAccess.remove_absolute(directory)
	print("Single-mode game: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
