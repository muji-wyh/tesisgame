extends SceneTree

const Fixture = preload("res://tests/godot/player_flow_fixture.gd")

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
	root.size = Vector2i(960, 720)
	var directory := "user://layout-test-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(directory)
	var app = load("res://scenes/main.tscn").instantiate()
	app.medal_progress = load("res://scripts/medal_progress.gd").new(directory + "/medals.cfg", directory + "/legacy.cfg")
	app._presentation.path = directory + "/presentation.cfg"
	Fixture.install(app, directory)
	root.add_child(app)
	await settle()
	app.audio.set_muted(true)
	app.set_reduced_motion(true)
	check(app.find_child("Explore", true, false) == null and not app.has_method("_show_adventures"),
		"Explore is removed rather than hidden behind another entry")
	check(app.find_child("AdventureBook", true, false) == null, "The removed picker creates no hidden page")
	check(app.find_children("*", "Label", true, false).all(func(label: Label) -> bool:
		return not label.is_visible_in_tree() or not label.text in ["Pip and Words", "Play time", "Find 3 pairs"]),
		"The gameplay header has no redundant title")
	check(app._mode_buttons.size() == 1 and app.MODES.keys() == ["word_jelly"],
		"Pip's mode switch contains Jelly Words")
	for dimensions in [Vector2i(480, 480), Vector2i(480, 900), Vector2i(599, 900), Vector2i(600, 900), Vector2i(1040, 480), Vector2i(768, 1024), Vector2i(1473, 1175), Vector2i(1920, 1080)]:
		root.size = dimensions
		app.size = dimensions
		var mode := "word_jelly"
		Fixture.enter_mode(app, mode)
		await settle()
		check(app._mode_id == mode and not app._mode_menu_open(), "Layout checks enter %s through Home" % mode)
		var view: Control = app._word_jelly
		var css_scale: float = app.Style.ui_scale(app)
		var game_area: Rect2 = app._content_margins.get_global_rect()
		var play_top: int = 76
		if dimensions.x < 600:
			play_top += 32
		check(absf((view.get_global_rect().position.y - game_area.position.y) * css_scale - play_top) <= 2,
			"%s %s: the responsive header leaves play %d CSS pixels below its game area: %s" % [dimensions, mode, play_top, view.get_global_rect()])
		check(app.get_global_rect().grow(1).encloses(game_area) and game_area.grow(1).encloses(view.get_global_rect()),
			"%s %s: the game area contains the playfield inside the viewport" % [dimensions, mode])
		check(game_area.size.x * css_scale <= 1065,
			"%s %s: the desktop game area has a bounded width" % [dimensions, mode])
		if dimensions.x >= 720:
			if dimensions.x >= dimensions.y:
				check(game_area.size.y * css_scale <= 1041.0 and game_area.get_center().distance_to(app.get_global_rect().get_center()) * css_scale <= 1,
					"%s %s: desktop gameplay stays centered within a bounded area" % [dimensions, mode])
		else:
			check(is_equal_approx(game_area.position.y, 0) and is_equal_approx(game_area.size.y, app.size.y),
				"%s %s: narrow screens keep their full available play height" % [dimensions, mode])
		check(app._header_duck_slot.get_global_rect().end.x <= app._toolbar.global_position.x,
			"Pip and the action icons share the compact header without permanent mode tabs")
		check(app.get_global_rect().grow(1).encloses(view.get_global_rect()), "%s %s: the playfield fits the screen" % [dimensions, mode])
		check(app.theme_buttons.all(func(button: Button) -> bool: return not button.is_visible_in_tree()), "World choices stay out of active play")
		check(not app.collection_page.is_visible_in_tree(), "The room does not take space above the game")
		check(app.duck.is_visible_in_tree(), "Pip remains a visible guide")
		check(app._header_duck_slot.get_global_rect().encloses(app._growth_button.get_global_rect())
			and app._header_duck_slot.get_theme_stylebox("panel") is StyleBoxEmpty,
			"Every mode groups Pip and growth in a transparent companion slot")
		check(app.find_child("MemoryProgress", true, false) == null and app.find_child("MemoryMistakes", true, false) == null,
			"Changing game modes cannot recreate the removed Memory counters")
		for control in [app.collection_button, app._jelly_pause_button] + app._mode_buttons:
			if control.is_visible_in_tree():
				check(app.get_global_rect().grow(1).encloses(control.get_global_rect()), "Navigation fits the viewport")
				var scale: float = app.Style.ui_scale(app)
				check(control.size.x * scale >= 44 and control.size.y * scale >= 44, "Navigation keeps a 44px touch target")
		check(app.collection_button == app._growth_button and app._growth_button.get_parent() == app._header_duck_slot
			and app._growth_button.level_label.text == app.growth.snapshot().label
			and app._growth_button.get_global_rect().grow(0.5).encloses(app._growth_bar.get_global_rect())
			and is_equal_approx(app._growth_button.get_global_rect().get_center().y, app.duck.get_global_rect().get_center().y),
			"The level badge opens learning progress with its track contained in the aligned header target")
		check(app._mode_buttons.all(func(button: Button) -> bool: return not button.is_visible_in_tree()),
			"Closed mode choices leave more space for gameplay at %s %s" % [dimensions, mode])
	app._show_collection()
	await settle()
	check(app.theme_buttons.all(func(button: Button) -> bool: return not button.is_visible_in_tree()),
		"Short landscape notebooks do not expose the retired world picker")
	app._hide_collection()
	root.size = Vector2i(960, 720)
	app.size = Vector2(960, 720)
	await settle()
	Fixture.enter_mode(app, "word_jelly")
	app._word_jelly.set_process(false)
	var round_before: String = app._round_id
	var words_before: Array = app._word_jelly.game._words.duplicate(true)
	var progress_before: Array = [app._word_jelly.game.phase, app._word_jelly.game.score(), app._word_jelly.game.cells.size()]
	var active_theme: String = app.model.theme_id
	var preferred_theme: String = app._presentation.preferred_theme
	app._show_mode_menu()
	for world_id in ["ocean", "space"]:
		await settle()
		check(app.theme_buttons.size() == 8 and app.theme_buttons.all(func(button: Button) -> bool:
			return not button.is_visible_in_tree()),
			"Home leaves theme selection to the learning path and hides retired world controls")
		app.theme_buttons[app.Model.THEMES.find(world_id)].pressed.emit()
		await settle()
		check(app.model.theme_id == active_theme and app._mode_menu_open() and app._presentation.preferred_theme == preferred_theme,
			"A stale retired world action cannot override the learning path's theme")
		check(app._mode_id == "word_jelly" and app._round_id == round_before
			and app._word_jelly.game._words == words_before
			and [app._word_jelly.game.phase, app._word_jelly.game.score(), app._word_jelly.game.cells.size()] == progress_before,
			"Home preserves the exact round and board state")
	app.choose_mode("word_jelly")
	root.size = Vector2i(480, 900)
	app.size = Vector2(480, 900)
	if not app.collection_page.visible:
		app._show_collection()
	await settle()
	check(app._age_catalog.is_visible_in_tree() and app._growth_summary.is_visible_in_tree(),
		"Growth presents progress and a vocabulary catalog without the retired room")
	check(app._collection_title.text == "Word library" and app.growth.level == 0 and app.growth.age == 0
		and not app.has_method("_show_reward_section"),
		"The shared word library preserves independent level and Pip age without a retired reward route")
	for dimensions in [Vector2i(480, 900), Vector2i(1040, 900)]:
		root.size = dimensions
		app.size = dimensions
		await settle()
		var scale: float = app.Style.ui_scale(app)
		check(app._collection_back.text.is_empty() and app._collection_back.symbol == app.Icons.Symbol.BACK
			and is_equal_approx(app._collection_back.size.y, ceilf(44 / scale)),
			"More uses a compact Back icon without losing its target size at %s: size=%s scale=%s minimum=%s header=%s" % [
				dimensions, app._collection_back.size, scale, app._collection_back.get_combined_minimum_size(), app._collection_header.size])
		check(app.theme_buttons.all(func(button: Button) -> bool: return not button.is_visible_in_tree()),
			"World choices remain outside the growth catalogue")
	app._hide_collection()
	app._progress_ready = false
	app._save_error = true
	app._refresh()
	await settle()
	for control in [app._storage_retry_button, app.collection_button, app._jelly_pause_button]:
		if control.is_visible_in_tree():
			check(app.get_global_rect().grow(1).encloses(control.get_global_rect()), "A saving problem does not push game controls off the screen")
	app._progress_ready = true
	app._save_error = false
	app._word_jelly.game.phase = "finished"
	app._round_result = {"mode": "word_jelly", "score": 24, "chest_count": 1, "chest_tier": 1}
	check(app._save_jelly_round_reward(), "Layout settlement fixture saves its Jelly Words chest")
	app._jelly_rewards_shown = true
	app._jelly_rewards.set_result_context(app._round_result, app._round_id)
	app._refresh()
	app._jelly_rewards.resume()
	await settle()
	check(not app._mode_panel.grid.is_visible_in_tree(), "Results do not repeat gameplay navigation")
	check(app._settlement_dialog.is_visible_in_tree() and app._word_jelly.is_visible_in_tree()
		and app._settlement_dialog.panel.get_global_rect().encloses(app._jelly_rewards.get_global_rect()),
		"Settlement stays inside a bounded dialog over the completed game area")
	var old_round: String = app._round_id
	app._jelly_rewards._back.pressed.emit()
	await settle()
	check(app._mode_id == "word_jelly" and not app.collection_page.visible and app._round_id != old_round
		and app._word_jelly.is_visible_in_tree(), "Play again starts a fresh Jelly Words round directly")
	var action := Button.new()
	for world in app.model.THEMES:
		for primary in [false, true]:
			app.Style.action_button(action, app.Data.theme(world).accent, primary)
			for state in ["normal", "hover", "pressed"]:
				var fill: Color = action.get_theme_stylebox(state).bg_color.srgb_to_linear()
				var ink: Color = action.get_theme_color("font_color" if state == "normal" else "font_" + state + "_color").srgb_to_linear()
				var fill_luminance: float = 0.2126 * fill.r + 0.7152 * fill.g + 0.0722 * fill.b
				var ink_luminance: float = 0.2126 * ink.r + 0.7152 * ink.g + 0.0722 * ink.b
				check((maxf(fill_luminance, ink_luminance) + 0.05) / (minf(fill_luminance, ink_luminance) + 0.05) >= 4.5,
					world + ": action button text has readable contrast")
	action.free()
	app.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory + "/" + filename)
	DirAccess.remove_absolute(directory)
	print("Gameplay-first layouts: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
