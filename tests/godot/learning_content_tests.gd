extends SceneTree

const Context = preload("res://scripts/learning_context.gd")
const Resolver = preload("res://scripts/learning_content_resolver.gd")
const Model = preload("res://scripts/game_model.gd")

var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	_context_cases()
	_growth_cases()
	print("Learning content: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + message)


func _context_cases() -> void:
	var selected: Dictionary = Context.growth(6, "word_jelly")
	var frozen: Dictionary = Context.freeze(selected)
	selected.module_id = "7"
	check(frozen.module_id == "6" and frozen.is_read_only(), "A round keeps its frozen Growth age when Home changes")
	check(not Context.same_round(frozen, selected), "Changing age cannot resume the same-mode round")
	selected = frozen.duplicate()
	selected.mode = "word_jelly"
	check(Context.identity(frozen, false) == Context.identity(selected, false), "Preferences can ignore exercise mode")
	check(Context.freeze(Context.growth(2, "word_jelly")).is_empty(), "Unknown Growth ages are rejected")
	check(Context.freeze({"track": "professional", "course_id": "retail", "module_id": "module01",
		"curriculum_revision": "v1", "mode": "word_jelly"}).is_empty(), "Retired professional contexts are rejected")
	for retired_mode: String in ["match", "memory", "pop", "phrase", "jelly"]:
		check(Context.freeze(Context.growth(3, retired_mode)).is_empty(), "Retired mode is rejected: " + retired_mode)
	check(Context.validate(Context.growth(12, "word_jelly")).is_empty(), "Growth's active ages and mode remain valid")


func _growth_cases() -> void:
	var words: Array = [
		{"id": "cat", "text": "cat", "min_age": 3, "part_of_speech": "noun", "image": "cat.svg", "audio": "cat.wav"},
		{"id": "on", "text": "on", "min_age": 3, "image": "", "audio": "on.wav", "practice_modes": ["phrase"]},
		{"id": "school", "text": "school", "min_age": 4, "image": "school.svg", "audio": "school.wav"}
	]
	var original: Array = words.duplicate(true)
	var result: Dictionary = Resolver.resolve_growth(Context.growth(3, "word_jelly"), words)
	check(result.ok and result.words.size() == 1 and result.words[0].id == "cat", "Jelly accepts the reviewed Growth sense")
	check(result.ok and result.words[0].morphology_status == "reviewed" and result.words[0].morphology.kind == "atomic",
		"Growth supplies one reviewed cat root for picture matching")
	var image_free: Dictionary = words[0].duplicate(true)
	image_free.image = ""
	check(Resolver.resolve_growth(Context.growth(3, "word_jelly"), [image_free]).ok,
		"Reviewed image-free words reach Jelly Words without invented pictures")
	var altered: Dictionary = words[0].duplicate(true)
	altered.text = "cats"
	check(not Resolver.resolve_growth(Context.growth(3, "word_jelly"), [altered]).ok,
		"An unchanged ID with changed spelling cannot use a stale Growth analysis")
	var pending: Dictionary = words[0].duplicate(true)
	pending.id = "fixture.pending-growth"
	check(not Resolver.resolve_growth(Context.growth(3, "word_jelly"), [pending]).ok,
		"Growth words awaiting an authored analysis cannot enter Word Jelly")
	for retired_mode: String in ["match", "memory", "pop", "phrase", "jelly"]:
		check(not Resolver.resolve_growth(Context.growth(3, retired_mode), words).ok, "Retired mode cannot resolve: " + retired_mode)
	check(words == original, "Content resolution does not mutate the legacy vocabulary")
	var model := Model.new()
	check(model.prepare_activity("word_jelly", "3", 42), "Independent Jelly presentation can start without constructing a Memory board")
	check(model.cards.is_empty() and model.lesson_words.is_empty() and not model.chest_earned, "Non-pair activity cannot inherit phantom board cards or chest ownership")
	check(not model.prepare_activity("phrase", "3", 42), "Retired modes cannot prepare an activity")
