extends SceneTree

const Data = preload("res://scripts/game_data.gd")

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


func _run() -> void:
	await _test_header_affordances()
	print("Playful affordances: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _test_header_affordances() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(960, 720)
	var directory := "user://header-affordances-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(directory)
	var app = load("res://scenes/main.tscn").instantiate()
	app.medal_progress = load("res://scripts/medal_progress.gd").new(directory + "/medals.cfg", directory + "/legacy.cfg")
	preload("res://tests/godot/player_flow_fixture.gd").install(app, directory)
	root.add_child(app)
	await settle()
	app.audio.set_muted(true)
	preload("res://tests/godot/player_flow_fixture.gd").enter_mode(app, "word_jelly")
	await settle()
	var original_round: String = app._round_id
	for theme_id in Data.THEMES:
		# Exercise the shared header action style directly; learning paths own the active palette.
		app._active_palette = Data.theme(theme_id)
		var button: Button = app._mode_heading_button
		button.disabled = false
		app._style_header_action(button, Data.theme(theme_id).accent)
		check(button.get_theme_stylebox("normal").bg_color == Data.theme(theme_id).accent.lightened(0.94)
			and button.get_theme_color("font_color") == app.Style.INK,
			"Available header action shares the quiet surface with a readable dark icon")
		button.disabled = true
		app._style_header_action(button, Data.theme(theme_id).accent)
		check(button.get_theme_stylebox("disabled").bg_color != Data.theme(theme_id).accent
			and button.get_theme_color("font_disabled_color") != Color.WHITE,
			"Unavailable header action remains clearly disabled")
		button.disabled = false
	for dimensions in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(844, 390), Vector2i(768, 1024)]:
		root.size = dimensions
		await settle()
		for button in [app._mode_heading_button, app.collection_button, app._word_jelly.finish_button]:
			check(app.get_global_rect().grow(1).encloses(button.get_global_rect())
				and button.size.x * app.Style.ui_scale(app) >= 43.5
				and button.size.y * app.Style.ui_scale(app) >= 43.5,
				"Prominence keeps all header targets usable on narrow screens: %s %s" % [dimensions, button.name])
	check(app._round_id == original_round, "Styling never changes the active round")
	app.set_reduced_motion(false)
	await settle()
	var view = app._word_jelly
	check(view.is_visible_in_tree() and not view.reduced_motion,
		"Jelly Words honors motion preference after header checks")
	app._show_collection()
	await settle()
	check(app.collection_page.visible and view.game.paused,
		"Opening Word library pauses Jelly Words cleanly")
	app._hide_collection()
	await settle()
	check(not app.collection_page.visible and not view.game.paused,
		"Closing Word library resumes Jelly Words cleanly")
	app.audio.halt()
	app.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory + "/" + filename)
	DirAccess.remove_absolute(directory)
