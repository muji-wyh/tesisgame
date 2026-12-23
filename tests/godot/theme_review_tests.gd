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
	for frame in range(6):
		await process_frame


func pointer(point: Vector2, pressed: bool, touch: bool = false) -> void:
	var event: InputEvent
	if touch:
		event = InputEventScreenTouch.new()
		event.index = 0
	else:
		event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.position = point
	event.pressed = pressed
	root.push_input(event, true)
	await process_frame


func motion(point: Vector2, touch: bool) -> void:
	var event: InputEvent = InputEventScreenDrag.new() if touch else InputEventMouseMotion.new()
	event.position = point
	event.relative = Vector2(-12, 0)
	if touch:
		event.index = 0
	else:
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event, true)
	await process_frame


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(960, 720)
	var directory := "user://theme-review-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(directory)
	await _check_loading_entry(directory)
	var app = load("res://scenes/main.tscn").instantiate()
	app.medal_progress = load("res://scripts/medal_progress.gd").new(directory + "/medals.cfg", directory + "/legacy.cfg")
	app._presentation.path = directory + "/presentation.cfg"
	preload("res://tests/godot/player_flow_fixture.gd").install(app, directory)
	root.add_child(app)
	await settle()
	app.audio.set_muted(true)
	app.set_reduced_motion(true)
	preload("res://tests/godot/player_flow_fixture.gd").enter_mode(app, "word_jelly")
	await settle()
	var round_id: String = app._round_id
	var growth: Dictionary = app.growth.snapshot().duplicate(true)
	app._show_mode_menu()
	await settle()
	var jelly_snapshot: Dictionary = app._active_jelly().game.snapshot().duplicate(true)
	check(app.theme_buttons.size() == 8 and app.theme_buttons.all(func(button: Button) -> bool:
		return app._mode_panel.is_ancestor_of(button) and not button.is_visible_in_tree()),
		"Historical world choices stay hidden inside Home when learning paths own the theme")
	var style_id: int = app.theme_buttons[0].get_theme_stylebox("normal").get_instance_id()
	app._refresh()
	check(app.theme_buttons[0].get_theme_stylebox("normal").get_instance_id() == style_id,
		"An unchanged gameplay refresh reuses the Home theme styles")
	for retired in ["WorldChoices", "WorldScroll", "NextWorld"]:
		check(app.find_child(retired, true, false) == null, "The old collection theme control is removed: " + retired)
	var initial_theme: String = app.model.theme_id
	app.theme_buttons[4].pressed.emit()
	await settle()
	check(app.model.theme_id == initial_theme and app._mode_menu_open(),
		"Hidden manual world buttons cannot override the automatic learning-path theme")
	for theme_index in [4, 1]:
		var theme_id: String = app.Model.THEMES[theme_index]
		app.choose_theme(theme_id)
		await settle()
		check(app._mode_menu_open() and not app.collection_page.visible,
			"Applying a theme keeps Home open")
		check(app.model.theme_id == theme_id
			and app._mode_panel.snapshot().theme_id == app.model.theme_id and app.theme_buttons[theme_index].button_pressed,
			"Home identifies and applies the selected theme immediately")
		check(app._round_id == round_id and app._active_jelly().game.snapshot() == jelly_snapshot
			and app.growth.snapshot() == growth,
			"A theme choice preserves the exact Jelly Words round and growth")
	var save_path: String = app._presentation.path
	app._presentation.path = directory + "/missing/presentation.cfg"
	app.choose_theme("space")
	await settle()
	check(app._journey_save_failed and app._mode_panel.snapshot().recovery.visible,
		"A theme save failure remains visibly recoverable on Home")
	app._presentation.path = save_path
	app._retry_storage()
	await settle()
	check(not app._journey_save_failed and app._mode_menu_open(),
		"Retrying storage saves preferences without leaving Home")
	var reloaded = load("res://scripts/presentation_preferences.gd").new()
	reloaded.path = save_path
	reloaded.load_preferences(false)
	check(reloaded.preferred_theme == "space", "A saved theme choice survives preference reload")
	app.choose_mode("word_jelly")
	await settle()
	check(app.model.theme_id == "space" and app._round_id == round_id and app.growth.snapshot() == growth,
		"Resuming Jelly Words applies the theme without replacing its active round")
	await _check_home_only_controls(app)
	await _check_settlement_themes(app)
	app.audio.halt()
	app.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory + "/" + filename)
	DirAccess.remove_absolute(directory)
	print("Theme and treasure: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _shoulder(right: bool = true) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = JOY_BUTTON_RIGHT_SHOULDER if right else JOY_BUTTON_LEFT_SHOULDER
		event.pressed = down
		root.push_input(event, true)
		await process_frame
	await settle()


func _check_home_only_controls(app) -> void:
	var theme: String = app.model.theme_id
	for context in ["gameplay", "collection", "home"]:
		if context == "collection":
			app._show_collection()
		elif context == "home":
			app._hide_collection()
			app._show_mode_menu()
		await settle()
		check(app.theme_buttons.all(func(button: Button) -> bool: return not button.is_visible_in_tree()),
			"Retired manual world buttons remain hidden during " + context)
		app.theme_buttons[0].pressed.emit()
		await _shoulder()
		check(app.model.theme_id == theme, "Stale theme events and shoulder shortcuts cannot switch worlds during " + context)
	app.on_page_hidden()
	app.theme_buttons[0].pressed.emit()
	app._cycle_theme(1)
	check(app.model.theme_id == theme, "Background Home rejects stale theme controls")
	app.on_page_visible()
	app._mode_panel.collection_requested.emit()
	await settle()
	app.theme_buttons[0].pressed.emit()
	await _shoulder()
	check(app.collection_page.visible and app.model.theme_id == theme,
		"A collection opened from Home cannot switch the covered theme")
	app._hide_collection()
	await settle()
	check(app._mode_menu_open(), "Collection Back returns to Home")
	app.choose_mode("word_jelly")
	await settle()


func _check_loading_entry(directory: String) -> void:
	var app = load("res://scenes/main.tscn").instantiate()
	var prefix: String = directory + "/loading-entry"
	app.medal_progress = load("res://scripts/medal_progress.gd").new(prefix + "-medals.cfg", prefix + "-legacy.cfg")
	preload("res://tests/godot/player_flow_fixture.gd").install(app, directory, "loading-entry-growth.cfg")
	app._presentation.path = prefix + "-presentation.cfg"
	root.add_child(app)
	await settle()
	app._preferred_theme = "autumn"
	app.model.set_theme("autumn")
	app._save_journey()
	var mastery: Dictionary = app.growth.snapshot().streaks.duplicate()
	var counts: Dictionary = app.medal_progress.counts.duplicate(true)
	paused = true
	app._on_loading_finished([])
	check(not paused and app.model.theme_id == "autumn" and app._preferred_theme == "autumn",
		"Loading entry unpauses the game while keeping the current theme")
	check(app.duck.theme_id == "autumn" and app._active_palette.id == "autumn",
		"Pip and the native scene use the current theme on the first revealed frame")
	check(app.growth.snapshot().streaks == mastery and app.medal_progress.counts == counts,
		"Loading handoff preserves mastery and reward progress")
	check(app.audio.active and app.audio.music.playing
		and app.audio.music.stream is AudioStreamWAV
		and app.audio.music.stream.data == load("res://assets/audio/bgm/autumn.wav").data,
		"Loading entry starts the world's music without an extra gameplay gesture")
	check(not app.audio.voice.playing,
		"Loading handoff does not start narration or another Pip sound")
	paused = true
	app._on_loading_finished([])
	check(paused and app.model.theme_id == "autumn",
		"A duplicate loading callback cannot override a later pause")
	paused = false
	app.audio.halt()
	app.queue_free()
	await process_frame


func _check_settlement_themes(app) -> void:
	var dialog: Control = app._settlement_dialog
	check(dialog != null, "Earned treasure uses the shared settlement dialog")
	var data = load("res://scripts/game_data.gd")
	var feel = load("res://scripts/chest_feel.gd")
	app.choose_theme("spring")
	check(app.new_round(732, false, "", "word_jelly"), "The treasure-world fixture starts a real Jelly Words round")
	check(not dialog.is_visible_in_tree(), "Active play hides the settlement dialog")
	var earned_round: String = app._round_id
	var chest_theme: String = app.JellyRewardProgress.theme_for_tier(2)
	check(app._jelly_rewards.configure(earned_round, 1, chest_theme, app.data.chests, true, 2),
		"The treasure-world fixture persists one unopened tier-two chest")
	app._round_result = {"score": 5, "cleared_pairs": 5, "chest_count": 1, "chest_tier": 2, "reason": "finish"}
	app._jelly_reward_saved = true
	app._jelly_reward_theme = chest_theme
	app._active_jelly().game.phase = "finished"
	app._show_jelly_rewards()
	await settle()
	var room = app._jelly_rewards
	room.set_process(false)
	var card: Dictionary = room._cards[0]
	var reward_id: String = str(card.reward_id)
	var expected_coins: int = int(app.coin_wallet.chest_reward(reward_id).total)
	var coins_before: int = app.coin_wallet.balance
	check(app._word_jelly.is_visible_in_tree() and dialog.is_visible_in_tree()
		and dialog.is_ancestor_of(room),
		"The selected world and completed board remain behind the interactive chest dialog")
	for theme_id in data.THEMES:
		app.choose_theme(theme_id)
		await settle()
		_check_settlement_palette(app, data.theme(theme_id), "before opening")
		check(not room._cards[0].opened and room._cards[0].theme == chest_theme,
			"The earned performance chest is preserved in the selected " + theme_id + " world")
		check(app.coin_wallet.balance == coins_before,
			"Viewing the " + theme_id + " treasure world cannot claim or replace the frozen reward")
	app.choose_theme("spring")
	await settle()
	var point: Vector2 = room._cards[0].button.get_global_rect().get_center()
	await pointer(point, true)
	room.advance_hold(0.1)
	await pointer(point, false)
	check(not room._cards[0].opened and app.coin_wallet.balance == coins_before,
		"A brief tap through the world scene leaves the chest closed and coins untouched")
	room.begin_hold(room._cards[0].button)
	room.advance_hold(feel.HOLD_SECONDS)
	await settle()
	check(room._cards[0].opened and not room.has_pending()
		and app.coin_wallet.balance == coins_before + expected_coins,
		"A full hold opens the earned chest and credits its exact reserved coins")
	var saved_coins: int = app.coin_wallet.balance
	for theme_id in data.THEMES:
		app.choose_theme(theme_id)
		await settle()
		_check_settlement_palette(app, data.theme(theme_id), "after opening a chest")
		check(room._cards[0].opened and room._cards[0].theme == chest_theme
			and app.coin_wallet.balance == saved_coins,
			"Changing the scene to " + theme_id + " preserves the already opened chest and coin balance")
	check(app.new_round(733, false, "", "word_jelly"), "A new adventure still leaves the themed treasure result")
	check(not dialog.is_visible_in_tree() and app.coin_wallet.balance == saved_coins,
		"The next lesson closes its settlement without claiming the reward again")


func _check_settlement_palette(app, palette: Dictionary, context: String) -> void:
	check(app._settlement_dialog.is_visible_in_tree() and app._settlement_dialog._palette == palette
		and app._jelly_rewards.is_visible_in_tree() and app._word_jelly.is_visible_in_tree(),
		"The " + palette.name + " settlement follows the selected world over its board " + context)
