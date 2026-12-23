extends SceneTree

const Fixture = preload("res://tests/godot/player_flow_fixture.gd")
const WordJellyTile = preload("res://scripts/word_jelly_tile.gd")
const Feel = preload("res://scripts/chest_feel.gd")
var checks := 0
var failures := 0
var scanned_states := 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func settle() -> void:
	for frame in range(4):
		await process_frame


func scan(app: Node, context: String) -> void:
	# Include hidden controls: changing modes or refreshing state can reveal them.
	# WordJellyTile intentionally exposes full spelling / read-hint tooltips verified
	# by word_jelly_view_tests and word_jelly_morphology_view_tests.
	var pending: Array[Node] = [app]
	var controls := 0
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		pending.append_array(node.get_children())
		if node is Control:
			controls += 1
			if node is WordJellyTile:
				continue
			check(node.tooltip_text.is_empty() and node.get_tooltip(Vector2.ZERO).is_empty(),
				context + " has no hover popup on " + str(node.get_path()))
	check(controls > 100, context + " checks the real populated application tree")
	scanned_states += 1


func named(controls: Array, context: String) -> void:
	for control: Control in controls:
		var has_name: bool = not str(control.get("accessibility_name")).strip_edges().is_empty()
		var has_button_text: bool = control is Button and not control.text.strip_edges().is_empty()
		check(has_name or has_button_text,
			context + " keeps an accessible label for " + str(control.name))


func _catalog(app) -> void:
	app._mode_panel.collection_button.pressed.emit()
	await settle()
	check(app.collection_page.is_visible_in_tree(), "Home opens the real vocabulary catalog")
	for age in range(3, 13):
		app._age_buttons[str(age)].pressed.emit()
		await settle()
		scan(app, "Age %d catalog" % age)
		named([app._collection_back, app._age_buttons[str(age)]], "Catalog navigation")
		named(app._age_catalog.word_buttons, "Catalog pronunciation cards")
	app._back_from_collection()


func _jellies(app) -> void:
	Fixture.enter_mode(app, "word_jelly")
	await settle()
	var view = app._active_jelly()
	view.set_process(false)
	named([view.drop_button, view.finish_button], "word_jelly controls")
	scan(app, "word_jelly board and upcoming tiles")
	view.drop_button.pressed.emit()
	view.game.step(0.5)
	view._sync_tiles()
	scan(app, "word_jelly newly dropped tiles")
	# The same public update is used when the board starts, gains words,
	# and counts down its collection batch.
	for state: Array in [[0, false, 0, 0], [7, false, 0, 0], [4, true, 4, 7]]:
		view.collect_button.set_state(state[0], state[1], state[2], state[3])
		named([view.collect_button], "Jelly Words collection state")
		scan(app, "Jelly Words collection update")
	view.finish_button.accessibility_requested.emit()
	check(app._finish_confirmation_open(), "word_jelly finish action asks for confirmation")
	named([app._finish_confirmation.keep_playing_button, app._finish_confirmation.finish_button], "word_jelly finish confirmation")
	scan(app, "word_jelly finish confirmation")
	app._finish_confirmation.finish_button.pressed.emit()
	Fixture.finish_celebration(app)
	await settle()
	check(view.game.phase == "finished", "word_jelly finish action reaches its result")
	scan(app, "word_jelly result")


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(960, 720)
	var directory := "user://hover-tooltips-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	check(DirAccess.make_dir_recursive_absolute(directory) == OK, "Tooltip checks use isolated saves")
	var app = load("res://scenes/main.tscn").instantiate()
	app.medal_progress = load("res://scripts/medal_progress.gd").new(directory + "/medals.cfg", directory + "/legacy.cfg")
	app._presentation.path = directory + "/presentation.cfg"
	Fixture.install(app, directory)
	root.add_child(app)
	await settle()
	app.audio.set_muted(true)
	app.set_reduced_motion(true)
	check(app._mode_menu_open(), "The real application starts at Home")
	named([app._mode_panel.sound_button, app._mode_panel.collection_button, app._mode_panel.pip], "Home settings")
	for button: Button in app._mode_panel.theme_buttons:
		button.pressed.emit()
		named([button], "Home theme")
		scan(app, "Home theme refresh")
	await _catalog(app)
	await _jellies(app)
	Fixture.enter_mode(app, "word_jelly")
	app.coin_wallet.error = "The saved balance could not be read."
	app._refresh()
	check(app._storage_retry_button.visible, "Storage failure exposes its recovery action")
	named([app._storage_retry_button], "Save recovery")
	check(str(app._storage_retry_button.get("accessibility_description")) == app.coin_wallet.error,
		"Balance recovery retains the storage explanation for assistive technology")
	scan(app, "Storage recovery")
	app.coin_wallet.error = ""
	app.medal_progress.error = "The reward could not be saved."
	app._save_error = true
	app._refresh()
	check(str(app._storage_retry_button.get("accessibility_description")) == app.medal_progress.error,
		"Reward retry controls retain the storage error as an accessible description")
	named([app._storage_retry_button], "Reward recovery")
	scan(app, "Reward save recovery")
	app.audio.halt()
	app.queue_free()
	await settle()
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(filename))
	DirAccess.remove_absolute(directory)
	print("Hover tooltips: %d checks across %d states, %d failures" % [checks, scanned_states, failures])
	quit(1 if failures else 0)
