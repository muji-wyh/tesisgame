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

# Montezuma 4 Frenzy, Heat Momentum & Combat Counters
var frenzy_gauge: float = 0.0 # 0..100
var frenzy_turns_left: int = 0
var heat_level: int = 0 # 0..5 rapid-play adrenaline multiplier! (+5% dmg & +2% crit per tier, max +25% / +10%)
var total_matches_in_battle: int = 0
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


func start_run(meta_store: MetaStore, chosen_hero_id: String = "", chosen_ascension: int = 0, seed_value: int = 0) -> void:
	meta = meta_store
	hero_id = chosen_hero_id if not chosen_hero_id.is_empty() else meta.selected_hero
	ascension = clampi(chosen_ascension, 0, meta.highest_ascension_unlocked)
	rng.seed = seed_value if seed_value != 0 else int(Time.get_ticks_usec())
	var h := Catalog.hero_by_id(hero_id)
	run_active = true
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

	var astrolabe: int = meta.upgrade_level("fate_astrolabe")
	rerolls_left = 1 + astrolabe + (2 if has_relic("chronos_dice") else 0)
	banishes_left = 1 + astrolabe

	meta.stats["runs"] = int(meta.stats.get("runs", 0)) + 1
	meta.save_state()

	map_state = SpireMap.generate_act(1, rng.randi())


func has_relic(id: String) -> bool:
	return relics.has(id)


func add_relic(id: String) -> bool:
	if id.is_empty() or relics.has(id):
		return false
	relics.append(id)
	if id == "chronos_dice":
		rerolls_left += 2
	return true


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
	ward = 14 if has_relic("mirror_bulwark") else 0
	frenzy_gauge = 35.0 if has_relic("frenzy_core") else 0.0
	frenzy_turns_left = 0
	heat_level = 0
	total_matches_in_battle = 0
	first_crimson_triggered = false
	pending_chest_evolutions = 0

	var h := Catalog.hero_by_id(hero_id)
	board.double_prism_relic = has_relic("alchemist_prism")
	board.setup(rng.randi(), h.gem_weights)
	if has_relic("void_heart"):
		board.last_matched_color = rng.randi_range(0, 5)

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
	if has_relic("witch_chalice"):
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


func is_last_stand() -> bool:
	return in_combat and hp > 0 and float(hp) / maxf(1.0, float(max_hp)) <= 0.35


func advance_threat_pulse() -> Dictionary:
	## Real-Time Threat Pulse: triggered when the player hesitates too long without matching!
	## Decrements every living enemy's step countdown by 1 (and executes any intent reaching 0).
	if not in_combat or combat_won or run_defeated or frenzy_turns_left > 0:
		return {"valid": false}
	var pre_enemies: Array[Dictionary] = []
	for e: Dictionary in enemies:
		pre_enemies.append(e.duplicate())
	var pre_hero_hp := hp
	var pre_hero_ward := ward
	var hit_events: Array = []
	var announcements: Array[String] = ["敌阵压迫逼近！"]
	var enemy_actions: Array = []
	for foe: Dictionary in living_enemies():
		foe.steps_left = int(foe.steps_left) - 1
		if int(foe.steps_left) <= 0:
			if bool(foe.get("stunned", false)):
				foe["stunned"] = false
				announcements.append("%s 恢复了行动！" % str(foe.name))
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
	return _build_swap_report({}, hit_events, announcements, false, enemy_actions, -1, 0, wave_spawned, pre_enemies, pre_hero_hp, pre_hero_ward, pre_hero_hp, pre_hero_ward, 0, 0, [])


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


func _deal_damage_to_enemy(enemy: Dictionary, raw_amount: int, hit_events: Array, source: String, color: Color, allow_crit: bool = true) -> int:
	if int(enemy.hp) <= 0 or raw_amount <= 0:
		return 0
	var mod := _damage_multiplier(allow_crit)
	var dmg := float(raw_amount) * float(mod.mult)
	if int(enemy.vulnerable) > 0:
		dmg *= 1.35
	if bool(enemy.get("stunned", false)):
		dmg *= 1.25 # Broken/Stunned foes take +25% punish damage!
	var final_dmg := maxi(1, int(round(dmg)))
	var prev_hp := int(enemy.hp)
	var prev_ward := int(enemy.ward)
	var absorbed := mini(prev_ward, final_dmg)
	enemy.ward = prev_ward - absorbed
	var ward_broken := prev_ward > 0 and int(enemy.ward) == 0
	var hp_dmg := final_dmg - absorbed
	enemy.hp = maxi(0, prev_hp - hp_dmg)
	# Interruptible Charge Break-Stun check!
	var charge_broken := false
	if int(enemy.hp) > 0 and bool(enemy.get("charging", false)):
		var brk_left := maxi(0, int(enemy.get("charge_break_left", 0)) - final_dmg)
		enemy["charge_break_left"] = brk_left
		if brk_left <= 0:
			charge_broken = true
			enemy["charging"] = false
			enemy["stunned"] = true
			enemy.steps_left = 1
			enemy.vulnerable = int(enemy.vulnerable) + 1
			_add_frenzy(12.0)
	if bool(mod.crit) and has_relic("eclipse_lens"):
		enemy.vulnerable = int(enemy.vulnerable) + 1
		_add_frenzy(10.0)
	# Reaper Scythe execute
	if int(enemy.hp) > 0 and has_relic("reaper_scythe") and str(enemy.tier) != "boss":
		if float(enemy.hp) / float(enemy.max_hp) <= 0.18:
			hp_dmg += int(enemy.hp)
			enemy.hp = 0
			source = "处决！"
	hit_events.append({
		"enemy_uid": int(enemy.uid), "amount": final_dmg, "crit": bool(mod.crit),
		"source": source, "color": color, "killed": int(enemy.hp) <= 0,
		"ward_absorbed": absorbed, "ward_broken": ward_broken, "charge_broken": charge_broken,
		"hp_dmg": hp_dmg,
		"hp_before": prev_hp, "hp_after": int(enemy.hp),
		"ward_before": prev_ward, "ward_after": int(enemy.ward),
		"charge_break_after": int(enemy.get("charge_break_left", 0))
	})
	if int(enemy.hp) <= 0:
		_on_enemy_killed(enemy, hit_events)
	return final_dmg


func _on_enemy_killed(enemy: Dictionary, hit_events: Array) -> void:
	grant_xp(int(enemy.xp))
	grant_gold(int(enemy.gold))
	var sh := int(enemy.shards)
	shards_earned_run += sh
	meta.add_shards(sh)
	if has_relic("vampiric_sigil"):
		heal_hero(5)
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
		return true
	return false


func perform_swap(a: Vector2i, b: Vector2i) -> Dictionary:
	if not in_combat or combat_won or run_defeated:
		return {"valid": false}
	var swap_res := board.execute_swap(a, b)
	if not bool(swap_res.get("valid", false)):
		return {"valid": false}
	return resolve_match_payload(swap_res, true)


func resolve_match_payload(swap_res: Dictionary, advance_enemy_step: bool = true) -> Dictionary:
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
	var cascades := maxi(1, int(swap_res.get("cascades", 1)))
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
	var combo_mult := 1.0 + float(maxi(0, cascades - 1)) * 0.22
	var four_bonus := 1.30 if (int(swap_res.max_group_size) >= 4 and has_relic("obsidian_fang")) else 1.0
	var was_frenzy := frenzy_turns_left > 0
	var entered_frenzy := false

	_ensure_valid_target()

	# 1. Doom-Curse Defusal reward vs legacy Cursed backlash
	var doom_defused := int(swap_res.get("doom_defused", 0))
	if doom_defused > 0:
		if _add_frenzy(float(doom_defused) * 6.0):
			entered_frenzy = true
		announcements.append("拆弹成功 ×%d！化解厄运危机！" % doom_defused)
	if int(swap_res.get("cursed_matched", 0)) > 0:
		var curse_dmg := int(swap_res.cursed_matched) * 5
		_damage_hero(curse_dmg, announcements)

	# 2. Storm Rod relic: every 5th swap spawns free Lightning Rune
	if has_relic("lightning_rod") and total_matches_in_battle % 5 == 0:
		board.spawn_special_gems(Board.Special.LIGHTNING, 1)
		announcements.append("引雷法杖锻造了闪电符石！")

	# 3. Resolve each matched gem color -> Direct StS2 combat action + Vampire Survivors Weapon triggers!
	# CRIMSON: Direct Strike + Pyre Daggers
	var red := int(counts[Catalog.Gem.CRIMSON])
	if red > 0 and not living_enemies().is_empty():
		_ensure_valid_target()
		var base_strike := int(round(float(red) * 3.0 * combo_mult * four_bonus))
		_deal_damage_to_enemy(enemies[target_enemy_idx], base_strike, hit_events, "赤焰", Color("#ff5964"))
		if not first_crimson_triggered and has_relic("blood_compass"):
			first_crimson_triggered = true
			_ensure_valid_target()
			if not living_enemies().is_empty():
				_deal_damage_to_enemy(enemies[target_enemy_idx], 16, hit_events, "伏击！", Color("#ff8a80"))
		var wlv := weapon_level("crimson_daggers")
		if wlv > 0:
			var wdmg := int(round(float(9 + (wlv - 1) * 5) * combo_mult))
			if wlv >= 6:
				announcements.append("冥火千刃狱降临！")
				for foe: Dictionary in living_enemies():
					_deal_damage_to_enemy(foe, int(round(float(wdmg) * 1.28)), hit_events, "千刃狱", Color("#ff385c"))
			else:
				var hits := 1 + mini(2, passive_level("prism_split"))
				for _h in range(hits):
					_ensure_valid_target()
					if not living_enemies().is_empty():
						_deal_damage_to_enemy(enemies[target_enemy_idx], int(round(float(wdmg) / float(hits) * 1.15)), hit_events, "飞刃", Color("#ff6b6b"))

	# AZURE: Ward + Crescent Aegis
	var blue := int(counts[Catalog.Gem.AZURE])
	if blue > 0:
		var ward_mult := 1.0 + float(passive_level("ward_mult")) * 0.20 + float(passive_level("iron_thorns")) * 0.20
		var gained_ward := int(round(float(blue) * 2.8 * combo_mult * ward_mult))
		var wlv := weapon_level("lunar_aegis")
		if wlv >= 6:
			gained_ward = int(round(float(gained_ward) * 1.6))
			announcements.append("月蚀天壁展开！")
			for foe: Dictionary in living_enemies():
				var cap := int(current_enemy_intent(foe).steps) + 1
				foe.steps_left = mini(cap, int(foe.steps_left) + 1)
		elif wlv > 0:
			gained_ward += 3 + wlv * 2
		ward += gained_ward
		if wlv > 0 and not living_enemies().is_empty():
			_ensure_valid_target()
			_deal_damage_to_enemy(enemies[target_enemy_idx], 7 + wlv * 4, hit_events, "月牙斩", Color("#38bdf8"))

	# JADE: Venom + Viper Hex
	var green := int(counts[Catalog.Gem.JADE])
	if green > 0 and not living_enemies().is_empty():
		_ensure_valid_target()
		var v_mult := 1.0 + float(passive_level("blight_vial")) * 0.22
		var stacks := maxi(1, int(round(float(green) * 1.2 * v_mult)) + passive_level("blight_vial"))
		var wlv := weapon_level("serpent_hex")
		if wlv > 0:
			stacks += 2 + wlv
		enemies[target_enemy_idx].venom = int(enemies[target_enemy_idx].venom) + stacks
		_deal_damage_to_enemy(enemies[target_enemy_idx], maxi(2, int(round(float(green) * 1.5))), hit_events, "+%d 毒" % stacks, Color("#2dd4bf"))
		if wlv >= 6:
			announcements.append("九头蛇瘟疫爆发！")
			for foe: Dictionary in living_enemies():
				if int(foe.venom) > 0:
					_deal_damage_to_enemy(foe, int(foe.venom) * 2, hit_events, "瘟疫爆发", Color("#5eead4"), false)

	# GOLD: XP Gems + Gold + Sunbreaker Cleave
	var yellow := int(counts[Catalog.Gem.GOLD])
	if yellow > 0:
		grant_xp(yellow * 3 + cascades * 2)
		grant_gold(yellow * 2)
		var wlv := weapon_level("solar_cleaver")
		if wlv > 0 and not living_enemies().is_empty():
			var sdmg := int(round(float(8 + (wlv - 1) * 5 + mini(24, gold / 15)) * combo_mult))
			if wlv >= 6:
				announcements.append("迈达斯超新星爆发！")
				shards_earned_run += 2
				meta.add_shards(2)
				for foe: Dictionary in living_enemies():
					_deal_damage_to_enemy(foe, int(round(float(sdmg) * 1.45)), hit_events, "超新星", Color("#fcd34d"))
			else:
				for foe: Dictionary in living_enemies():
					_deal_damage_to_enemy(foe, sdmg, hit_events, "破日斩", Color("#fbbf24"))

	# VIOLET: Arcane Chain Lightning + Frenzy Charge + Vulnerable
	var purple := int(counts[Catalog.Gem.VIOLET])
	if purple > 0:
		if _add_frenzy(float(purple) * 4.5):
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
				_deal_damage_to_enemy(foe, arc_dmg, hit_events, "虚空秘雷", Color("#c084fc"))

	# PEARL: Heal + Purify + Sanguine Nova
	var pearl := int(counts[Catalog.Gem.PEARL])
	if pearl > 0:
		heal_hero(maxi(1, int(round(float(pearl) * 0.95))))
		var wlv := weapon_level("blood_chalice")
		if wlv > 0 and not living_enemies().is_empty():
			var bdmg := int(round(float(8 + (wlv - 1) * 4) * combo_mult))
			for foe: Dictionary in living_enemies():
				_deal_damage_to_enemy(foe, bdmg * (2 if wlv >= 6 else 1), hit_events, "猩红圣环", Color("#fb7185"))

	# 4. General Combo & Special-Gem Weapons (Cascade Meteor + Runic Mortar)
	if cascades >= 2 and weapon_level("chain_meteor") > 0 and not living_enemies().is_empty():
		var mlv := weapon_level("chain_meteor")
		var mdmg := int(round(float(12 + (mlv - 1) * 7) * combo_mult))
		if mlv >= 6:
			announcements.append("天启星陨风暴！")
			for foe: Dictionary in living_enemies():
				_deal_damage_to_enemy(foe, int(round(float(mdmg) * 1.5)), hit_events, "天启星陨", Color("#fb923c"))
		else:
			_ensure_valid_target()
			_deal_damage_to_enemy(enemies[target_enemy_idx], mdmg, hit_events, "陨石", Color("#fb923c"))

	var sp_total := int(swap_res.specials_created) + int(swap_res.specials_detonated)
	if sp_total > 0 and not living_enemies().is_empty():
		var foundry_mult := 1.0 + float(meta.upgrade_level("runic_foundry")) * 0.15
		var base_blast := int(round(float(sp_total * 8) * foundry_mult))
		var rlv := weapon_level("rune_bomb_mortar")
		if rlv > 0:
			base_blast += int(round(float(14 + (rlv - 1) * 7) * (2.0 if rlv >= 6 else 1.0)))
			if rlv >= 6:
				announcements.append("湮灭巨炮轰鸣！")
				board.spawn_special_gems(Board.Special.LIGHTNING, 1)
		for foe: Dictionary in living_enemies():
			_deal_damage_to_enemy(foe, base_blast, hit_events, "符文爆破", Color("#f43f5e"))

	# 5. Montezuma 4 Double-Match COLOR TOTEMS!
	for t_color_v in swap_res.totems_triggered:
		var tc := int(t_color_v)
		_trigger_totem(tc, hit_events, announcements)
		if has_relic("totem_resonator"):
			if _add_frenzy(12.0):
				entered_frenzy = true

	# 6. General XP & Frenzy from cleared count (tighter pace so every Level-Up feels earned!)
	grant_xp(maxi(2, int(swap_res.total_cleared) + cascades * 2))
	if _add_frenzy(float(swap_res.total_cleared) * 1.65 + float(cascades) * 3.5):
		entered_frenzy = true
	if entered_frenzy:
		announcements.append("狂热模式开启！免步数且伤害 1.5×！")

	# 7. Venom tick across living enemies
	for foe: Dictionary in living_enemies():
		if int(foe.venom) > 0:
			_deal_damage_to_enemy(foe, int(foe.venom), hit_events, "剧毒", Color("#2dd4bf"), false)
			if not (has_relic("venom_crown") and str(foe.tier) == "boss"):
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
			return _build_swap_report(swap_res, hit_events, announcements, entered_frenzy, [], boss_phase2_uid, boss_phase2_ward_after, true, pre_enemies, pre_hero_hp, pre_hero_ward, hp, ward, enemies_stunned, 0)
		_finish_combat_victory(announcements)
		return _build_swap_report(swap_res, hit_events, announcements, entered_frenzy, [], boss_phase2_uid, boss_phase2_ward_after, false, pre_enemies, pre_hero_hp, pre_hero_ward, hp, ward, enemies_stunned, 0)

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

	return _build_swap_report(swap_res, hit_events, announcements, entered_frenzy, enemy_actions, boss_phase2_uid, boss_phase2_ward_after, wave_spawned, pre_enemies, pre_hero_hp, pre_hero_ward, hero_hp_before_enemy, hero_ward_before_enemy, enemies_stunned, doom_exploded, doom_exploded_positions)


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
			board.detonate_color(Catalog.Gem.CRIMSON, 4 + t_rank)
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
			grant_gold(int(round(20.0 * t_mult)))
			board.spawn_special_gems(Board.Special.BOMB, 2 if t_rank >= 3 else 1)
		Catalog.Gem.VIOLET:
			var dmg := int(round(18.0 * t_mult))
			for foe: Dictionary in living_enemies():
				foe.vulnerable = int(foe.vulnerable) + 2
				_deal_damage_to_enemy(foe, dmg, hit_events, "夜神风暴", Color("#c084fc"))
			_add_frenzy(14.0 + float(t_rank) * 4.0)
		Catalog.Gem.PEARL:
			heal_hero(8 + t_rank * 3)
			var purified := board.purify_board()
			if purified > 0:
				ward += purified * (3 + t_rank)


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
			var locked := board.apply_enemy_locks(int(intent.value))
			announcements.append("%s 封印了 %d 颗宝石！" % [str(foe.name), locked])
		"curse_board":
			var cursed := board.apply_enemy_curses(int(intent.value), 3)
			announcements.append("%s 种下了 %d 枚 3步厄运符石！快消除拆弹！" % [str(foe.name), cursed])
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
	if hp <= 0:
		if has_relic("phoenix_ash") and not phoenix_used:
			phoenix_used = true
			hp = maxi(1, int(round(float(max_hp) * 0.40)))
			frenzy_turns_left = 3
			announcements.append("凤凰余烬触发！浴火重生并进入狂热！")
		else:
			run_defeated = true
			in_combat = false


func _finish_combat_victory(announcements: Array[String]) -> void:
	in_combat = false
	combat_won = true
	if has_relic("golden_scarab"):
		gold += 20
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
	var stock: Array[Dictionary] = []
	for _i in range(2):
		var r := _roll_unowned_relic()
		if not r.is_empty() and not stock.any(func(it: Dictionary) -> bool: return it.id == r.id):
			var price := 75 if str(r.rarity) == "common" else (115 if str(r.rarity) == "uncommon" else 155)
			stock.append({"kind": "relic", "id": str(r.id), "name": str(r.name), "desc": str(r.desc), "price": price, "bought": false})
	stock.append({"kind": "draft", "id": "shop_scroll", "name": "晋升卷轴", "desc": "立刻触发一次升级三选一。", "price": 65, "bought": false})
	stock.append({"kind": "heal", "id": "shop_ambrosia", "name": "神酒药瓶", "desc": "立刻回复 35 点生命。", "price": 45, "bought": false})
	stock.append({"kind": "shards", "id": "shop_shards", "name": "星辰碎片袋", "desc": "获得 +20 星辰碎片（局外永久升级用）。", "price": 80, "bought": false})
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
