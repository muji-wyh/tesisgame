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


func observe_idle(app, seconds: float) -> bool:
	var offered := false
	for step in range(ceili(seconds / 0.1)):
		app._update_duck()
		app.duck._process(0.1)
		offered = offered or not app.duck._idle_action.is_empty()
		if offered:
			return true
	return offered


func touch(app, index: int, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = Vector2.ZERO
	root.push_input(event, true)


func play_looping_voice(app) -> void:
	var silence := AudioStreamWAV.new()
	silence.format = AudioStreamWAV.FORMAT_16_BITS
	silence.mix_rate = 22050
	silence.loop_mode = AudioStreamWAV.LOOP_FORWARD
	silence.loop_end = 2205
	var samples := PackedByteArray()
	samples.resize(4410)
	samples.fill(0)
	silence.data = samples
	app.audio.voice.stream = silence
	app.audio.voice.play()


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(960, 720)
	var directory := "user://pip-engagement-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(directory)
	var app = load("res://scenes/main.tscn").instantiate()
	app.medal_progress = load("res://scripts/medal_progress.gd").new(directory + "/medals.cfg", directory + "/legacy.cfg")
	preload("res://tests/godot/player_flow_fixture.gd").install(app, directory)
	root.add_child(app)
	await settle()
	preload("res://tests/godot/player_flow_fixture.gd").enter_mode(app, "word_jelly")
	await settle()
	app._word_jelly.set_process(false)
	app.audio.set_muted(true)
	app.set_reduced_motion(false)
	app.duck.settle()
	app._update_duck()
	check(not app.duck._proactive_allowed, "Active Jelly Words play suppresses unsolicited Pip invitations")
	# Simulate a quiet waiting phase to verify Pip's autonomous invitation and input gates.
	app._word_jelly.game.phase = "waiting"
	app._update_duck()
	check(app.duck._proactive_allowed, "Quiet waiting play explicitly enables Pip's quiet invitations")
	var original: Array = [app._word_jelly.game._words.duplicate(true), app._word_jelly.game.score(),
		app._word_jelly.game.cells.size(), app._status_announcement, app.growth.snapshot()]
	check(not observe_idle(app, 5.5) and observe_idle(app, 3.6)
		and app.duck._idle_action in app.duck.age_actions(), "Pip offers its age-specific motion within six to nine quiet seconds")
	check([app._word_jelly.game._words, app._word_jelly.game.score(), app._word_jelly.game.cells.size(),
		app._status_announcement, app.growth.snapshot()] == original and not app.audio.voice.playing,
		"Invitations never change the game, choices, status or audio")
	app.duck._idle_action = "wave"
	app.duck._idle_left = 1.0
	var key := InputEventKey.new()
	key.keycode = KEY_A
	key.pressed = true
	root.push_input(key, true)
	check(app.duck._idle_action.is_empty() and not observe_idle(app, 5.5),
		"Meaningful keyboard activity preempts an invitation and gives a fresh quiet interval")
	touch(app, 0, true)
	touch(app, 1, true)
	touch(app, 0, false)
	check(not observe_idle(app, 20), "A second held finger keeps Pip quiet after the first finger lifts")
	touch(app, 1, false)
	check(not observe_idle(app, 5.5) and observe_idle(app, 4), "Releasing the final pointer starts a new invitation interval")
	for phase in ["playing", "finished"]:
		app._word_jelly.game.phase = phase
		check(not observe_idle(app, 20), "Pip does not interrupt Jelly Words " + phase + " with an unsolicited invitation")
	app._word_jelly.game.phase = "waiting"
	app._update_duck()
	_test_audio_gates(app)
	app._duck_trick_index = 3
	app._play_duck()
	check(not app._mode_menu_open() and app.duck._growth_action_manual and app._duck_trick_index == 4,
		"Header Pip plays the next gesture while keeping the current game open")
	var manual_action: String = app.duck._idle_action
	check(manual_action in app.duck.age_actions(), "Header Pip performs an age-specific action")
	app._play_duck()
	check(app.duck._idle_action == manual_action and app._duck_trick_index == 4,
		"A repeated companion activation preserves the current action and next trick index")
	app.duck._process(3.3)
	app._play_duck()
	check(app.duck._idle_action in app.duck.age_actions() and app.duck._idle_action != manual_action and app._duck_trick_index == 5,
		"Completing a signature motion releases the other age-specific interaction")
	app.duck._process(3.3)
	app._play_duck()
	check(app.duck._idle_action == manual_action and app._duck_trick_index == 6,
		"Completed interactions cycle through the two current-age actions")
	app.duck.settle()
	app._show_collection()
	await settle()
	app.duck.settle()
	check(not app.duck.is_visible_in_tree() and not observe_idle(app, 20),
		"The word catalog keeps the covered gameplay companion hidden and quiet")
	app.on_page_hidden()
	check(not observe_idle(app, 20), "Page lifecycle keeps the separate idle pause effective")
	app.on_page_visible()
	check(not app.duck.is_visible_in_tree() and not observe_idle(app, 20),
		"Returning to the catalog cannot revive its covered companion")
	app._hide_collection()
	app._word_jelly.game.phase = "waiting"
	check(not observe_idle(app, 5.5) and observe_idle(app, 4),
		"Returning to gameplay restarts a full quiet interval before Pip waves")
	app.set_reduced_motion(true)
	check(not observe_idle(app, 20), "Reduced motion suppresses unsolicited visual movement")
	await _test_consumed_touches(app)
	_test_contextual_attention(app)
	app.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory + "/" + filename)
	DirAccess.remove_absolute(directory)
	print("Pip engagement UI: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _test_audio_gates(app) -> void:
	app.duck._idle_action = "dance-wave"
	app.duck._idle_left = 2.0
	play_looping_voice(app)
	app._update_duck()
	check(app.audio.voice.playing and app.duck._idle_action.is_empty() and not observe_idle(app, 12),
		"Word playback interrupts a dance and blocks invitations independently of the speaking pose")
	app.audio.stop_voice()
	check(not observe_idle(app, 5.5) and observe_idle(app, 4),
		"Finished word playback restarts the quiet interval")
	app.audio.halt()
	check(app.duck.is_visible_in_tree() and app.duck.tooltip_text.is_empty()
		and str(app.duck.get("accessibility_name")).ends_with(". Press for a new move."),
		"Pip keeps its accessible gesture available after audio stops")
	app._update_duck()


func viewport_touch(index: int, point: Vector2, pressed: bool, canceled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	event.canceled = canceled
	root.push_input(event, true)


func _test_consumed_touches(app) -> void:
	app._hide_collection()
	preload("res://tests/godot/player_flow_fixture.gd").enter_mode(app, "word_jelly")
	app._word_jelly.set_process(false)
	app._word_jelly.game.phase = "waiting"
	app.set_reduced_motion(false)
	await settle()
	for cancel_first in [false, true]:
		var board_point: Vector2 = app._word_jelly.get_global_rect().get_center()
		var home_point: Vector2 = app._mode_heading_button.get_global_rect().get_center()
		viewport_touch(0, board_point, true)
		viewport_touch(1, home_point, true)
		viewport_touch(0, board_point, false, cancel_first)
		check(not observe_idle(app, 18), "A second active touch keeps Pip quiet after the first touch lifts")
		viewport_touch(1, home_point, false, true)
		await settle()
		check(app._proactive_touches.is_empty() and not app._pointer_focus_active,
			"Consumed touch releases/cancels clear every tracked pointer through real viewport dispatch")
		check(not observe_idle(app, 5.5) and observe_idle(app, 4),
			"Pip resumes only after a fresh quiet interval once all touches clear")


func _test_contextual_attention(app) -> void:
	app.audio.set_muted(true)
	app.set_reduced_motion(false)
	check(app.new_round(84, true, "", "word_jelly"), "A fresh Jelly Words round starts for contextual expressions")
	app._word_jelly.set_process(false)
	var saved_rewards: Dictionary = app.medal_progress.counts.duplicate(true)
	app.duck.settle()
	app.duck.set_attention("thinking")
	check(app.duck._attention == "thinking" and app.duck._gameplay_reaction.is_empty(),
		"Contextual attention sets a thoughtful, unjudged expression")
	check(app.duck.expression_name() == "thinking", "Thoughtful context reports thinking expression")
	app._show_mode_menu()
	check(app.duck._attention.is_empty(), "The game menu clears the covered board's expression")
	app._hide_mode_menu()
	app.duck.set_attention("thinking")
	app._show_collection()
	app._update_duck()
	check(not app.duck.is_visible_in_tree() and app.duck._attention.is_empty(), "The word catalog hides and clears the covered companion")
	app._hide_collection()
	app.duck.set_attention("thinking")
	app.on_page_hidden()
	app._update_duck()
	check(app.duck._attention.is_empty(), "A hidden page clears Pip's context")
	app.on_page_visible()
	app._update_duck()
	check(app.duck._attention.is_empty(), "Gameplay refresh clears stale contextual attention")
	check(app.medal_progress.counts == saved_rewards,
		"Stopping contextual expressions leaves no stale state or extra rewards")
