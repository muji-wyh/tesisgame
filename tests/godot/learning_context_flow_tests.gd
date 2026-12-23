extends SceneTree

const Fixture = preload("res://tests/godot/player_flow_fixture.gd")
const Progress = preload("res://scripts/medal_progress.gd")
const Context = preload("res://scripts/learning_context.gd")

var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + message)


func settle() -> void:
	for frame in range(4):
		await process_frame


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(390, 844)
	var directory: String = "user://learning-context-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	check(DirAccess.make_dir_recursive_absolute(directory) == OK, "The flow fixture owns separate saves")
	var app = load("res://scenes/main.tscn").instantiate()
	Fixture.install(app, directory)
	app.medal_progress = Progress.new(directory + "/medals.cfg", directory + "/legacy.cfg")
	app._presentation.path = directory + "/presentation.cfg"
	app._presentation.muted = true
	app._presentation.save_preferences()
	root.add_child(app)
	await settle()
	check(app._round_context == Context.growth(3, "word_jelly"), "Startup freezes the real Growth learning context")
	var all_words: Array = app.data.words.duplicate(true)
	var cat: Dictionary = {}
	for word in all_words:
		if word.id == "cat":
			cat = word
			break
	app.data.words = [cat]
	check(app.new_round(42, false, "", "word_jelly"), "A one-term word_jelly round does not require a Memory lesson")
	check(app.model.cards.is_empty(), "No hidden board cards are built for word_jelly")
	check(app._round_context == Context.growth(3, "word_jelly"), "The word_jelly round freezes its own mode")
	var round_id: String = app._round_id
	check(not Context.validate(Context.growth(3, "memory")).is_empty(), "Retired Memory context is rejected by LearningContext validation")
	app.data.words = []
	check(not app.new_round(42, false, "", "word_jelly"), "Empty content is rejected before replacing the current round")
	check(app._round_id == round_id and app._mode_id == "word_jelly", "A failed eligibility preflight retains the active round identity")
	app.data.words = all_words
	check(app.new_round(43, false, "", "word_jelly"), "Jelly Words resolves again when curriculum words are present")
	check(app._round_context == Context.growth(3, "word_jelly") and app._round_id != round_id, "The fresh word_jelly round freezes its own context and round ID")
	app.audio.halt()
	app.queue_free()
	await settle()
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(filename))
	DirAccess.remove_absolute(directory)
	print("Learning context flow: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
