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
	check(Board.COLOR_COUNT == 5 and Catalog.GEMS.size() == 5, "Polarized 5-gem system active (higher natural 4/5-match & cascade depth)")
	check(b.altar_cells.size() >= 2, "Board initializes glowing Golden Altar Tiles for tactical positioning")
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

	# Test Stone Locks & Ticking Doom-Curse Bombs + Defusal + Purify
	var locked := b.apply_enemy_locks(3)
	var cursed := b.apply_enemy_curses(3, 2)
	check(locked == 3 and cursed == 3, "Enemy can apply stone locks and ticking Doom-Curse Bombs onto the board")
	var exploded_1 := b.tick_doom_bombs()
	check(exploded_1.is_empty(), "2-step Doom Bombs tick down to 1 step before exploding")
	var purified := b.purify_board()
	check(purified >= 6, "Persephone purification cleanses all locks and ticking Doom Bombs")
	b.apply_enemy_curses(1, 2)
	b.tick_doom_bombs()
	var exploded_2 := b.tick_doom_bombs()
	check(exploded_2.size() == 1, "Un-defused Doom Bomb detonates cleanly when countdown hits 0")

	# Test Montezuma 4 consecutive same-color Totem trigger & board-bending primitives
	b.last_matched_color = Catalog.Gem.CRIMSON
	for c in range(3):
		b.grid[0][c] = b._new_cell(Catalog.Gem.CRIMSON)
	b.grid[0][2] = b._new_cell(Catalog.Gem.AZURE)
	b.grid[1][2] = b._new_cell(Catalog.Gem.CRIMSON)
	var tres := b.execute_swap(Vector2i(0, 2), Vector2i(1, 2))
	check(bool(tres.valid) and tres.totems_triggered.has(Catalog.Gem.CRIMSON),
		"Matching the same color twice in a row awakens its Montezuma-4 Color Totem")
	var dyed := b.transmute_gems(Catalog.Gem.CRIMSON, 4)
	check(dyed.size() == 4, "transmute_gems dyes 4 non-crimson gems cleanly")
	var xres := b.detonate_center_cross()
	check(int(xres.cleared) == 15, "detonate_center_cross clears all 15 center-cross tiles and refills")
	var dres := b.devour_abundant_color(5)
	check(int(dres.eaten) >= 1 and int(dres.color) >= 0 and int(dres.color) < Board.COLOR_COUNT,
		"devour_abundant_color consumes the most abundant gem color cleanly")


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

	# RunState combat & Hybrid Step-Pulse + Frenzy + Evolution + Multi-Enemy / Wave / Boss Phase 2
	var run := RunState.new()
	run.start_run(meta2, "nyx_ranger", 0, 4242)
	check(run.xp_next >= 180, "Earned XP curve requires sustained combat before first Level-Up (xp_next=%d)" % run.xp_next)
	var first_node: String = run.map_state.available_ids[0]
	var entered := run.enter_map_node(first_node)
	check(bool(entered.ok) and str(entered.screen) == "combat" and run.in_combat, "Entering floor-0 map node starts combat")
	check(run.enemies.size() >= 2, "Floor-0 combat spawns at least 2 enemies for tactical targeting")

	# Verify deeper floor normal combat queues a Wave 2 reinforcement squad
	var wave_run := RunState.new()
	wave_run.start_run(meta2, "nyx_ranger", 0, 5151)
	wave_run.floors_cleared = 5
	wave_run._start_battle(SpireMap.NodeType.COMBAT)
	check(wave_run.battle_wave_total == 2 and not wave_run.reserve_waves.is_empty(),
		"Deeper normal floor queues a 2nd reinforcement wave")
	for e: Dictionary in wave_run.enemies:
		e.hp = 0
	var wave_anns: Array[String] = []
	check(wave_run._try_spawn_next_wave(wave_anns) and wave_run.battle_wave_index == 2 and wave_run.living_enemies().size() >= 2,
		"Clearing Wave 1 deploys Wave 2 reinforcements cleanly")

	# Verify Elite Interruptible Charge Break-Stun, Last-Stand Adrenaline, and step-based Heat streak!
	var elite_run := RunState.new()
	elite_run.start_run(meta2, "nyx_ranger", 0, 7373)
	elite_run._start_battle(SpireMap.NodeType.ELITE)
	var e_foe: Dictionary = elite_run.enemies[0]
	check(bool(e_foe.get("charging", false)) and int(e_foe.get("charge_break_left", 0)) > 0,
		"Act Elite enters with an interruptible Charge Attack & visible break threshold")
	var brk_hits: Array = []
	elite_run._deal_damage_to_enemy(e_foe, int(e_foe.charge_break_left) + 20, brk_hits, "破招重击", Color("#ff5964"), false)
	check(bool(e_foe.get("stunned", false)) and not bool(e_foe.get("charging", false)) and int(e_foe.vulnerable) >= 1,
		"Dealing break damage to a charging Elite interrupts the attack, stuns it, and applies Vulnerable")
	elite_run.heat_level = 4
	var dummy_anns: Array[String] = []
	elite_run._damage_hero(10, dummy_anns)
	check(elite_run.heat_level == 2, "Unblocked HP damage drops tactical Heat streak without needing any wall-clock timer")
	elite_run.hp = int(floor(float(elite_run.max_hp) * 0.30))
	check(elite_run.is_last_stand(), "Hero enters Last-Stand Adrenaline mode at <=35% HP")
	# Verify Active Rune Skill Cards (zero enemy-step tactical cast!), Iron-Shell mitigation vs skill pierce,
	# Devour-Gem & Row-Beam enemy intents, and Board-Bending Relics!
	var sk_run := RunState.new()
	sk_run.start_run(meta2, "nyx_ranger", 0, 8181)
	sk_run._start_battle(SpireMap.NodeType.COMBAT)
	check(sk_run.active_skills.size() == 3, "Hero equips 3 signature Active Rune Skill cards at run start")
	sk_run.enemies.clear()
	sk_run._spawn_enemy("obsidian_golem", 1.0, 0)
	var shell_foe: Dictionary = sk_run.enemies[0]
	var shell_steps_before := int(shell_foe.steps_left)
	var phys_hits: Array = []
	var phys_dmg := sk_run._deal_damage_to_enemy(shell_foe, 30, phys_hits, "赤焰", Color("#d9382e"), false, false)
	var skill_hits: Array = []
	var pierce_dmg := sk_run._deal_damage_to_enemy(shell_foe, 30, skill_hits, "血刃顺劈", Color("#d9382e"), false, true)
	check(phys_dmg < pierce_dmg, "Iron-Shell trait reduces normal 3-match strikes (%d) while skills/venom pierce 100%% (%d)" % [phys_dmg, pierce_dmg])
	sk_run.active_skills[0]["charge"] = int(sk_run.active_skills[0].max_charge)
	check(sk_run.can_cast_skill(0), "Fully charged Active Rune Skill card becomes ready to cast")
	var cast_rep := sk_run.cast_active_skill(0)
	check(bool(cast_rep.valid) and int(sk_run.active_skills[0].charge) == 0 and int(shell_foe.steps_left) == shell_steps_before,
		"Casting Active Rune Skill executes damage + board mutation with ZERO enemy step cost")
	check(not cast_rep.get("hit_events", []).is_empty() and bool(cast_rep.get("board_changed", false)),
		"blood_cleave deals heavy skill damage and dyes 4 gems Crimson")

	# Verify Devour-Gem & Row-Beam enemy intents execute cleanly
	var spec_run := RunState.new()
	spec_run.start_run(meta2, "pyre_witch", 0, 9191)
	spec_run._start_battle(SpireMap.NodeType.COMBAT)
	spec_run.enemies.clear()
	spec_run._spawn_enemy("void_reaper", 1.0, 0)
	var dev_foe: Dictionary = spec_run.enemies[0]
	dev_foe.hp = int(dev_foe.max_hp) - 60
	dev_foe.intent_idx = 1 # devour_gem
	var dev_acts: Array = []
	var dev_anns: Array[String] = []
	var hp_pre_dev := int(dev_foe.hp)
	spec_run._execute_enemy_intent(dev_foe, dev_acts, dev_anns)
	check(int(dev_foe.hp) > hp_pre_dev, "devour_gem enemy intent consumes abundant gems to heal (%d -> %d)" % [hp_pre_dev, int(dev_foe.hp)])
	spec_run.enemies.clear()
	spec_run._spawn_enemy("hex_cantor", 1.0, 0)
	var beam_foe: Dictionary = spec_run.enemies[0]
	beam_foe.intent_idx = 0 # beam_row
	spec_run._init_enemy_intent_state(beam_foe, spec_run.current_enemy_intent(beam_foe))
	check(spec_run.board.threatened_row >= 1 and spec_run.board.threatened_row <= Board.ROWS - 2,
		"beam_row intent telegraphs a pulsing threatened_row on the 8x8 board")
	var beam_acts: Array = []
	var beam_anns: Array[String] = []
	spec_run._execute_enemy_intent(beam_foe, beam_acts, beam_anns)
	check(spec_run.board.threatened_row == -1 and not beam_acts.is_empty(),
		"beam_row obliterates the threatened row, strikes Hero, and clears threatened_row")
	check(Catalog.EVENTS.size() >= 10, "Oracle event library expanded to >= 10 distinct dark-fantasy dilemmas")

	# Verify Sandbox Trial Mode ("试炼"): single immortal enemy with no HP bar that cannot be killed,
	# accumulates total damage & individual attack hit log cleanly without advancing enemy attacks!
	var trial_run := RunState.new()
	trial_run.start_trial(meta2, "nyx_ranger", 9999)
	check(trial_run.is_trial_mode and trial_run.in_combat and trial_run.enemies.size() == 1,
		"Trial mode starts combat immediately with 1 immortal trial colossus")
	var dummy: Dictionary = trial_run.enemies[0]
	check(bool(dummy.get("immortal", false)), "Trial enemy carries immortal flag")
	var t_hits: Array = []
	var dealt_1 := trial_run._deal_damage_to_enemy(dummy, 9999999, t_hits, "极限试炼斩", Color("#d9382e"), false, true)
	check(dealt_1 >= 9999999 and int(dummy.hp) == int(dummy.max_hp) and not bool(t_hits[0].killed) and trial_run.trial_total_damage == dealt_1,
		"Immortal trial enemy cannot be defeated even by massive damage and records cumulative total damage")
	var thint := trial_run.board.find_hint_move()
	if thint.size() == 2:
		var trep := trial_run.perform_swap(thint[0], thint[1])
		check(bool(trep.valid) and not trial_run.combat_won and not trial_run.run_defeated and trep.get("enemy_actions", []).is_empty(),
			"Trial mode swap resolves cleanly with zero enemy retaliation and never terminates combat")

	# Verify Act Boss spawns with guard + triggers Phase 2 Ward & Summon at <= 50% HP
	var boss_run := RunState.new()
	boss_run.start_run(meta2, "nyx_ranger", 0, 6262)
	boss_run._start_battle(SpireMap.NodeType.BOSS)
	check(boss_run.enemies.size() >= 2 and int(boss_run.enemies[0].ward) > 0,
		"Act Boss enters with starting Ward and escort guard")
	var boss_foe: Dictionary = boss_run.enemies[0]
	boss_foe.hp = int(boss_foe.max_hp * 0.45)
	var ward_before_p2: int = int(boss_foe.ward)
	var p2_anns: Array[String] = []
	boss_run._check_boss_phase2(p2_anns)
	check(bool(boss_foe.phase2_triggered) and int(boss_foe.ward) > ward_before_p2,
		"Act Boss triggers Phase 2 awakening barrier at <= 50% HP")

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
	if run.combat_won:
		check(int(run.last_victory_loot.get("gold", 0)) > 0 and int(run.last_victory_loot.get("shards", 0)) > 0,
			"Combat victory populates StS2 Loot Tray telemetry (gold + shards)")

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
	# Isolate live UI test from persistent user:// save state so tests are 100% deterministic across runs!
	var live_dir := "user://sanctum-live-test-%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(live_dir)
	var live_save := live_dir + "/meta.json"
	app.meta.configure(live_save)
	app._refresh_hub()
	app.audio.set_muted(true)
	for sz: Vector2i in [Vector2i(1280, 800), Vector2i(390, 844)]:
		root.size = sz
		await process_frame
		await process_frame
		check(app.current_screen == "hub", "App boots cleanly onto Sanctum Hub at %s" % sz)
	# Test collapsible Hub drawers (Heroes, Sanctum Upgrades, Codex) open, toggle accordions, and close cleanly
	for dname: String in ["heroes", "sanctum", "codex"]:
		app._open_drawer(dname)
		await process_frame
		check(app._drawer_root.visible and app._active_drawer == dname, "Hub drawer '%s' opens cleanly" % dname)
		app._close_drawer()
		await process_frame
		check(not app._drawer_root.visible and app._active_drawer == "", "Hub drawer '%s' collapses cleanly" % dname)
	# Verify StartTrialButton visible on Sanctum Hub and launches Trial Mode cleanly!
	var trial_btn := app.find_child("StartTrialButton", true, false) as Button
	check(trial_btn != null and trial_btn.is_visible_in_tree(), "StartTrialButton ('试炼') visible on Sanctum Hub")
	if trial_btn != null:
		trial_btn.pressed.emit()
		await process_frame
		await process_frame
		check(app.current_screen == "combat" and app.run.is_trial_mode and app.run.enemies.size() == 1 and bool(app.run.enemies[0].get("immortal", false)),
			"Clicking '试炼' enters Trial combat directly with immortal enemy")
		# Verify real-time 3D Trial Sanctum Stage is active ONLY in Trial mode with all Blender GLB dynamic nodes bound!
		var t3d: Control = app._trial_3d_stage
		var t3d_counts: Dictionary = t3d.get_dynamic_node_counts() if t3d != null else {}
		check(t3d != null and t3d.is_stage_active() and not app._combat_bg_art.visible,
			"Trial mode activates real-time 3D Trial Sanctum backdrop and hides 2D backdrop")
		check(bool(t3d_counts.get("loaded", false)) and int(t3d_counts.get("crystals", 0)) == 5 and int(t3d_counts.get("braziers", 0)) == 4 and int(t3d_counts.get("chains", 0)) == 4 and int(t3d_counts.get("banners", 0)) == 4 and int(t3d_counts.get("watchers", 0)) == 4 and int(t3d_counts.get("props", 0)) == 4 and int(t3d_counts.get("godrays", 0)) == 3 and int(t3d_counts.get("ground_pads", 0)) == 2,
			"3D Trial GLB binds all 5 elemental crystals, 4 braziers, 4 chains, 4 banners, 4 watchers, 4 reactive props, 3 godrays, and 2 fighter ground pads (%s)" % str(t3d_counts))
		# Trigger SF6-style match & heavy impact reactions and verify they animate and decay cleanly!
		t3d.trigger_match_reaction(2, 4, 2)
		t3d.trigger_impact_reaction("heavy")
		check(t3d._stage_energy > 0.5 and absf(t3d._chain_vel) > 0.5 and t3d._prop_jolt > 0.3,
			"3D Trial stage reacts dynamically to gem combos and heavy impacts (chains, fire, props)")
		for _tf in range(180):
			t3d._process(0.016)
		check(t3d._stage_energy == 0.0 and t3d._prop_jolt == 0.0,
			"3D Trial stage SF6 impact surges settle smoothly back to calm idle")
		# Trigger a simulated hit onto the trial enemy and verify ArenaView records hit log & total damage
		app._arena_view._trigger_hit_impact({
			"enemy_uid": int(app.run.enemies[0].uid), "amount": 42, "crit": false, "killed": false,
			"ward_broken": false, "ward_absorbed": 0, "hp_dmg": 42,
			"hp_before": 999999, "hp_after": 999999, "ward_before": 0, "ward_after": 0,
			"color": Color("#d9382e"), "source": "赤焰"
		}, 0)
		check(app._arena_view._vis_trial_total_dmg == 42 and app._arena_view._vis_trial_hit_log.size() == 1,
			"ArenaView records each attack hit & cumulative total damage beneath Trial enemy")
		app._show_screen("hub")
		await process_frame
		check(not t3d.is_stage_active(), "Leaving Trial mode disables 3D SubViewport rendering to save GPU")

	# Trigger run launch -> Map -> Floor 0 Combat
	var start_btn := app.find_child("StartRunButton", true, false) as Button
	check(start_btn != null and start_btn.is_visible_in_tree(), "StartRunButton visible on Sanctum Hub")
	if start_btn != null:
		start_btn.pressed.emit()
		await process_frame
		await process_frame
		check(app.current_screen == "map", "StartRunButton transitions directly to Act I Branching Map")
		check(app._map_view.mouse_default_cursor_shape == Control.CURSOR_ARROW, "Map uses standard default arrow cursor at rest (no crosshair/move cursor)")
		check(app._map_view.find_child("MapZoomDock", true, false) == null and app._map_view.find_child("MapHintPill", true, false) == null,
			"Map cleanly omits zoom-level and pan/zoom hint overlays")
		# Verify Spire Map scroll-wheel zoom (in/out around cursor) & left-drag pan (hand cursor only while dragging)!
		var z_init: float = app._map_view.get_zoom()
		var p_init: Vector2 = app._map_view.get_pan()
		var wheel_in := InputEventMouseButton.new()
		wheel_in.button_index = MOUSE_BUTTON_WHEEL_UP
		wheel_in.pressed = true
		wheel_in.position = app._map_view.size * 0.5
		app._map_view._gui_input(wheel_in)
		var z_after_in: float = app._map_view.get_zoom()
		check(z_after_in > z_init + 0.05, "Scroll wheel UP zooms map in cleanly (%.2f -> %.2f)" % [z_init, z_after_in])
		var wheel_out := InputEventMouseButton.new()
		wheel_out.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel_out.pressed = true
		wheel_out.position = app._map_view.size * 0.5
		app._map_view._gui_input(wheel_out)
		app._map_view._gui_input(wheel_out)
		check(app._map_view.get_zoom() < z_after_in - 0.05, "Scroll wheel DOWN zooms map out cleanly")
		# Drag map with left mouse button -> pans map cleanly!
		var p_before_drag: Vector2 = app._map_view.get_pan()
		var d_down := InputEventMouseButton.new()
		d_down.button_index = MOUSE_BUTTON_LEFT
		d_down.pressed = true
		d_down.position = Vector2(200, 200)
		app._map_view._gui_input(d_down)
		var d_move := InputEventMouseMotion.new()
		d_move.position = Vector2(260, 290)
		app._map_view._gui_input(d_move)
		check(app._map_view.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND, "Map switches to hand cursor while actively dragging")
		var d_up := InputEventMouseButton.new()
		d_up.button_index = MOUSE_BUTTON_LEFT
		d_up.pressed = false
		d_up.position = Vector2(260, 290)
		app._map_view._gui_input(d_up)
		check(app._map_view.mouse_default_cursor_shape == Control.CURSOR_ARROW, "Map restores default arrow cursor when drag ends")
		check((app._map_view.get_pan() - p_before_drag).length() > 15.0, "Dragging map pans parchment view smoothly")
		app._map_view.reset_view()
		check(absf(app._map_view.get_zoom() - z_init) < 0.02 and (app._map_view.get_pan() - p_init).length() < 2.0,
			"Resetting map view restores initial zoom & framing cleanly")
		app._open_drawer("build")
		await process_frame
		check(app._drawer_root.visible and app._active_drawer == "build", "Build drawer opens on demand from Spire Map")
		app._close_drawer()
		var first_id: String = app.run.map_state.available_ids[0]
		app._on_map_node_selected(first_id)
		await process_frame
		await process_frame
		check(app.current_screen == "combat" and app.run.in_combat, "Selecting a map node transitions into Match-3 + StS2 Combat")
		# Verify Full-Screen Dungeon Backdrop spans the entire combat viewport (zero top-half-only cutoff!)
		var cbg: TextureRect = app._combat_bg_art
		check(cbg != null and cbg.visible and cbg.size.y >= app.size.y - 2.0 and cbg.size.x >= app.size.x - 2.0,
			"Combat dungeon scene backdrop fills 100%% of full viewport (%s vs %s)" % [cbg.size, app.size])
		# Verify StS2 Shoulder Formation & Ground-Line Alignment (Hero on left shoulder, Enemy squad on right shoulder!)
		var av: Control = app._arena_view
		var bv: Control = app._board_view
		bv._compute_layout()
		av.set_board_rect(bv._grid_rect)
		var hero_ax: float = av._hero_anchor().x
		var e2_0: float = av._enemy_anchor_by_index(0, 2).x
		var e2_1: float = av._enemy_anchor_by_index(1, 2).x
		check(hero_ax < av.size.x * 0.44, "Left team Hero anchors cleanly on left shoulder (x=%.1f / %.1f)" % [hero_ax, av.size.x])
		check(e2_0 >= av.size.x * 0.50 and (e2_1 - e2_0) < (e2_0 - hero_ax),
			"Right team 2-enemy squad clusters tighter together (gap=%.1f) than duel span from Hero (span=%.1f)" % [e2_1 - e2_0, e2_0 - hero_ax])
		var e3_0: float = av._enemy_anchor_by_index(0, 3).x
		var e3_1: float = av._enemy_anchor_by_index(1, 3).x
		var e3_2: float = av._enemy_anchor_by_index(2, 3).x
		check(e3_0 >= av.size.x * 0.48 and (e3_1 - e3_0) >= 68.0 and (e3_2 - e3_1) >= 68.0 and e3_2 <= av.size.x - 44.0,
			"Right team 3-enemy squad clusters on right shoulder with clean non-overlapping spacing")
		app._open_drawer("build")
		await process_frame
		check(app._drawer_root.visible and not app._board_view.input_enabled, "Combat Build drawer pauses board input while open")
		app._close_drawer()
		check(not app._drawer_root.visible and app._board_view.input_enabled, "Closing Combat Build drawer resumes board input")
		# Verify opening-only Hint rule: shows once at 3.0s if untouched, never re-shows after any gem interaction!
		app._board_view.reset_run_hint_state()
		for _hf in range(28):
			app._board_view._process(0.10) # 2.8s -> still before 3.0s threshold
		check(app._board_view._hint_pair.is_empty(), "Opening hint does not appear before 3.0s")
		for _hf in range(4):
			app._board_view._process(0.10) # 3.2s -> shows once!
		check(app._board_view._hint_pair.size() == 2 and app._board_view._run_hint_shown, "Opening hint appears cleanly after 3.0s of untouched board")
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

			# Cross just past the box edge (54% from center) -> enters deliberate swap slide first!
			var cross_ev := InputEventMouseMotion.new()
			cross_ev.position = c_box.get_center() + dir_v * (c_box.size.x * 0.54)
			app._board_view._gui_input(cross_ev)
			check(app._board_view.is_animating(), "Crossing token box edge enters deliberate Montezuma swap slide")
			# At t=0.10s (~42% of 0.235s swap), swap is STILL sliding (not rushed!)
			for _f in range(6):
				app._board_view._process(0.016)
			check(app._board_view._active_swaps.size() == 1 and app._board_view._active_matches.is_empty(),
				"Token swap animation takes deliberate ~235ms glide instead of finishing instantaneously")
			# Finish swap slide -> enters Step 1 (FX glow) with cells STILL in board (NOT refilled yet!)
			for _f in range(12):
				app._board_view._process(0.016)
				app._arena_view._process(0.016)
			check(app._board_view._active_matches.size() >= 1 and str(app._board_view._active_matches[0].stage) == "fx",
				"After swap completes, matched tokens play FX glow BEFORE disappearing or refilling")
			check(app.run.total_matches_in_battle == 1, "Match glow resolves Match-3 -> Combat damage pipeline")
			check(app._board_view._falling_tiles.is_empty(), "No refill fall starts during match FX glow")

			# Verify generous Montezuma FX glow duration (~0.72s): at +0.50s (31 frames), tokens are STILL shimmering in FX!
			for _f in range(31):
				app._board_view._process(0.016)
				app._arena_view._process(0.016)
			check(app._board_view._active_matches.size() >= 1 and str(app._board_view._active_matches[0].stage) == "fx" and app._board_view._falling_tiles.is_empty(),
				"Match FX glow persists deliberately past 0.50s (~0.72s Montezuma cadence) before shattering")

			# Advance into Step 2b (disappear -> visible empty well hold BEFORE refill!)
			var saw_empty_well := false
			for _f in range(40):
				app._board_view._process(0.016)
				app._arena_view._process(0.016)
				for mg: Dictionary in app._board_view._active_matches:
					if str(mg.stage) == "empty":
						saw_empty_well = true
				if saw_empty_well:
					break
			check(saw_empty_well, "Matched tokens vanish into visible empty wells before gravity refill begins")

			# Step remaining gravity refill & bounce cleanly back to exact IDLE rest
			for _f in range(420):
				app._board_view._process(0.016)
				app._arena_view._process(0.016)
				if not app._board_view.is_animating():
					break
			check(not app._board_view.is_animating(), "Board concurrent pipeline settles cleanly back to IDLE")
			# After player has interacted with a gem, waiting 5+ seconds MUST NEVER auto-show hint again in this run!
			for _hf2 in range(55):
				app._board_view._process(0.10)
			check(app._board_view._hint_pair.is_empty() and app._board_view._run_has_gem_interaction,
				"Once player operates any gem in the run, hint never auto-triggers again")
			# Also verify arena impact feel (spring recoil, hitstop, slashes, stars, rings, stage dip) all return cleanly to rest!
			for _f in range(90):
				app._arena_view._process(0.016)
			check(app._arena_view._hero_lunge == 0.0 and app._arena_view._enemy_recoil.is_empty() and app._arena_view._arena_hitstop_t == 0.0 and app._arena_view._stage_dip_y == 0.0,
				"Arena spring recoil, hero lunge, stage dip, and local hit-stop decay cleanly back to exact rest")

			# Verify CAUSAL IMPACT LOCK (Zero Premature HP/Death Spoiler + Priority Hit-Stop + Non-Damaging Gold Routing!)
			var test_foe: Dictionary = app.run.enemies[0]
			var test_uid: int = int(test_foe.uid)
			var init_hp: int = int(test_foe.hp)
			app._arena_view._vis_enemy_hp[test_uid] = init_hp
			app._arena_view._vis_enemy_ward[test_uid] = 15
			app._arena_view._enemy_hp_lag[test_uid] = float(init_hp)
			var lethal_report := {
				"valid": true,
				"pre_enemies": [test_foe.duplicate()],
				"pre_hero_hp": app.run.hp, "pre_hero_ward": app.run.ward,
				"post_hero_hp": app.run.hp, "post_hero_ward": app.run.ward,
				"hit_events": [
					{"enemy_uid": test_uid, "amount": 22, "crit": false, "killed": false, "ward_broken": true, "ward_absorbed": 15, "hp_dmg": 7, "hp_before": init_hp, "hp_after": maxi(1, init_hp - 7), "ward_before": 15, "ward_after": 0, "color": Color("#38bdf8"), "source": "破盾"},
					{"enemy_uid": test_uid, "amount": 999, "crit": true, "killed": true, "ward_broken": false, "ward_absorbed": 0, "hp_dmg": maxi(1, init_hp - 7), "hp_before": maxi(1, init_hp - 7), "hp_after": 0, "ward_before": 0, "ward_after": 0, "color": Color("#f5b83d"), "source": "暴击"}
				],
				"enemy_actions": [], "announcements": [], "wave_spawned": false, "boss_phase2_uid": -1
			}
			app._arena_view.play_combat_report(lethal_report, 0.20)
			# Mid-volley (t = 0.08s): HP bar & Ward MUST STILL show pre-hit values (zero early spoiler!)
			for _f in range(5):
				app._arena_view._process(0.016)
			check(int(app._arena_view._vis_enemy_hp[test_uid]) == init_hp and int(app._arena_view._vis_enemy_ward[test_uid]) == 15 and not app._arena_view._dying_enemies.has(test_uid),
				"Causal Lock: Enemy HP, Ward, and alive state stay intact mid-volley (zero premature spoiler)")
			# Advance to Hit 0 contact (t ~ 0.22s): Ward breaks & HP drops to hp_after while lag chunk holds!
			for _f in range(10):
				app._arena_view._process(0.016)
			check(int(app._arena_view._vis_enemy_ward[test_uid]) == 0 and int(app._arena_view._vis_enemy_hp[test_uid]) == maxi(1, init_hp - 7),
				"Causal Lock: First hit commits Ward shatter & HP drop on exact impact frame")
			check(float(app._arena_view._enemy_hp_hold_t.get(test_uid, 0.0)) > 0.0 and app._arena_view._arena_hitstop_t > 0.0,
				"Causal Lock: Damage-chunk ghost hold and ward-break hit-stop activate on contact")
			# Advance past Hit 0 freeze into Hit 1 (finisher) -> priority hit-stop MUST NOT be dropped by cooldown!
			var saw_finisher_freeze := false
			for _f in range(30):
				app._arena_view._process(0.016)
				if app._arena_view._dying_enemies.has(test_uid) and app._arena_view._arena_hitstop_t >= 0.08:
					saw_finisher_freeze = true
					break
			check(saw_finisher_freeze, "Priority Hit-Stop: Killing blow ALWAYS triggers full finisher freeze even right after earlier hit-stop")
			check(int(app._arena_view._vis_enemy_hp[test_uid]) == 0 and not app._arena_view._slash_arcs.is_empty() and not app._arena_view._hit_stars.is_empty() and not app._arena_view._impact_rings.is_empty() and not app._arena_view._backlights.is_empty(),
				"Finisher commits 0 HP + death shatter + crescent slashes, star flares, shockwave rings, and radial backlight")
			check(app._arena_view._stage_dip_y <= 2.8, "Stage micro-dip stays strictly within comfort bound (<=2.8px)")

			# Verify non-damaging GOLD volley (without solar_cleaver) routes to Hero, NOT Enemies,
			# AND Azure with lunar_aegis splits bolts to BOTH Hero (Ward) and Enemy (Crescent Slash)!
			app._arena_view._volleys.clear()
			app.run.weapons.erase("solar_cleaver")
			app._arena_view.spawn_board_volley(Catalog.Gem.GOLD, 3, app._arena_view.global_position.x + 120.0)
			check(not app._arena_view._volleys.is_empty() and bool(app._arena_view._volleys[0].to_hero),
				"Non-damaging GOLD match channels orbs to Hero/HUD instead of fake-hitting enemies")
			app._arena_view._volleys.clear()
			app._arena_view._vis_enemy_hp[test_uid] = 50
			app.run.weapons["lunar_aegis"] = 1
			app._arena_view.spawn_board_volley(Catalog.Gem.AZURE, 3, app._arena_view.global_position.x + 120.0)
			var azure_to_hero := 0
			var azure_to_foe := 0
			for v_it: Dictionary in app._arena_view._volleys:
				if bool(v_it.to_hero):
					azure_to_hero += 1
				else:
					azure_to_foe += 1
			check(azure_to_hero >= 1 and azure_to_foe >= 1,
				"Azure match with lunar_aegis splits volleys to BOTH Hero (Ward) and Enemy (damage)")
			app._arena_view._volleys.clear()

			# Verify Thorns counter-damage fires AFTER enemy attack contact (never before!),
			# and reduced_motion disables flashes & dying dissolve cleanly!
			var thorns_act := {
				"enemy_uid": test_uid, "name": "Test", "label": "斩击 10", "type": "attack",
				"blocked": 6, "hp_dmg": 4, "hero_hp_after": 76, "hero_ward_after": 0,
				"enemy_ward_after": 0, "next_intent_idx": 1, "next_steps_left": 2,
				"thorns_hits": [{"enemy_uid": test_uid, "amount": 8, "crit": false, "killed": false, "ward_broken": false, "ward_absorbed": 0, "hp_dmg": 8, "hp_before": 50, "hp_after": 42, "ward_before": 0, "ward_after": 0, "color": Color("#7dd3fc"), "source": "反伤！"}]
			}
			app._arena_view._vis_enemy_hp[test_uid] = 50
			app._arena_view._vis_hero_hp = 80
			app._arena_view._trigger_enemy_action(thorns_act)
			check(int(app._arena_view._vis_hero_hp) == 76 and int(app._arena_view._vis_enemy_hp[test_uid]) == 50,
				"Thorns causal order: Enemy attack commits Hero HP first, scheduling reflected Thorns AFTER contact")
			for _f in range(12):
				app._arena_view._process(0.016)
			check(int(app._arena_view._vis_enemy_hp[test_uid]) == 42,
				"Thorns reflected damage lands cleanly right after enemy counter-attack contact")
			# reduced_motion zero-flash & zero-dissolve check
			app._arena_view.reduced_motion = true
			app._arena_view._enemy_flash.clear()
			app._arena_view._dying_enemies.clear()
			app._arena_view._trigger_hit_impact({"enemy_uid": test_uid, "amount": 50, "crit": true, "killed": true, "ward_broken": false, "ward_absorbed": 0, "hp_dmg": 50, "hp_before": 42, "hp_after": 0, "ward_before": 0, "ward_after": 0, "color": Color("#f5b83d"), "source": "暴击"}, 0)
			check(app._arena_view._enemy_flash.is_empty() and app._arena_view._dying_enemies.is_empty(),
				"reduced_motion cleanly suppresses white hit-flash and moving death dissolve")
			app._arena_view.reduced_motion = false

			# Regression tests for Director #1 Tension Audit fixes:
			# (a) 1-step Doom Bomb clutch-defused in concurrent live play MUST NOT detonate on that swap!
			var b_doom: Board = app.run.board
			for r in range(Board.ROWS):
				for c in range(Board.COLS):
					b_doom.grid[r][c] = b_doom._new_cell((r * 2 + c) % Board.COLOR_COUNT)
			b_doom.grid[0][0] = b_doom._new_cell(Catalog.Gem.CRIMSON)
			b_doom.grid[0][1] = b_doom._new_cell(Catalog.Gem.CRIMSON)
			b_doom.grid[0][1].cursed = true
			b_doom.grid[0][1]["doom_steps"] = 1 # 1 step left!
			b_doom.grid[0][2] = b_doom._new_cell(Catalog.Gem.AZURE)
			b_doom.grid[1][2] = b_doom._new_cell(Catalog.Gem.CRIMSON)
			var live_defuse_wave := b_doom.commit_live_swap(Vector2i(0, 2), Vector2i(1, 2), {})
			check(int(live_defuse_wave.get("doom_defused", 0)) == 1 and int(b_doom.grid[0][1].get("doom_steps", 0)) == 0,
				"Clutch-defusing a 1-step Doom Bomb in concurrent play disarms it immediately on grid")
			var defuse_rep: Dictionary = app.run.resolve_match_payload(live_defuse_wave, true)
			check(int(defuse_rep.get("doom_exploded", 0)) == 0,
				"Clutch-defused 1-step Doom Bomb NEVER explodes during the same swap!")
			# Clean up any deferred empty wells left by enemy/totem board effects from the synthetic resolve_match_payload call
			app._board_view.snap_animations_to_rest()
			for r_c in range(Board.ROWS):
				for c_c in range(Board.COLS):
					if b_doom.grid[r_c][c_c].is_empty():
						b_doom.grid[r_c][c_c] = b_doom._new_cell((r_c * 2 + c_c) % Board.COLOR_COUNT)

			# (b) Undefused charge_attack executes full strike impact (audio + hero knockback + hurt vignette)!
			var charge_hit_box: Array[bool] = [false]
			var cb_check := func(t: String, is_e: bool, _blk: bool, _hi: int) -> void:
				if is_e and t in ["heavy", "finisher"]:
					charge_hit_box[0] = true
			app._arena_view.impact_landed.connect(cb_check)
			app._arena_view._hurt_vignette_t = 0.0
			app._arena_view._trigger_enemy_action({
				"enemy_uid": test_uid, "name": "处刑官", "label": "蓄力断头 40", "type": "charge_attack",
				"blocked": 0, "hp_dmg": 40, "hero_hp_after": 40, "hero_ward_after": 0,
				"enemy_ward_after": 0, "next_intent_idx": 1, "next_steps_left": 2,
				"next_charge_break_left": 0, "next_charge_break_max": 0, "thorns_hits": []
			})
			app._arena_view.impact_landed.disconnect(cb_check)
			check(charge_hit_box[0] and app._arena_view._hurt_vignette_t > 0.0 and app._arena_view._hero_lunge < -15.0,
				"Undefused Boss/Elite charge_attack triggers full heavy impact audio, hero knockback, and crimson vignette")

			# (c) Doom Bomb detonation (enemy_uid = -1) NEVER pollutes _vis_enemy_*[-1] or _enemy_recoil[-1]!
			app._arena_view._trigger_enemy_windup({"enemy_uid": -1, "type": "doom_bomb"})
			app._arena_view._trigger_enemy_action({
				"enemy_uid": -1, "name": "厄运诅咒", "label": "厄运引爆 16", "type": "doom_bomb",
				"blocked": 0, "hp_dmg": 16, "hero_hp_after": 24, "hero_ward_after": 0, "thorns_hits": []
			})
			check(not app._arena_view._vis_enemy_steps.has(-1) and not app._arena_view._enemy_recoil.has(-1),
				"Doom Bomb detonation (uid=-1) cleanly strikes Hero without polluting enemy shadow maps")

			# Verify elemental lightning & meteor strikes spawn and settle cleanly to exact zero rest
			app._arena_view._trigger_hit_impact({"enemy_uid": test_uid, "amount": 28, "crit": false, "killed": false, "ward_broken": false, "ward_absorbed": 0, "hp_dmg": 28, "hp_before": 50, "hp_after": 22, "ward_before": 0, "ward_after": 0, "color": Color("#c084fc"), "source": "虚空秘雷"}, 0)
			app._arena_view._trigger_hit_impact({"enemy_uid": test_uid, "amount": 38, "crit": true, "killed": false, "ward_broken": false, "ward_absorbed": 0, "hp_dmg": 38, "hp_before": 50, "hp_after": 12, "ward_before": 0, "ward_after": 0, "color": Color("#fb923c"), "source": "战神陨石"}, 1)
			check(not app._arena_view._lightning_bolts.is_empty() and not app._arena_view._meteors.is_empty(),
				"Elemental strikes spawn jagged lightning bolts and fiery diagonal meteors")
			for _f in range(150):
				app._arena_view._process(0.016)
			check(app._arena_view._arena_hitstop_t == 0.0 and app._arena_view._stage_dip_y == 0.0 and app._arena_view._hero_lunge == 0.0 and app._arena_view._enemy_recoil.is_empty() and app._arena_view._slash_arcs.is_empty() and app._arena_view._lightning_bolts.is_empty() and app._arena_view._meteors.is_empty() and app._arena_view._backlights.is_empty(),
				"All causal hit-stop, recoil, backlights, and elemental impact VFX settle cleanly to exact zero rest")

		# Test invalid swap deliberate bounce-back returns cleanly to IDLE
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
			for _f in range(45):
				app._board_view._process(0.016)
				if not app._board_view.is_animating():
					break
			check(not app._board_view.is_animating(), "Invalid swap bounce-back returns cleanly to IDLE")

		# Test TRUE CONCURRENT FREE-SWAP: start Match A (in FX glow), then immediately execute
		# an independent Match B elsewhere on the board while Match A is STILL playing FX!
		if app.run.in_combat and not app._modal_root.visible:
			# Ensure enemy has plenty of HP so Match A doesn't accidentally kill the last enemy and lock board!
			for foe_c: Dictionary in app.run.enemies:
				foe_c.hp = maxi(int(foe_c.hp), 500)
				foe_c.max_hp = maxi(int(foe_c.max_hp), 500)
			# Deterministic setup: two disjoint valid swaps on row 0 and row 6
			var b: Board = app.run.board
			for r in range(Board.ROWS):
				for c in range(Board.COLS):
					b.grid[r][c] = b._new_cell((r * 2 + c) % Board.COLOR_COUNT)
			# Valid swap #1 at (0,2)<->(1,2) making 3x CRIMSON at (0,0),(0,1),(0,2)
			b.grid[0][0] = b._new_cell(Catalog.Gem.CRIMSON)
			b.grid[0][1] = b._new_cell(Catalog.Gem.CRIMSON)
			b.grid[0][2] = b._new_cell(Catalog.Gem.AZURE)
			b.grid[1][2] = b._new_cell(Catalog.Gem.CRIMSON)
			# Valid swap #2 at (6,6)<->(7,6) making 3x JADE at (6,4),(6,5),(6,6)
			b.grid[6][4] = b._new_cell(Catalog.Gem.JADE)
			b.grid[6][5] = b._new_cell(Catalog.Gem.JADE)
			b.grid[6][6] = b._new_cell(Catalog.Gem.GOLD)
			b.grid[7][6] = b._new_cell(Catalog.Gem.JADE)
			var matches_before_conc: int = int(app.run.total_matches_in_battle)
			app._on_board_swap(Vector2i(0, 2), Vector2i(1, 2))
			# Finish swap #1 slide so Match A is actively playing its FX glow!
			for _f in range(18):
				app._board_view._process(0.016)
				app._arena_view._process(0.016)
			check(app._board_view._active_matches.size() == 1 and str(app._board_view._active_matches[0].stage) == "fx",
				"Match A is playing FX glow before concurrent swap B begins")
			# Now start Swap #2 WHILE Match A is still glowing!
			var ok_b: bool = app._board_view.try_start_live_swap(Vector2i(6, 6), Vector2i(7, 6))
			check(ok_b and app._board_view._active_swaps.size() == 1 and app._board_view._active_matches.size() == 1,
				"Player can concurrently swap & match other tokens DURING active match FX!")
			# Advance Swap #2 into its own FX glow while Match A is still glowing/shattering/empty
			for _f in range(18):
				app._board_view._process(0.016)
				app._arena_view._process(0.016)
			check(app._board_view._active_matches.size() >= 2,
				"Two independent match groups coexist concurrently on the board!")
			check(app.run.total_matches_in_battle >= matches_before_conc + 2,
				"Both concurrent matches cleanly trigger combat resolution")
			# MONTEZUMA REFILL GATE ("填补时机.mp4"):
			# Advance until Match A has vanished into empty wells WHILE Match B is STILL in fx/shatter ->
			# Match A's empty wells MUST hold steady with ZERO falling tiles until Match B finishes FX!
			var saw_gated_empty_hold := false
			for _f in range(55):
				app._board_view._process(0.016)
				app._arena_view._process(0.016)
				var has_emp := false
				var has_fx := false
				for mg: Dictionary in app._board_view._active_matches:
					if str(mg.stage) == "empty":
						has_emp = true
					elif str(mg.stage) in ["fx", "shatter"]:
						has_fx = true
				if has_emp and has_fx:
					check(app._board_view._falling_tiles.is_empty(),
						"Refill Gate: Cleared empty wells hold steady without dropping while concurrent Match B is still playing FX")
					saw_gated_empty_hold = true
					break
			check(saw_gated_empty_hold, "Verified concurrent Match A enters empty-well hold while Match B is still glowing")
			# Let both concurrent matches finish FX -> empty -> unified column refill -> IDLE
			for _f in range(420):
				app._board_view._process(0.016)
				app._arena_view._process(0.016)
				if not app._board_view.is_animating():
					break
			check(not app._board_view.is_animating(), "Board returns cleanly to IDLE after concurrent matches")

			# Regression test for Pop-In Bug: triggering Crimson Totem (double consecutive Crimson match!)
			# MUST leave extra detonated cells empty during FX (NEVER silently instant-refill on board!)
			# and then animate ALL cleared columns falling from above!
			app.run.board.last_matched_color = Catalog.Gem.CRIMSON
			for r in range(Board.ROWS):
				for c in range(Board.COLS):
					# Fill exclusively with non-CRIMSON colors (1..4) so our 3 target Crimson cells are guaranteed to be picked!
					b.grid[r][c] = b._new_cell(1 + ((r * 2 + c) % (Board.COLOR_COUNT - 1)))
			# Place match at row 3 cols 0..2 + extra Crimson gems in col 5..7 for Ares Totem detonation!
			b.grid[3][0] = b._new_cell(Catalog.Gem.CRIMSON)
			b.grid[3][1] = b._new_cell(Catalog.Gem.CRIMSON)
			b.grid[3][2] = b._new_cell(Catalog.Gem.AZURE)
			b.grid[4][2] = b._new_cell(Catalog.Gem.CRIMSON)
			b.grid[2][5] = b._new_cell(Catalog.Gem.CRIMSON)
			b.grid[4][6] = b._new_cell(Catalog.Gem.CRIMSON)
			b.grid[5][7] = b._new_cell(Catalog.Gem.CRIMSON)
			app._on_board_swap(Vector2i(3, 2), Vector2i(4, 2))
			for _f in range(18):
				app._board_view._process(0.016)
				app._arena_view._process(0.016)
			# Immediately during FX: the matched cells (3,0)-(3,2) are STILL intact, AND totem-detonated cells (2,5)/(4,6)/(5,7) are EMPTY (not silently popped in!)
			check(not b.grid[3][0].is_empty() and b.grid[2][5].is_empty() and b.grid[4][6].is_empty() and b.grid[5][7].is_empty(),
				"Crimson Totem defers gravity refill during match FX (zero instant in-place pop-in!)")
			# Once FX + empty hold completes, falling tiles MUST include col 5/6/7 falling from above!
			var saw_totem_col_fall := false
			for _f in range(140):
				app._board_view._process(0.016)
				app._arena_view._process(0.016)
				for ft: Dictionary in app._board_view._falling_tiles:
					if int(ft.col) in [5, 6, 7]:
						saw_totem_col_fall = true
						break
				if saw_totem_col_fall:
					break
			check(saw_totem_col_fall, "Totem-detonated columns animate real gravity falls from above instead of popping in place")
			for _f in range(360):
				app._board_view._process(0.016)
				app._arena_view._process(0.016)
				if not app._board_view.is_animating():
					break
			check(not app._board_view.is_animating(), "Board settles cleanly to IDLE after Crimson Totem animated gravity fall")

			# Regression test for Gem-Mutation Bug: triggering a 4-match (Crimson AND non-Crimson!)
			# with default starter hero Vex (blood_alchemy + crimson_daggers + prism_split) MUST NEVER
			# mutate the color of any unrelated stationary gem on the board!
			app.run.passives["prism_split"] = 2
			app.run.board.last_matched_color = -1
			for r in range(Board.ROWS):
				for c in range(Board.COLS):
					b.grid[r][c] = b._new_cell((r * 2 + c) % Board.COLOR_COUNT)
			# Craft a clean horizontal 4-match of CRIMSON at row 3 cols 0..3 via swap (3,3)<->(4,3)
			b.grid[3][0] = b._new_cell(Catalog.Gem.CRIMSON)
			b.grid[3][1] = b._new_cell(Catalog.Gem.CRIMSON)
			b.grid[3][2] = b._new_cell(Catalog.Gem.CRIMSON)
			b.grid[3][3] = b._new_cell(Catalog.Gem.AZURE)
			b.grid[4][3] = b._new_cell(Catalog.Gem.CRIMSON)
			# Snapshot EVERY non-matched cell's exact id & color BEFORE the swap!
			var pre_non_matched: Dictionary = {}
			var swap_and_match_set := {
				Vector2i(3, 0): true, Vector2i(3, 1): true, Vector2i(3, 2): true,
				Vector2i(3, 3): true, Vector2i(4, 3): true
			}
			for r in range(Board.ROWS):
				for c in range(Board.COLS):
					var p := Vector2i(r, c)
					if not swap_and_match_set.has(p):
						pre_non_matched[p] = {"id": int(b.grid[r][c].id), "color": int(b.grid[r][c].color)}
			app._on_board_swap(Vector2i(3, 3), Vector2i(4, 3))
			for _f in range(18):
				app._board_view._process(0.016)
				app._arena_view._process(0.016)
			var mutated_stationary := 0
			for p_key in pre_non_matched.keys():
				var p: Vector2i = p_key
				var exp_c: Dictionary = pre_non_matched[p]
				var cur_c: Dictionary = b.grid[p.x][p.y]
				if cur_c.is_empty() or int(cur_c.id) != int(exp_c.id) or int(cur_c.color) != int(exp_c.color):
					mutated_stationary += 1
			check(mutated_stationary == 0,
				"4-match swap with starter hero Vex (blood_alchemy + crimson_daggers) NEVER silently mutates unrelated stationary gems (mutated=%d)" % mutated_stationary)
			for _f in range(360):
				app._board_view._process(0.016)
				app._arena_view._process(0.016)
				if not app._board_view.is_animating():
					break
			check(not app._board_view.is_animating(), "Board settles cleanly after 4-match mutation regression check")
			app.run.passives.erase("prism_split")
			app._combat_finishing_lock = false
			app._pending_swap_report.clear()
			app._board_view.input_enabled = true
			for foe_k: Dictionary in app.run.enemies:
				foe_k.hp = maxi(int(foe_k.hp), 500)
				foe_k.max_hp = maxi(int(foe_k.max_hp), 500)
		# Test live Active Rune Skill cast & Aged-Parchment Tooltip display (middle strip cleanly removed)!
		if app.run.in_combat and not app._modal_root.visible:
			check(app._combat_root.find_child("RuneSkillBtn_0", true, false) == null,
				"Middle XP/Totem/Frenzy & Skill bars are cleanly removed from Combat UI")
			app.run.active_skills[0]["charge"] = int(app.run.active_skills[0].max_charge)
			app._refresh_combat_ui()
			app._show_tooltip("吞石回血", "下一行动：吞石回血（2 步后）\n释放「吞石」时会吃掉棋盘数量最多的同色宝石并回复生命——先消光它想吃的颜色！", Vector2(200, 200))
			await process_frame
			check(app._tooltip_panel.visible and app._tooltip_panel.size.x <= 230.0 and app._tooltip_panel.size.y <= 150.0,
				"Aged-parchment tooltip stays compact & tight to wrapped text (size=%s)" % app._tooltip_panel.size)
			app._hide_tooltip()
			check(not app._tooltip_panel.visible, "Aged-parchment tooltip hides cleanly on mouse exit")
			# Ensure blood_cleave transmutation won't accidentally match immediately before we assert charge==0
			for r_s in range(Board.ROWS):
				for c_s in range(Board.COLS):
					app.run.board.grid[r_s][c_s] = app.run.board._new_cell(1 + ((r_s * 2 + c_s) % (Board.COLOR_COUNT - 1)))
			app._on_skill_card_pressed(0)
			await process_frame
			var charge_after_cast: int = int(app.run.active_skills[0].charge)
			var auto_matched_after_skill: bool = bool(app._board_view.is_animating())
			check(charge_after_cast == 0 or (auto_matched_after_skill and charge_after_cast < int(app.run.active_skills[0].max_charge)),
				"Triggering Active Rune Skill casts and resets its charge (charge=%d, auto_match=%s)" % [charge_after_cast, str(auto_matched_after_skill)])
			if app._board_view.is_animating():
				app._board_view.snap_animations_to_rest()
			# Test StS2-style Floating Card Draft Overlay (hover spring scale + lift + synergy callout + direct click!)
			app.run.pending_level_ups = 1
			app._open_draft_modal()
			await process_frame
			var dov: Control = app._draft_overlay
			check(dov != null and dov.visible and dov._card_nodes.size() == 3,
				"Level-up Draft opens StS2-style floating 3-card overlay without boxed popup")
			dov._set_hovered(1)
			for _df in range(28):
				dov._process(0.016)
			var mid_card: Control = dov._card_nodes[1]
			var left_card: Control = dov._card_nodes[0]
			var right_card: Control = dov._card_nodes[2]
			check(mid_card.scale.x >= 1.20 and mid_card.position.y < dov._card_base_pos[1].y - 8.0 and left_card.scale.x <= 0.96,
				"Hovering a draft card zooms boldly (~1.24x: %.2f), elevates, and recedes sibling cards (%.2f)" % [mid_card.scale.x, left_card.scale.x])
			check(left_card.rotation < -0.02 and absf(mid_card.rotation) < 0.005 and right_card.rotation > 0.02,
				"Fan-out hover rotation: left tilts left (%.3f), center upright (%.3f), right tilts right (%.3f)" % [left_card.rotation, mid_card.rotation, right_card.rotation])
			dov._set_hovered(0)
			for _df in range(28):
				dov._process(0.016)
			check(left_card.rotation < -0.02 and right_card.rotation > 0.02,
				"Hovering left card keeps left tilting left (%.3f) and right tilting right (%.3f)" % [left_card.rotation, right_card.rotation])
			dov._set_hovered(2)
			for _df in range(28):
				dov._process(0.016)
			check(right_card.rotation > 0.02 and left_card.rotation < -0.02,
				"Hovering right card tilts right outward (%.3f) and left outward (%.3f)" % [right_card.rotation, left_card.rotation])
			dov._set_hovered(1)
			for _df in range(18):
				dov._process(0.016)
			# Verify StS2-proportioned card size, compact reroll button, tighter gap & generous bottom margin!
			var reroll_b := dov._footer_row.find_child("DraftRerollBtn", true, false) as Button
			check(dov._card_base_size.y <= dov.size.y * 0.37 and dov._card_base_size.x <= 160.0,
				"Draft card matches compact StS2 proportions (%s in %s)" % [dov._card_base_size, dov.size])
			if reroll_b != null:
				var cards_bot: float = dov._card_base_pos[0].y + dov._card_base_size.y
				var btn_top: float = dov._footer_row.position.y
				var bot_margin: float = dov.size.y - (btn_top + reroll_b.custom_minimum_size.y)
				check(reroll_b.custom_minimum_size.x <= 130.0 and reroll_b.custom_minimum_size.y <= 38.0 and (btn_top - cards_bot) <= 70.0 and bot_margin >= dov.size.y * 0.10,
					"Reroll button is compact (%s), close to cards (gap=%.1f), with generous bottom margin (%.1f)" % [reroll_b.custom_minimum_size, btn_top - cards_bot, bot_margin])
			check(dov._syn_panel.visible, "Hovering a draft card surfaces floating Synergy/Evolution callout")
			var pick_click := InputEventMouseButton.new()
			pick_click.button_index = MOUSE_BUTTON_LEFT
			pick_click.pressed = true
			pick_click.position = Vector2(40, 40)
			dov._on_card_gui_input(pick_click, 1)
			await process_frame
			check(not dov.visible and app.run.pending_level_ups == 0, "Clicking a floating draft card directly applies upgrade and closes overlay")

			# Test Retreat Confirmation Modal guardrail (Nielsen H5) + Esc dismissal!
			app._open_retreat_confirm_modal()
			await process_frame
			var cancel_b := app._modal_vbox.find_child("RetreatCancelBtn", true, false) as Button
			check(app._modal_root.visible and cancel_b != null, "Retreat button opens confirmation guardrail modal when mid-run progress exists")
			if cancel_b != null:
				cancel_b.pressed.emit()
				await process_frame
			check(not app._modal_root.visible and app.current_screen == "combat", "Canceling retreat keeps player safely inside active combat")

			# Test Stage-Clear Settlement Panel & Friction-Free Flows:
			# 1. Clearing a combat room ALWAYS pops the Stage-Clear Settlement Panel (auto-claiming Gold/Shards/Relics with 1-click "继续")!
			app.run.last_victory_loot = {
				"gold": 32, "shards": 8,
				"relic": Catalog.RELICS[2], "skill_offer": {},
				"claimed_gold": false, "claimed_relic": false, "claimed_skill": false, "is_boss": false,
				"damage_dealt": 248, "gems_cleared": 36, "best_combo": 3, "enemies_slain": 2, "swaps": 6
			}
			app.run.pending_chest_evolutions = 0
			app.run.run_victorious = false
			app._handle_combat_victory_flow()
			await process_frame
			var settle_card := app._modal_vbox.find_child("VictorySettlementCard", true, false) as PanelContainer
			var settle_cont := app._modal_vbox.find_child("VictoryMapBtn", true, false) as Button
			check(app._modal_root.visible and settle_card != null and settle_cont != null and bool(app.run.last_victory_loot.claimed_relic) and app._modal_vbox.find_child("LootGoldBtn", true, false) == null,
				"Stage-clear victory pops parchment Settlement Panel with auto-claimed gold/relic and single Continue CTA")
			if settle_cont != null:
				settle_cont.pressed.emit()
				await process_frame
				await process_frame
			check(app.current_screen == "map" and not app._modal_root.visible,
				"Clicking Continue on Stage-Clear Settlement Panel transitions cleanly to Spire Map")
			# Verify 3-Beat Post-Clear Map Progression Reveal (Stamp -> Crimson Dashed Trail -> Unlock):
			# During animation: pan & zoom MUST work, while selecting any map node MUST be locked!
			var mv: Control = app._map_view
			check(mv.is_revealing(), "Returning to Map after clearing a node starts 3-beat progression reveal animation")
			var avail_after: Array = app.run.map_state.get("available_ids", [])
			if not avail_after.is_empty():
				var locked_nid: String = str(avail_after[0])
				var locked_btn := mv._node_buttons.get(locked_nid, null) as Button
				check(locked_btn != null and locked_btn.disabled,
					"Newly unlocking map nodes remain disabled/locked until reveal animation completes")
				# Attempting to select a node mid-reveal MUST be blocked
				app._on_map_node_selected(locked_nid)
				check(app.current_screen == "map", "Node selection is blocked while map progression reveal is active")
				# Zooming & panning MUST remain fully interactive during the reveal animation!
				var z_rev_before: float = mv.get_zoom()
				var p_rev_before: Vector2 = mv.get_pan()
				var rev_wheel := InputEventMouseButton.new()
				rev_wheel.button_index = MOUSE_BUTTON_WHEEL_UP
				rev_wheel.pressed = true
				rev_wheel.position = mv.size * 0.5
				mv._gui_input(rev_wheel)
				mv.pan_by(Vector2(28.0, 22.0))
				check(mv.get_zoom() > z_rev_before + 0.04 and (mv.get_pan() - p_rev_before).length() > 10.0,
					"Map zoom and pan stay fully usable while progression reveal animation plays")
				# Advance through all 3 beats: stamp -> trail -> unlock -> idle!
				var saw_stamp := false
				var saw_trail := false
				var saw_unlock := false
				for _rf in range(130):
					mv._process(0.016)
					var ph: String = mv.get_reveal_phase()
					if ph == "stamp":
						saw_stamp = true
					elif ph == "trail":
						saw_trail = true
					elif ph == "unlock":
						saw_unlock = true
					if not mv.is_revealing():
						break
				check(saw_stamp and saw_trail and saw_unlock and not mv.is_revealing(),
					"Map progression animation steps cleanly through stamp -> trail -> unlock -> idle")
				var unlocked_btn := mv._node_buttons.get(locked_nid, null) as Button
				check(unlocked_btn != null and not unlocked_btn.disabled,
					"Next-floor map nodes unlock and become clickable immediately when reveal animation finishes")

			# 2. Victory WITH skill offer embeds 1-click Skill Inscribe inside Settlement Panel -> returns directly to Map!
			app._show_screen("combat")
			app.run.last_victory_loot = {
				"gold": 25, "shards": 6,
				"relic": {}, "skill_offer": Catalog.RUNE_SKILLS[3],
				"claimed_gold": false, "claimed_relic": false, "claimed_skill": false, "is_boss": false,
				"damage_dealt": 190, "gems_cleared": 24, "best_combo": 2, "enemies_slain": 2, "swaps": 4
			}
			app._handle_combat_victory_flow()
			await process_frame
			var sk_btn := app._modal_vbox.find_child("LootSkillBtn", true, false) as Button
			check(app._modal_root.visible and sk_btn != null and app._modal_vbox.find_child("VictorySettlementCard", true, false) != null,
				"Settlement Panel embeds optional Skill offer alongside battle summary without extra claim clicks")
			if sk_btn != null:
				sk_btn.pressed.emit()
				await process_frame
			check(app.current_screen == "map" and not app._modal_root.visible and app._toast_panel.visible,
				"Inscribing offered victory skill returns straight to Map with Toast in 1 click")
			# Verify Toast Tween stays visible during its hold window (not dismissed early after entrance!)
			if app._toast_tween != null and app._toast_tween.is_valid():
				app._toast_tween.custom_step(0.60)
			check(app._toast_panel.visible and app._toast_panel.modulate.a >= 0.95,
				"Toast remains fully visible during its hold duration (modulate.a=%.2f)" % app._toast_panel.modulate.a)

			# 3. Shrine choice resolves straight back to Map + Toast (no passive result modal!)
			app._open_shrine_modal()
			await process_frame
			var rest_btn := app._modal_vbox.find_child("ShrineOpt_rest", true, false) as Button
			check(app._modal_root.visible and rest_btn != null, "Shrine modal exposes direct option buttons")
			if rest_btn != null:
				rest_btn.pressed.emit()
				await process_frame
			check(app.current_screen == "map" and not app._modal_root.visible and app._toast_panel.visible,
				"Choosing Shrine ritual returns directly to Map with non-blocking Toast (zero '继续' popup)")

			# 4. Event choice resolves straight back to Map + Toast (no passive result modal!)
			app._active_event = Catalog.EVENTS[0]
			app._open_event_modal()
			await process_frame
			var ev_btn := app._modal_vbox.find_child("EventChoice_0", true, false) as Button
			if ev_btn != null and not ev_btn.disabled:
				ev_btn.pressed.emit()
				await process_frame
				check(app.current_screen == "map" and not app._modal_root.visible and app._toast_panel.visible,
					"Choosing Event option returns directly to Map with Toast (zero '继续' popup)")

			# 5. Treasure node without evolution skips passive modal and shows Toast directly on Map!
			app._present_treasure_rewards({"relic": Catalog.RELICS[3], "shards": 18, "evolution": {}})
			await process_frame
			check(app.current_screen == "map" and not app._modal_root.visible and app._toast_panel.visible,
				"Treasure node without evolution auto-grants rewards with Toast instead of forcing '返回地图' modal")

			# 6. Floor-0 Map Retreat returns immediately to Hub without confirmation modal!
			app.run.floors_cleared = 0
			var map_back := app._map_root.find_child("MapRetreatBtn", true, false) as Button
			check(map_back != null, "MapRetreatBtn exists")
			if map_back != null:
				map_back.pressed.emit()
				await process_frame
			check(app.current_screen == "hub" and not app._modal_root.visible,
				"Leaving Map on Floor 0 (zero progress) returns immediately to Hub without confirmation modal")

			# 7. Selecting an owned Hero in Hub drawer auto-closes the drawer!
			if not app.meta.unlocked_heroes.has("pyre_witch"):
				app.meta.unlocked_heroes.append("pyre_witch")
			app.meta.select_hero("nyx_ranger")
			app._open_drawer("heroes")
			await process_frame
			var hero_sel := app._drawer_vbox.find_child("HeroBtn_pyre_witch", true, false) as Button
			check(hero_sel != null and not hero_sel.disabled, "Owned alternate hero button is selectable in Heroes drawer")
			if hero_sel != null:
				hero_sel.pressed.emit()
				await process_frame
			check(not app._drawer_root.visible and app.meta.selected_hero == "pyre_witch",
				"Selecting a Hero in the Hub drawer applies selection and auto-closes drawer in 1 click")
			app.meta.select_hero("nyx_ranger")

			# 8. Run-end modal offers direct 1-click '再来一局' button!
			app._open_run_end_modal(false)
			await process_frame
			var again_btn := app._modal_vbox.find_child("RunAgainBtn", true, false) as Button
			check(again_btn != null, "Run-end modal provides 1-click '再来一局' restart button")
			if again_btn != null:
				again_btn.pressed.emit()
				await process_frame
			check(app.current_screen == "map" and not app._modal_root.visible,
				"Clicking '再来一局' starts a fresh run straight onto Act I Map without hub detour")
	app.audio.halt()
	app.queue_free()
	await process_frame
	await process_frame
	DirAccess.remove_absolute(live_save)
	DirAccess.remove_absolute(live_dir)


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


func _test_sfx_dark_audio() -> void:
	const SanctumAudio = preload("res://scripts/sanctum/ui/sanctum_audio.gd")
	var streams: Array[AudioStream] = [
		SanctumAudio.SFX_CLICK, SanctumAudio.SFX_PARCHMENT, SanctumAudio.SFX_SELECT,
		SanctumAudio.SFX_SKILL_CAST, SanctumAudio.SFX_SLASH_BLADE, SanctumAudio.SFX_LOOT_COINS,
		SanctumAudio.SFX_INVALID, SanctumAudio.SFX_HINT, SanctumAudio.SFX_TILE_LAND,
		SanctumAudio.SFX_MATCH_BASE, SanctumAudio.SFX_MATCH_GOLD, SanctumAudio.SFX_MATCH_CRUSH,
		SanctumAudio.SFX_COMBO_2, SanctumAudio.SFX_COMBO_3, SanctumAudio.SFX_COMBO_4,
		SanctumAudio.SFX_COMBO_5, SanctumAudio.SFX_COMBO_6, SanctumAudio.SFX_COMBO_7,
		SanctumAudio.SFX_SPECIAL_FORGE, SanctumAudio.SFX_LIGHTNING, SanctumAudio.SFX_BOMB,
		SanctumAudio.SFX_PRISM, SanctumAudio.SFX_FRENZY,
		SanctumAudio.SFX_TOTEM_CRIMSON, SanctumAudio.SFX_TOTEM_AZURE, SanctumAudio.SFX_TOTEM_JADE,
		SanctumAudio.SFX_TOTEM_GOLD, SanctumAudio.SFX_TOTEM_VIOLET,
		SanctumAudio.SFX_HIT_LIGHT, SanctumAudio.SFX_HIT_MEDIUM, SanctumAudio.SFX_HIT_HEAVY,
		SanctumAudio.SFX_HIT_WARD_BREAK, SanctumAudio.SFX_HIT_FINISHER,
		SanctumAudio.SFX_CHARGE_BREAK, SanctumAudio.SFX_HEAT_SURGE,
		SanctumAudio.SFX_ENEMY_HIT, SanctumAudio.SFX_COIN, SanctumAudio.SFX_CHEST,
		SanctumAudio.SFX_LEVEL_UP, SanctumAudio.SFX_EVOLUTION, SanctumAudio.SFX_VICTORY,
		SanctumAudio.SFX_MILESTONE, SanctumAudio.SFX_DEFEAT,
		SanctumAudio.BGM_SANCTUM, SanctumAudio.BGM_COMBAT, SanctumAudio.BGM_BOSS
	]
	for s in streams:
		check(s != null, "Dark-fantasy BGM & foley AudioStream loads cleanly")
	var aud := SanctumAudio.new()
	root.add_child(aud)
	aud.set_muted(true)
	check(AudioServer.bus_count == 1, "Single-threaded WebAudio invariant preserved (Master Bus 0 only)")
	aud.set_bgm_mode("sanctum")
	aud.set_bgm_mode("combat")
	aud.set_bgm_mode("boss")
	aud.play_click()
	aud.play_parchment()
	aud.play_select()
	aud.play_skill_cast()
	aud.play_invalid()
	aud.play_hint()
	aud.play_tile_land()
	for c in range(1, 8):
		aud.play_match(c, c >= 5, c % Board.COLOR_COUNT, 3 + (c % 3))
	for tc in range(Board.COLOR_COUNT):
		aud.play_totem(tc)
	aud.play_special_forge()
	aud.play_special_detonate(Board.Special.LIGHTNING)
	aud.play_special_detonate(Board.Special.BOMB)
	aud.play_special_detonate(Board.Special.PRISM)
	aud.play_frenzy()
	aud.play_charge_break()
	aud.play_heat_surge(4)
	aud.play_enemy_hit()
	for t: String in ["light", "medium", "heavy", "ward_break", "finisher", "boss_phase2"]:
		aud.play_impact(t, false, false)
	aud.play_impact("medium", true, true)
	aud.play_impact("heavy", true, false)
	aud.play_chest()
	aud.play_level_up()
	aud.play_evolution()
	aud.play_victory()
	aud.play_milestone()
	aud.play_coin()
	aud.play_defeat()
	aud.halt()
	aud.queue_free()


func _run() -> void:
	_test_font_glyph_coverage()
	_test_sfx_dark_audio()
	_test_match3()
	_test_spire_map()
	_test_run_combat_evolution_meta()
	await _test_live_scene()
	print("Sanctum of Runes core suite: %d assertions, %d failures" % [checks, failures])
	quit(1 if failures else 0)
