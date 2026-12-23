extends SceneTree

const PlayerFlow = preload("res://tests/godot/player_flow_fixture.gd")
const PipAudio = preload("res://tests/godot/pip_audio_fixture.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _enter_mode(app, id: String) -> void:
	PlayerFlow.enter_mode(app, id)
	check(app._mode_id == id and not app._mode_menu_open(),
		"The Home route enters " + id + " before exercising its gameplay controls")


func _run() -> void:
	var directory := "user://ui-audio-flow-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(directory)
	var app = load("res://scenes/main.tscn").instantiate()
	app.medal_progress = load("res://scripts/medal_progress.gd").new(directory + "/medals.cfg", directory + "/legacy.cfg")
	PlayerFlow.install(app, directory)
	root.add_child(app)
	await process_frame
	await process_frame
	app.set_reduced_motion(true)
	_enter_mode(app, "word_jelly")
	_check_theme_audio(app)
	_check_jelly_prompt_and_feedback_audio(app)
	_enter_mode(app, "word_jelly")
	await process_frame
	await process_frame
	var view = app._word_jelly
	view.set_process(false)
	var catalog_word: Dictionary = app.data.words.filter(func(word: Dictionary) -> bool: return word.id == "cat")[0]
	view.word_requested.emit(catalog_word)
	check(app.audio.voice.playing and app.audio.voice.stream == load("res://" + str(catalog_word.audio)),
		"Jelly Words pronounces a requested word on its voice channel")
	app._show_collection()
	check(not app.audio.voice.playing, "Opening Word library stops any active speech")
	app._hear_catalog_word(catalog_word)
	check(app.audio.voice.playing and app.audio.voice.stream == load("res://" + str(catalog_word.audio)),
		"A growth catalog word plays its own pronunciation")
	app._hide_collection()
	check(not app.audio.voice.playing, "Leaving the catalog stops the hidden word's pronunciation")
	view.word_requested.emit(catalog_word)
	check(app.audio.voice.playing, "Word pronunciation resumes after returning to Jelly Words")
	app._show_mode_menu()
	check(not app.audio.voice.playing, "Returning Home stops any active pronunciation")
	app.audio.halt()
	app.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory + "/" + filename)
	DirAccess.remove_absolute(directory)
	print("UI audio flow: %d assertions, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _check_jelly_prompt_and_feedback_audio(app) -> void:
	app.new_round(73, true, "", "word_jelly")
	var view = app._word_jelly
	view.set_process(false)
	app.audio.set_muted(false)
	app.audio.interact(app.model.theme_id)
	app.audio.stop_voice()
	app.audio.stop_pair_feedback()
	var word: Dictionary = app.data.words.filter(func(entry: Dictionary) -> bool: return entry.id == "cat")[0]
	view.word_merged.emit(word)
	check(app.audio.voice.playing and app.audio.voice.stream == load("res://" + str(word.audio)),
		"A Jelly Words merge speaks its completed word immediately")
	view.audio_requested.emit("wrong")
	check(app.audio.pair_feedback.playing
		and app.audio.pair_feedback.stream == load(app.audio.PAIR_FEEDBACK_PATHS[false]),
		"A wrong Jelly Words drop plays the negative pair-feedback cue")
	view.audio_requested.emit("pick")
	check(not app.audio.pair_feedback.playing,
		"Picking up the next jelly stops the prior wrong-drop cue")
	view.audio_requested.emit("powerup_success")
	check(app.audio.pair_feedback.playing
		and app.audio.pair_feedback.stream == load(app.audio.PAIR_FEEDBACK_PATHS[true]),
		"A successful powerup plays the positive pair-feedback cue")
	app.on_page_hidden()
	check(not app.audio.pair_feedback.playing and app.audio.pair_feedback.stream == null
		and not app.audio.voice.playing,
		"Background pause clears active feedback and voice playback")
	view.word_merged.emit(word)
	view.audio_requested.emit("wrong")
	check(not app.audio.voice.playing and not app.audio.pair_feedback.playing,
		"Background pause rejects Jelly Words audio callbacks")
	app.on_page_visible()
	check(not app.audio.pair_feedback.playing and not app.audio.voice.playing,
		"Foreground resume does not replay cancelled cues or words")
	app.audio.set_muted(true)
	view.word_merged.emit(word)
	view.audio_requested.emit("wrong")
	check(not app.audio.voice.playing and not app.audio.pair_feedback.playing,
		"Muting suppresses Jelly Words pronunciation and feedback cues")
	app.audio.set_muted(false)
	app.audio.interact(app.model.theme_id)
	check(not app.audio.pair_feedback.playing and not app.audio.voice.playing,
		"Unmuting does not replay muted Jelly Words audio")


func _check_theme_audio(app) -> void:
	app.audio.set_muted(false)
	for theme: String in ["spring", "summer", "autumn", "winter", "ocean", "space", "jungle", "candy"]:
		app.choose_theme(theme)
		check(app.model.theme_id == theme and app.audio.music.playing
			and app.audio.music.stream.data == load("res://assets/audio/bgm/" + theme + ".wav").data,
			"Choosing " + theme + " retains the world's background music")
		check(not app.audio.voice.playing and not PipAudio.has_pip_resources(app.audio),
			"Choosing " + theme + " does not load or play Pip's welcome narration")
