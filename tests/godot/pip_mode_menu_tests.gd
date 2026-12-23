extends SceneTree

const PlayerFixture = preload("res://tests/godot/player_flow_fixture.gd")
var checks := 0
var failures := 0
var directory := ""

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func settle() -> void:
	for frame in range(8):
		await process_frame

func _tap(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	await process_frame
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.pressed = down
		root.push_input(event, true)
		await process_frame
	await settle()

func _escape() -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.pressed = down
		root.push_input(event, true)
		await process_frame
	await settle()

func _home_pointer(point: Vector2, down: bool, touch: bool, canceled: bool = false) -> void:
	var event: InputEvent
	if touch:
		event = InputEventScreenTouch.new()
		event.index = 31
	else:
		event = InputEventMouseButton.new()
		event.device = InputEvent.DEVICE_ID_EMULATION
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.position = point
	event.pressed = down
	event.canceled = canceled
	root.push_input(event, true)
	await process_frame

func _home_motion(point: Vector2, touch: bool) -> void:
	var event: InputEvent
	if touch:
		event = InputEventScreenDrag.new()
		event.index = 31
	else:
		event = InputEventMouseMotion.new()
		event.device = InputEvent.DEVICE_ID_EMULATION
		event.global_position = point
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.position = point
	event.relative = Vector2(0, -180)
	root.push_input(event, true)
	await process_frame

func _choice(app, id: String) -> Button:
	return app.find_child("Mode_" + id, true, false) as Button

func _enter(app, id: String, resume: bool = false) -> void:
	if not app._mode_menu_open():
		app._show_mode_menu()
	await settle()
	check(app._mode_menu_open(), "The player visits Home before choosing " + id)
	app._mode_panel.ensure_mode_visible(id)
	await settle()
	if id == "word_jelly" and not resume:
		PlayerFixture.enter_mode(app, id)
		await settle()
	else:
		await _tap(_choice(app, id).get_global_rect().get_center())
	check(app._mode_id == id and not app._mode_menu_open(), "The Home card enters " + id)

func _return_home(app) -> void:
	var home: Button = app.find_child("Home", true, false) as Button
	if app._settlement_dialog_open():
		home = app._jelly_rewards._home
	check(home != null and home.is_visible_in_tree() and not home.disabled,
		"Every gameplay screen exposes an available Home button")
	if home != null and home.is_visible_in_tree() and not home.disabled:
		await _tap(home.get_global_rect().get_center())
	check(app._mode_menu_open(), "The active Home button returns to the dedicated homepage: " + app._mode_id)

func _round_snapshot(app) -> Array:
	return [app._round_id, app._mode_id, app.model.cards.duplicate(true), app.model.lesson_words.duplicate(true),
		app.model.selected_id, app.model.phase, app.model.matched_ids.duplicate(), app.model.mistakes, app.model.hints_used]

func _game_snapshot(app) -> Array:
	var state := _round_snapshot(app)
	state.append(app._active_jelly().game.snapshot().duplicate(true))
	return state

func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(960, 720)
	directory = "user://pip-home-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(directory)
	var app = load("res://scenes/main.tscn").instantiate()
	app.medal_progress = load("res://scripts/medal_progress.gd").new(directory + "/medals.cfg", directory + "/legacy.cfg")
	PlayerFixture.install(app, directory)
	app._presentation.path = directory + "/presentation.cfg"
	root.add_child(app)
	await settle()
	app.audio.set_muted(true)
	app.set_reduced_motion(true)
	await settle()
	await _check_home_preview_lifecycle(app)
	await _check_startup(app)
	await _check_home_touch_gestures(app)
	await _check_modes_and_pause(app)
	await _check_failed_switch(app)
	await _check_jelly_and_collection(app)
	await _check_results_and_replay(app)
	await _check_layout(app)
	app.audio.halt()
	app.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory + "/" + filename)
	DirAccess.remove_absolute(directory)
	print("Home navigation: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _check_home_preview_lifecycle(app) -> void:
	var before := _round_snapshot(app)
	app.set_reduced_motion(false)
	await settle()
	check(app._mode_panel.snapshot().previews.all(func(entry: Dictionary) -> bool: return entry.animating),
		"The Jelly Words gameplay scene animates on Home without hover or selection")
	app.on_page_hidden()
	await settle()
	check(app._mode_panel.snapshot().previews.all(func(entry: Dictionary) -> bool: return not entry.animating),
		"The host's background notification stops every decorative scene")
	app.on_page_visible()
	await settle()
	check(app._mode_panel.snapshot().previews.all(func(entry: Dictionary) -> bool: return entry.animating),
		"The host's foreground notification resumes visible Home scenes automatically")
	check(_round_snapshot(app) == before and app._mode_menu_open() and not app._has_entered_game,
		"Animating and backgrounding Home never selects a mode or changes gameplay state")
	app.set_reduced_motion(true)
	app.on_page_hidden()
	app.on_page_visible()
	await settle()
	check(app._mode_panel.snapshot().previews.all(func(entry: Dictionary) -> bool: return entry.reduced_motion and not entry.animating),
		"Returning from a background tab still honors reduced motion")

func _check_startup(app) -> void:
	check(app._mode_menu_open() and app._mode_panel.is_visible_in_tree(), "The application starts on Home")
	check(not app._has_entered_game and app._mode_panel.snapshot().current == "",
		"The initial homepage does not claim a default game is already playing")
	check(app._mode_buttons.size() == 1 and not app._mode_buttons.any(func(button: Button) -> bool: return button.button_pressed),
		"Jelly Words is offered without a preselected game")
	app._refresh()
	check(not app._mode_buttons.any(func(button: Button) -> bool: return button.button_pressed)
		and app._default_focus() == _choice(app, "word_jelly"),
		"Refreshing initial Home keeps every game unselected and starts keyboard focus on the first visible game")
	check(app.find_child("LibraryClose", true, false) == null, "Home has no transient-menu close action")
	var before := _round_snapshot(app)
	await _escape()
	app._controller_back()
	await _tap(Vector2(2, 2))
	check(app._mode_menu_open() and _round_snapshot(app) == before and not app._has_entered_game,
		"Escape, controller Back, and the page background never enter a default game")
	check(not app._valid_focus(app._word_jelly.drop_button), "Home keeps gameplay controls out of keyboard focus")
	app._word_jelly.drop_button.pressed.emit()
	check(_round_snapshot(app) == before, "Covered gameplay controls cannot act through Home")
	for step in range(8):
		app._move_focus(Vector2.DOWN)
		check(app._mode_panel.is_ancestor_of(root.gui_get_focus_owner()), "Controller focus stays inside Home")
	await _enter(app, "word_jelly")
	check(app._has_entered_game, "Selecting a game explicitly enters play")
	before = _round_snapshot(app)
	app.choose_mode("word_jelly")
	check(_round_snapshot(app) == before, "Direct gameplay mode switching requires returning Home")
	app.duck.pressed.emit()
	check(not app._mode_menu_open() and _round_snapshot(app) == before,
		"Pip remains a companion instead of acting as a hidden game switcher")

func _check_home_touch_gestures(app) -> void:
	await _return_home(app)
	root.size = Vector2i(390, 420)
	await settle()
	var scroll = app._mode_panel.scroll
	var launches: Array[String] = []
	var record := func(id: String) -> void: launches.append(id)
	app._mode_panel.mode_requested.connect(record)
	var before := _round_snapshot(app)
	for touch_first in [false, true]:
		scroll.cancel_drag()
		root.gui_release_focus()
		scroll.scroll_vertical = 0
		await settle()
		var card: Button = _choice(app, "word_jelly")
		var visible_card: Rect2 = card.get_global_rect().intersection(scroll.get_global_rect())
		check(visible_card.size.y > 20 and visible_card.size.y < card.size.y,
			"The compact Home swipe begins on a partially clipped game card")
		var point: Vector2 = visible_card.get_center()
		var offset: int = scroll.scroll_vertical
		var max_scroll: int = maxi(0, floori(scroll.get_v_scroll_bar().max_value - scroll.get_v_scroll_bar().page))
		var drag_distance: int = mini(180, maxi(40, max_scroll - offset))
		await _home_pointer(point, true, touch_first)
		await _home_pointer(point, true, not touch_first)
		check(scroll.scroll_vertical == offset and launches.is_empty(),
			"Pressing a clipped Home card waits for the gesture without a focus-scroll jump")
		var end: Vector2 = point - Vector2(0, drag_distance)
		await _home_motion(end, touch_first)
		await _home_motion(end, not touch_first)
		check(absi(scroll.scroll_vertical - offset - drag_distance) <= 2,
			"A Home card swipe follows %d pixels once across raw and emulated touch streams" % drag_distance)
		await _home_pointer(end, false, touch_first)
		await _home_pointer(end, false, not touch_first)
		await settle()
		check(app._mode_menu_open() and launches.is_empty() and _round_snapshot(app) == before
			and not scroll.is_pointer_active(), "Releasing a Home card drag never launches its game")
	for interruption in ["touch cancel", "host cancel", "background"]:
		scroll.cancel_drag()
		root.gui_release_focus()
		scroll.scroll_vertical = 0
		await settle()
		app._mode_panel.ensure_mode_visible("word_jelly")
		await settle()
		var point: Vector2 = _choice(app, "word_jelly").get_global_rect().get_center()
		check(scroll.get_global_rect().has_point(point), "The interrupted Home tap starts inside a visible Jelly Words card")
		await _home_pointer(point, true, true)
		await _home_pointer(point, true, false)
		match interruption:
			"touch cancel": await _home_pointer(point, false, true, true)
			"host cancel": app._on_input_canceled()
			"background":
				app.on_page_hidden()
				app.on_page_visible()
		await _home_pointer(point, false, false)
		await _home_pointer(point, false, true)
		await settle()
		check(app._mode_menu_open() and launches.is_empty() and _round_snapshot(app) == before
			and not scroll.is_pointer_active(), "A late Home card release cannot launch after " + interruption)
	scroll.cancel_drag()
	root.gui_release_focus()
	scroll.scroll_vertical = 0
	await settle()
	app._mode_panel.ensure_mode_visible("word_jelly")
	await settle()
	var point: Vector2 = _choice(app, "word_jelly").get_global_rect().get_center()
	check(scroll.get_global_rect().has_point(point), "The fresh Home tap targets the visible Jelly Words card after canceled gestures")
	await _home_pointer(point, true, true)
	await _home_pointer(point, true, false)
	await _home_pointer(point, false, true)
	await _home_pointer(point, false, false)
	await settle()
	check(launches == ["word_jelly"] and app._mode_id == "word_jelly" and not app._mode_menu_open(),
		"A fresh Home card tap still enters its game exactly once after canceled gestures")
	app._mode_panel.mode_requested.disconnect(record)
	root.size = Vector2i(960, 720)
	await settle()

func _check_modes_and_pause(app) -> void:
	for id: String in ["word_jelly"]:
		await _enter(app, id)
		var round_id: String = app._round_id
		await _return_home(app)
		check(app._mode_panel.snapshot().current == id and _choice(app, id).button_pressed,
			"Home marks the resumable current game: " + id)
		app._refresh()
		check(app._default_focus() == _choice(app, id),
			"Home keyboard and controller focus follows the current game by identity: " + id)
		for button: Button in app._mode_buttons:
			check(button.button_pressed == (button == _choice(app, id)),
				"An ordinary refresh preserves only the current game's selected card: " + id + " / " + str(button.name))
		check(app._word_jelly._paused,
			"Home pauses active teaching flows: " + id)
		var frozen := _game_snapshot(app)
		await create_timer(0.16).timeout
		await settle()
		check(_game_snapshot(app) == frozen, "A game cannot progress behind Home: " + id)
		app.on_page_hidden()
		app.on_page_visible()
		await settle()
		check(app._mode_menu_open() and app._word_jelly._paused
			and _game_snapshot(app) == frozen, "Backgrounding Home preserves its paused game: " + id)
		await _enter(app, id, true)
		check(app._round_id == round_id, "The current Home card resumes its existing round: " + id)
		check(not app._active_jelly().game.paused and app._jelly_interaction_allowed(), "Falling jellies resume after entering their card: " + id)
		var unchanged := _round_snapshot(app)
		app.choose_mode("word_jelly")
		check(_round_snapshot(app) == unchanged, "Gameplay cannot re-enter mode selection without returning Home: " + id)

func _check_failed_switch(app) -> void:
	await _enter(app, "word_jelly")
	var jelly_round_id: String = app._round_id
	var wallet_path: String = app.coin_wallet._path
	check(app._jelly_rewards.configure(jelly_round_id, 1, "spring", app.data.chests, true, 1),
		"The save-failure fixture creates one real earned Jelly Words chest")
	var before: int = app.coin_wallet.balance
	var reward_id: String = str(app._jelly_rewards.rewards.entries[0].reward_id)
	var expected_coins: int = int(app.coin_wallet.chest_reward(reward_id).total)
	app._round_result = {"score": 1, "cleared_pairs": 1, "chest_count": 1, "chest_tier": 1, "reason": "finish"}
	app._jelly_reward_saved = true
	app._active_jelly().game.phase = "finished"
	app._show_jelly_rewards()
	await settle()
	app.coin_wallet._path = directory
	app.coin_wallet.error = "Simulated coin storage failure"
	app._show_mode_menu()
	await settle()
	check(not app._mode_menu_open() and app._mode_id == "word_jelly" and app._round_id == jelly_round_id,
		"A failed Home settlement reveals the original game instead of trapping its retry behind Home")
	check(app._jelly_rewards._retry.is_visible_in_tree() and not app._jelly_rewards._retry.disabled
		and app.coin_wallet.balance == before,
		"The failed reward exposes an actionable Retry and cannot credit unsaved coins")
	app.coin_wallet._path = wallet_path
	app.coin_wallet.error = ""
	app._jelly_rewards._retry.pressed.emit()
	await settle()
	check(not app._jelly_rewards._save_failed and app.coin_wallet.balance == before + expected_coins,
		"Retry saves the earned chest once after storage becomes available")

func _check_jelly_and_collection(app) -> void:
	await _enter(app, "word_jelly")
	await _return_home(app)
	var frozen := _game_snapshot(app)
	app._mode_panel.collection_requested.emit()
	await settle()
	check(app.collection_page.visible, "Home opens the vocabulary and rewards collection")
	app._hide_collection()
	await settle()
	check(not app.collection_page.visible and app._mode_menu_open() and app._word_jelly._paused
		and _game_snapshot(app) == frozen, "Collection Back returns Home without resuming the paused game")
	await _enter(app, "word_jelly", true)
	app._show_collection()
	await settle()
	check(app._word_jelly._paused, "Word library pauses Jelly Words while open")
	app._hide_collection()
	await settle()
	check(not app._mode_menu_open() and not app._word_jelly._paused,
		"A collection visit from gameplay returns to that game")

func _check_results_and_replay(app) -> void:
	await _enter(app, "word_jelly")
	app._active_jelly().game.finish_round()
	PlayerFixture.finish_celebration(app)
	await settle()
	check(app._active_jelly().game.phase == "finished", "The result fixture completes word_jelly")
	var ended_round: String = app._round_id
	var covered_home: Button = app.find_child("Home", true, false) as Button
	await _tap(covered_home.get_global_rect().get_center())
	check(app._settlement_dialog_open() and not app._mode_menu_open() and app._round_id == ended_round,
		"The covered header Home cannot dismiss the settlement dialog: word_jelly")
	app._jelly_rewards._back.pressed.emit()
	await settle()
	check(app._mode_id == "word_jelly" and app._round_id != ended_round and app._active_jelly().game.phase == "playing",
		"Jelly Words Play again starts another Jelly Words round")
	app._active_jelly().game.finish_round()
	PlayerFixture.finish_celebration(app)
	await settle()
	await _return_home(app)
	check(app._mode_id == "word_jelly", "A result screen returns Home without switching modes: word_jelly")

func _check_layout(app) -> void:
	if not app._mode_menu_open():
		app._show_mode_menu()
	for dimensions in [Vector2i(320, 320), Vector2i(390, 420), Vector2i(390, 844), Vector2i(844, 390), Vector2i(1366, 900)]:
		root.size = dimensions
		await settle()
		var viewport: Rect2 = app.get_global_rect()
		var panel: Rect2 = app._mode_panel.get_global_rect()
		check(viewport.grow(1).encloses(panel) and panel.size.is_equal_approx(viewport.size),
			"Home occupies the full viewport at " + str(dimensions))
		for id: String in ["word_jelly"]:
			app._mode_panel.ensure_mode_visible(id)
			await settle()
			var button: Button = _choice(app, id)
			check(button.size.x * app.Style.ui_scale(app) >= 44 and button.size.y * app.Style.ui_scale(app) >= 44,
				"Home keeps a comfortable game target at %s: %s" % [dimensions, id])
			check(viewport.has_point(button.get_global_rect().get_center())
				and app._mode_panel.scroll.get_global_rect().has_point(button.get_global_rect().get_center()),
				"Scrolling Home reaches each game at %s: %s" % [dimensions, id])
			button.grab_focus()
			await settle()
			check(app._valid_focus(button), "Keyboard focus can reach the Home card: " + id)
