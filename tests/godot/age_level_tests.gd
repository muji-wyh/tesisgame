extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Model = preload("res://scripts/game_model.gd")
const Context = preload("res://scripts/learning_context.gd")
const LearningContent = preload("res://scripts/learning_content_resolver.gd")
var checks := 0
var failures := 0


func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + message)


func _initialize() -> void:
	var words: Array = JSON.parse_string(FileAccess.get_file_as_string("res://words.json"))
	var curriculum: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://curriculum.json"))
	check(words.size() == curriculum.total_words and words.size() >= 1550, "The expanded curriculum retains at least 1,550 words")
	check(Data.validate_words(words).is_empty(), "The complete age-graded catalogue validates")
	var bands: Array = Data.age_bands()
	check(bands.map(func(band: Dictionary): return band.id) == ["3", "4", "5", "6", "7", "8", "9", "10", "11", "12"],
		"The ten age choices span 3 through 12+")
	check(bands.map(func(band: Dictionary): return band.max_age) == range(3, 13)
		and bands.back().label == "12+", "Age limits are cumulative and the final stage displays 12+")
	check(Data.age_band("unknown").is_empty() and Data.word_age({}) == 3, "Unknown age IDs are rejected and missing runtime ages have a safe baseline")
	var reviewed_ids: Dictionary = {}
	for tier: Dictionary in curriculum.tiers:
		var cohort: Array = words.filter(func(word: Dictionary) -> bool: return int(word.min_age) == int(tier.age))
		check(cohort.size() == tier.count and cohort.map(func(word: Dictionary): return word.id) == tier.word_ids,
			"Age %s matches its reviewed curriculum cohort" % tier.id)
		check(cohort.any(func(word: Dictionary): return word.part_of_speech != "noun"), "Every cohort includes language beyond objects")
		for word: Dictionary in cohort:
			check(not reviewed_ids.has(word.id) and word.practice_modes.size() > 0, "Each word has one cohort and a practice route: " + word.id)
			reviewed_ids[word.id] = true
			if word.image.is_empty():
				check(word.practice_modes == ["phrase"] and not Data.supports_mode(word, "match")
					and not Data.supports_mode(word, "memory") and not Data.supports_mode(word, "pop"),
					"Contextual language cannot become an ambiguous picture target: " + word.id)
	check(reviewed_ids.size() == words.size(), "Every authored word belongs to exactly one reviewed cohort")
	for pair in [["bird", "parrot"], ["nut", "hazelnut"], ["boat", "sailboat"], ["beach", "sand"], ["foot", "toe"], ["galaxy", "universe"], ["kettle", "teapot"]]:
		check(Data.confusable_words(pair[0], pair[1]) and Data.confusable_words(pair[1], pair[0]),
			"Overlapping picture meanings stay out of the same lesson: " + str(pair))
	for band: Dictionary in bands:
		var exact: Dictionary = LearningContent.resolve_growth(Context.growth(int(band.id), "word_jelly"), words, false)
		var cross_age: Dictionary = LearningContent.resolve_growth(Context.growth(int(band.id), "word_jelly"), words, true)
		check(exact.ok and exact.words.size() > 0, "Age %s resolves eligible word_jelly words" % band.id)
		check(exact.words.all(func(word: Dictionary) -> bool: return int(word.min_age) == band.max_age),
			"Single-age resolution stays within age %s" % band.id)
		check(cross_age.ok and cross_age.words.size() >= exact.words.size(),
			"Cross-age resolution keeps all eligible age %s vocabulary available" % band.id)
		for seed_value in range(20):
			var model := Model.new()
			check(model.prepare_activity("word_jelly", band.id, seed_value), "Every age can prepare a word_jelly activity")
			check(model.age_band_id == band.id and model.cards.is_empty() and model.lesson_words.is_empty() and model.hints_used == 0,
				"word_jelly activity preparation preserves age band without hidden card boards")
			check(model.learning_context == Context.growth(int(band.id), "word_jelly"),
				"Prepared activity freezes its Growth learning context for age " + band.id)
		var seeded := Model.new()
		var replay := Model.new()
		check(seeded.prepare_activity("word_jelly", band.id, 17) and replay.prepare_activity("word_jelly", band.id, 17)
			and seeded.theme_id == replay.theme_id and seeded.age_band_id == band.id,
			"The same seed and age reproduce the same activity theme and age band")
	var model := Model.new()
	check(model.prepare_activity("word_jelly", "3", 17), "The first learning level starts")
	var original_theme: String = model.theme_id
	var original_context: Dictionary = model.learning_context
	check(not model.prepare_activity("word_jelly", "unknown", 18) and model.age_band_id == "3" and model.learning_context == original_context,
		"An invalid age cannot destroy the active round")
	check(not model.prepare_activity("memory", "3", 18) and model.age_band_id == "3" and model.learning_context == original_context,
		"A retired mode cannot replace the active round")
	check(not model.prepare_activity("memory", "3", 18), "Retired Memory mode is rejected by prepare_activity")
	check(model.prepare_activity("word_jelly", "3", 18, true) and model.theme_id == original_theme,
		"Repeating an activity retains its theme at the same earned level")
	check(model.prepare_activity("word_jelly", "4", 18, true) and model.age_band_id == "4",
		"A new earned level updates the prepared learning age")
	for value in ["3", "", null, 2, 13, 3.5, true, [], {}]:
		var invalid: Array = words.slice(0, 5).duplicate(true)
		invalid[0].min_age = value
		check(not Data.validate_words(invalid).is_empty(), "Malformed or out-of-range curriculum ages are rejected")
	var missing_age: Array = words.slice(0, 5).duplicate(true)
	missing_age[0].erase("min_age")
	check(not Data.validate_words(missing_age).is_empty(), "Missing curriculum metadata is rejected")
	var bounded: Array = words.slice(0, 5).duplicate(true)
	bounded[0].text = "abcdefghijklmnopqrstuvwx"
	check(Data.validate_words(bounded).is_empty(), "The curriculum supports the documented 24-letter word bound")
	bounded[0].text += "y"
	check(not Data.validate_words(bounded).is_empty(), "Vocabulary length remains bounded")
	for metadata in [{"part_of_speech": "unknown"}, {"topic": "missing-topic"}, {"confusable": "happy"}, {"confusable": [false]}, {"practice_modes": []}, {"practice_modes": ["unknown"]}, {"image": "", "practice_modes": ["match"]}]:
		var malformed: Array = words.slice(0, 5).duplicate(true)
		malformed[0].merge(metadata, true)
		check(not Data.validate_words(malformed).is_empty(), "Invalid learning and contextual-practice metadata is rejected")
	var first: Dictionary = {"id": "happy", "text": "happy", "art_key": "mulberry/happy.svg", "confusable": ["glad"]}
	var second: Dictionary = {"id": "glad", "text": "glad", "art_key": "mulberry/glad.svg"}
	check(Data.word_pair_conflicts(first, second) and Data.word_pair_conflicts(second, first), "Reviewed similar meanings cannot share a board in either order")
	first.erase("confusable")
	second.art_key = first.art_key
	check(Data.word_pair_conflicts(first, second), "Shared artwork cannot create two correct picture answers")
	second.art_key = "mulberry/glad.svg"
	check(not Data.word_pair_conflicts(first, second), "Distinct artwork remains eligible without an authored conflict")
	check(not Data.word_pair_conflicts(first, {"id": "blue", "text": "blue"})
		and not Data.word_pair_conflicts(second, {"id": "blue", "text": "blue"}),
		"Unrelated language categories can share a complete lesson")
	print("Age levels: ", checks, " checks, ", failures, " failures")
	quit(1 if failures else 0)
