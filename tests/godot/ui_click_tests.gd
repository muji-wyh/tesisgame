extends SceneTree

const UiClick = preload("res://scripts/ui_click.gd")
const PlayerFixture = preload("res://tests/godot/player_flow_fixture.gd")

class CountingAudio extends "res://scripts/game_audio.gd":
	var click_count: int = 0

	func play_ui_click() -> void:
		if not muted and available:
			click_count += 1
		super()


var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func _click(app, button: BaseButton, message: String) -> void:
	var count: int = app.audio.click_count
	button.pressed.emit()
	check(app.audio.click_count == count + 1, message + " plays exactly one UI click")


func _run() -> void:
	var directory := "user://ui-click-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(directory)
	var app = load("res://scenes/main.tscn").instantiate()
	app.medal_progress = load("res://scripts/medal_progress.gd").new(directory + "/medals.cfg", directory + "/legacy.cfg")
	app._presentation.path = directory + "/presentation.cfg"
	PlayerFixture.install(app, directory)
	root.size = Vector2i(960, 900)
	root.add_child(app)
	await process_frame
	await process_frame
	var previous = app.audio
	app.remove_child(previous)
	previous.queue_free()
	app.audio = CountingAudio.new()
	app.add_child(app.audio)
	app.audio.set_muted(false)
	app.set_reduced_motion(true)
	await _check_library(app)
	await _check_growth_navigation(app)
	await _check_gameplay_exclusions_and_results(app)
	await _check_lifecycle(app)
	app.audio.halt()
	app.audio.stop_ui_click()
	# Let the audio mixer release its final stopped playback before teardown.
	await create_timer(0.12).timeout
	app.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory + "/" + filename)
	DirAccess.remove_absolute(directory)
	print("UI click: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _check_library(app) -> void:
	PlayerFixture.enter_mode(app, "word_jelly")
	_click(app, app._mode_heading_button, "The header Home button")
	check(app._mode_menu_open(), "Home opens through its real header action")
	check(app._mode_panel.buttons.size() == 1
		and app._mode_panel.grid.get_node_or_null("Mode_word_jelly") != null
		and app._mode_panel.find_child("HomeCollection", true, false) != null
		and app._mode_panel.find_child("LibrarySound", true, false) != null
		and app.theme_buttons.all(func(button: Button) -> bool: return not button.is_visible_in_tree()),
		"Home exposes only Jelly Words, Word library and Sound without a manual theme picker")
	var count: int = app.audio.click_count
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	app._input(cancel)
	check(app._mode_menu_open() and app.audio.click_count == count,
		"Escape cannot dismiss Home or add an unrelated UI click")
	app._show_mode_menu()
	check(app.audio.click_count == count, "Programmatic Home changes do not add UI sounds")
	_check_backdrop(app)
	var jelly_button := app._mode_panel.grid.get_node("Mode_word_jelly") as Button
	check(app._mode_menu_open() and jelly_button.is_visible_in_tree() and not jelly_button.disabled,
		"The Jelly Words card is available on Home before its click lifecycle check")
	UiClick.bind_button(jelly_button)
	UiClick.bind_button(jelly_button)
	await create_timer(0.12).timeout
	var request: int = app.audio._playback_requests.get(app.audio.ui_click, 0)
	var completions: Array[bool] = []
	app.audio.ui_click.finished.connect(func() -> void: completions.append(true), CONNECT_ONE_SHOT)
	_click(app, jelly_button, "A Jelly Words mode choice, even when bound repeatedly")
	check(app._mode_id == "word_jelly" and app.audio._playback_requests.get(app.audio.ui_click, 0) == request + 1,
		"Resuming Jelly Words does not cancel its click request")
	await create_timer(0.2).timeout
	check(completions.size() == 1, "Resuming Jelly Words lets its click reach a natural finish")
	app._show_mode_menu()
	count = app.audio.click_count
	app._mode_panel.sound_button.pressed.emit()
	check(app.audio.muted and not app.audio.ui_click.playing and app.audio.click_count == count,
		"Switching sound off immediately silences UI audio")
	app._mode_panel.collection_button.pressed.emit()
	check(app.audio.click_count == count, "Other Home controls remain silent while muted")
	app._hide_collection()
	_click(app, app._mode_panel.sound_button, "Switching sound back on")
	app.choose_mode("word_jelly")
	await process_frame


func _check_backdrop(app) -> void:
	var count: int = app.audio.click_count
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(4, 4)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(press, true)
	release.canceled = true
	root.push_input(release, true)
	check(app._mode_menu_open() and app.audio.click_count == count, "Canceled backdrop presses stay silent")
	release.canceled = false
	root.push_input(press, true)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(4, 70)
	root.push_input(motion, true)
	root.push_input(release, true)
	check(app._mode_menu_open() and app.audio.click_count == count, "Backdrop drags do not dismiss or click")
	root.push_input(press, true)
	root.push_input(release, true)
	check(app._mode_menu_open() and app.audio.click_count == count, "A completed Home background tap stays on Home without a UI click")
	root.push_input(release, true)
	check(app.audio.click_count == count, "Duplicate Home background releases cannot add clicks")
	for touch_first: bool in [false, true]:
		app._show_mode_menu()
		count = app.audio.click_count
		for down: bool in [true, false]:
			for touch: bool in [touch_first, not touch_first]:
				var event: InputEvent
				if touch:
					event = InputEventScreenTouch.new()
					event.index = 0
				else:
					event = InputEventMouseButton.new()
					event.button_index = MOUSE_BUTTON_LEFT
					event.device = InputEvent.DEVICE_ID_EMULATION
				event.pressed = down
				event.position = Vector2(4, 4)
				root.push_input(event, true)
		check(app._mode_menu_open() and app.audio.click_count == count,
			"Paired Home background touches stay on Home without a click: touch-first=%s" % touch_first)


func _check_growth_navigation(app) -> void:
	_click(app, app.collection_button, "The growth navigation button")
	_click(app, app._age_buttons["4"], "A preview age selector")
	check(app.growth.level == 0 and app.growth.age == 0, "Previewing a future tier cannot unlock it")
	_click(app, app._age_buttons["3"], "The current vocabulary age selector")
	var count: int = app.audio.click_count
	app._collection_multi_touch = true
	app._age_buttons["4"].pressed.emit()
	check(app._catalog_age == 3 and app.audio.click_count == count,
		"Canceled multi-touch navigation cannot change the preview or click")
	app._collection_multi_touch = false
	_click(app, app._collection_back, "The growth catalog Back action")
	count = app.audio.click_count
	app._toggle_collection()
	check(app.collection_page.visible and app.audio.click_count == count + 1,
		"The controller's growth shortcut plays one navigation click")
	app._controller_back()
	check(not app.collection_page.visible and app.audio.click_count == count + 2,
		"Controller Back leaves the catalog with one click")
	app._mode_heading_button.grab_focus()
	count = app.audio.click_count
	app._controller_accept()
	check(app._mode_menu_open() and app.audio.click_count == count + 1, "Controller Accept follows the same menu click")
	_click(app, app._mode_panel.collection_button, "The Home Word library button after a collection visit")
	_click(app, app._collection_back, "Returning Home from Word library")
	app.choose_mode("word_jelly")


func _check_gameplay_exclusions_and_results(app) -> void:
	app.new_round(42, true, "", "word_jelly")
	var view = app._word_jelly
	view.set_process(false)
	var count: int = app.audio.click_count
	view.drop_button.pressed.emit()
	view.collect_button.pressed.emit()
	check(app.audio.click_count == count, "Jelly Words board actions keep their gameplay sounds only")
	view.game.finish_round()
	await process_frame
	await process_frame
	check(view.game.phase == "finished" and app.audio.click_count == count,
		"Finishing a Jelly Words round adds no UI clicks")
	PlayerFixture.finish_celebration(app)
	check(not app._jelly_rewards._back.disabled and app._jelly_rewards._back.is_visible_in_tree(),
		"Jelly Words settlement exposes Play again")
	await create_timer(0.12).timeout
	var request: int = app.audio._playback_requests.get(app.audio.ui_click, 0)
	var completions: Array[bool] = []
	app.audio.ui_click.finished.connect(func() -> void: completions.append(true), CONNECT_ONE_SHOT)
	_click(app, app._jelly_rewards._back, "The result Play again button")
	check(app.audio._playback_requests.get(app.audio.ui_click, 0) == request + 1,
		"Play again does not cancel its click request while rebuilding the board")
	await create_timer(0.2).timeout
	check(completions.size() == 1, "Play again lets its click reach a natural finish")


func _check_lifecycle(app) -> void:
	app.audio.halt()
	await create_timer(0.12).timeout
	var count: int = app.audio.click_count
	var completions: Array[bool] = []
	app.audio.ui_click.finished.connect(func() -> void: completions.append(true), CONNECT_ONE_SHOT)
	app.audio.play_ui_click()
	check(not app.audio.active and not app.audio.music.playing,
		"The menu cue works with gameplay audio inactive without starting music")
	check(app.audio.ui_click.stream == load(app.audio.UI_CLICK_PATH)
		and is_equal_approx(app.audio.ui_click.pitch_scale, 1.0)
		and is_equal_approx(db_to_linear(app.audio.ui_click.volume_db), app.audio.UI_CLICK_GAIN),
		"UI actions play the reference clip at its fixed gain and original pitch")
	var request: int = app.audio._playback_requests.get(app.audio.ui_click, 0)
	app.audio.halt()
	check(app.audio._playback_requests.get(app.audio.ui_click, 0) == request,
		"Navigation shutdown does not invalidate the UI click request")
	await create_timer(0.2).timeout
	check(completions.size() == 1, "A click started with gameplay inactive finishes naturally after shutdown")
	app.audio.play_ui_click()
	app.on_page_hidden()
	check(not app.audio.ui_click.playing and app.audio.ui_click.stream == null,
		"Backgrounding explicitly stops and clears the UI channel")
	app._play_ui_click()
	check(app.audio.click_count == count + 2, "Backgrounded UI actions cannot start new clicks")
	app.on_page_visible()
	app.audio.set_muted(true)
	app._play_ui_click()
	check(not app.audio.ui_click.playing and app.audio.click_count == count + 2, "Mute suppresses new UI clicks")
