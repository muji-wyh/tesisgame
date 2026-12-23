extends SceneTree

const PlayerFlow = preload("res://tests/godot/player_flow_fixture.gd")

const PipAudio = preload("res://tests/godot/pip_audio_fixture.gd")

class BrowserStorage:
	extends RefCounted
	var fail_read: bool = false
	var fail_write: bool = false
	var reads: int = 0
	var saved: String = "[medals]\nversion=1\ncounts={}\n"

	func medalProgress() -> Variant:
		reads += 1
		return false if fail_read else saved

	func saveMedalProgress(value: String) -> bool:
		if fail_write:
			return false
		saved = value
		return true

var checks: int = 0
var failures: int = 0
var directory: String

func _initialize() -> void:
	_run.call_deferred()

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + message)

func _app(storage: BrowserStorage):
	var app = load("res://scenes/main.tscn").instantiate()
	app.medal_progress = load("res://scripts/medal_progress.gd").new(directory + "/medals.cfg", directory + "/legacy.cfg", storage)
	PlayerFlow.install(app, directory)
	root.add_child(app)
	await process_frame
	await process_frame
	app.audio.set_muted(true)
	app.set_reduced_motion(true)
	_enter_mode(app, "word_jelly")
	return app

func _visible_retry(app) -> Button:
	for control in app.find_children("*", "Button", true, false):
		if control.is_visible_in_tree() and not control.disabled and control.text.begins_with("Retry"):
			return control
	return null

func _tap_control(control: Control) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = control.get_global_rect().get_center()
	motion.global_position = motion.position
	root.push_input(motion, true)
	await process_frame
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = control.get_global_rect().get_center()
		event.global_position = event.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame


func _check_audio_recovery(app) -> void:
	app.audio.set_muted(false)
	for location in ["word_jelly", "home"]:
		if location == "home":
			app._show_collection()
		else:
			_enter_mode(app, location)
		app.audio.interact(app.model.theme_id)
		app.audio.cue("select")
		app.audio.say("res://" + app.data.words[0].audio)
		check(app.audio.music.playing and app.audio.voice.playing and app.audio.effect.playing
			and not PipAudio.has_pip_resources(app.audio),
			location + " starts with real background music, a word and a selection effect while Pip stays silent")
		app.on_page_hidden()
		app.on_page_hidden()
		check(not app.audio.active and not app.audio.music.playing and not app.audio.voice.playing,
			location + " stays silent through repeated background notifications")
		app.on_page_visible()
		check(app.audio.active and app.audio.music.playing and app.audio.current_theme == app.model.theme_id,
			location + " resumes its current background music without a refresh")
		check(not app.audio.voice.playing and not app.audio.effect.playing
			and not PipAudio.has_pip_resources(app.audio),
			location + " cannot replay cancelled words, reports, effects or Pip calls")
		var request: int = app.audio._playback_requests.get(app.audio.music, 0)
		app.on_page_visible()
		check(app.audio._playback_requests.get(app.audio.music, 0) == request,
			location + " ignores duplicate foreground notifications without restarting the music")
		if location == "home":
			app._hide_collection()
	_enter_mode(app, "word_jelly")
	app.audio.halt()
	app.on_page_hidden()
	app.on_page_visible()
	check(not app.audio.active and not app.audio.music.playing,
		"A page that was silent before hiding does not acquire new playback on return")
	for guard in ["muted", "unavailable"]:
		app.audio.available = true
		app.audio.set_muted(false)
		app.audio.interact(app.model.theme_id)
		app.on_page_hidden()
		match guard:
			"muted": app.audio.set_muted(true)
			"unavailable": app.audio.available = false
		app.on_page_visible()
		check(not app.audio.active and not app.audio.music.playing,
			"Foreground recovery respects the " + guard + " playback guard")
		app.audio.available = true
		app.audio.set_muted(false)
	app.audio.set_muted(true)
	app.new_round(21, true, "", "word_jelly")


func _check_background_collection_close(app) -> void:
	app.new_round(43, true, "", "word_jelly")
	check(app._jelly_rewards.configure("background-close", 1, "spring", app.data.chests, true, 1),
		"The background-close fixture has one real saved treasure chest")
	app._show_jelly_rewards()
	check(app._jelly_rewards_shown and not app._jelly_rewards._paused, "Jelly Words treasure begins visible and ready")
	app._show_collection()
	app.on_page_hidden()
	app._hide_collection()
	check(app._jelly_rewards_shown and app._jelly_rewards._paused,
		"Closing Word library in the background cannot resume Jelly Words treasure animation or input")
	var button: Button = app._jelly_rewards._cards[0].button
	app._jelly_rewards.begin_hold(button)
	check(app._jelly_rewards._active == -1 and not app._jelly_rewards._holding,
		"A stale treasure press after the hidden close cannot start opening a chest")
	app.on_page_visible()
	check(not app._jelly_rewards._paused and not app._jelly_rewards.rewards.entries[0].opened,
		"Foreground return resumes the same unopened treasure without consuming it")
	app._jelly_rewards.collect_all_coins()
	app.new_round(43, true, "", "word_jelly")


func _enter_mode(app, id: String) -> void:
	PlayerFlow.enter_mode(app, id)
	check(app._mode_id == id and not app._mode_menu_open(),
		"The Home route enters " + id + " before exercising its gameplay controls")


func _run() -> void:
	directory = "user://ui-recovery-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(directory)
	var storage := BrowserStorage.new()
	storage.fail_read = true
	var app = await _app(storage)
	check(app._mode_id == "word_jelly" and app._save_error and _visible_retry(app) != null,
		"Initial progress failure exposes a visible retry on the Jelly Words board")
	for bounds in [Vector2i(480, 480), Vector2i(480, 960), Vector2i(960, 480)]:
		root.size = bounds
		await process_frame
		await process_frame
		var visible_retry := _visible_retry(app)
		check(visible_retry != null and Rect2(Vector2.ZERO, app.size).encloses(visible_retry.get_global_rect()), "Retry stays fully on screen at %s" % bounds)
		var reads: int = storage.reads
		var retry_rect: Rect2 = visible_retry.get_global_rect() if visible_retry != null else Rect2()
		var viewport_before: Rect2 = root.get_visible_rect()
		if visible_retry != null:
			await _tap_control(visible_retry)
		var overlapping: Array[String] = []
		if storage.reads != reads + 1:
			for control in app.find_children("*", "Control", true, false):
				if control.is_visible_in_tree() and control.mouse_filter != Control.MOUSE_FILTER_IGNORE and control.get_global_rect().has_point(retry_rect.get_center()):
					overlapping.append("%s %s z=%d focus=%d" % [control.name, control.get_global_rect(), control.z_index, control.focus_mode])
		check(storage.reads == reads + 1,
			"A real pointer click reaches Retry at %s: reads=%d -> %d rect=%s -> %s focus=%s viewport=%s -> %s hits=%s" % [
				bounds, reads, storage.reads, retry_rect,
				visible_retry.get_global_rect() if visible_retry != null else Rect2(), root.gui_get_focus_owner(),
				viewport_before, root.get_visible_rect(), overlapping])
	var word_jelly_mode: Button = app.find_child("Mode_word_jelly", true, false)
	check(not word_jelly_mode.disabled, "Unavailable progress does not disable Jelly Words")
	app._show_mode_menu()
	await process_frame
	await process_frame
	await _tap_control(word_jelly_mode)
	check(app._mode_id == "word_jelly" and app._word_jelly.is_visible_in_tree(),
		"Jelly Words remains available during a storage failure")
	app.choose_theme("ocean")
	check(app.model.theme_id == "ocean", "A progress read failure does not block choosing a practice theme")
	var active_round: String = app._round_id
	storage.fail_read = false
	var retry := _visible_retry(app)
	if retry != null:
		await _tap_control(retry)
	check(app._progress_ready and not app._save_error, "The visible retry reloads reward progress after storage recovers")
	check(app.theme_buttons.size() == 8 and app.theme_buttons.all(func(button: Button) -> bool: return is_instance_valid(button)),
		"Rebuilding recovered rewards replaces rather than duplicates the eight world choices")
	check(app._mode_id == "word_jelly" and app._round_id == active_round,
		"Retry preserves the active Jelly Words round")
	app.audio.halt()
	app.queue_free()
	await process_frame

	storage = BrowserStorage.new()
	app = await _app(storage)
	_check_audio_recovery(app)
	await _check_background_collection_close(app)
	_enter_mode(app, "word_jelly")
	var round_id: String = app._round_id
	check(app._jelly_rewards.configure(round_id, 1, "spring", app.data.chests, true, 1),
		"Settlement recovery fixture creates one unopened Jelly Words chest")
	var reward_id: String = str(app._jelly_rewards.rewards.entries[0].reward_id)
	var expected_coins: int = int(app.coin_wallet.chest_reward(reward_id).total)
	var coins_before: int = app.coin_wallet.balance
	app._round_result = {"score": 1, "cleared_pairs": 1, "chest_count": 1, "chest_tier": 1, "reason": "finish"}
	app._jelly_reward_saved = true
	app._active_jelly().game.phase = "finished"
	app._show_jelly_rewards()
	await process_frame
	check(app._jelly_rewards._back.is_visible_in_tree() and not app._jelly_rewards._back.disabled,
		"The unopened Jelly Words chest offers Play again with automatic settlement")
	app._jelly_rewards._back.pressed.emit()
	await process_frame
	check(app.coin_wallet.balance == coins_before + expected_coins,
		"Play again after Jelly Words saves the unopened chest's coins before leaving")
	check(app._mode_id == "word_jelly" and app._round_id != round_id and app._active_jelly().game.phase == "playing",
		"Successful reward preservation starts a fresh Jelly Words round")

	var fail_round: String = app._round_id
	check(app._jelly_rewards.configure(fail_round, 1, "spring", app.data.chests, true, 1),
		"Second recovery fixture creates one unopened Jelly Words chest")
	var fail_reward_id: String = str(app._jelly_rewards.rewards.entries[0].reward_id)
	var fail_expected_coins: int = int(app.coin_wallet.chest_reward(fail_reward_id).total)
	coins_before = app.coin_wallet.balance
	app._round_result = {"score": 1, "cleared_pairs": 1, "chest_count": 1, "chest_tier": 1, "reason": "finish"}
	app._jelly_reward_saved = true
	app._active_jelly().game.phase = "finished"
	app._show_jelly_rewards()
	await process_frame
	var wallet_path: String = app.coin_wallet._path
	app.coin_wallet._path = directory
	app.coin_wallet.error = "Simulated coin write failure"
	app._jelly_rewards._back.pressed.emit()
	await process_frame
	check(app._mode_id == "word_jelly" and app._round_id == fail_round and app._active_jelly().game.phase == "finished",
		"A failed automatic chest settlement keeps the completed Jelly Words round")
	check(app._jelly_rewards._save_failed and app.coin_wallet.balance == coins_before,
		"A failed coin save keeps the pending chest without inflating coin balance")
	check(app._jelly_rewards._retry.is_visible_in_tree() and app._jelly_rewards._retry.text == "Retry save",
		"A failed settlement exposes Retry save")
	app._show_mode_menu()
	check(not app._mode_menu_open(), "An unsaved completed round blocks returning Home")
	app.coin_wallet._path = wallet_path
	app.coin_wallet.error = ""
	app._jelly_rewards._retry.pressed.emit()
	await process_frame
	check(not app._jelly_rewards._save_failed and app.coin_wallet.balance == coins_before + fail_expected_coins
		and app._round_id == fail_round,
		"Retry saves the chest coins exactly once without restarting the completed round")
	app._jelly_rewards._retry.pressed.emit()
	check(app.coin_wallet.balance == coins_before + fail_expected_coins,
		"Stale save retries cannot duplicate credited coins")
	check(app._jelly_rewards._back.is_visible_in_tree() and not app._jelly_rewards._retry.is_visible_in_tree(),
		"Successful saving restores Play again as the normal result action")
	app._jelly_rewards._back.pressed.emit()
	await process_frame
	check(app._mode_id == "word_jelly" and app._round_id != fail_round and app._active_jelly().game.phase == "playing"
		and app.coin_wallet.balance == coins_before + fail_expected_coins,
		"Play again starts a fresh Jelly Words round after saving without crediting again")
	app.audio.halt()
	app.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory + "/" + filename)
	DirAccess.remove_absolute(directory)
	print("UI recovery: %d assertions, %d failures" % [checks, failures])
	quit(1 if failures else 0)
