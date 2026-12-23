extends SceneTree

const PlayerFlow = preload("res://tests/godot/player_flow_fixture.gd")

var failures: int = 0
var checks: int = 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func has_property(value: Object, property_name: String) -> bool:
	for property in value.get_property_list():
		if property.name == property_name:
			return true
	return false


func _run() -> void:
	var path := "res://scripts/game_model.gd"
	check(FileAccess.file_exists(path), "The Godot game model exists")
	if not FileAccess.file_exists(path):
		quit(1)
		return
	var model_script: GDScript = load(path)
	check(model_script != null and model_script.can_instantiate(), "The model compiles")
	if model_script == null or not model_script.can_instantiate():
		quit(1)
		return
	var words: Array = JSON.parse_string(FileAccess.get_file_as_string("res://words.json"))
	_test_activity_model(model_script)
	_test_data(words)
	_test_controls()
	await _test_audio()
	await _test_scene()
	print("Godot: %d assertions, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func set_completed_rewards(app, rewards: Dictionary) -> void:
	app.medal_progress.counts.clear()
	app.medal_progress.legacy_rewards.clear()
	var data_script = load("res://scripts/game_data.gd")
	for id in rewards:
		if not data_script.medal(id).is_empty():
			app.medal_progress.counts[id] = 3
		else:
			app.medal_progress.legacy_rewards[id] = true
	app._refresh_collection()


func collection_scroll(app) -> ScrollContainer:
	return app._age_catalog.scroll


func joy_button(button: int, pressed: bool = true) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)


func joy_tap(button: int) -> void:
	joy_button(button, true)
	joy_button(button, false)


func joy_axis(axis: int, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func _test_activity_model(model_script: GDScript) -> void:
	var model = model_script.new()
	check(not model.has_method("set_practice") and not has_property(model, "practice_mode"),
		"Unlimited attempts are the standard rules without a separate practice toggle")
	var seen_themes: Dictionary = {}
	for seed_value in range(80):
		check(model.prepare_activity("word_jelly", "3", seed_value),
			"prepare_activity initializes Jelly Words for valid age bands")
		check(model.cards.is_empty() and model.lesson_words.is_empty(),
			"prepare_activity does not populate retired Memory card structures")
		check(model.phase == "waiting" and model.age_band_id == "3",
			"Prepared activity starts waiting at the requested age band")
		check(model.learning_context.get("mode") == "word_jelly" and model.learning_context.get("module_id") == "3",
			"Prepared activity freezes its Jelly Words learning context")
		seen_themes[model.theme_id] = true
	check(seen_themes.size() == 8, "Seeded activities can choose each theme")
	model.prepare_activity("word_jelly", "5", 17)
	var season: String = model.theme_id
	model.prepare_activity("word_jelly", "5", 17)
	check(model.theme_id == season and model.age_band_id == "5", "Seeded activities are reproducible")
	check(model.set_theme("winter") and model.theme_id == "winter", "Theme can change during play")
	check(not model.set_theme("unknown"), "Unknown themes are rejected")
	check(model.prepare_activity("word_jelly", "5", 99, true) and model.theme_id == "winter",
		"repeat_theme preserves the active theme across preparation")
	for retired_mode in ["memory", "match", "pop", "phrase", ""]:
		check(not model.prepare_activity(retired_mode, "3", 27),
			"Retired or invalid mode is rejected by prepare_activity: " + retired_mode)
	check(not model.prepare_activity("word_jelly", "2", 27) and not model.prepare_activity("word_jelly", "13", 27),
		"Out-of-range age bands are rejected by prepare_activity")
	check(not has_property(model, "successes") and not has_property(model, "streak"),
		"Model stores state without redundant correct or streak counters")


func _test_data(words: Array) -> void:
	check(words.size() == 1550, "The game includes 1,550 growth vocabulary entries")
	var path := "res://scripts/game_data.gd"
	check(FileAccess.file_exists(path), "The native data loader exists")
	if not FileAccess.file_exists(path):
		return
	var data_script: GDScript = load(path)
	check(data_script != null and data_script.can_instantiate(), "The data loader compiles")
	if data_script == null or not data_script.can_instantiate():
		return
	check(data_script.validate_words(words) == "", "The shared words.json is accepted")
	for pair in [["earth", "planet"], ["acorn", "seed"], ["boot", "shoe"], ["shell", "clam"], ["flower", "rose"], ["comet", "meteor"]]:
		check(data_script.confusable_words(pair[0], pair[1]) and data_script.confusable_words(pair[1], pair[0]),
			"Overlapping names cannot become contradictory answer alternatives")
	check(not data_script.confusable_words("cat", "dog") and not data_script.confusable_words("rocket", "earth"),
		"Visually distinct vocabulary remains available as useful alternatives")
	check(data_script.validate_words({}) != "", "Non-array vocabularies are rejected")
	check(data_script.validate_words(words.slice(0, 4)) != "", "Small vocabularies are rejected")
	var duplicate: Array = words.duplicate(true)
	duplicate[1].id = duplicate[0].id
	check(data_script.validate_words(duplicate) != "", "Duplicate word IDs are rejected")
	duplicate = words.duplicate(true)
	duplicate[1].text = duplicate[0].text
	check(data_script.validate_words(duplicate) != "", "Duplicate text is rejected")
	duplicate = words.duplicate(true)
	duplicate[1].image = duplicate[0].image
	check(data_script.validate_words(duplicate) != "", "Duplicate images are rejected")
	for bad_text in ["", "abcdefghijklmnopqrstuvwxyz", "two words", "123", "word!"]:
		duplicate = words.duplicate(true)
		duplicate[0].text = bad_text
		check(data_script.validate_words(duplicate) != "", "Vocabulary text needs one English word with 1 to 24 letters")
	duplicate = words.duplicate(true)
	duplicate[0].text = duplicate[0].text.to_upper()
	check(data_script.validate_words(duplicate) == "", "English capitalization remains valid with case-insensitive uniqueness")
	for bad_path in ["https://example.invalid/cat.svg", "assets/images/words/../cat.svg", "C:\\cat.svg"]:
		duplicate = words.duplicate(true)
		duplicate[0].image = bad_path
		check(data_script.validate_words(duplicate) != "", "External/traversal image paths are rejected")
	for season in ["spring", "summer", "autumn", "winter", "ocean", "space", "jungle", "candy"]:
		var theme: Dictionary = data_script.theme(season)
		check(theme.id == season and theme.name != "", "Each theme has a display name")
		check(data_script.has_method("rewards") and data_script.has_method("reward"),
			"Seasonal reward lookup helpers exist")
		if data_script.has_method("rewards") and data_script.has_method("reward"):
			var rewards: Array = data_script.rewards(season)
			var reward_ids: Dictionary = {}
			for reward in rewards:
				reward_ids[reward.id] = true
				check(reward.theme == season and reward.symbol == "res://assets/images/rewards/" + reward.id + ".svg",
					"Every reward variant has its own SVG")
			var expected_count: int = 10 if season in ["spring", "summer", "autumn", "winter"] else 6
			check(rewards.size() == expected_count and reward_ids.size() == expected_count, "Each theme has unique active and archived rewards")
	check(data_script.reward("missing").is_empty() if data_script.has_method("reward") else false,
		"Unknown reward variants are rejected")
	var expected_themes := {
		"spring": {
			"name": "Spring",
			"background": Color("#effbef"),
			"accent": Color("#237a57"),
			"light": Color("#bfe9c5"),
			"spark": Color("#ffa8bb"),
			"tint": Color("#eefbd6")
		},
		"summer": {
			"name": "Summer",
			"background": Color("#fff4df"),
			"accent": Color("#b94545"),
			"light": Color("#ffd192"),
			"spark": Color("#21afbc"),
			"tint": Color("#fff0cd")
		},
		"autumn": {
			"name": "Autumn",
			"background": Color("#fff2e5"),
			"accent": Color("#995323"),
			"light": Color("#ffd19b"),
			"spark": Color("#b46386"),
			"tint": Color("#ffe6c5")
		},
		"winter": {
			"name": "Winter",
			"background": Color("#eef5ff"),
			"accent": Color("#456791"),
			"light": Color("#c9dcf5"),
			"spark": Color("#aa97d4"),
			"tint": Color("#e6edff")
		},
		"ocean": {
			"name": "Ocean",
			"background": Color("#e7f8fa"),
			"accent": Color("#13758b"),
			"light": Color("#afdee6"),
			"spark": Color("#ffad87"),
			"tint": Color("#e1f4ef")
		},
		"space": {
			"name": "Space",
			"background": Color("#f1edfb"),
			"accent": Color("#694a99"),
			"light": Color("#d6c8f0"),
			"spark": Color("#efb451"),
			"tint": Color("#eae3ff")
		}
	}
	for season in expected_themes.keys():
		var theme: Dictionary = data_script.theme(season)
		var expected: Dictionary = expected_themes[season]
		for key in expected.keys():
			check(theme.get(key) == expected[key], "%s %s matches the seasonal palette" % [season, key])
	var source_json: String = FileAccess.get_file_as_string("res://words.json")
	var expected_words: Array = words.duplicate(true)
	for word in expected_words:
		if not word.image.is_empty():
			word.image = "assets/images/word-library/" + word.id + ".webp"
			word.art_key = "library/" + word.id
	var data = data_script.new()
	check(data.load_all(), "Runtime JSON and imported chest manifest load: " + data.error)
	check(data.words == expected_words,
		"Godot preserves vocabulary fields while selecting the reviewed library image and its provenance")
	check(FileAccess.get_file_as_string("res://words.json") == source_json,
		"Runtime image overrides never rewrite the original words.json")
	if not data.chests.is_empty():
		check(data.chests.styles.crystal.model_parts is Array and not data.chests.styles.crystal.model_parts.is_empty(),
			"Crystal uses its complete Atelier 3D model parts")


func _test_controls() -> void:
	var styles: GDScript = load("res://scripts/ui_style.gd")
	var menu := MenuButton.new()
	styles.button(menu, Color("#438363"), 120)
	check(menu.focus_mode == Control.FOCUS_ALL, "The season menu is keyboard reachable")
	check(menu.get_theme_color("font_disabled_color") == styles.MUTED, "Disabled button text uses muted contrast")
	check(menu.get_theme_color("font_hover_pressed_color") == styles.INK,
		"Pressed and hovered text buttons retain contrast on their pale backgrounds")
	menu.free()
	var icon_script: GDScript = load("res://scripts/icon_button.gd")
	var icon = icon_script.new()
	check(icon_script.Symbol.size() == 4
		and icon_script.Symbol.has("MORE") and icon_script.Symbol.has("BACK")
		and icon_script.Symbol.has("NEXT") and icon_script.Symbol.has("HOME"),
		"IconButton exposes only active navigation symbols")
	icon.symbol = icon_script.Symbol.HOME
	check(icon._icon_texture() == icon_script.ART[icon_script.Symbol.HOME],
		"IconButton resolves its active symbol artwork")
	icon.free()


func _test_audio() -> void:
	var audio_script: GDScript = load("res://scripts/game_audio.gd")
	check(audio_script != null and audio_script.can_instantiate(), "The native audio controller compiles")
	if audio_script == null or not audio_script.can_instantiate():
		return
	var controller = audio_script.new()
	root.add_child(controller)
	await process_frame
	var notices: Array[String] = []
	controller.status_changed.connect(func(message: String) -> void: notices.append(message))
	check(not controller.active and not controller.music.playing, "Audio waits for interaction")
	for season in ["spring", "summer", "autumn", "winter", "ocean", "space", "jungle", "candy"]:
		var track: AudioStreamWAV = load("res://assets/audio/bgm/" + season + ".wav")
		check(track.mix_rate == 22050, "Mobile background music uses 22.05 kHz: " + season)
		check(not track.stereo, "Mobile background music uses mono: " + season)
	var original: AudioStreamWAV = load("res://assets/audio/bgm/spring.wav")
	var original_loop: int = original.loop_mode
	controller.interact("spring")
	check(controller.music.playing, "A gesture starts native background music")
	check(controller.music.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Background music loops")
	check(controller.music.stream != original and original.loop_mode == original_loop, "Loop setup does not mutate the shared WAV")
	controller.cue("select")
	controller.say("res://assets/audio/voice/word-apple.wav")
	check(controller.effect.playing and controller.voice.playing, "Effects and voice use independent native channels")
	check(is_equal_approx(db_to_linear(controller.music.volume_db), 0.04), "Speech ducks background music")
	check(is_equal_approx(db_to_linear(controller.effect.volume_db), 0.24), "Effects have a bounded gain")
	check(is_equal_approx(db_to_linear(controller.voice.volume_db), 0.64), "Speech has a bounded gain")
	controller.say("res://assets/audio/voice/missing-test.wav")
	check(not controller.voice.playing, "An unavailable new voice does not leave the old word speaking")
	check(not notices[-1].is_empty(), "Unavailable speech has an explicit notice")
	controller.interact("missing-test")
	check(not controller.music.playing, "An unavailable new theme does not leave the old music playing")
	controller.interact("summer")
	check(controller.music.playing, "Audio can retry after a missing resource")
	check(notices[-1].is_empty(), "A successful retry clears the earlier audio error")
	controller.set_muted(true)
	check(not controller.active and not controller.music.playing and not controller.effect.playing and not controller.voice.playing,
		"Muting stops all channels")
	controller.interact("winter")
	check(not controller.active, "Interaction does not bypass mute")
	controller.set_muted(false)
	controller.interact("winter")
	check(controller.music.playing and controller.current_theme == "winter", "Unmuted audio can resume after a gesture")
	controller.halt()
	check(not controller.active and not controller.music.playing, "Hiding/resetting suspends audio")
	controller.queue_free()
	await process_frame


func _test_season_progress(app) -> void:
	var saved_rewards: Dictionary = app.collected_rewards.duplicate()
	var data_script: GDScript = load("res://scripts/game_data.gd")
	set_completed_rewards(app, {})
	check(app.medal_progress.completed_count("spring") == 0, "Empty progress starts with no completed medals")
	var completed: Dictionary = {}
	for reward in data_script.medals("spring").slice(0, 3):
		completed[reward.id] = true
	set_completed_rewards(app, completed)
	check(app.medal_progress.completed_count("spring") == 3
		and app.medal_progress.completed_count("summer") == 0,
		"Earned variants are counted separately by season")
	for reward in data_script.medals("spring"):
		completed[reward.id] = true
	set_completed_rewards(app, completed)
	check(app.medal_progress.completed_count("spring") == 6,
		"A completed season retains exactly six earned medals")
	app.new_round(6, false, "", "word_jelly")
	var seeded_theme: String = app.model.theme_id
	app.choose_theme("summer")
	check(app.model.theme_id == "summer", "choose_theme applies the requested season to the active model")
	app.new_round(6, false, "", "word_jelly")
	check(app.model.theme_id == seeded_theme, "Starting a fresh Growth round restores the Growth spring theme")
	set_completed_rewards(app, saved_rewards)


func _test_scene() -> void:
	var path := "res://scenes/main.tscn"
	check(FileAccess.file_exists(path), "The native main scene exists")
	if not FileAccess.file_exists(path):
		return
	var packed: PackedScene = load(path)
	check(packed != null, "The main scene loads")
	if packed == null:
		return
	var directory := "user://game-scene-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	check(DirAccess.make_dir_recursive_absolute(directory) == OK, "Scene reward saves use an isolated directory")
	var progress_script = load("res://scripts/medal_progress.gd")
	var app = packed.instantiate()
	app.medal_progress = progress_script.new(directory + "/medals.cfg", directory + "/legacy.cfg")
	PlayerFlow.install(app, directory)
	root.add_child(app)
	await process_frame
	await process_frame
	check(app.data.error == "", "The scene loads its data: " + app.data.error)
	if app.data.error != "":
		app.queue_free()
		await process_frame
		return
	app.audio.set_muted(true)
	PlayerFlow.enter_mode(app, "word_jelly")
	check(not has_property(app, "_success") and not has_property(app, "_mistakes")
		and not has_property(app, "hint_button") and not has_property(app, "_memory"),
		"Jelly Words keeps a clean header without retired Match or Memory state")
	_test_season_progress(app)
	check(app.find_child("Practice", true, false) == null,
		"Unlimited attempts do not require a practice toggle")
	check(app.find_child("Mute", true, false) == null and app.find_child("Listen", true, false) == null,
		"Mute and Listen controls are removed")
	check(app.find_child("Motion", true, false) == null,
		"The FX motion button is removed while OS/browser reduced-motion remains supported")
	check(has_property(app, "theme_buttons") and app.theme_buttons.size() == 8,
		"All eight themes remain registered for reward compatibility")
	if has_property(app, "theme_buttons"):
		check(app.theme_buttons.all(func(button: Button) -> bool:
			return button.text.is_empty() and button.tooltip_text.is_empty() and str(button.get("accessibility_name")).begins_with(str(button.name) + ", ")),
			"Historical theme choices retain their names and selected state in accessibility")
		check(app.theme_buttons.all(func(button: Button) -> bool: return app._mode_panel.is_ancestor_of(button) and not button.is_visible_in_tree())
			and not app._mode_menu_open(),
			"Historical theme controls stay hidden inside Home instead of competing with the playfield")
	var theme_style_id: int = app.theme_buttons[0].get_theme_stylebox("normal").get_instance_id()
	var mode_style_id: int = app._mode_buttons[0].get_theme_stylebox("normal").get_instance_id()
	app._refresh()
	check(app.theme_buttons[0].get_theme_stylebox("normal").get_instance_id() == theme_style_id
		and app._mode_buttons[0].get_theme_stylebox("normal").get_instance_id() == mode_style_id,
		"Ordinary gameplay refreshes reuse unchanged theme styles")
	check(app._mode_buttons.size() == 1 and app._word_jelly.is_visible_in_tree(),
		"Jelly Words is the sole active game mode and shows its word-building board")
	check(has_property(app, "collection_button") and app.collection_button != null,
		"The word library is directly available")
	check(has_property(app, "collection_page") and app.collection_page != null,
		"The word library has an in-game page")
	var collection_scroll := collection_scroll(app)
	check(collection_scroll != null, "The vocabulary catalog has a native viewport")
	if collection_scroll != null:
		check(collection_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER
			and collection_scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED,
			"The catalog scrolls vertically without visible scrollbar chrome")
	if app.has_method("_show_collection"):
		app.collection_button.grab_focus()
		app._show_collection()
		check(app._collection_back.has_focus() if has_property(app, "_collection_back") else false,
			"Opening word library moves keyboard focus to Back")
		check(has_property(app, "_status_announcement") and app._status_announcement.begins_with("Word library."),
			"Opening word library announces the current learning progress")
		check(app.collection_button.focus_mode == Control.FOCUS_NONE,
			"Opening word library removes underlying controls from keyboard focus")
		check(app.theme_buttons.all(func(button: Button) -> bool: return not button.is_visible_in_tree()),
			"Opening growth does not expose Home theme controls")
		var original_theme: String = app.model.theme_id
		app.choose_theme("ocean")
		check(app._age_catalog._palette.id == "ocean",
			"Choosing a world refreshes the visible word catalog immediately")
		app.choose_theme(original_theme)
		if app.has_method("_hide_collection"):
			app._hide_collection()
		else:
			app.collection_page.hide()
		check(app.collection_button.focus_mode == Control.FOCUS_ALL,
			"Closing word library restores underlying keyboard focus")
	set_completed_rewards(app, {"spring-1": true})
	app._show_collection()
	var mastery_before: Dictionary = app.growth.snapshot().streaks.duplicate()
	app.set_reduced_motion(true)
	check(app.collection_button.focus_mode == Control.FOCUS_NONE
		and app._focus_candidates().all(func(control: Control) -> bool: return app.collection_page.is_ancestor_of(control)),
		"Restyling preserves the growth page's keyboard focus boundary")
	var catalog_word: Button = app._age_catalog.word_buttons[0]
	catalog_word.grab_focus()
	await process_frame
	await process_frame
	var catalog_focus_target: Control = catalog_word.get_meta("word_label") if catalog_word.size.y > collection_scroll.size.y else catalog_word
	check(catalog_word.has_focus() and collection_scroll.get_global_rect().grow(1).encloses(catalog_focus_target.get_global_rect()),
		"Keyboard focus reveals the vocabulary card or its caption in a short viewport")
	check(app.growth.snapshot().streaks == mastery_before, "Browsing and focus cannot change mastery")
	app.on_page_hidden()
	check(not collection_scroll.is_scrolling()
		and app._collection_rails().all(func(rail: Control) -> bool: return not rail.is_scrolling()),
		"Hiding the page cancels catalog and growth-rail contact state")
	app.on_page_visible()
	app.set_reduced_motion(false)
	app._hide_collection()
	check(app._settlement_dialog.mouse_filter == Control.MOUSE_FILTER_STOP,
		"The settlement overlay intercepts pointer input before it reaches the completed board")
	var dimensions: Array[Vector2i] = [
		Vector2i(320, 320), Vector2i(375, 667), Vector2i(390, 844),
		Vector2i(430, 932), Vector2i(844, 390), Vector2i(768, 1024),
		Vector2i(834, 1194), Vector2i(1194, 834), Vector2i(1024, 1366),
		Vector2i(507, 1024)
	]
	app.new_round(71, false, "", "word_jelly")
	var round_id: String = app._round_id
	for dimensions_value in dimensions:
		root.size = dimensions_value
		await process_frame
		await process_frame
		var viewport: Rect2 = root.get_visible_rect()
		var pixels_per_unit: Vector2 = Vector2(dimensions_value) / viewport.size
		check(app._round_id == round_id, "Resizing does not create a new round")
		for control in [app._mode_heading_button, app.collection_button, app._word_jelly.finish_button]:
			var bounds: Rect2 = control.get_global_rect()
			check(viewport.grow(0.5).encloses(bounds), "Control fits " + str(dimensions_value) + ": " + control.name)
			var pixel_size: Vector2 = bounds.size * pixels_per_unit
			check(pixel_size.x >= 43.9 and pixel_size.y >= 43.9,
				"Touch target is at least 44px: %s %s" % [control.name, pixel_size])
	root.size = Vector2i(960, 720)
	await process_frame
	await process_frame
	app._mode_heading_button.grab_focus()
	var focus_before_axis: Control = root.gui_get_focus_owner()
	joy_axis(JOY_AXIS_LEFT_X, 0.25)
	app._advance_ui(0.5)
	await process_frame
	check(root.gui_get_focus_owner() == focus_before_axis, "Left stick deadzone does not move focus")
	joy_axis(JOY_AXIS_LEFT_X, 1.0)
	await process_frame
	var focus_after_axis: Control = root.gui_get_focus_owner()
	check(focus_after_axis != null and focus_after_axis != focus_before_axis, "Left stick moves focus once past the deadzone")
	app._advance_ui(0.05)
	await process_frame
	check(root.gui_get_focus_owner() == focus_after_axis, "Left stick repeat waits instead of jumping every frame")
	joy_axis(JOY_AXIS_LEFT_X, 0.0)
	await process_frame
	app._show_collection()
	for _f in range(4):
		await process_frame
	app._age_buttons["3"].grab_focus()
	joy_button(JOY_BUTTON_DPAD_RIGHT, true)
	await process_frame
	var dpad_first_focus: Control = root.gui_get_focus_owner()
	app._advance_ui(0.4)
	check(root.gui_get_focus_owner() != dpad_first_focus,
		"Holding the D-pad repeats navigation after the initial delay")
	joy_button(JOY_BUTTON_DPAD_RIGHT, false)
	await process_frame
	var dpad_released_focus: Control = root.gui_get_focus_owner()
	app._advance_ui(0.5)
	check(root.gui_get_focus_owner() == dpad_released_focus,
		"Releasing the D-pad stops repeated navigation")
	app._hide_collection()
	await process_frame
	app._show_mode_menu()
	await process_frame
	var theme_before_controller: String = app.model.theme_id
	joy_tap(JOY_BUTTON_RIGHT_SHOULDER)
	await process_frame
	check(app.model.theme_id == theme_before_controller and app._round_id == round_id,
		"Controller RB respects the disabled manual world picker on Home")
	app.choose_mode("word_jelly")
	await process_frame
	joy_tap(JOY_BUTTON_RIGHT_SHOULDER)
	await process_frame
	check(app.model.theme_id == theme_before_controller, "Controller shoulders cannot switch themes during gameplay")
	joy_tap(JOY_BUTTON_Y)
	await process_frame
	check(app.collection_page.visible and app._collection_back.has_focus(),
		"Controller Y opens Word library without restarting the round")
	app.set_reduced_motion(true)
	check(app._status_announcement.begins_with("Word library."),
		"Changing motion preference preserves the collection announcement")
	app.set_reduced_motion(false)
	joy_tap(JOY_BUTTON_B)
	await process_frame
	check(not app.collection_page.visible and app._round_id == round_id,
		"Controller B closes Word library and preserves the active round")
	joy_axis(JOY_AXIS_LEFT_X, 1.0)
	await process_frame
	Input.joy_connection_changed.emit(0, false)
	check(app._controller_last_direction == Vector2.ZERO and app._controller_stick == Vector2.ZERO,
		"Disconnecting a controller stops held-stick navigation")
	joy_axis(JOY_AXIS_LEFT_X, 0.0)
	await process_frame
	joy_axis(JOY_AXIS_LEFT_X, 1.0)
	await process_frame
	app.on_page_hidden()
	check(app._controller_last_direction == Vector2.ZERO and app._controller_stick == Vector2.ZERO,
		"Hiding the page stops controller navigation until another input")
	app.on_page_visible()
	joy_axis(JOY_AXIS_LEFT_X, 0.0)
	await process_frame
	check(not has_property(app, "failure_button") and not has_property(app, "failure_image")
		and not app.has_method("_play_loss_bear"), "Retired failure controls and behavior are removed")
	app.on_page_hidden()
	check(not app.audio.active, "Hiding pauses audio until another gesture")
	app.audio.halt()
	app.queue_free()
	await process_frame
	joy_button(JOY_BUTTON_A, true)
	Input.flush_buffered_events()
	var held_app = packed.instantiate()
	held_app.medal_progress = progress_script.new(directory + "/held.cfg", directory + "/legacy.cfg")
	PlayerFlow.install(held_app, directory, "held-growth.cfg")
	root.add_child(held_app)
	await process_frame
	await process_frame
	held_app.audio.set_muted(true)
	PlayerFlow.enter_mode(held_app, "word_jelly")
	check(held_app._mode_id == "word_jelly" and not held_app._mode_menu_open()
		and held_app._word_jelly.is_visible_in_tree(), "The startup hold fixture enters Jelly Words through Home")
	held_app._mode_heading_button.grab_focus()
	await process_frame
	check(held_app._mode_heading_button.has_focus(), "Startup hold regression focuses a native header button")
	check(Input.is_joy_button_pressed(0, JOY_BUTTON_A),
		"Startup hold regression begins with controller A already down")
	check(has_property(held_app, "_controller_accept_needs_release") and held_app._controller_accept_needs_release,
		"Native controller accepts are gated until a startup A hold releases")
	joy_button(JOY_BUTTON_A, true)
	await process_frame
	check(not held_app._mode_menu_open(),
		"A held on the loading toy cannot activate native focus before release")
	joy_button(JOY_BUTTON_A, false)
	await process_frame
	held_app._mode_heading_button.grab_focus()
	joy_tap(JOY_BUTTON_A)
	await process_frame
	check(held_app._mode_menu_open(),
		"Controller A activates normally after the startup hold is released")
	held_app.audio.halt()
	held_app.queue_free()
	await process_frame
	await process_frame
	var files := DirAccess.open(directory)
	for filename in files.get_files():
		DirAccess.remove_absolute(directory + "/" + filename)
	DirAccess.remove_absolute(directory)
