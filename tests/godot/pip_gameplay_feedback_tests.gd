extends SceneTree

const PipAudio = preload("res://tests/godot/pip_audio_fixture.gd")
const PlayerFixture = preload("res://tests/godot/player_flow_fixture.gd")

var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func _run() -> void:
	await _check_pair_audio()
	var directory := "user://pip-gameplay-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(directory)
	var app = load("res://scenes/main.tscn").instantiate()
	app.medal_progress = load("res://scripts/medal_progress.gd").new(directory + "/medals.cfg", directory + "/legacy.cfg")
	PlayerFixture.install(app, directory)
	app._presentation.path = directory + "/presentation.cfg"
	root.size = Vector2i(480, 900)
	root.add_child(app)
	await process_frame
	await process_frame
	app.set_reduced_motion(false)
	app.audio.set_muted(false)
	PlayerFixture.enter_mode(app, "word_jelly")
	app._word_jelly.set_process(false)
	_check_word_jelly_reactions(app)
	_check_preferences(app)
	_check_lifecycle(app)
	app.audio.halt()
	# Give the audio mixer time to release stopped playback before exiting.
	await create_timer(0.1).timeout
	app.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory + "/" + filename)
	DirAccess.remove_absolute(directory)
	print("Pip gameplay feedback: %d assertions, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _start(app, mode: String) -> void:
	check(app.new_round(84, true, "", mode), "The " + mode + " fixture starts a fresh playable round")
	app._word_jelly.set_process(false)


func _pip_audio_loaded(app) -> bool:
	return PipAudio.has_pip_resources(app.audio)


func _expect_reaction(app, correct: bool, context: String) -> void:
	check(app.duck._gameplay_reaction == ("happy" if correct else "sad"), context + " gives Pip the matching emotion")
	check(not _pip_audio_loaded(app), context + " keeps Pip silent without loading companion recordings")
	check(app.duck.visible and app.duck.size.x > 0.0, context + " keeps Pip visible in the game header")


func _check_word_jelly_reactions(app) -> void:
	for correct in [true, false]:
		_start(app, "word_jelly")
		app.audio.interact(app.model.theme_id, false)
		app._react_to_gameplay(correct)
		app.audio.play_pair_feedback(correct)
		var context: String = "A correct Jelly Words reaction" if correct else "A wrong Jelly Words reaction"
		_expect_reaction(app, correct, context)
		check(not app.audio.voice.playing,
			context + " uses the outcome effect without overlapping word pronunciation")
		var expected_path: String = app.audio.PAIR_FEEDBACK_PATHS[correct]
		check(app.audio.pair_feedback.playing and app.audio.pair_feedback.stream == load(expected_path),
			context + " uses the supplied answer effect")
		app._update_duck()
		check(app.duck._gameplay_reaction == ("happy" if correct else "sad"),
			context + " survives the regular header refresh")
		app.duck._process(app.duck._gameplay_duration() + 0.05)
		check(app.duck._gameplay_reaction.is_empty(), context + " settles cleanly after its duration")


func _check_preferences(app) -> void:
	_start(app, "word_jelly")
	app.set_reduced_motion(true)
	app.audio.set_muted(true)
	app._react_to_gameplay(true)
	app.audio.play_pair_feedback(true)
	var mascot = app.duck
	check(mascot._gameplay_reaction == "happy" and mascot.scale == Vector2.ONE
		and is_zero_approx(mascot.rotation),
		"Muted reduced-motion gameplay still shows the successful emotion without moving the input target")
	check(not _pip_audio_loaded(app) and not app.audio.voice.playing and not app.audio.effect.playing and not app.audio.pair_feedback.playing,
		"Muted gameplay keeps Pip silent and suppresses ordinary effects")
	app.audio.set_muted(false)
	check(not _pip_audio_loaded(app), "Unmuting gameplay does not load companion recordings")
	app.set_reduced_motion(false)


func _check_lifecycle(app) -> void:
	for transition in ["home", "collection", "hidden", "new_round"]:
		_start(app, "word_jelly")
		app.audio.interact(app.model.theme_id, false)
		app._react_to_gameplay(true)
		app.audio.play_pair_feedback(true)
		var round_before: String = app._round_id
		var score_before: int = app._word_jelly.game.score()
		check(not _pip_audio_loaded(app) and app.duck._gameplay_reaction == "happy"
			and app.audio.pair_feedback.playing,
			transition + " begins during a celebrating reaction with its answer effect and a silent Pip")
		match transition:
			"home": app._show_mode_menu()
			"collection": app._show_collection()
			"hidden": app.on_page_hidden()
			"new_round": app.new_round(85, true, "", "word_jelly")
		check(not _pip_audio_loaded(app) and app.duck._gameplay_reaction.is_empty(),
			transition + " clears Pip's gameplay emotion while Pip remains silent")
		if transition in ["hidden", "new_round", "home", "collection"]:
			check(not app.audio.pair_feedback.playing, transition + " stops the answer effect")
		if transition in ["home", "collection", "hidden"]:
			check(app._round_id == round_before and app._word_jelly.game.score() == score_before,
				transition + " retains earned progress while the round is paused")
		if transition == "home":
			app._hide_mode_menu()
		elif transition == "collection":
			app._hide_collection()
		elif transition == "hidden":
			app.on_page_visible()
		check(not _pip_audio_loaded(app),
			transition + " does not replay old companion feedback on return")


func _check_pair_audio() -> void:
	var audio = load("res://scripts/game_audio.gd").new()
	root.add_child(audio)
	var players: Array[Node] = audio.get_children()
	for correct in [true, false]:
		var path: String = audio.PAIR_FEEDBACK_PATHS[correct]
		var clip: AudioStreamWAV = load(path)
		check(clip != null and clip.mix_rate == 44100 and clip.format == AudioStreamWAV.FORMAT_16_BITS
			and clip.loop_mode == AudioStreamWAV.LOOP_DISABLED and clip.get_length() > 0.7 and clip.get_length() < 1.0,
			"Each supplied answer effect retains a complete, nonlooping recording")
		audio.interact("spring", false)
		audio.play_pair_feedback(correct)
		check(audio.pair_feedback.playing and audio.pair_feedback.stream == clip
			and is_equal_approx(audio.pair_feedback.pitch_scale, 1.0)
			and is_equal_approx(db_to_linear(audio.pair_feedback.volume_db), audio.PAIR_FEEDBACK_GAIN),
			"Pair feedback plays its supplied clip at the authored pitch and bounded gain")
		check(not audio.voice.playing and not PipAudio.has_pip_resources(audio) and audio.get_children() == players,
			"Pair feedback adds no spoken prompt, quack or dynamically allocated player")
		audio.halt(true)
		check(audio.pair_feedback.playing, "Preserved halt keeps the current answer effect")
		audio.halt()
		check(not audio.pair_feedback.playing and audio.pair_feedback.stream == null,
			"Ordinary lifecycle cleanup stops and releases the answer effect")
	for blocked in ["inactive", "muted", "unavailable"]:
		audio.active = blocked != "inactive"
		audio.muted = blocked == "muted"
		audio.available = blocked != "unavailable"
		audio.play_pair_feedback(false)
		check(not audio.pair_feedback.playing, "An " + blocked + " answer effect stays silent")
	audio.queue_free()
	await process_frame
