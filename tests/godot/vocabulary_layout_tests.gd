extends SceneTree

const Fixture = preload("res://tests/godot/player_flow_fixture.gd")
const Style = preload("res://scripts/ui_style.gd")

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
	for frame in range(3):
		await process_frame


func check_word_card(button: Button, word: Dictionary, dimensions: Vector2i) -> void:
	var label: Label = button.get_meta("word_label")
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var display: String = str(word.get("display_text", word.text))
	check(label.text == display, "%s %s renders its complete vocabulary text" % [dimensions, word.id])
	check(label.get_visible_line_count() >= label.get_line_count() and label.get_line_count() > 0,
		"%s %s keeps all caption lines visible inside the card" % [dimensions, word.id])
	check(font_size * Style.ui_scale(label) >= 11.0,
		"%s %s stays legible (%d px)" % [dimensions, word.id, font_size])
	check(button.get_global_rect().grow(1.0).encloses(label.get_global_rect()),
		"%s %s keeps its label inside the card footprint" % [dimensions, word.id])
	if label.get_line_count() == 1:
		var measured: Vector2 = font.get_string_size(display, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		check(measured.x <= label.size.x + 1.0,
			"%s %s single-line caption fits within its label width: text=%s label=%s" % [dimensions, word.id, measured, label.size])


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(960, 720)
	var directory := "user://vocabulary-layout-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(directory)
	var app = load("res://scenes/main.tscn").instantiate()
	app.medal_progress = load("res://scripts/medal_progress.gd").new(directory + "/medals.cfg", directory + "/legacy.cfg")
	app._presentation.path = directory + "/presentation.cfg"
	Fixture.install(app, directory)
	root.add_child(app)
	await settle()
	app.audio.set_muted(true)
	app.set_reduced_motion(true)
	var all_words: Array = app.data.words
	var pictured_words: Array = all_words.filter(func(word: Dictionary) -> bool: return not str(word.get("image", "")).is_empty())
	check(all_words.size() >= 1550 and pictured_words.size() >= 1250 and pictured_words.size() < all_words.size(),
		"The expanded curriculum retains at least 1,250 pictured words plus contextual vocabulary")
	app._show_collection()
	await settle()
	check(app.collection_page.is_visible_in_tree(), "Word Library opens from the real application")
	var by_age: Dictionary = {}
	for age in range(3, 13):
		var tier: Array = all_words.filter(func(word: Dictionary) -> bool: return int(word.min_age) == age)
		tier.sort_custom(func(first: Dictionary, second: Dictionary) -> bool: return first.text.length() > second.text.length())
		by_age[age] = tier[0]
	for dimensions in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(480, 480), Vector2i(844, 390), Vector2i(768, 1024), Vector2i(1366, 768), Vector2i(1473, 1175)]:
		root.size = dimensions
		await settle()
		for age in range(3, 13):
			app._age_buttons[str(age)].pressed.emit()
			await settle()
			var representative: Dictionary = by_age[age]
			check(app._age_catalog.focus_word(representative.id),
				"%s age %d focuses its longest word %s" % [dimensions, age, representative.id])
			await settle()
			var button: Button = app._age_catalog._by_id.get(representative.id)
			check(button != null, "%s age %d renders button for %s" % [dimensions, age, representative.id])
			if button != null:
				check_word_card(button, representative, dimensions)
	# Verify all 1,550 words across every cohort fit cleanly at the default responsive size.
	root.size = Vector2i(390, 844)
	await settle()
	var checked_words: int = 0
	for age in range(3, 13):
		app._age_buttons[str(age)].pressed.emit()
		await settle()
		for button: Button in app._age_catalog.word_buttons:
			var word: Dictionary = button.get_meta("word")
			check_word_card(button, word, root.size)
			checked_words += 1
	check(checked_words == all_words.size(), "Every vocabulary word across all 10 ages is checked (%d/%d)" % [checked_words, all_words.size()])
	app.audio.halt()
	app.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory + "/" + filename)
	DirAccess.remove_absolute(directory)
	print("Expanded word layouts: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
