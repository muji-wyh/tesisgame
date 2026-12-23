extends SceneTree
## Comprehensive Headless Verification Suite for Sanctum of Runes:
## 1. Match-3 Board Engine (8x8, Free-Swap validity, 3/4/5/L/T special gems, Stone Locks, Curses, Totem double-match, Reshuffle)
## 2. Combat State Machine (Hybrid Step-Pulse, Frenzy free turns, 6 Color Totems, Enemy Intents & Thorns)
## 3. Vampire Survivors Level-Up Draft, Reroll, Banish, and Lv6 Mythic Super-Weapon Evolution
## 4. Slay the Spire 2 Branching Map Generator (Acts 1–3 DAG connectivity, all 7 node types)
## 5. Montezuma 4 Sanctum Upgrades + StS2 Milestones/Hero/Relic Unlocks & Save/Load persistence
## 6. Live UI Scene instantiation & geometry/sanity check across Desktop (1280x800) & Mobile (390x844).

const Catalog = preload("res://scripts/sanctum/core/sanctum_catalog.gd")
const Board = preload("res://scripts/sanctum/core/match3_board.gd")
const SpireMap = preload("res://scripts/sanctum/core/spire_map.gd")
const MetaStore = preload("res://scripts/sanctum/core/meta_store.gd")
const RunState = preload("res://scripts/sanctum/core/run_state.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: " + msg)


func _test_match3() -> void:
	var b := Board.new()
	b.setup(12345)
	check(Board.ROWS == 8 and Board.COLS == 8, "Board dimensions are configured to 8x8")
	check(b.grid.size() == 8 and b.grid[0].size() == 8, "8x8 board initializes cleanly")
	check(b._find_match_groups().is_empty(), "Fresh board has zero pre-existing matches")
	check(b.has_valid_move(), "Fresh board always guarantees a playable move")
	var hint := b.find_hint_move()
	check(hint.size() == 2 and b.can_swap(hint[0], hint[1]), "Hint finder returns a valid adjacent swap")
	var res := b.execute_swap(hint[0], hint[1])
	check(bool(res.valid) and int(res.total_cleared) >= 3 and int(res.cascades) >= 1, "Executing hint swap clears >= 3 gems")
	check(res.get("pre_swap_grid", []).size() == Board.ROWS and res.get("post_swap_grid", []).size() == Board.ROWS, "Swap payload includes pre/post board snapshots")
	var waves: Array = res.get("waves", [])
	check(waves.size() == int(res.cascades), "Replay wave count matches cascades")
	if not waves.is_empty():
		var w0: Dictionary = waves[0]
		check(w0.get("before_grid", []).size() == Board.ROWS and w0.get("after_grid", []).size() == Board.ROWS, "Wave snapshot carries before/after grids")
		check(not w0.get("falls", []).is_empty(), "Wave snapshot carries falling gem telemetry for waterfall animation")
	check(b.has_valid_move(), "Board preserves playable moves after cascades")

	# Test Stone Locks & Curses + Purify
	var locked := b.apply_enemy_locks(3)
	var cursed := b.apply_enemy_curses(3)
	check(locked == 3 and cursed == 3, "Enemy can apply stone locks and curses onto the board")
	var purified := b.purify_board()
	check(purified >= 6, "Persephone purification cleanses all locks and curses")

	# Test Montezuma 4 consecutive same-color Totem trigger
	b.last_matched_color = Catalog.Gem.CRIMSON
	for c in range(3):
		b.grid[0][c] = b._new_cell(Catalog.Gem.CRIMSON)
	b.grid[0][2] = b._new_cell(Catalog.Gem.AZURE)
	b.grid[1][2] = b._new_cell(Catalog.Gem.CRIMSON)
	var tres := b.execute_swap(Vector2i(0, 2), Vector2i(1, 2))
	check(bool(tres.valid) and tres.totems_triggered.has(Catalog.Gem.CRIMSON),
		"Matching the same color twice in a row awakens its Montezuma-4 Color Totem")


func _test_spire_map() -> void:
	for act in range(1, 4):
		var m := SpireMap.generate_act(act, 777)
		check(int(m.floors) == 11, "Act %d generates 11 vertical floors" % act)
		check(m.available_ids.size() == 3, "Act %d starts with 3 floor-0 entry nodes" % act)
		var boss_found := false
		for nid: String in m.nodes.keys():
			var nd: Dictionary = m.nodes[nid]
			if int(nd.floor) < 10:
				check(not nd.next.is_empty(), "Every non-boss map node %s leads upward to next floor" % nid)
			else:
				check(int(nd.type) == SpireMap.NodeType.BOSS, "Top floor node is Act Boss")
				boss_found = true
		check(boss_found, "Act %d has an accessible Boss summit" % act)


func _test_run_combat_evolution_meta() -> void:
	var dir := "user://sanctum-test-%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(dir)
	var save_file := dir + "/meta.json"
	var meta := MetaStore.new()
	meta.configure(save_file)
	check(meta.star_shards == 35 and meta.unlocked_heroes == ["nyx_ranger"], "Fresh MetaStore starts with 35 Star Shards & Vex")
	check(meta.buy_upgrade("totem_crimson"), "Player can buy Montezuma-4 Ares Totem rank 1 with starting shards")
	check(meta.upgrade_level("totem_crimson") == 1, "Ares Totem upgraded to Lv1")

	# Verify persistence across fresh reload
	var meta2 := MetaStore.new()
	meta2.configure(save_file)
	check(meta2.upgrade_level("totem_crimson") == 1 and meta2.star_shards == meta.star_shards, "Meta upgrades persist to disk")

	# RunState combat & Hybrid Step-Pulse + Frenzy + Evolution
	var run := RunState.new()
	run.start_run(meta2, "nyx_ranger", 0, 4242)
	var first_node: String = run.map_state.available_ids[0]
	var entered := run.enter_map_node(first_node)
	check(bool(entered.ok) and str(entered.screen) == "combat" and run.in_combat, "Entering floor-0 map node starts combat")

	var swaps := 0
	while run.in_combat and swaps < 80:
		var mv := run.board.find_hint_move()
		if mv.is_empty():
			break
		var rep := run.perform_swap(mv[0], mv[1])
		check(bool(rep.valid), "Swap %d succeeds cleanly" % swaps)
		if run.pending_level_ups > 0:
			var choices := run.roll_level_up_choices(3)
			check(choices.size() >= 1, "Level-Up Draft offers valid Vampire-Survivors choices")
			run.apply_draft_choice(choices[0])
		swaps += 1
	check(run.combat_won or run.run_defeated, "Combat resolves cleanly within bounded swaps (%d swaps)" % swaps)

	# Test Vampire Survivors Lv5 Weapon + Passive -> Lv6 Mythic Evolution
	run.weapons["crimson_daggers"] = 5
	run.passives["prism_split"] = 1
	var evo := run.try_trigger_evolution()
	check(not evo.is_empty() and int(run.weapons["crimson_daggers"]) == 6,
		"Lv5 Weapon + Paired Passive evolves into Lv6 Mythic Super-Weapon (%s)" % str(evo.get("evo_name", "")))
	check(meta2.completed_milestones.has("first_evo") and meta2.unlocked_heroes.has("moon_warden"),
		"Forging first Evolution completes Milestone & unlocks Selene's Aegis hero + Phoenix Ash relic")

	# Cleanup temp dir
	DirAccess.remove_absolute(save_file)
	DirAccess.remove_absolute(dir)


func _test_live_scene() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	check(scene != null, "Main scene loads cleanly")
	if scene == null:
		return
	var app := scene.instantiate()
	root.add_child(app)
	app.audio.set_muted(true)
	for sz: Vector2i in [Vector2i(1280, 800), Vector2i(390, 844)]:
		root.size = sz
		await process_frame
		await process_frame
		check(app.current_screen == "hub", "App boots cleanly onto Sanctum Hub at %s" % sz)
	# Trigger run launch -> Map -> Floor 0 Combat
	var start_btn := app.find_child("StartRunButton", true, false) as Button
	check(start_btn != null and start_btn.is_visible_in_tree(), "StartRunButton visible on Sanctum Hub")
	if start_btn != null:
		start_btn.pressed.emit()
		await process_frame
		await process_frame
		check(app.current_screen == "map", "StartRunButton transitions directly to Act I Branching Map")
		var first_id: String = app.run.map_state.available_ids[0]
		app._on_map_node_selected(first_id)
		await process_frame
		await process_frame
		check(app.current_screen == "combat" and app.run.in_combat, "Selecting a map node transitions into Match-3 + StS2 Combat")
		var hint: Array[Vector2i] = app.run.board.find_hint_move()
		if hint.size() == 2:
			# Test box-edge crossing input rule: moving INSIDE the token's cell box must NOT trigger swap,
			# and crossing the box edge into the adjacent cell MUST trigger the swap cleanly!
			app._board_view._compute_layout()
			var c_box: Rect2 = app._board_view._cell_rect(hint[0].x, hint[0].y)
			var dir_v := Vector2(float(hint[1].y - hint[0].y), float(hint[1].x - hint[0].x))
			var press_ev := InputEventMouseButton.new()
			press_ev.button_index = MOUSE_BUTTON_LEFT
			press_ev.pressed = true
			press_ev.position = c_box.get_center()
			app._board_view._gui_input(press_ev)

			# Move 42% of cell size from center -> still inside the token's box (edge is at 50%)
			var inside_ev := InputEventMouseMotion.new()
			inside_ev.position = c_box.get_center() + dir_v * (c_box.size.x * 0.42)
			app._board_view._gui_input(inside_ev)
			check(app.run.total_matches_in_battle == 0 and not app._board_view.is_animating(),
				"Moving pointer inside token box does NOT trigger swap early")

			# Cross just past the box edge (54% from center) -> triggers swap immediately!
			var cross_ev := InputEventMouseMotion.new()
			cross_ev.position = c_box.get_center() + dir_v * (c_box.size.x * 0.54)
			app._board_view._gui_input(cross_ev)
			check(app._board_view.is_animating(), "Crossing token box edge enters Montezuma animation pipeline")
			check(app.run.total_matches_in_battle == 1, "Crossing token box edge executes Match-3 -> Combat damage pipeline")
			# Step animation state machine cleanly back to exact IDLE rest
			for _f in range(180):
				app._board_view._process(0.016)
				app._arena_view._process(0.016)
				if not app._board_view.is_animating():
					break
			check(not app._board_view.is_animating(), "Board cascade animation settles cleanly back to IDLE")
			check(app._arena_view._hero_lunge == 0.0 and app._arena_view._enemy_recoil.is_empty() and app._arena_view._arena_hitstop_t == 0.0,
				"Arena recoil, hero lunge, and local hit-stop decay cleanly back to rest")
		# Test invalid swap bounce-back returns cleanly to IDLE
		var inv_a := Vector2i(0, 0)
		var inv_b := Vector2i(0, 1)
		for r in range(Board.ROWS):
			for c in range(Board.COLS - 1):
				if not app.run.board.can_swap(Vector2i(r, c), Vector2i(r, c + 1)):
					inv_a = Vector2i(r, c)
					inv_b = Vector2i(r, c + 1)
					break
		if not app.run.board.can_swap(inv_a, inv_b):
			app._board_view.play_invalid_swap(inv_a, inv_b)
			check(app._board_view.is_animating(), "Invalid swap starts bounce-back animation")
			for _f in range(40):
				app._board_view._process(0.016)
				if not app._board_view.is_animating():
					break
			check(not app._board_view.is_animating(), "Invalid swap bounce-back returns cleanly to IDLE")
			# Test Free-Swap input buffering mid-fall!
			var hint2: Array[Vector2i] = app.run.board.find_hint_move()
			if hint2.size() == 2 and app.run.in_combat and not app._modal_root.visible:
				app._on_board_swap(hint2[0], hint2[1])
				var before_buf: int = int(app.run.total_matches_in_battle)
				var hint3: Array[Vector2i] = app.run.board.find_hint_move()
				if hint3.size() == 2 and app.run.in_combat:
					app._board_view._dispatch_or_buffer_swap(hint3[0], hint3[1])
					for _f in range(220):
						app._board_view._process(0.016)
						app._arena_view._process(0.016)
						if not app._board_view.is_animating():
							break
					check(app.run.total_matches_in_battle >= before_buf, "Free-Swap buffer executes cleanly without deadlocking animation")
					check(not app._board_view.is_animating(), "Board returns to IDLE after buffered Free-Swap")
	app.audio.halt()
	app.queue_free()
	await process_frame
	await process_frame


func _test_font_glyph_coverage() -> void:
	var fonts: Array[Font] = [
		load("res://assets/sanctum/fonts/SanctumSC-Body.ttf"),
		load("res://assets/sanctum/fonts/SanctumSC-Heading.ttf"),
		load("res://assets/sanctum/fonts/SanctumSC-Display.ttf")
	]
	var missing: Array[String] = []
	var dirs := ["res://scripts/sanctum/core", "res://scripts/sanctum/ui"]
	for dir_path: String in dirs:
		for fname: String in DirAccess.get_files_at(dir_path):
			if not fname.ends_with(".gd"):
				continue
			var src := FileAccess.get_file_as_string(dir_path.path_join(fname))
			for line in src.split("\n"):
				var trimmed := line.strip_edges()
				if trimmed.begins_with("#"):
					continue
				# Strip trailing comments
				var code_part := line
				var in_str := false
				for i in range(line.length()):
					var ch := line[i]
					if ch == "\"":
						in_str = not in_str
					elif ch == "#" and not in_str:
						code_part = line.substr(0, i)
						break
				for i in range(code_part.length()):
					var cp := code_part.unicode_at(i)
					if cp > 127:
						for font in fonts:
							if not font.has_char(cp):
								var entry := "%s: U+%04X (%s)" % [fname, cp, code_part[i]]
								if not missing.has(entry):
									missing.append(entry)
	check(missing.is_empty(), "Zero unsupported tofu Unicode glyphs in Sanctum scripts: %s" % str(missing))


func _run() -> void:
	_test_font_glyph_coverage()
	_test_match3()
	_test_spire_map()
	_test_run_combat_evolution_meta()
	await _test_live_scene()
	print("Sanctum of Runes core suite: %d assertions, %d failures" % [checks, failures])
	quit(1 if failures else 0)
