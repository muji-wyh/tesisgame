extends SceneTree

const PlayerFlow = preload("res://tests/godot/player_flow_fixture.gd")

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
	for frame in range(6):
		await process_frame


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(960, 720)
	var directory := "user://collection-polish-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(directory)
	var app = load("res://scenes/main.tscn").instantiate()
	app.medal_progress = load("res://scripts/medal_progress.gd").new(directory + "/medals.cfg", directory + "/legacy.cfg")
	app._presentation.path = directory + "/presentation.cfg"
	PlayerFlow.install(app, directory)
	root.add_child(app)
	await settle()
	app.audio.set_muted(true)
	app.set_reduced_motion(true)
	check(app.MODES.keys() == ["word_jelly"],
		"The game retains the active Jelly Words mode identifier")
	check(app._mode_buttons.map(func(button: Button) -> String: return str(button.name)) == ["Mode_word_jelly"],
		"Home presents Jelly Words as its game entry")
	PlayerFlow.enter_mode(app, "word_jelly")
	await settle()
	check(app._mode_id == "word_jelly" and not app._mode_menu_open()
		and app._word_jelly.is_visible_in_tree(),
		"Choosing Jelly Words from Home opens its playable board")
	check(app.find_child("Mode_word_jelly", true, false).button_pressed and app.find_child("Mode_memory", true, false) == null
		and app._word_jelly.game.phase == "playing",
		"Jelly Words starts selected with a live playable board and no retired Memory entry")
	app._word_jelly.set_process(false)
	app._word_jelly.game.phase = "finished"
	app._round_result = {"mode": "word_jelly", "score": 24, "chest_count": 1, "chest_tier": 1}
	check(app._save_jelly_round_reward(), "The result fixture saves its Jelly Words chest before checking actions")
	app._jelly_rewards_shown = true
	app._jelly_rewards.set_result_context(app._round_result, app._round_id)
	app._refresh()
	app._jelly_rewards.resume()
	for dimensions in [Vector2i(320, 568), Vector2i(768, 1024), Vector2i(1366, 768)]:
		root.size = dimensions
		for save_error in [false, true]:
			app._jelly_rewards._save_failed = save_error
			app._jelly_rewards._refresh()
			app._refresh()
			await settle()
			var scale: float = app.Style.ui_scale(app)
			var button: Button = app._jelly_rewards._retry if save_error else app._jelly_rewards._back
			check(button.is_visible_in_tree() and not button.disabled
				and app._jelly_rewards._retry.is_visible_in_tree() == save_error,
				"Settlement exposes Play again and shows Retry save only on failure")
			check(app._default_focus() == (button if save_error else app._jelly_rewards._cards[0].button),
				"The active settlement control receives default focus")
			check(button.size.y * scale >= 44.0 and button.size.x * scale >= 44.0,
				"Settlement actions retain comfortable touch targets at %s" % dimensions)
			check(app.get_global_rect().encloses(button.get_global_rect()),
				"Result actions stay inside the viewport at %s" % dimensions)
			check(button.get_theme_font_size("font_size") * scale >= 14.0,
				"Settlement labels stay readable at %s" % dimensions)
			var panel: Rect2 = app._settlement_dialog.panel.get_global_rect()
			check(app._settlement_dialog.is_ancestor_of(button) and panel.encloses(button.get_global_rect())
				and app._word_jelly.is_visible_in_tree(),
				"Saving and retry both remain in a dialog over the completed board at %s" % dimensions)
			var surface: StyleBoxFlat = button.get_theme_stylebox("normal")
			check(surface.bg_color.a > 0.9 and surface.border_width_top > 0,
				"The active result action has a real button surface rather than floating text")
	app._jelly_rewards._save_failed = false
	app._jelly_rewards._refresh()
	app._refresh()
	root.size = Vector2i(768, 1024)
	app._show_collection()
	await settle()
	check(app._age_catalog.is_visible_in_tree() and app._growth_summary.is_visible_in_tree(),
		"The growth page presents mastery progress and the word catalog")
	var counts: Dictionary = app.medal_progress.counts.duplicate(true)
	app._play_duck()
	check(app.medal_progress.counts == counts, "Playing with Pip does not grant a reward")
	app.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory + "/" + filename)
	DirAccess.remove_absolute(directory)
	print("Collection polish: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
