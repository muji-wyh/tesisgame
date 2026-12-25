extends RefCounted
## Core Roguelite Run & Combat State Machine.
## Unifies:
## 1. Match-3 Board actions -> StS2 Tactical Combat (Hybrid Step-Pulse + Free-Step Frenzy!)
## 2. Vampire Survivors XP Gems, Level-Up Draft (3 choices, Reroll, Banish), 4 Weapons + 4 Passives + Lv6 Mythic Evolutions
## 3. Montezuma 4 Color Totems & Frenzy Mode
## 4. Slay the Spire 2 Act 1-3 Branching Map Exploration, Relics, Elites, Events, Shrine, Shop, Bosses.

const Catalog = preload("res://scripts/sanctum/core/sanctum_catalog.gd")
const Board = preload("res://scripts/sanctum/core/match3_board.gd")
const SpireMap = preload("res://scripts/sanctum/core/spire_map.gd")
const MetaStore = preload("res://scripts/sanctum/core/meta_store.gd")

const MAX_WEAPON_SLOTS := 4
const MAX_PASSIVE_SLOTS := 4

var meta: MetaStore
var board := Board.new()
var rng := RandomNumberGenerator.new()

# Run state
var run_active: bool = false
var is_trial_mode: bool = false
var trial_total_damage: int = 0
var trial_last_attack_damage: int = 0
var trial_recent_hits: Array[int] = []
var hero_id: String = "nyx_ranger"
var ascension: int = 0
var act_index: int = 1
var map_state: Dictionary = {}
var current_node_type: int = SpireMap.NodeType.COMBAT
var floors_cleared: int = 0

# Hero stats
var hp: int = 80
var max_hp: int = 80
var ward: int = 0
var gold: int = 0
var shards_earned_run: int = 0
var xp: int = 0
var xp_next: int = 50
var level: int = 1
var pending_level_ups: int = 0

# Vampire Survivors build slots
var weapons: Dictionary = {} # weapon_id -> level (1..5, 6 = Evolved!)
var passives: Dictionary = {} # passive_id -> level (1..5)
var banished_ids: Array[String] = []
var rerolls_left: int = 2
var banishes_left: int = 1
var relics: Array[String] = []
var phoenix_used: bool = false

# Active Rune Skill Hand (StS2-style Mana-charged clickable tactical skills — zero step cost!)
var active_skills: Array[Dictionary] = [] # [{id, charge, max_charge}]
var first_gold_triggered: bool = false
var last_victory_loot: Dictionary = {} # {gold, shards, relic, evolution, skill_offer, is_boss}

# Montezuma 4 Frenzy, Heat Momentum & Combat Counters
var frenzy_gauge: float = 0.0 # 0..100
var frenzy_turns_left: int = 0
var heat_level: int = 0 # 0..5 tactical streak multiplier (+5% dmg & +2% crit per tier; rises on cascades/totems/4+ clears, resets on unblocked hit!)
var total_matches_in_battle: int = 0
var battle_damage_dealt: int = 0
var battle_gems_cleared: int = 0
var battle_best_combo: int = 1
var battle_enemies_slain: int = 0
var first_crimson_triggered: bool = false
var best_combo_in_run: int = 0

# Active Combat State
var enemies: Array[Dictionary] = [] # {uid, def_id, name, hp, max_hp, ward, venom, vulnerable, intent_idx, steps_left, pattern, portrait, tint, tier, xp, gold, shards}
var reserve_waves: Array = [] # Array[Array[Dictionary]] {def_id, hp_mult, offset_steps}
var battle_wave_index: int = 1
var battle_wave_total: int = 1
var target_enemy_idx: int = 0
var in_combat: bool = false
var combat_won: bool = false
var run_defeated: bool = false
var run_victorious: bool = false
var newly_unlocked_milestones: Array[Dictionary] = []
var pending_chest_evolutions: int = 0
var _enemy_uid: int = 1
var defer_board_refill: bool = false # True during live UI play so BoardView animates every gravity fall (never pops gems in place!)
var _active_fx_cells: Dictionary = {} # Cells currently playing match FX — never silently overwritten/dropped mid-FX!
var _extra_cleared_cells: Array = [] # Extra cells cleared by Totems / Enemy Devour / Row-Beam / Skills for BoardView VFX!
var _extra_transmuted_cells: Array = [] # Cells intentionally dyed by active skills for explicit BoardView transmute VFX!
var _extra_special_forged_cells: Array = [] # Cells upgraded to special runes by relics/totems/skills for explicit BoardView forge VFX!


func start_run(meta_store: MetaStore, chosen_hero_id: String = "", chosen_ascension: int = 0, seed_value: int = 0) -> void:
	meta = meta_store
	hero_id = chosen_hero_id if not chosen_hero_id.is_empty() else meta.selected_hero
	ascension = clampi(chosen_ascension, 0, meta.highest_ascension_unlocked)
	rng.seed = seed_value if seed_value != 0 else int(Time.get_ticks_usec())
	var h := Catalog.hero_by_id(hero_id)
	run_active = true
	is_trial_mode = false
	trial_total_damage = 0
	trial_last_attack_damage = 0
	trial_recent_hits.clear()
	run_defeated = false
	run_victorious = false
	in_combat = false
	combat_won = false
	act_index = 1
	floors_cleared = 0
	newly_unlocked_milestones.clear()
	pending_chest_evolutions = 0

	var hp_bonus: int = meta.upgrade_level("hall_vitality") * 8
	max_hp = int(h.hp) + hp_bonus
	hp = max_hp
	ward = 0
	gold = 35 + meta.upgrade_level("runic_foundry") * 15
	shards_earned_run = 0
	xp = 0
	level = 1
	xp_next = _calc_xp_next(1)
	pending_level_ups = 0

	weapons = {str(h.starting_weapon): 1}
	passives = {}
	banished_ids = []
	relics = [str(h.starting_relic)]
	phoenix_used = false
	best_combo_in_run = 0

	# Equip hero's 3 signature Active Rune Skill cards!
	active_skills.clear()
	for sid_v in h.get("starting_skills", ["blood_cleave", "frost_bastion", "void_overdrive"]):
		add_rune_skill(str(sid_v))

	var astrolabe: int = meta.upgrade_level("fate_astrolabe")
	rerolls_left = 1 + astrolabe + (2 if has_relic("chronos_dice") else 0)
	banishes_left = 1 + astrolabe

	meta.stats["runs"] = int(meta.stats.get("runs", 0)) + 1
	meta.save_state()

	map_state = SpireMap.generate_act(1, rng.randi())


func start_trial(meta_store: MetaStore, chosen_hero_id: String = "", seed_value: int = 0) -> void:
	## Endless Sandbox Trial ("试炼"): single immortal training colossus with no HP bar,
	## never attacks and cannot be defeated, tracking every attack's damage and cumulative total!
	meta = meta_store
	hero_id = chosen_hero_id if not chosen_hero_id.is_empty() else meta.selected_hero
	ascension = 0
	rng.seed = seed_value if seed_value != 0 else int(Time.get_ticks_usec())
	var h := Catalog.hero_by_id(hero_id)
	run_active = true
	is_trial_mode = true
	trial_total_damage = 0
	trial_last_attack_damage = 0
	trial_recent_hits.clear()
	run_defeated = false
	run_victorious = false
	in_combat = true
	combat_won = false
	act_index = 1
	floors_cleared = 0
	newly_unlocked_milestones.clear()
	pending_chest_evolutions = 0
	map_state = {}
	current_node_type = SpireMap.NodeType.COMBAT

	var hp_bonus: int = meta.upgrade_level("hall_vitality") * 8
	max_hp = int(h.hp) + hp_bonus
	hp = max_hp
	ward = (16 if has_relic("mirror_bulwark") else 0)
	gold = 35 + meta.upgrade_level("runic_foundry") * 15
	shards_earned_run = 0
	xp = 0
	level = 1
	xp_next = _calc_xp_next(1)
	pending_level_ups = 0

	weapons = {str(h.starting_weapon): 1}
	passives = {}
	banished_ids = []
	relics = [str(h.starting_relic)]
	phoenix_used = false
	best_combo_in_run = 0

	active_skills.clear()
	for sid_v in h.get("starting_skills", ["blood_cleave", "frost_bastion", "void_overdrive"]):
		add_rune_skill(str(sid_v))
	for s_i in range(active_skills.size()):
		active_skills[s_i]["charge"] = mini(int(active_skills[s_i].max_charge), 2)

	var astrolabe: int = meta.upgrade_level("fate_astrolabe")
	rerolls_left = 1 + astrolabe + (2 if has_relic("chronos_dice") else 0)
	banishes_left = 1 + astrolabe

	enemies.clear()
	reserve_waves.clear()
	battle_wave_index = 1
	battle_wave_total = 1
	target_enemy_idx = 0
	frenzy_gauge = 35.0 if has_relic("frenzy_core") else 0.0
	frenzy_turns_left = 0
	heat_level = 0
	total_matches_in_battle = 0
	battle_damage_dealt = 0
	battle_gems_cleared = 0
	battle_best_combo = 1
	battle_enemies_slain = 0
	first_crimson_triggered = false
	first_gold_triggered = false
	last_victory_loot.clear()

	board.double_prism_relic = has_relic("alchemist_prism")
	board.setup(rng.randi(), h.gem_weights, 2 if has_relic("altar_sigil") else 0)
	if has_relic("void_heart"):
		board.last_matched_color = rng.randi_range(0, Board.COLOR_COUNT - 1)
	_spawn_enemy("trial_dummy", 1.0, 0)
	_apply_battle_start_relics()


func has_relic(id: String) -> bool:
	return relics.has(id)


func add_relic(id: String) -> bool:
	if id.is_empty() or relics.has(id):
		return false
	relics.append(id)
	if id == "chronos_dice":
		rerolls_left += 2
	elif id == "soul_magnet":
		for sk: Dictionary in active_skills:
			var sdef := Catalog.skill_by_id(str(sk.id))
			if not sdef.is_empty():
				sk["max_charge"] = maxi(4, int(sdef.cost) - 1)
	return true


func add_rune_skill(skill_id: String, replace_idx: int = -1) -> bool:
	var sdef := Catalog.skill_by_id(skill_id)
	if sdef.is_empty():
		return false
	for sk: Dictionary in active_skills:
		if str(sk.id) == skill_id:
			return false
	var m_cost := maxi(4, int(sdef.cost) - (1 if has_relic("soul_magnet") else 0))
	var entry := {"id": skill_id, "charge": 0, "max_charge": m_cost}
	if active_skills.size() < 3:
		active_skills.append(entry)
	elif replace_idx >= 0 and replace_idx < active_skills.size():
		active_skills[replace_idx] = entry
	else:
		active_skills[active_skills.size() - 1] = entry
	return true


func roll_unowned_skill() -> Dictionary:
	var owned: Dictionary = {}
	for sk: Dictionary in active_skills:
		owned[str(sk.id)] = true
	var pool: Array[Dictionary] = []
	for sdef: Dictionary in Catalog.RUNE_SKILLS:
		if not owned.has(str(sdef.id)):
			pool.append(sdef)
	if pool.is_empty():
		return {}
	return pool[rng.randi_range(0, pool.size() - 1)]


func can_cast_skill(idx: int) -> bool:
	if not in_combat or combat_won or run_defeated:
		return false
	if idx < 0 or idx >= active_skills.size():
		return false
	var sk: Dictionary = active_skills[idx]
	return int(sk.charge) >= int(sk.max_charge)


func _charge_skills_from_matches(counts: Array, altar_hits: int, violet_bonus: int = 0) -> void:
	var violet_n := int(counts[Catalog.Gem.VIOLET]) if counts.size() > Catalog.Gem.VIOLET else 0
	var universal_add := int(floor(float(violet_n) * 0.75)) + violet_bonus + (altar_hits * 2 if has_relic("altar_sigil") else altar_hits)
	for sk: Dictionary in active_skills:
		var sdef := Catalog.skill_by_id(str(sk.id))
		if sdef.is_empty():
			continue
		var cgem := int(sdef.cost_gem)
		var matched_n := int(counts[cgem]) if (cgem >= 0 and cgem < counts.size()) else 0
		var gain := matched_n + universal_add
		if gain > 0:
			sk["charge"] = mini(int(sk.max_charge), int(sk.charge) + gain)


func _charge_all_skills(amount: int) -> void:
	for sk: Dictionary in active_skills:
		sk["charge"] = mini(int(sk.max_charge), int(sk.charge) + amount)


func cast_active_skill(idx: int) -> Dictionary:
	## Executes a charged Active Rune Skill card WITHOUT consuming an enemy step!
	## Returns a standard combat report so ArenaView & BoardView animate causal impacts identically!
	if not can_cast_skill(idx):
		return {"valid": false}
	var sk: Dictionary = active_skills[idx]
	var sdef := Catalog.skill_by_id(str(sk.id))
	if sdef.is_empty():
		return {"valid": false}
	sk["charge"] = 0

	var pre_enemies: Array[Dictionary] = []
	for e: Dictionary in enemies:
		pre_enemies.append(e.duplicate())
	var pre_hero_hp := hp
	var pre_hero_ward := ward
	var hit_events: Array = []
	var announcements: Array[String] = ["圣痕解放：「%s」！" % str(sdef.name)]
	var entered_frenzy := false
	var board_changed := false
	_extra_cleared_cells.clear()
	_extra_transmuted_cells.clear()
	_extra_special_forged_cells.clear()
	var skill_mult := 1.0 + float(passive_level("storm_capacitor")) * 0.22 + float(meta.upgrade_level("runic_foundry")) * 0.15
	_ensure_valid_target()

	# Synergy passives on casting ANY active skill card!
	if passive_level("storm_capacitor") > 0:
		if _add_frenzy(10.0):
			entered_frenzy = true
	if passive_level("vital_heart") > 0:
		heal_hero(3 * passive_level("vital_heart"))
	if weapon_level("blood_chalice") > 0:
		heal_hero(4 + weapon_level("blood_chalice") * 2)

	match str(sk.id):
		"blood_cleave":
			var dmg := int(round(42.0 * skill_mult))
			if not living_enemies().is_empty():
				_ensure_valid_target()
				_deal_damage_to_enemy(enemies[target_enemy_idx], dmg, hit_events, "血刃顺劈", Color("#d9382e"), true, true)
			for tp: Vector2i in board.transmute_gems(Catalog.Gem.CRIMSON, 4):
				_extra_transmuted_cells.append({"pos": tp, "color": Catalog.Gem.CRIMSON})
			board_changed = true
		"crimson_cross":
			var cres := board.detonate_center_cross(not defer_board_refill)
			for p_v in cres.get("positions", []):
				_extra_cleared_cells.append({"pos": p_v, "color": Catalog.Gem.CRIMSON})
			board_changed = true
			var dmg := int(round((28.0 + float(int(cres.cleared)) * 1.4) * skill_mult))
			for foe: Dictionary in living_enemies():
				_deal_damage_to_enemy(foe, dmg, hit_events, "绯红十字", Color("#e64a38"), true, true)
		"frost_bastion":
			var w_gain := int(round(26.0 * (1.0 + float(passive_level("iron_thorns")) * 0.20) * skill_mult))
			ward += w_gain
			if not living_enemies().is_empty():
				_ensure_valid_target()
				var delay_steps := 2 if has_relic("lunar_hourglass") else 1
				var tgt := enemies[target_enemy_idx]
				tgt.steps_left = int(tgt.steps_left) + delay_steps
			for fp: Vector2i in board.spawn_special_gems(Board.Special.LIGHTNING, 1):
				_extra_special_forged_cells.append({"pos": fp, "special": Board.Special.LIGHTNING})
			board_changed = true
		"shield_slam":
			ward += int(round(14.0 * (1.0 + float(passive_level("iron_thorns")) * 0.20)))
			var dmg := maxi(24, int(round(float(ward) * 1.6 * skill_mult)))
			if not living_enemies().is_empty():
				_ensure_valid_target()
				_deal_damage_to_enemy(enemies[target_enemy_idx], dmg, hit_events, "壁垒震荡", Color("#66b8e0"), true, true)
		"venom_catalyst":
			if not living_enemies().is_empty():
				_ensure_valid_target()
				var tgt := enemies[target_enemy_idx]
				var add_v := maxi(6, int(tgt.venom))
				tgt.venom = int(tgt.venom) + add_v
				var dmg := int(round(float(int(tgt.venom)) * 1.35 * skill_mult))
				_deal_damage_to_enemy(tgt, dmg, hit_events, "剧毒催化", Color("#3ea97f"), false, true)
		"blight_purge":
			for foe: Dictionary in living_enemies():
				foe.venom = int(foe.venom) + maxi(6, int(round(6.0 * skill_mult)))
				foe.vulnerable = int(foe.vulnerable) + 1
				_deal_damage_to_enemy(foe, int(round(14.0 * skill_mult)), hit_events, "冥巫瘟疫", Color("#52c994"), false, true)
			var pur := board.purify_board()
			if pur > 0:
				ward += pur * 4
			board_changed = true
		"solar_transmute":
			heal_hero(14)
			grant_gold(20)
			for fp: Vector2i in board.spawn_special_gems(Board.Special.BOMB, 2):
				_extra_special_forged_cells.append({"pos": fp, "special": Board.Special.BOMB})
			board_changed = true
		"void_overdrive":
			var dmg := int(round(26.0 * skill_mult))
			for foe: Dictionary in living_enemies():
				foe.vulnerable = int(foe.vulnerable) + 2
				_deal_damage_to_enemy(foe, dmg, hit_events, "虚空过载", Color("#9d6bc9"), true, true)
			for fp: Vector2i in board.spawn_special_gems(Board.Special.PRISM, 1):
				_extra_special_forged_cells.append({"pos": fp, "special": Board.Special.PRISM})
			board_changed = true
		"arcane_rewind":
			board.purify_board()
			board.reshuffle()
			var target_col := Catalog.Gem.CRIMSON
			for o_sk: Dictionary in active_skills:
				if str(o_sk.id) != "arcane_rewind" and int(o_sk.charge) < int(o_sk.max_charge):
					target_col = int(Catalog.skill_by_id(str(o_sk.id)).cost_gem)
					break
			for tp: Vector2i in board.transmute_gems(target_col, 5):
				_extra_transmuted_cells.append({"pos": tp, "color": target_col})
			board_changed = true
		"berserk_blood":
			hp = maxi(1, hp - 8)
			heat_level = mini(5, heat_level + 2)
			if _add_frenzy(45.0):
				entered_frenzy = true
			if not living_enemies().is_empty():
				_ensure_valid_target()
				_deal_damage_to_enemy(enemies[target_enemy_idx], int(round(36.0 * skill_mult)), hit_events, "破日狂怒", Color("#d96528"), true, true)

	# Escalate Heat on casting an active skill!
	heat_level = mini(5, heat_level + 1)

	# Check Boss Phase 2 & Victory cleanly
	var boss_phase2_uid := _check_boss_phase2(announcements)
	var boss_phase2_ward_after := 0
	if boss_phase2_uid >= 0:
		for foe: Dictionary in enemies:
			if int(foe.uid) == boss_phase2_uid:
				boss_phase2_ward_after = int(foe.ward)
				break
	var enemies_stunned := 0
	for h_it: Dictionary in hit_events:
		if bool(h_it.get("charge_broken", false)):
			enemies_stunned += 1
	if enemies_stunned > 0:
		announcements.append("圣痕破招！敌方陷入眩晕与易伤！")

	var wave_spawned := false
	if living_enemies().is_empty() and not combat_won and not run_defeated:
		if _try_spawn_next_wave(announcements):
			wave_spawned = true
		else:
			_finish_combat_victory(announcements)

	if is_trial_mode and not hit_events.is_empty():
		var sk_dmg := 0
		for h_ev: Dictionary in hit_events:
			var a := int(h_ev.get("amount", 0))
			if a > 0:
				sk_dmg += a
		if sk_dmg > 0:
			trial_last_attack_damage = sk_dmg
			trial_recent_hits.append(sk_dmg)
			if trial_recent_hits.size() > 6:
				trial_recent_hits.pop_front()

	var rep := _build_swap_report({"totems_triggered": []}, hit_events, announcements, entered_frenzy, [], boss_phase2_uid, boss_phase2_ward_after, wave_spawned, pre_enemies, pre_hero_hp, pre_hero_ward, hp, ward, enemies_stunned, 0, [])
	rep["skill_cast_id"] = str(sk.id)
	rep["board_changed"] = board_changed
	rep["extra_board_cleared"] = _extra_cleared_cells.duplicate()
	rep["extra_board_transmuted"] = _extra_transmuted_cells.duplicate()
	rep["extra_board_special_forged"] = _extra_special_forged_cells.duplicate()
	_extra_cleared_cells.clear()
	_extra_transmuted_cells.clear()
	_extra_special_forged_cells.clear()
	return rep


func passive_level(id: String) -> int:
	return int(passives.get(id, 0))


func weapon_level(id: String) -> int:
	return int(weapons.get(id, 0))


func _calc_xp_next(lv: int) -> int:
	# Earned progression curve: Floor 1 fills ~65% bar, Lv2 pops mid-Floor 2, ~Lv4 at Act 1 Boss, ~Lv9-10 by Act 3 finale
	var l := float(lv - 1)
	var base := int(round(195.0 + l * 82.0 + pow(l, 1.52) * 18.0))
	if has_relic("soul_magnet"):
		base = int(round(float(base) * 0.85))
	return maxi(80, base)


func grant_xp(amount: int) -> int:
	var mult := 1.0 + float(passive_level("gilded_greed")) * 0.25
	var final_xp := maxi(1, int(round(float(amount) * mult)))
	xp += final_xp
	var gained_levels := 0
	while xp >= xp_next:
		xp -= xp_next
		level += 1
		xp_next = _calc_xp_next(level)
		pending_level_ups += 1
		gained_levels += 1
	return gained_levels


func grant_gold(amount: int) -> int:
	var mult := 1.0 + float(passive_level("gilded_greed")) * 0.25
	var final_gold := maxi(0, int(round(float(amount) * mult)))
	gold += final_gold
	return final_gold


func heal_hero(amount: int) -> int:
	var mult := 1.0 + float(passive_level("vital_heart")) * 0.25
	var total := maxi(1, int(round(float(amount) * mult)))
	var before := hp
	hp = mini(max_hp, hp + total)
	var overheal := (before + total) - max_hp
	if overheal > 0 and weapon_level("blood_chalice") >= 6:
		ward += overheal
	return hp - before


func can_enter_node(node_id: String) -> bool:
	return map_state.get("available_ids", []).has(node_id)


func enter_map_node(node_id: String) -> Dictionary:
	if not can_enter_node(node_id):
		return {"ok": false}
	var node: Dictionary = map_state.nodes[node_id]
	node.visited = true
	map_state.current_node_id = node_id
	map_state.available_ids = node.next.duplicate()
	current_node_type = int(node.type)
	floors_cleared += 1

	match current_node_type:
		SpireMap.NodeType.COMBAT, SpireMap.NodeType.ELITE, SpireMap.NodeType.BOSS:
			_start_battle(current_node_type)
			return {"ok": true, "screen": "combat", "node": node}
		SpireMap.NodeType.EVENT:
			var ev: Dictionary = Catalog.EVENTS[rng.randi_range(0, Catalog.EVENTS.size() - 1)]
			return {"ok": true, "screen": "event", "node": node, "event": ev}
		SpireMap.NodeType.SHRINE:
			return {"ok": true, "screen": "shrine", "node": node}
		SpireMap.NodeType.SHOP:
			return {"ok": true, "screen": "shop", "node": node, "stock": _generate_shop_stock()}
		SpireMap.NodeType.TREASURE:
			var relic := _roll_unowned_relic()
			var shards := 12 + act_index * 6
			shards_earned_run += shards
			meta.add_shards(shards)
			if not relic.is_empty():
				add_relic(str(relic.id))
			var evo := try_trigger_evolution()
			return {"ok": true, "screen": "treasure", "node": node, "relic": relic, "shards": shards, "evolution": evo}
	return {"ok": true, "screen": "map"}


func _start_battle(node_type: int) -> void:
	in_combat = true
	combat_won = false
	enemies.clear()
	reserve_waves.clear()
	battle_wave_index = 1
	battle_wave_total = 1
	target_enemy_idx = 0
	ward = (16 if has_relic("mirror_bulwark") else 0) + passive_level("iron_thorns") * 6
	frenzy_gauge = 35.0 if has_relic("frenzy_core") else 0.0
	frenzy_turns_left = 0
	heat_level = 0
	total_matches_in_battle = 0
	battle_damage_dealt = 0
	battle_gems_cleared = 0
	battle_best_combo = 1
	battle_enemies_slain = 0
	first_crimson_triggered = false
	first_gold_triggered = false
	pending_chest_evolutions = 0
	last_victory_loot.clear()

	# Start each battle with a warm partial charge (+2) on skills so active play kicks in by swap 2!
	for s_i in range(active_skills.size()):
		var sk: Dictionary = active_skills[s_i]
		sk["charge"] = mini(int(sk.max_charge), 2)
	if has_relic("chronos_dice") and not active_skills.is_empty():
		var r_idx := rng.randi_range(0, active_skills.size() - 1)
		active_skills[r_idx]["charge"] = int(active_skills[r_idx].max_charge)

	var h := Catalog.hero_by_id(hero_id)
	board.double_prism_relic = has_relic("alchemist_prism")
	board.setup(rng.randi(), h.gem_weights, 2 if has_relic("altar_sigil") else 0)
	if has_relic("void_heart"):
		board.last_matched_color = rng.randi_range(0, Board.COLOR_COUNT - 1)

	var act_def: Dictionary = Catalog.ACTS[clampi(act_index - 1, 0, Catalog.ACTS.size() - 1)]
	var asc_hp_mult := 1.0 + float(ascension) * 0.16
	var floor_in_act := clampi(((floors_cleared - 1) % 11), 0, 10)
	var floor_scale := 1.0 + float(floor_in_act) * 0.055
	var pool: Array = act_def.enemies

	if node_type == SpireMap.NodeType.BOSS:
		# Act Boss + 1-2 vanguard guards so Boss fights feel grand and tactical!
		_spawn_enemy(str(act_def.boss), asc_hp_mult, 0)
		var guard_count := 1 if act_index == 1 else 2
		for g_i in range(guard_count):
			var gid: String = str(pool[rng.randi_range(0, pool.size() - 1)])
			_spawn_enemy(gid, asc_hp_mult * 0.72, 1 + g_i)
	elif node_type == SpireMap.NodeType.ELITE:
		# Elite Guardian + 1-2 flankers (3 units in Act 2-3!)
		_spawn_enemy(str(act_def.elites[0]), asc_hp_mult * floor_scale, 0)
		var escorts := 1 if act_index == 1 else 2
		for e_i in range(escorts):
			var eid: String = str(pool[rng.randi_range(0, pool.size() - 1)])
			_spawn_enemy(eid, asc_hp_mult * floor_scale * 0.70, 1 + e_i)
	else:
		# Normal Combat: 2 enemies from Floor 1, scaling to 3 enemies + Wave 2 reinforcement in mid/late Spire!
		var count := 3 if (act_index >= 3 or (act_index == 2 and floor_in_act >= 4) or (act_index == 1 and floor_in_act >= 6)) else 2
		var pack_mult := 0.84 if count == 2 else (0.86 if act_index >= 3 else 0.78)
		for i in range(count):
			var eid: String = str(pool[rng.randi_range(0, pool.size() - 1)])
			_spawn_enemy(eid, asc_hp_mult * floor_scale * pack_mult, i % 2)
		# Multi-wave reinforcement squad on deeper normal floors so fights last a satisfying 8-13 swaps!
		if floor_in_act >= 3 or act_index >= 2:
			var wave2: Array = []
			var w2_count := 2 if act_index == 1 else 3
			var w2_mult := 0.82 if w2_count == 2 else (0.84 if act_index >= 3 else 0.76)
			for i in range(w2_count):
				var rid: String = str(pool[rng.randi_range(0, pool.size() - 1)])
				wave2.append({"def_id": rid, "hp_mult": asc_hp_mult * floor_scale * w2_mult, "step_offset": i % 2})
			reserve_waves.append(wave2)
			battle_wave_total = 1 + reserve_waves.size()

	_apply_battle_start_relics()


func _apply_battle_start_relics() -> void:
	if has_relic("witch_chalice") or has_relic("curse_eater"):
		for e: Dictionary in enemies:
			if int(e.hp) > 0:
				e.venom = int(e.venom) + 4


func _try_spawn_next_wave(announcements: Array[String]) -> bool:
	if reserve_waves.is_empty():
		return false
	var next_specs: Array = reserve_waves.pop_front()
	battle_wave_index += 1
	enemies.clear()
	target_enemy_idx = 0
	for spec: Dictionary in next_specs:
		_spawn_enemy(str(spec.def_id), float(spec.hp_mult), int(spec.get("step_offset", 0)))
	_apply_battle_start_relics()
	announcements.append("增援波次抵达（第 %d / %d 波）！" % [battle_wave_index, battle_wave_total])
	return true


func _spawn_enemy(def_id: String, hp_mult: float, step_offset: int = 0) -> void:
	var def: Dictionary = Catalog.ENEMIES[def_id]
	var e_hp := maxi(30, int(round(float(def.hp) * hp_mult)))
	var e_ward := int(round(float(def.get("start_ward", 0)) * hp_mult))
	var first_intent: Dictionary = def.pattern[0]
	var delay := (1 if has_relic("lunar_hourglass") else 0) + step_offset
	var foe := {
		"uid": _enemy_uid,
		"def_id": def_id,
		"name": str(def.name),
		"hp": e_hp,
		"max_hp": e_hp,
		"ward": e_ward,
		"venom": 0,
		"vulnerable": 0,
		"phase2_triggered": false,
		"charging": false,
		"charge_break_left": 0,
		"charge_break_max": 0,
		"stunned": false,
		"intent_idx": 0,
		"steps_left": int(first_intent.steps) + delay,
		"pattern": def.pattern,
		"portrait": str(def.portrait),
		"tint": def.get("tint", Color.WHITE),
		"tier": str(def.tier),
		"immortal": bool(def.get("immortal", false)),
		"trait": str(def.get("trait", "")),
		"trait_name": str(def.get("trait_name", "")),
		"trait_desc": str(def.get("trait_desc", "")),
		"xp": int(def.xp),
		"gold": int(def.gold),
		"shards": int(def.get("shards", 4 if def.tier == "normal" else 14))
	}
	_init_enemy_intent_state(foe, first_intent)
	enemies.append(foe)
	_enemy_uid += 1


func _init_enemy_intent_state(foe: Dictionary, intent: Dictionary) -> void:
	if str(intent.get("type", "")) == "charge_attack":
		var asc_brk := 1.0 + float(ascension) * 0.14
		var b_hp := maxi(45, int(round(float(intent.get("break_hp", 80)) * asc_brk)))
		foe["charging"] = true
		foe["charge_break_left"] = b_hp
		foe["charge_break_max"] = b_hp
	else:
		foe["charging"] = false
		foe["charge_break_left"] = 0
		foe["charge_break_max"] = 0
	if str(intent.get("type", "")) == "beam_row":
		board.threatened_row = rng.randi_range(1, Board.ROWS - 2)
		foe["beam_row"] = board.threatened_row
	else:
		foe["beam_row"] = -1


func is_last_stand() -> bool:
	return in_combat and hp > 0 and float(hp) / maxf(1.0, float(max_hp)) <= 0.35


func current_enemy_intent(enemy: Dictionary) -> Dictionary:
	var pattern: Array = enemy.pattern
	return pattern[int(enemy.intent_idx) % pattern.size()]


func living_enemies() -> Array[Dictionary]:
	var alive: Array[Dictionary] = []
	for e: Dictionary in enemies:
		if int(e.hp) > 0:
			alive.append(e)
	return alive


func _ensure_valid_target() -> void:
	if enemies.is_empty():
		return
	if target_enemy_idx >= 0 and target_enemy_idx < enemies.size() and int(enemies[target_enemy_idx].hp) > 0:
		return
	for i in range(enemies.size()):
		if int(enemies[i].hp) > 0:
			target_enemy_idx = i
			return


func _damage_multiplier(is_crit_roll: bool = true) -> Dictionary:
	var mult := 1.0
	if frenzy_turns_left > 0:
		mult *= 1.45
	if heat_level > 0:
		mult *= (1.0 + float(mini(5, heat_level)) * 0.05)
	if is_last_stand():
		mult *= 1.25 # Last Stand Adrenaline (HP <= 35%): +25% damage & +18% crit!
	if has_relic("midas_idol"):
		mult *= (1.0 + float(gold) / 1000.0)
	mult *= (1.0 + float(passive_level("prism_split")) * 0.16)
	var crit_chance := 0.08 + float(passive_level("crit_oculus")) * 0.10 + float(mini(5, heat_level)) * 0.02 + (0.18 if is_last_stand() else 0.0)
	var is_crit := is_crit_roll and rng.randf() < crit_chance
	if is_crit:
		var crit_mult := 1.55 + float(passive_level("crit_oculus")) * 0.18
		mult *= crit_mult
	return {"mult": mult, "crit": is_crit}


func _deal_damage_to_enemy(enemy: Dictionary, raw_amount: int, hit_events: Array, source: String, color: Color, allow_crit: bool = true, pierce_shell: bool = false, force_crit: bool = false) -> int:
	if int(enemy.hp) <= 0 or raw_amount <= 0:
		return 0
	var mod := _damage_multiplier(allow_crit)
	var is_crit_hit: bool = force_crit or bool(mod.crit)
	var mult_val: float = float(mod.mult)
	if force_crit and not bool(mod.crit):
		mult_val *= (1.55 + float(passive_level("crit_oculus")) * 0.18)
	var dmg := float(raw_amount) * mult_val
	# Iron-Shell puzzle trait: ordinary 3-match physical strikes deal 60% damage; skills/venom/specials pierce 100%!
	var is_venom_or_special := pierce_shell or source.contains("毒") or source.contains("瘟疫") or source.contains("爆破") or source.contains("秘雷") or source.contains("陨") or source.contains("图腾")
	if str(enemy.get("trait", "")) == "iron_shell" and not is_venom_or_special:
		dmg *= 0.62
	if int(enemy.vulnerable) > 0:
		dmg *= 1.35
	if bool(enemy.get("stunned", false)):
		dmg *= 1.25 # Broken/Stunned foes take +25% punish damage!
	var is_immortal := bool(enemy.get("immortal", false))
	var final_dmg := maxi(1, int(round(dmg)))
	var prev_hp := int(enemy.hp)
	var prev_ward := int(enemy.ward)
	var absorbed := mini(prev_ward, final_dmg)
	enemy.ward = prev_ward - absorbed
	var ward_broken := prev_ward > 0 and int(enemy.ward) == 0
	var hp_dmg := final_dmg - absorbed
	if is_immortal:
		# Trial dummy can never be defeated: keep HP intact and record every hit's damage!
		enemy.hp = int(enemy.max_hp)
		trial_total_damage += final_dmg
	else:
		enemy.hp = maxi(0, prev_hp - hp_dmg)
	battle_damage_dealt += final_dmg
	# Interruptible Charge Break-Stun check!
	var charge_broken := false
	if not is_immortal and int(enemy.hp) > 0 and bool(enemy.get("charging", false)):
		var brk_dmg := final_dmg + (20 if (has_relic("obsidian_fang") and pierce_shell) else 0)
		var brk_left := maxi(0, int(enemy.get("charge_break_left", 0)) - brk_dmg)
		enemy["charge_break_left"] = brk_left
		if brk_left <= 0:
			charge_broken = true
			enemy["charging"] = false
			enemy["stunned"] = true
			enemy.steps_left = 1
			enemy.vulnerable = int(enemy.vulnerable) + 1
			_add_frenzy(12.0)
	if is_crit_hit and has_relic("eclipse_lens"):
		enemy.vulnerable = int(enemy.vulnerable) + 1
		_add_frenzy(10.0)
		if rng.randf() < 0.35:
			for fp: Vector2i in board.spawn_special_gems(Board.Special.BOMB, 1, _active_fx_cells):
				_extra_special_forged_cells.append({"pos": fp, "special": Board.Special.BOMB})
	if is_crit_hit and passive_level("crit_oculus") > 0:
		_charge_all_skills(1)
	# Reaper Scythe execute (never executes immortal trial dummy!)
	if not is_immortal and int(enemy.hp) > 0 and has_relic("reaper_scythe") and str(enemy.tier) != "boss":
		if float(enemy.hp) / float(enemy.max_hp) <= 0.20:
			hp_dmg += int(enemy.hp)
			enemy.hp = 0
			source = "处决！"
			_charge_all_skills(2)
	hit_events.append({
		"enemy_uid": int(enemy.uid), "amount": final_dmg, "crit": is_crit_hit,
		"source": source, "color": color, "killed": (not is_immortal) and int(enemy.hp) <= 0,
		"ward_absorbed": absorbed, "ward_broken": ward_broken, "charge_broken": charge_broken,
		"hp_dmg": hp_dmg,
		"hp_before": prev_hp, "hp_after": int(enemy.hp),
		"ward_before": prev_ward, "ward_after": int(enemy.ward),
		"charge_break_after": int(enemy.get("charge_break_left", 0))
	})
	if not is_immortal and int(enemy.hp) <= 0:
		_on_enemy_killed(enemy, hit_events)
	return final_dmg


func _on_enemy_killed(enemy: Dictionary, hit_events: Array) -> void:
	battle_enemies_slain += 1
	grant_xp(int(enemy.xp))
	grant_gold(int(enemy.gold))
	var sh := int(enemy.shards)
	shards_earned_run += sh
	meta.add_shards(sh)
	if has_relic("vampiric_sigil"):
		heal_hero(6)
		_charge_all_skills(1)
		_add_frenzy(10.0)
	if passive_level("blight_vial") > 0:
		for other: Dictionary in living_enemies():
			other.venom = int(other.venom) + 3
			break
	if str(enemy.tier) == "elite":
		meta.stats["elites_slain"] = int(meta.stats.get("elites_slain", 0)) + 1
		if int(meta.stats.elites_slain) >= 3:
			var m: Dictionary = meta.complete_milestone("elites_3")
			if not m.is_empty():
				newly_unlocked_milestones.append(m)
		pending_chest_evolutions += 1
	elif str(enemy.tier) == "boss":
		pending_chest_evolutions += 1
	# Hydra Plague venom contagion on kill!
	if weapon_level("serpent_hex") >= 6 and int(enemy.venom) > 0:
		for other: Dictionary in living_enemies():
			other.venom = int(other.venom) + int(enemy.venom)
			hit_events.append({"enemy_uid": int(other.uid), "amount": 0, "crit": false, "source": "瘟疫传染", "color": Color("#2dd4bf"), "killed": false})


func _add_frenzy(amount: float) -> bool:
	if frenzy_turns_left > 0:
		return false
	var mult := 1.0 + float(passive_level("frenzy_furnace")) * 0.22 + float(meta.upgrade_level("frenzy_brazier")) * 0.12
	frenzy_gauge = minf(100.0, frenzy_gauge + amount * mult)
	if frenzy_gauge >= 100.0:
		frenzy_gauge = 0.0
		var brazier: int = meta.upgrade_level("frenzy_brazier")
		var bonus_turns := (1 if brazier >= 3 else 0) + (1 if brazier >= 5 else 0) + mini(2, passive_level("frenzy_furnace"))
		frenzy_turns_left = 2 + bonus_turns
		if passive_level("frenzy_furnace") > 0:
			_charge_all_skills(99)
		return true
	return false


func perform_swap(a: Vector2i, b: Vector2i) -> Dictionary:
	if not in_combat or combat_won or run_defeated:
		return {"valid": false}
	var swap_res := board.execute_swap(a, b)
	if not bool(swap_res.get("valid", false)):
		return {"valid": false}
	return resolve_match_payload(swap_res, true)


func resolve_match_payload(swap_res: Dictionary, advance_enemy_step: bool = true, extra_busy_cells: Dictionary = {}) -> Dictionary:
	## Resolves combat effects for either a full synchronous `execute_swap` OR an individual
	## live concurrent match/cascade wave (`advance_enemy_step = true` on player swap, `false` on auto-cascade).
	if not in_combat or combat_won or run_defeated:
		return {"valid": false}
	# Snapshot pre-swap enemies & hero stats so the Arena View can hold presentation state
	# until the exact frame each strike / counter-attack connects (zero premature HP spoilers!)
	var pre_enemies: Array[Dictionary] = []
	for e: Dictionary in enemies:
		pre_enemies.append(e.duplicate())
	var pre_hero_hp := hp
	var pre_hero_ward := ward
	if advance_enemy_step:
		total_matches_in_battle += 1
	battle_gems_cleared += int(swap_res.get("total_cleared", 0))
	var cascades := maxi(1, int(swap_res.get("cascades", 1)))
	if cascades > battle_best_combo:
		battle_best_combo = cascades
	if cascades > best_combo_in_run:
		best_combo_in_run = cascades
	if cascades > int(meta.stats.get("best_combo", 0)):
		meta.stats["best_combo"] = cascades
	if cascades >= 6:
		var m: Dictionary = meta.complete_milestone("combo_6")
		if not m.is_empty():
			newly_unlocked_milestones.append(m)

	var hit_events: Array = []
	var announcements: Array[String] = []
	var counts: Array = swap_res.color_counts
	var altar_hits := int(swap_res.get("altar_hits", 0))
	var altar_mult := (2.0 if has_relic("altar_sigil") else 1.55) if altar_hits > 0 else 1.0
	var altar_force_crit := altar_hits > 0 and has_relic("void_heart")
	var combo_mult := (1.0 + float(maxi(0, cascades - 1)) * 0.24) * altar_mult
	var is_big_group := int(swap_res.max_group_size) >= 4
	var four_bonus := 1.35 if (is_big_group and has_relic("obsidian_fang")) else 1.0
	var was_frenzy := frenzy_turns_left > 0
	var entered_frenzy := false
	var board_mutated := false
	# Protect ALL currently busy/FX/swapping/falling cells from silent overwrites or premature instant gravity!
	_active_fx_cells.clear()
	_extra_cleared_cells.clear()
	_extra_transmuted_cells.clear()
	_extra_special_forged_cells.clear()
	if defer_board_refill:
		for bp in extra_busy_cells.keys():
			_active_fx_cells[bp] = true
		for cl_fx: Dictionary in swap_res.get("cleared", []):
			_active_fx_cells[cl_fx.pos] = true

	_ensure_valid_target()
	if altar_hits > 0:
		announcements.append("圣坛共鸣！本次消除威力 ×%.1f 并额外充能！" % altar_mult)

	# 0. Charge Active Rune Skill Cards from matched colors + Violet universal mana + Altar bonus!
	var v_bonus := 1 if (int(counts[Catalog.Gem.VIOLET]) > 0 and weapon_level("void_lightning") > 0) else 0
	_charge_skills_from_matches(counts, altar_hits, v_bonus)

	# 1. Doom-Curse Defusal reward + Curse Eater backlash + legacy Cursed backlash
	var doom_defused := int(swap_res.get("doom_defused", 0))
	if doom_defused > 0:
		if _add_frenzy(float(doom_defused) * 6.0):
			entered_frenzy = true
		if has_relic("curse_eater") and not living_enemies().is_empty():
			var ce_dmg := doom_defused * 38
			for foe: Dictionary in living_enemies():
				_deal_damage_to_enemy(foe, ce_dmg, hit_events, "诅咒反噬", Color("#3ea97f"), false, true)
			announcements.append("诅咒吞噬者反噬 ×%d！反甩 %d 爆伤！" % [doom_defused, ce_dmg])
		else:
			announcements.append("拆弹成功 ×%d！化解厄运危机！" % doom_defused)
	if int(swap_res.get("cursed_matched", 0)) > 0:
		var curse_dmg := int(swap_res.cursed_matched) * 5
		_damage_hero(curse_dmg, announcements)

	# 2. Match-4+ & Cascade Relics (Blood Alchemy, Lightning Rod, Gravity Breaker)
	#    Never silently repaint unrelated stationary gems on passive match resolution!
	if is_big_group and has_relic("blood_alchemy"):
		if _add_frenzy(10.0):
			entered_frenzy = true
		if not living_enemies().is_empty():
			_ensure_valid_target()
			_deal_damage_to_enemy(enemies[target_enemy_idx], 18, hit_events, "染血炼金", Color("#d9382e"), true, true, altar_force_crit)
	if has_relic("lightning_rod") and advance_enemy_step and total_matches_in_battle % 4 == 0:
		var lr_forged := board.spawn_special_gems(Board.Special.LIGHTNING, 1, _active_fx_cells)
		for fp: Vector2i in lr_forged:
			_extra_special_forged_cells.append({"pos": fp, "special": Board.Special.LIGHTNING})
		if not lr_forged.is_empty():
			board_mutated = true
			announcements.append("引雷法杖锻造了闪电符石！")
	if cascades >= 3 and has_relic("gravity_breaker"):
		var gres := board.detonate_row(Board.ROWS - 1, not defer_board_refill, _active_fx_cells)
		if int(gres.cleared) > 0:
			for p_v in gres.get("positions", []):
				_extra_cleared_cells.append({"pos": p_v, "color": Catalog.Gem.AZURE})
			board_mutated = true
			ward += int(gres.cleared) * 2
			announcements.append("重力逆转！引爆底行并转化为 +%d 护盾！" % (int(gres.cleared) * 2))

	# 3. Resolve Polarized 5-Gem Roles (Clean, distinct strategic identities!)
	# CRIMSON: Pure High-Impact Physical Strike + Pyre Daggers
	var red := int(counts[Catalog.Gem.CRIMSON])
	if red > 0 and not living_enemies().is_empty():
		_ensure_valid_target()
		var base_strike := int(round(float(red) * 4.4 * combo_mult * four_bonus))
		_deal_damage_to_enemy(enemies[target_enemy_idx], base_strike, hit_events, "赤焰", Color("#d9382e"), true, false, altar_force_crit)
		if not first_crimson_triggered and has_relic("blood_compass"):
			first_crimson_triggered = true
			_ensure_valid_target()
			if not living_enemies().is_empty():
				_deal_damage_to_enemy(enemies[target_enemy_idx], 18, hit_events, "伏击！", Color("#ff766b"), true, true, altar_force_crit)
		var wlv := weapon_level("crimson_daggers")
		if wlv > 0:
			var wdmg := int(round(float(10 + (wlv - 1) * 5) * combo_mult))
			if wlv >= 6:
				announcements.append("冥火千刃狱降临！")
				for foe: Dictionary in living_enemies():
					_deal_damage_to_enemy(foe, int(round(float(wdmg) * 1.32)), hit_events, "千刃狱", Color("#d9382e"), true, true, altar_force_crit)
			else:
				var hits := 1 + mini(2, passive_level("prism_split")) + (1 if is_big_group else 0)
				for h_i in range(hits):
					_ensure_valid_target()
					if not living_enemies().is_empty():
						var big_crit := altar_force_crit or (is_big_group and passive_level("prism_split") > 0 and h_i == hits - 1)
						_deal_damage_to_enemy(enemies[target_enemy_idx], int(round(float(wdmg) / float(maxi(1, hits - (1 if is_big_group else 0))) * 1.15)), hit_events, "飞刃", Color("#e65c4f"), true, is_big_group, big_crit)

	# AZURE: Pure Fortress Ward + Crescent Aegis (Shield-scaling counter-slash!)
	var blue := int(counts[Catalog.Gem.AZURE])
	if blue > 0:
		var ward_mult := 1.0 + float(passive_level("iron_thorns")) * 0.20
		var gained_ward := int(round(float(blue) * 3.8 * combo_mult * ward_mult))
		if is_big_group and has_relic("mirror_bulwark"):
			gained_ward += 10
		var wlv := weapon_level("lunar_aegis")
		if wlv >= 6:
			gained_ward = int(round(float(gained_ward) * 1.65))
			announcements.append("月蚀天壁展开！")
			for foe: Dictionary in living_enemies():
				var cap := int(current_enemy_intent(foe).steps) + 1
				foe.steps_left = mini(cap, int(foe.steps_left) + 1)
		elif wlv > 0:
			gained_ward += 4 + wlv * 2
		ward += gained_ward
		if wlv > 0 and not living_enemies().is_empty():
			_ensure_valid_target()
			var shield_dmg := 6 + wlv * 3 + int(round(float(ward) * 0.35))
			_deal_damage_to_enemy(enemies[target_enemy_idx], shield_dmg, hit_events, "月牙斩", Color("#4fa2c9"), true, true, altar_force_crit)

	# JADE: Armor-Piercing Stacking Venom + Viper Hex
	var green := int(counts[Catalog.Gem.JADE])
	if green > 0 and not living_enemies().is_empty():
		_ensure_valid_target()
		var v_mult := 1.0 + float(passive_level("blight_vial")) * 0.22
		var stacks := maxi(2, int(round(float(green) * 1.5 * v_mult * altar_mult)) + passive_level("blight_vial"))
		var wlv := weapon_level("serpent_hex")
		if wlv > 0:
			stacks += 2 + wlv
		enemies[target_enemy_idx].venom = int(enemies[target_enemy_idx].venom) + stacks
		_deal_damage_to_enemy(enemies[target_enemy_idx], maxi(2, int(round(float(green) * 1.2))), hit_events, "+%d 毒" % stacks, Color("#3ea97f"), false, true)
		if wlv >= 6:
			announcements.append("九头蛇瘟疫爆发！")
			for foe: Dictionary in living_enemies():
				if int(foe.venom) > 0:
					_deal_damage_to_enemy(foe, int(foe.venom) * 2, hit_events, "瘟疫爆发", Color("#5eead4"), false, true)

	# GOLD: XP + Gold + Light Vitality Sustain + Purify (merges Pearl cleanly into 5-gem clarity!)
	var yellow := int(counts[Catalog.Gem.GOLD])
	if yellow > 0:
		grant_xp(int(round(float(yellow * 4 + cascades * 2) * altar_mult)))
		grant_gold(int(round(float(yellow * 3) * altar_mult)))
		heal_hero(maxi(1, int(round(float(yellow) * 0.85 * altar_mult))))
		if not first_gold_triggered and passive_level("gilded_greed") > 0:
			first_gold_triggered = true
			for fp: Vector2i in board.spawn_special_gems(Board.Special.BOMB, 1, _active_fx_cells):
				_extra_special_forged_cells.append({"pos": fp, "special": Board.Special.BOMB})
			board_mutated = true
		var wlv := weapon_level("solar_cleaver")
		if wlv > 0 and not living_enemies().is_empty():
			var sdmg := int(round(float(8 + (wlv - 1) * 5 + mini(28, gold / 14)) * combo_mult))
			if wlv >= 6:
				announcements.append("迈达斯超新星爆发！")
				shards_earned_run += 2
				meta.add_shards(2)
				for foe: Dictionary in living_enemies():
					_deal_damage_to_enemy(foe, int(round(float(sdmg) * 1.45)), hit_events, "超新星", Color("#e5b14c"), true, true, altar_force_crit)
			else:
				for foe: Dictionary in living_enemies():
					_deal_damage_to_enemy(foe, sdmg, hit_events, "破日斩", Color("#e5b14c"), true, false, altar_force_crit)
		var blv := weapon_level("blood_chalice")
		if blv > 0 and not living_enemies().is_empty():
			heal_hero(2 + blv)
			var bdmg := int(round(float(7 + (blv - 1) * 4) * combo_mult))
			for foe: Dictionary in living_enemies():
				_deal_damage_to_enemy(foe, bdmg * (2 if blv >= 6 else 1), hit_events, "猩红圣环", Color("#d95b70"), true, true, altar_force_crit)

	# VIOLET: Universal Skill Mana Surge + Frenzy Charge + Vulnerable + Void Lightning
	var purple := int(counts[Catalog.Gem.VIOLET])
	if purple > 0:
		if _add_frenzy(float(purple) * 5.2 * altar_mult):
			entered_frenzy = true
		var wlv := weapon_level("void_lightning")
		var arc_dmg := int(round(float(purple * 2 + (8 + wlv * 5 if wlv > 0 else 0)) * combo_mult))
		var strikes := 2 if wlv >= 6 else 1
		if wlv >= 6:
			announcements.append("宙斯神罚风暴降临！")
			if _add_frenzy(20.0):
				entered_frenzy = true
		for _s in range(strikes):
			for foe: Dictionary in living_enemies():
				foe.vulnerable = int(foe.vulnerable) + 1
				if arc_dmg > 0:
					_deal_damage_to_enemy(foe, arc_dmg, hit_events, "虚空秘雷", Color("#9d6bc9"), true, true, altar_force_crit)

	# 4. General Combo & Special-Gem Weapons (Cascade Meteor + Runic Mortar)
	if cascades >= 2 and weapon_level("chain_meteor") > 0 and not living_enemies().is_empty():
		var mlv := weapon_level("chain_meteor")
		var mdmg := int(round(float(12 + (mlv - 1) * 7) * combo_mult))
		if mlv >= 6:
			announcements.append("天启星陨风暴！")
			for foe: Dictionary in living_enemies():
				_deal_damage_to_enemy(foe, int(round(float(mdmg) * 1.5)), hit_events, "天启星陨", Color("#e07b39"), true, true, altar_force_crit)
		else:
			_ensure_valid_target()
			_deal_damage_to_enemy(enemies[target_enemy_idx], mdmg, hit_events, "陨石", Color("#e07b39"), true, true, altar_force_crit)
		if cascades >= 2:
			for fp: Vector2i in board.spawn_special_gems(Board.Special.BOMB, 1, _active_fx_cells):
				_extra_special_forged_cells.append({"pos": fp, "special": Board.Special.BOMB})
			board_mutated = true

	var sp_total := int(swap_res.specials_created) + int(swap_res.specials_detonated)
	if sp_total > 0 and not living_enemies().is_empty():
		var foundry_mult := 1.0 + float(meta.upgrade_level("runic_foundry")) * 0.15
		var base_blast := int(round(float(sp_total * 9) * foundry_mult))
		var rlv := weapon_level("rune_bomb_mortar")
		if rlv > 0:
			base_blast += int(round(float(14 + (rlv - 1) * 7) * (2.0 if rlv >= 6 else 1.0)))
			if rlv >= 6:
				announcements.append("湮灭巨炮轰鸣！")
				for fp: Vector2i in board.spawn_special_gems(Board.Special.LIGHTNING, 1, _active_fx_cells):
					_extra_special_forged_cells.append({"pos": fp, "special": Board.Special.LIGHTNING})
				board_mutated = true
		for foe: Dictionary in living_enemies():
			_deal_damage_to_enemy(foe, base_blast, hit_events, "符文爆破", Color("#cc372e"), true, true, altar_force_crit)

	# 5. Montezuma 4 Double-Match COLOR TOTEMS!
	for t_color_v in swap_res.totems_triggered:
		var tc := int(t_color_v)
		_trigger_totem(tc, hit_events, announcements)
		if has_relic("totem_resonator"):
			_charge_all_skills(2)
			if _add_frenzy(15.0):
				entered_frenzy = true

	# 6. General XP & Frenzy from cleared count
	grant_xp(maxi(2, int(swap_res.total_cleared) + cascades * 2))
	if _add_frenzy(float(swap_res.total_cleared) * 1.65 + float(cascades) * 3.5):
		entered_frenzy = true
	if entered_frenzy:
		announcements.append("狂热模式开启！免步数且伤害 1.5×！")

	# 7. Venom tick across living enemies (Venom Crown stops decay on ALL foes!)
	for foe: Dictionary in living_enemies():
		if int(foe.venom) > 0:
			_deal_damage_to_enemy(foe, int(foe.venom), hit_events, "剧毒", Color("#3ea97f"), false, true)
			if not has_relic("venom_crown"):
				foe.venom = maxi(0, int(foe.venom) - 1)

	# 7b. Hades II / StS2 Boss Phase 2 Awakening at <= 50% HP!
	var boss_phase2_uid := _check_boss_phase2(announcements)
	var boss_phase2_ward_after := 0
	if boss_phase2_uid >= 0:
		for foe: Dictionary in enemies:
			if int(foe.uid) == boss_phase2_uid:
				boss_phase2_ward_after = int(foe.ward)
				break

	# Count charge-breaks triggered on this swap for telemetry & announcements
	var enemies_stunned := 0
	for h_it: Dictionary in hit_events:
		if bool(h_it.get("charge_broken", false)):
			enemies_stunned += 1
	if enemies_stunned > 0:
		announcements.append("破招打断！敌方陷入眩晕与易伤！")

	# 8. Check wave reinforcement or victory BEFORE enemy turns
	if living_enemies().is_empty():
		if _try_spawn_next_wave(announcements):
			var wr := _build_swap_report(swap_res, hit_events, announcements, entered_frenzy, [], boss_phase2_uid, boss_phase2_ward_after, true, pre_enemies, pre_hero_hp, pre_hero_ward, hp, ward, enemies_stunned, 0)
			wr["board_changed"] = board_mutated
			wr["extra_board_cleared"] = _extra_cleared_cells.duplicate()
			wr["extra_board_transmuted"] = _extra_transmuted_cells.duplicate()
			wr["extra_board_special_forged"] = _extra_special_forged_cells.duplicate()
			_active_fx_cells.clear()
			_extra_cleared_cells.clear()
			_extra_transmuted_cells.clear()
			_extra_special_forged_cells.clear()
			return wr
		_finish_combat_victory(announcements)
		var vr := _build_swap_report(swap_res, hit_events, announcements, entered_frenzy, [], boss_phase2_uid, boss_phase2_ward_after, false, pre_enemies, pre_hero_hp, pre_hero_ward, hp, ward, enemies_stunned, 0)
		vr["board_changed"] = board_mutated
		vr["extra_board_cleared"] = _extra_cleared_cells.duplicate()
		vr["extra_board_transmuted"] = _extra_transmuted_cells.duplicate()
		vr["extra_board_special_forged"] = _extra_special_forged_cells.duplicate()
		_active_fx_cells.clear()
		_extra_cleared_cells.clear()
		_extra_transmuted_cells.clear()
		_extra_special_forged_cells.clear()
		return vr

	# 9. Tick Board Doom Bombs & Hybrid Step-Pulse Enemy Countdown!
	var hero_hp_before_enemy := hp
	var hero_ward_before_enemy := ward
	var doom_exploded := 0
	var doom_exploded_positions: Array[Vector2i] = []
	var enemy_actions: Array = []
	if advance_enemy_step:
		# Exclude any cells currently being cleared by this match wave (extra defense-in-depth!)
		var cleared_exclude: Dictionary = {}
		for cl_it: Dictionary in swap_res.get("cleared", []):
			cleared_exclude[cl_it.pos] = true
		var popped_dooms := board.tick_doom_bombs(cleared_exclude)
		if not popped_dooms.is_empty():
			doom_exploded = popped_dooms.size()
			doom_exploded_positions = popped_dooms
			var bomb_dmg := doom_exploded * (12 + act_index * 4)
			var b_rec := {
				"enemy_uid": -1, "name": "厄运诅咒", "label": "厄运引爆 %d" % bomb_dmg,
				"type": "doom_bomb", "blocked": 0, "hp_dmg": 0,
				"hero_hp_after": hp, "hero_ward_after": ward,
				"enemy_ward_after": 0, "thorns_hits": [],
				"next_intent_idx": 0, "next_steps_left": 0,
				"next_charge_break_left": 0, "next_charge_break_max": 0
			}
			var blocked_b := mini(ward, bomb_dmg)
			var rem_b := bomb_dmg - blocked_b
			ward = maxi(0, ward - blocked_b)
			b_rec["blocked"] = blocked_b
			b_rec["hp_dmg"] = rem_b
			if rem_b > 0:
				_damage_hero(rem_b, announcements)
			b_rec["hero_hp_after"] = hp
			b_rec["hero_ward_after"] = ward
			enemy_actions.append(b_rec)
			announcements.append("厄运符石倒计时归零，引爆 %d 伤害！" % bomb_dmg)

		if was_frenzy:
			frenzy_turns_left = maxi(0, frenzy_turns_left - 1)
		elif not entered_frenzy and not run_defeated:
			for foe: Dictionary in living_enemies():
				if bool(foe.get("immortal", false)):
					continue
				foe.steps_left = int(foe.steps_left) - 1
				if int(foe.steps_left) <= 0:
					if bool(foe.get("stunned", false)):
						foe["stunned"] = false
						foe.intent_idx = (int(foe.intent_idx) + 1) % foe.pattern.size()
						var ni := current_enemy_intent(foe)
						foe.steps_left = int(ni.steps)
						_init_enemy_intent_state(foe, ni)
						continue
					_execute_enemy_intent(foe, enemy_actions, announcements)
					if run_defeated:
						break
					foe.intent_idx = (int(foe.intent_idx) + 1) % foe.pattern.size()
					var next_intent := current_enemy_intent(foe)
					foe.steps_left = int(next_intent.steps)
					_init_enemy_intent_state(foe, next_intent)
					if not enemy_actions.is_empty():
						enemy_actions[enemy_actions.size() - 1]["next_intent_idx"] = int(foe.intent_idx)
						enemy_actions[enemy_actions.size() - 1]["next_steps_left"] = int(foe.steps_left)
						enemy_actions[enemy_actions.size() - 1]["next_charge_break_left"] = int(foe.get("charge_break_left", 0))
						enemy_actions[enemy_actions.size() - 1]["next_charge_break_max"] = int(foe.get("charge_break_max", 0))

	var wave_spawned := false
	if living_enemies().is_empty() and not combat_won and not run_defeated:
		if _try_spawn_next_wave(announcements):
			wave_spawned = true
		else:
			_finish_combat_victory(announcements)

	if is_trial_mode and not hit_events.is_empty():
		var wave_dmg := 0
		for h_ev: Dictionary in hit_events:
			var a := int(h_ev.get("amount", 0))
			if a > 0:
				wave_dmg += a
		if wave_dmg > 0:
			trial_last_attack_damage = wave_dmg
			trial_recent_hits.append(wave_dmg)
			if trial_recent_hits.size() > 6:
				trial_recent_hits.pop_front()

	var final_rep := _build_swap_report(swap_res, hit_events, announcements, entered_frenzy, enemy_actions, boss_phase2_uid, boss_phase2_ward_after, wave_spawned, pre_enemies, pre_hero_hp, pre_hero_ward, hero_hp_before_enemy, hero_ward_before_enemy, enemies_stunned, doom_exploded, doom_exploded_positions)
	final_rep["board_changed"] = board_mutated
	final_rep["extra_board_cleared"] = _extra_cleared_cells.duplicate()
	final_rep["extra_board_transmuted"] = _extra_transmuted_cells.duplicate()
	final_rep["extra_board_special_forged"] = _extra_special_forged_cells.duplicate()
	_active_fx_cells.clear()
	_extra_cleared_cells.clear()
	_extra_transmuted_cells.clear()
	_extra_special_forged_cells.clear()
	return final_rep


func _check_boss_phase2(announcements: Array[String]) -> int:
	var act_def: Dictionary = Catalog.ACTS[clampi(act_index - 1, 0, Catalog.ACTS.size() - 1)]
	var pool: Array = act_def.enemies
	var asc_hp_mult := 1.0 + float(ascension) * 0.16
	var triggered_uid := -1
	for foe: Dictionary in living_enemies():
		if str(foe.tier) != "boss" or bool(foe.get("phase2_triggered", false)):
			continue
		if float(foe.hp) <= float(foe.max_hp) * 0.50:
			foe.phase2_triggered = true
			triggered_uid = int(foe.uid)
			var barrier := 50 + act_index * 35
			foe.ward = int(foe.ward) + barrier
			foe.steps_left = mini(int(foe.steps_left), 2)
			announcements.append("【二阶段】%s 狂暴觉醒，展开 %d 护盾并召唤援军！" % [str(foe.name), barrier])
			if living_enemies().size() < 3 and not pool.is_empty():
				var gid: String = str(pool[rng.randi_range(0, pool.size() - 1)])
				# Replace a dead slot if full, else append
				var placed := false
				for idx in range(enemies.size()):
					if int(enemies[idx].hp) <= 0:
						var def: Dictionary = Catalog.ENEMIES[gid]
						var ghp := maxi(30, int(round(float(def.hp) * asc_hp_mult * 0.72)))
						var first_int: Dictionary = def.pattern[0]
						var new_guard := {
							"uid": _enemy_uid, "def_id": gid, "name": str(def.name),
							"hp": ghp, "max_hp": ghp, "ward": 0, "venom": 0, "vulnerable": 0,
							"phase2_triggered": false, "charging": false,
							"charge_break_left": 0, "charge_break_max": 0, "stunned": false,
							"intent_idx": 0,
							"steps_left": int(first_int.steps) + 1, "pattern": def.pattern,
							"portrait": str(def.portrait), "tint": def.get("tint", Color.WHITE),
							"tier": str(def.tier), "xp": int(def.xp), "gold": int(def.gold), "shards": 4
						}
						_init_enemy_intent_state(new_guard, first_int)
						enemies[idx] = new_guard
						_enemy_uid += 1
						placed = true
						break
				if not placed and enemies.size() < 3:
					_spawn_enemy(gid, asc_hp_mult * 0.72, 1)
	return triggered_uid


func _trigger_totem(color: int, hit_events: Array, announcements: Array[String]) -> void:
	var gdef: Dictionary = Catalog.GEMS[color]
	var t_key := "totem_" + str(gdef.key)
	var t_rank: int = meta.upgrade_level(t_key)
	var t_mult := (1.0 + float(t_rank) * 0.18 + float(passive_level("storm_capacitor")) * 0.20) * (1.30 if has_relic("totem_resonator") else 1.0)
	announcements.append("%s觉醒！" % str(gdef.totem))
	match color:
		Catalog.Gem.CRIMSON:
			var dmg := int(round(22.0 * t_mult))
			for foe: Dictionary in living_enemies():
				_deal_damage_to_enemy(foe, dmg, hit_events, "战神陨石", Color("#ff4d5a"))
			var det_positions := board.detonate_color_positions(Catalog.Gem.CRIMSON, 4 + t_rank, not defer_board_refill, _active_fx_cells)
			for p_v: Vector2i in det_positions:
				_extra_cleared_cells.append({"pos": p_v, "color": Catalog.Gem.CRIMSON})
		Catalog.Gem.AZURE:
			ward += int(round(16.0 * t_mult))
			for foe: Dictionary in living_enemies():
				var cap := int(current_enemy_intent(foe).steps) + (2 if t_rank >= 3 else 1)
				foe.steps_left = mini(cap, int(foe.steps_left) + 1)
		Catalog.Gem.JADE:
			var mult := 1.85 + float(t_rank) * 0.25
			for foe: Dictionary in living_enemies():
				foe.venom = int(foe.venom) + 4
				_deal_damage_to_enemy(foe, int(round(float(foe.venom) * mult)), hit_events, "冥巫毒爆", Color("#2dd4bf"), false)
		Catalog.Gem.GOLD:
			grant_xp(int(round(18.0 * t_mult)))
			grant_gold(int(round(22.0 * t_mult)))
			heal_hero(8 + t_rank * 3)
			var pur_g := board.purify_board()
			if pur_g > 0:
				ward += pur_g * (3 + t_rank)
			for fp: Vector2i in board.spawn_special_gems(Board.Special.BOMB, 2 if t_rank >= 3 else 1, _active_fx_cells):
				_extra_special_forged_cells.append({"pos": fp, "special": Board.Special.BOMB})
		Catalog.Gem.VIOLET:
			var dmg := int(round(18.0 * t_mult))
			for foe: Dictionary in living_enemies():
				foe.vulnerable = int(foe.vulnerable) + 2
				_deal_damage_to_enemy(foe, dmg, hit_events, "夜神风暴", Color("#9d6bc9"), true, true)
			_add_frenzy(15.0 + float(t_rank) * 4.0)
			_charge_all_skills(3)


func _execute_enemy_intent(foe: Dictionary, enemy_actions: Array, announcements: Array[String]) -> void:
	var intent := current_enemy_intent(foe)
	# Escalating Battle Fury: after swap 6 in a prolonged fight, enemies gain +6% dmg/swap (up to +60%)!
	var fury_mult := 1.0 + minf(0.60, float(maxi(0, total_matches_in_battle - 6)) * 0.06)
	var asc_dmg := (1.0 + float(ascension) * 0.12) * fury_mult
	var itype := str(intent.type)
	var thorns_hits: Array = []
	var act_rec := {
		"enemy_uid": int(foe.uid), "name": str(foe.name), "label": str(intent.label),
		"type": itype, "blocked": 0, "hp_dmg": 0,
		"hero_hp_after": hp, "hero_ward_after": ward,
		"enemy_ward_after": int(foe.ward),
		"thorns_hits": thorns_hits,
		"next_intent_idx": int(foe.intent_idx),
		"next_steps_left": int(foe.steps_left)
	}
	match itype:
		"attack":
			var dmg := int(round(float(intent.value) * asc_dmg))
			_apply_enemy_hit_to_hero(foe, dmg, thorns_hits, announcements, act_rec)
		"charge_attack":
			foe["charging"] = false
			foe["charge_break_left"] = 0
			var dmg := int(round(float(intent.value) * asc_dmg))
			_apply_enemy_hit_to_hero(foe, dmg, thorns_hits, announcements, act_rec)
		"multi_attack":
			var hits := int(intent.get("hits", 2))
			var each := int(round(float(intent.value) * asc_dmg))
			for _i in range(hits):
				if run_defeated:
					break
				_apply_enemy_hit_to_hero(foe, each, thorns_hits, announcements, act_rec)
		"ward_attack":
			foe.ward = int(foe.ward) + int(intent.get("ward", 12))
			var dmg := int(round(float(intent.value) * asc_dmg))
			_apply_enemy_hit_to_hero(foe, dmg, thorns_hits, announcements, act_rec)
		"lock_board":
			var locked := board.apply_enemy_locks(int(intent.value), _active_fx_cells)
			announcements.append("%s 封印了 %d 颗宝石！" % [str(foe.name), locked])
		"curse_board":
			var cursed := board.apply_enemy_curses(int(intent.value), 3, _active_fx_cells)
			announcements.append("%s 种下了 %d 枚 3步厄运符石！快消除拆弹！" % [str(foe.name), cursed])
		"devour_gem":
			var dres := board.devour_abundant_color(5, not defer_board_refill, _active_fx_cells)
			for p_v in dres.get("positions", []):
				_extra_cleared_cells.append({"pos": p_v, "color": int(dres.color)})
			var eaten := int(dres.eaten)
			var heal_amt := maxi(8, eaten * int(round(float(intent.value) * 0.45)))
			foe.hp = mini(int(foe.max_hp), int(foe.hp) + heal_amt)
			var gname := str(Catalog.GEMS[clampi(int(dres.color), 0, Board.COLOR_COUNT - 1)].name)
			announcements.append("%s 吞噬了 %d 颗%s，回复 %d 生命！" % [str(foe.name), eaten, gname, heal_amt])
			act_rec["label"] = "吞石 +%d 命" % heal_amt
		"beam_row":
			var brow := int(foe.get("beam_row", board.threatened_row))
			if brow < 0 or brow >= Board.ROWS:
				brow = 3
			var bres := board.detonate_row(brow, not defer_board_refill, _active_fx_cells)
			for p_v in bres.get("positions", []):
				_extra_cleared_cells.append({"pos": p_v, "color": Catalog.Gem.CRIMSON})
			board.threatened_row = -1
			var dmg := int(round(float(intent.value) * asc_dmg))
			_apply_enemy_hit_to_hero(foe, dmg, thorns_hits, announcements, act_rec)
			announcements.append("%s 扫射毁灭了第 %d 行棋盘！" % [str(foe.name), brow + 1])
	act_rec["hero_hp_after"] = hp
	act_rec["hero_ward_after"] = ward
	act_rec["enemy_ward_after"] = int(foe.ward)
	act_rec["thorns_hits"] = thorns_hits
	enemy_actions.append(act_rec)


func _apply_enemy_hit_to_hero(foe: Dictionary, dmg: int, hit_events: Array, announcements: Array[String], act_rec: Dictionary = {}) -> void:
	var blocked := mini(ward, dmg)
	var remaining := dmg - blocked
	if not act_rec.is_empty():
		act_rec["blocked"] = int(act_rec.get("blocked", 0)) + blocked
		act_rec["hp_dmg"] = int(act_rec.get("hp_dmg", 0)) + remaining
	if has_relic("cracked_aegis"):
		ward = int(floor(float(ward - blocked) * 0.5))
	else:
		ward = maxi(0, ward - blocked)
	# Thorns & Eclipse Bastion reflection!
	var thorns := passive_level("iron_thorns") * 4
	if weapon_level("lunar_aegis") >= 6 and blocked > 0:
		thorns += blocked
	if thorns > 0 and int(foe.hp) > 0:
		_deal_damage_to_enemy(foe, thorns, hit_events, "反伤！", Color("#7dd3fc"), false)
	if remaining > 0:
		_damage_hero(remaining, announcements)


func _damage_hero(amount: int, announcements: Array[String]) -> void:
	hp = maxi(0, hp - amount)
	if amount > 0 and heat_level > 0:
		# Taking unblocked HP damage breaks tactical Heat streak (no real-time countdown!)
		heat_level = maxi(0, heat_level - 2)
	if hp <= 0:
		if has_relic("phoenix_ash") and not phoenix_used:
			phoenix_used = true
			hp = maxi(1, int(round(float(max_hp) * 0.40)))
			frenzy_turns_left = 3
			_charge_all_skills(99)
			announcements.append("凤凰余烬触发！浴火重生、狂热且技能全满！")
		else:
			run_defeated = true
			in_combat = false


func _finish_combat_victory(announcements: Array[String]) -> void:
	in_combat = false
	combat_won = true
	board.threatened_row = -1
	var bonus_gold := 22 if has_relic("golden_scarab") else 0
	var room_gold := grant_gold((20 + act_index * 10 if current_node_type == SpireMap.NodeType.COMBAT else 45 + act_index * 15) + bonus_gold)
	var room_shards := 5 + act_index * 3
	if current_node_type == SpireMap.NodeType.ELITE:
		room_shards += 10
	elif current_node_type == SpireMap.NodeType.BOSS:
		room_shards += 20
	shards_earned_run += room_shards
	meta.add_shards(room_shards)
	# Roll StS2 Loot Tray items (collectible gold, skill card offer, and Elite/Boss relic!)
	var loot_relic: Dictionary = {}
	if current_node_type in [SpireMap.NodeType.ELITE, SpireMap.NodeType.BOSS]:
		loot_relic = _roll_unowned_relic()
	var loot_skill := roll_unowned_skill() if rng.randf() < (0.75 if current_node_type != SpireMap.NodeType.COMBAT else 0.42) else {}
	last_victory_loot = {
		"gold": room_gold,
		"shards": room_shards,
		"relic": loot_relic,
		"skill_offer": loot_skill,
		"claimed_gold": false,
		"claimed_relic": false,
		"claimed_skill": false,
		"is_boss": current_node_type == SpireMap.NodeType.BOSS,
		"node_type": current_node_type,
		"damage_dealt": battle_damage_dealt,
		"gems_cleared": battle_gems_cleared,
		"best_combo": battle_best_combo,
		"enemies_slain": battle_enemies_slain,
		"swaps": total_matches_in_battle
	}
	announcements.append("战斗胜利！")
	if current_node_type == SpireMap.NodeType.BOSS:
		var m_id := "act%d_clear" % act_index
		var m: Dictionary = meta.complete_milestone(m_id)
		if not m.is_empty():
			newly_unlocked_milestones.append(m)
		if act_index >= 3:
			run_victorious = true
			meta.record_victory(ascension)


func advance_after_victory() -> Dictionary:
	if run_victorious:
		return {"screen": "victory"}
	if current_node_type == SpireMap.NodeType.BOSS and act_index < 3:
		act_index += 1
		hp = mini(max_hp, hp + int(round(float(max_hp) * 0.30)))
		map_state = SpireMap.generate_act(act_index, rng.randi())
		return {"screen": "map", "new_act": act_index}
	return {"screen": "map"}


func _build_swap_report(swap_res: Dictionary, hit_events: Array, announcements: Array[String], entered_frenzy: bool, enemy_actions: Array, boss_phase2_uid: int = -1, boss_phase2_ward_after: int = 0, wave_spawned: bool = false, pre_enemies: Array = [], pre_hero_hp: int = -1, pre_hero_ward: int = -1, hero_hp_before_enemy: int = -1, hero_ward_before_enemy: int = -1, enemies_stunned: int = 0, doom_exploded: int = 0, doom_exploded_positions: Array = []) -> Dictionary:
	return {
		"valid": true,
		"swap": swap_res,
		"hit_events": hit_events,
		"announcements": announcements,
		"entered_frenzy": entered_frenzy,
		"enemy_actions": enemy_actions,
		"boss_phase2_uid": boss_phase2_uid,
		"boss_phase2_ward_after": boss_phase2_ward_after,
		"wave_spawned": wave_spawned,
		"pre_enemies": pre_enemies,
		"pre_hero_hp": pre_hero_hp if pre_hero_hp >= 0 else hp,
		"pre_hero_ward": pre_hero_ward if pre_hero_ward >= 0 else ward,
		"hero_hp_before_enemy": hero_hp_before_enemy if hero_hp_before_enemy >= 0 else hp,
		"hero_ward_before_enemy": hero_ward_before_enemy if hero_ward_before_enemy >= 0 else ward,
		"post_hero_hp": hp,
		"post_hero_ward": ward,
		"enemies_stunned": enemies_stunned,
		"doom_exploded": doom_exploded,
		"doom_exploded_positions": doom_exploded_positions,
		"battle_wave_index": battle_wave_index,
		"battle_wave_total": battle_wave_total,
		"combat_won": combat_won,
		"run_defeated": run_defeated,
		"pending_level_ups": pending_level_ups,
		"pending_chest_evolutions": pending_chest_evolutions
	}


# --- Vampire Survivors Draft & Evolution System ---

func roll_level_up_choices(count: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	# Weapons: upgrade existing (<5) or add new if slot open
	for w: Dictionary in Catalog.WEAPONS:
		var wid := str(w.id)
		if banished_ids.has(wid):
			continue
		var lv := weapon_level(wid)
		if lv >= 5:
			continue
		if lv == 0 and weapons.size() >= MAX_WEAPON_SLOTS:
			continue
		var pair_owned := passive_level(str(w.evo_passive)) > 0
		pool.append({
			"kind": "weapon", "id": wid, "name": str(w.name),
			"next_level": lv + 1, "is_new": lv == 0,
			"desc": str(w.desc), "color": w.color,
			"synergy_hint": ("搭配「%s」进化超武" % str(Catalog.passive_by_id(str(w.evo_passive)).name)) + (" [已拥有！]" if pair_owned else "")
		})
	# Passives: upgrade existing (<5) or add new if slot open
	for p: Dictionary in Catalog.PASSIVES:
		var pid := str(p.id)
		if banished_ids.has(pid):
			continue
		var lv := passive_level(pid)
		if lv >= 5:
			continue
		if lv == 0 and passives.size() >= MAX_PASSIVE_SLOTS:
			continue
		var pair_owned := weapon_level(str(p.pairs_with)) > 0
		pool.append({
			"kind": "passive", "id": pid, "name": str(p.name),
			"next_level": lv + 1, "is_new": lv == 0,
			"desc": str(p.desc), "color": p.color,
			"synergy_hint": ("可进化神技「%s」" % str(Catalog.weapon_by_id(str(p.pairs_with)).name)) + (" [已拥有！]" if pair_owned else "")
		})

	# Shuffle and pick up to `count`
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp

	var picks: Array[Dictionary] = pool.slice(0, mini(count, pool.size()))
	# Fallback if all slots maxed
	if picks.is_empty():
		picks.append({"kind": "heal_gold", "id": "ambrosia_boon", "name": "神酒溢流",
			"next_level": 1, "is_new": false, "desc": "回复 25 点生命，并获得 +40 金币。",
			"color": Color("#fcd34d"), "synergy_hint": "满级构筑奖励"})
	return picks


func apply_draft_choice(choice: Dictionary) -> void:
	var kind := str(choice.get("kind", ""))
	var cid := str(choice.get("id", ""))
	if kind == "weapon":
		weapons[cid] = mini(5, weapon_level(cid) + 1)
	elif kind == "passive":
		passives[cid] = mini(5, passive_level(cid) + 1)
		if cid == "vital_heart":
			max_hp += 15
			hp = mini(max_hp, hp + 15)
	elif kind == "heal_gold":
		heal_hero(25)
		gold += 40
	pending_level_ups = maxi(0, pending_level_ups - 1)


func try_reroll_draft() -> Array[Dictionary]:
	if rerolls_left <= 0:
		return []
	rerolls_left -= 1
	return roll_level_up_choices(3)


func banish_draft_choice(choice_id: String) -> bool:
	if banishes_left <= 0 or banished_ids.has(choice_id):
		return false
	banishes_left -= 1
	banished_ids.append(choice_id)
	return true


func available_evolutions() -> Array[Dictionary]:
	var ready: Array[Dictionary] = []
	for wid: String in weapons.keys():
		if int(weapons[wid]) == 5:
			var wdef := Catalog.weapon_by_id(wid)
			if not wdef.is_empty() and passive_level(str(wdef.evo_passive)) > 0:
				ready.append(wdef)
	return ready


func try_trigger_evolution() -> Dictionary:
	var ready := available_evolutions()
	if ready.is_empty():
		return {}
	var wdef: Dictionary = ready[0]
	weapons[str(wdef.id)] = 6
	meta.stats["evolutions_forged"] = int(meta.stats.get("evolutions_forged", 0)) + 1
	var m: Dictionary = meta.complete_milestone("first_evo")
	if not m.is_empty():
		newly_unlocked_milestones.append(m)
	return wdef


func open_victory_chest() -> Dictionary:
	pending_chest_evolutions = maxi(0, pending_chest_evolutions - 1)
	var evo := try_trigger_evolution()
	var relic := _roll_unowned_relic()
	if not relic.is_empty():
		add_relic(str(relic.id))
	var bonus_gold := grant_gold(35 + act_index * 15)
	return {"evolution": evo, "relic": relic, "gold": bonus_gold}


func _roll_unowned_relic() -> Dictionary:
	var pool: Array[Dictionary] = []
	for r: Dictionary in Catalog.RELICS:
		var rid := str(r.id)
		if str(r.rarity) == "starter" or relics.has(rid):
			continue
		if not meta.unlocked_relics.has(rid):
			continue
		pool.append(r)
	if pool.is_empty():
		return {}
	return pool[rng.randi_range(0, pool.size() - 1)]


# --- Map Nodes: Event, Shrine, Shop ---

func resolve_event_choice(choice: Dictionary) -> String:
	var action := str(choice.get("action", ""))
	match action:
		"hp_for_relic":
			hp = maxi(1, hp - int(choice.get("cost", 15)))
			var r := _roll_unowned_relic()
			if not r.is_empty():
				add_relic(str(r.id))
				return "获得遗物：%s！" % str(r.name)
			gold += 80
			return "遗物已集齐，改为获得 +80 金币！"
		"gold_for_upgrade":
			var cost := int(choice.get("cost", 45))
			if gold < cost:
				return "金币不足！"
			gold -= cost
			return _upgrade_random_weapon()
		"heal":
			var h := heal_hero(int(choice.get("value", 12)))
			return "回复了 +%d 点生命。" % h
		"heal_pct":
			var h := heal_hero(int(round(float(max_hp) * float(choice.get("value", 0.35)))))
			return "月泉为你回复了 +%d 点生命。" % h
		"grant_wealth":
			var g := grant_gold(int(choice.get("gold", 75)))
			var sh := int(choice.get("shards", 10))
			shards_earned_run += sh
			meta.add_shards(sh)
			return "太阳神赐福：+%d 金币、+%d 星辰碎片！" % [g, sh]
		"free_draft":
			pending_level_ups += 1
			return "夜神降下神谕，立刻进行一次升级三选一！"
		"upgrade_top_weapon":
			return _upgrade_random_weapon()
		"upgrade_passive":
			if not passives.is_empty():
				var pid: String = passives.keys()[0]
				if int(passives[pid]) < 5:
					passives[pid] = int(passives[pid]) + 1
					return "淬炼成功：「%s」升至 Lv%d！" % [str(Catalog.passive_by_id(pid).name), int(passives[pid])]
			var p: Dictionary = Catalog.PASSIVES[rng.randi_range(0, Catalog.PASSIVES.size() - 1)]
			passives[str(p.id)] = mini(5, passive_level(str(p.id)) + 1)
			return "锻造新被动圣物：「%s」！" % str(p.name)
		"salvage":
			gold += int(choice.get("gold", 55))
			var hp_add := int(choice.get("hp", 8))
			max_hp += hp_add
			hp += hp_add
			return "搜刮神铁：+%d 金币、+%d 最大生命！" % [int(choice.get("gold", 55)), hp_add]
		"gold_for_relic_shards":
			var cost := int(choice.get("cost", 40))
			if gold < cost:
				return "金币不足！"
			gold -= cost
			var sh := int(choice.get("shards", 25))
			shards_earned_run += sh
			meta.add_shards(sh)
			var r := _roll_unowned_relic()
			if not r.is_empty():
				add_relic(str(r.id))
				return "赌约获胜！赢得「%s」与 %d 星辰碎片！" % [str(r.name), sh]
			return "赌约获胜！赢得 +%d 星辰碎片！" % sh
		"heal_and_gold":
			var h := heal_hero(int(choice.get("heal", 25)))
			gold += int(choice.get("gold", 25))
			return "回复 +%d 生命，并获得 +%d 金币。" % [h, int(choice.get("gold", 25))]
		"hp_for_skill":
			hp = maxi(1, hp - int(choice.get("cost", 12)))
			var ns := roll_unowned_skill()
			if not ns.is_empty():
				add_rune_skill(str(ns.id))
				return "以血为墨，领悟新圣痕技能：「%s」！" % str(ns.name)
			pending_level_ups += 1
			return "已掌握全部圣痕，转化为 1 次升级三选一！"
		"gold_for_skill":
			var scost := int(choice.get("cost", 35))
			if gold < scost:
				return "金币不足！"
			gold -= scost
			var ns2 := roll_unowned_skill()
			if not ns2.is_empty():
				add_rune_skill(str(ns2.id))
				return "铭刻成功，获得圣痕技能：「%s」！" % str(ns2.name)
			return _upgrade_random_weapon()
		"gold_and_reroll":
			gold += int(choice.get("gold", 65))
			rerolls_left += 1
			return "撕下金箔书页：+%d 金币，升级重随 +1！" % int(choice.get("gold", 65))
		"blood_jackpot":
			hp = maxi(1, hp - int(choice.get("cost", 20)))
			pending_level_ups += 1
			var jr := _roll_unowned_relic()
			if not jr.is_empty():
				add_relic(str(jr.id))
				return "圣骸匣大丰收！赢得遗物「%s」并立刻升级三选一！" % str(jr.name)
			gold += 90
			return "圣骸匣涌出 +90 金币，并立刻升级三选一！"
		"heal_and_shards":
			var hh := heal_hero(int(round(float(max_hp) * float(choice.get("pct", 0.35)))))
			var sh2 := int(choice.get("shards", 15))
			shards_earned_run += sh2
			meta.add_shards(sh2)
			return "礼拜超度：回复 +%d 生命，获得 +%d 星辰碎片。" % [hh, sh2]
		"fountain_bless":
			var fcost := int(choice.get("cost", 50))
			if gold < fcost:
				return "金币不足！"
			gold -= fcost
			var fh := heal_hero(20)
			return _upgrade_random_weapon() + (" 并回复 +%d 生命。" % fh)
		"max_hp_boost":
			var m_add := int(choice.get("hp", 12))
			max_hp += m_add
			hp = mini(max_hp, hp + m_add)
			return "汲取寒泉：最大生命永久 +%d！" % m_add
		"free_relic":
			var fr := _roll_unowned_relic()
			if not fr.is_empty():
				add_relic(str(fr.id))
				return "继承遗志，装备遗物「%s」！" % str(fr.name)
			gold += 75
			return "搜寻铠甲获得 +75 金币！"
		"passive_and_gold":
			gold += int(choice.get("gold", 35))
			if not passives.is_empty():
				var pid2: String = passives.keys()[0]
				if int(passives[pid2]) < 5:
					passives[pid2] = int(passives[pid2]) + 1
					return "熔炼成功：「%s」Lv%d 并得 +%d 金！" % [str(Catalog.passive_by_id(pid2).name), int(passives[pid2]), int(choice.get("gold", 35))]
			var p2: Dictionary = Catalog.PASSIVES[rng.randi_range(0, Catalog.PASSIVES.size() - 1)]
			passives[str(p2.id)] = mini(5, passive_level(str(p2.id)) + 1)
			return "锻造新圣物「%s」并得 +%d 金！" % [str(p2.name), int(choice.get("gold", 35))]
		"risk_vitality":
			var r_add := int(choice.get("max_add", 16))
			max_hp += r_add
			hp = maxi(1, hp - int(choice.get("cost", 8)))
			return "血红药剂奏效：最大生命 +%d，代价 -%d 生命！" % [r_add, int(choice.get("cost", 8))]
		"shards_and_banish":
			var sh3 := int(choice.get("shards", 22))
			shards_earned_run += sh3
			meta.add_shards(sh3)
			banishes_left += 1
			return "收集余烬：+%d 星辰碎片，禁用次数 +1！" % sh3
		"draft_and_reroll":
			pending_level_ups += 1
			rerolls_left += 1
			return "星盘铭刻：立刻升级三选一且重随次数 +1！"
	return "暗影缓缓散去……"


func _upgrade_random_weapon() -> String:
	for wid: String in weapons.keys():
		if int(weapons[wid]) < 5:
			weapons[wid] = int(weapons[wid]) + 1
			return "淬炼成功：「%s」升至 Lv%d！" % [str(Catalog.weapon_by_id(wid).name), int(weapons[wid])]
	var evo := try_trigger_evolution()
	if not evo.is_empty():
		return "神话进化：「%s」觉醒！" % str(evo.evo_name)
	gold += 60
	return "所有神技均已满级，获得 +60 金币！"


func resolve_shrine(option: String) -> String:
	if option == "rest":
		var h := heal_hero(int(round(float(max_hp) * 0.30)))
		return "在冥火旁休整：回复 +%d 点生命。" % h
	elif option == "temper":
		return _upgrade_random_weapon()
	elif option == "evolve":
		var evo := try_trigger_evolution()
		if not evo.is_empty():
			return "神话超武觉醒：「%s」！" % str(evo.evo_name)
		pending_level_ups += 1
		return "暂无可进化超武，改为赐予一次升级三选一！"
	return ""


func _generate_shop_stock() -> Array[Dictionary]:
	var disc := 0.85 if has_relic("golden_scarab") else 1.0
	var stock: Array[Dictionary] = []
	for _i in range(2):
		var r := _roll_unowned_relic()
		if not r.is_empty() and not stock.any(func(it: Dictionary) -> bool: return it.id == r.id):
			var price := int(round(float(75 if str(r.rarity) == "common" else (115 if str(r.rarity) == "uncommon" else 155)) * disc))
			stock.append({"kind": "relic", "id": str(r.id), "name": str(r.name), "desc": str(r.desc), "price": price, "bought": false})
	var sk := roll_unowned_skill()
	if not sk.is_empty():
		stock.append({"kind": "skill", "id": str(sk.id), "name": "圣痕牌 · %s" % str(sk.name), "desc": str(sk.desc), "price": int(round(60.0 * disc)), "bought": false})
	stock.append({"kind": "draft", "id": "shop_scroll", "name": "晋升卷轴", "desc": "立刻触发一次升级三选一。", "price": int(round(65.0 * disc)), "bought": false})
	stock.append({"kind": "heal", "id": "shop_ambrosia", "name": "神酒药瓶", "desc": "立刻回复 35 点生命。", "price": int(round(45.0 * disc)), "bought": false})
	return stock


func buy_shop_item(item: Dictionary) -> String:
	if bool(item.get("bought", false)):
		return "已售罄。"
	var price := int(item.price)
	if gold < price:
		return "还差 %d 金币。" % (price - gold)
	gold -= price
	item.bought = true
	match str(item.kind):
		"relic":
			add_relic(str(item.id))
			return "已装备「%s」！" % str(item.name)
		"skill":
			add_rune_skill(str(item.id))
			return "已习得圣痕技能「%s」！" % str(item.name)
		"draft":
			pending_level_ups += 1
			return "研读卷轴 — 升级三选一就绪！"
		"heal":
			var h := heal_hero(35)
			return "饮下神酒：回复 +%d 点生命。" % h
		"shards":
			shards_earned_run += 20
			meta.add_shards(20)
			return "获得 +20 星辰碎片！"
	return "已购买。"
