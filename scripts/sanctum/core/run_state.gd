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

# Montezuma 4 Frenzy & Combat Counters
var frenzy_gauge: float = 0.0 # 0..100
var frenzy_turns_left: int = 0
var total_matches_in_battle: int = 0
var first_crimson_triggered: bool = false
var best_combo_in_run: int = 0

# Active Combat State
var enemies: Array[Dictionary] = [] # {uid, def_id, name, hp, max_hp, ward, venom, vulnerable, intent_idx, steps_left, pattern, portrait, tint, tier, xp, gold, shards}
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

	var hp_bonus: int = meta.upgrade_level("hall_vitality") * 10
	max_hp = int(h.hp) + hp_bonus
	hp = max_hp
	ward = 0
	gold = 35 + meta.upgrade_level("runic_foundry") * 20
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
	var base := int(round(42.0 + float(lv - 1) * 28.0 + pow(float(lv - 1), 1.35) * 6.0))
	if has_relic("soul_magnet"):
		base = int(round(float(base) * 0.85))
	return maxi(25, base)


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
	target_enemy_idx = 0
	ward = 14 if has_relic("mirror_bulwark") else 0
	frenzy_gauge = 40.0 if has_relic("frenzy_core") else 0.0
	frenzy_turns_left = 0
	total_matches_in_battle = 0
	first_crimson_triggered = false
	pending_chest_evolutions = 0

	var h := Catalog.hero_by_id(hero_id)
	board.double_prism_relic = has_relic("alchemist_prism")
	board.setup(rng.randi(), h.gem_weights)
	if has_relic("void_heart"):
		board.last_matched_color = rng.randi_range(0, 5)

	var act_def: Dictionary = Catalog.ACTS[clampi(act_index - 1, 0, Catalog.ACTS.size() - 1)]
	var asc_hp_mult := 1.0 + float(ascension) * 0.14
	var floor_scale := 1.0 + float(floors_cleared) * 0.04

	if node_type == SpireMap.NodeType.BOSS:
		_spawn_enemy(str(act_def.boss), asc_hp_mult)
	elif node_type == SpireMap.NodeType.ELITE:
		_spawn_enemy(str(act_def.elites[0]), asc_hp_mult)
	else:
		var count := 2 if (act_index >= 2 or floors_cleared >= 3) else 1
		for _i in range(count):
			var eid: String = act_def.enemies[rng.randi_range(0, act_def.enemies.size() - 1)]
			_spawn_enemy(eid, asc_hp_mult * floor_scale * (0.82 if count == 2 else 1.0))

	if has_relic("witch_chalice"):
		for e: Dictionary in enemies:
			e.venom = int(e.venom) + 4


func _spawn_enemy(def_id: String, hp_mult: float) -> void:
	var def: Dictionary = Catalog.ENEMIES[def_id]
	var e_hp := maxi(16, int(round(float(def.hp) * hp_mult)))
	var first_intent: Dictionary = def.pattern[0]
	var delay := 1 if has_relic("lunar_hourglass") else 0
	enemies.append({
		"uid": _enemy_uid,
		"def_id": def_id,
		"name": str(def.name),
		"hp": e_hp,
		"max_hp": e_hp,
		"ward": 0,
		"venom": 0,
		"vulnerable": 0,
		"intent_idx": 0,
		"steps_left": int(first_intent.steps) + delay,
		"pattern": def.pattern,
		"portrait": str(def.portrait),
		"tint": def.get("tint", Color.WHITE),
		"tier": str(def.tier),
		"xp": int(def.xp),
		"gold": int(def.gold),
		"shards": int(def.get("shards", 4 if def.tier == "normal" else 14))
	})
	_enemy_uid += 1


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
		mult *= 1.75
	if has_relic("midas_idol"):
		mult *= (1.0 + float(gold) / 1000.0)
	mult *= (1.0 + float(passive_level("prism_split")) * 0.18)
	var crit_chance := 0.08 + float(passive_level("crit_oculus")) * 0.10
	var is_crit := is_crit_roll and rng.randf() < crit_chance
	if is_crit:
		var crit_mult := 1.65 + float(passive_level("crit_oculus")) * 0.20
		mult *= crit_mult
	return {"mult": mult, "crit": is_crit}


func _deal_damage_to_enemy(enemy: Dictionary, raw_amount: int, hit_events: Array, source: String, color: Color, allow_crit: bool = true) -> int:
	if int(enemy.hp) <= 0 or raw_amount <= 0:
		return 0
	var mod := _damage_multiplier(allow_crit)
	var dmg := float(raw_amount) * float(mod.mult)
	if int(enemy.vulnerable) > 0:
		dmg *= 1.35
	var final_dmg := maxi(1, int(round(dmg)))
	var absorbed := mini(int(enemy.ward), final_dmg)
	enemy.ward = int(enemy.ward) - absorbed
	var hp_dmg := final_dmg - absorbed
	enemy.hp = maxi(0, int(enemy.hp) - hp_dmg)
	if bool(mod.crit) and has_relic("eclipse_lens"):
		enemy.vulnerable = int(enemy.vulnerable) + 1
		_add_frenzy(10.0)
	# Reaper Scythe execute
	if int(enemy.hp) > 0 and has_relic("reaper_scythe") and str(enemy.tier) != "boss":
		if float(enemy.hp) / float(enemy.max_hp) <= 0.18:
			hp_dmg += int(enemy.hp)
			enemy.hp = 0
			source = "EXECUTE!"
	hit_events.append({
		"enemy_uid": int(enemy.uid), "amount": final_dmg, "crit": bool(mod.crit),
		"source": source, "color": color, "killed": int(enemy.hp) <= 0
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
			hit_events.append({"enemy_uid": int(other.uid), "amount": 0, "crit": false, "source": "PLAGUE SPREAD", "color": Color("#2dd4bf"), "killed": false})


func _add_frenzy(amount: float) -> bool:
	if frenzy_turns_left > 0:
		return false
	var mult := 1.0 + float(passive_level("frenzy_furnace")) * 0.25 + float(meta.upgrade_level("frenzy_brazier")) * 0.15
	frenzy_gauge = minf(100.0, frenzy_gauge + amount * mult)
	if frenzy_gauge >= 100.0:
		frenzy_gauge = 0.0
		var brazier: int = meta.upgrade_level("frenzy_brazier")
		var bonus_turns := (1 if brazier >= 3 else 0) + (1 if brazier >= 5 else 0) + passive_level("frenzy_furnace")
		frenzy_turns_left = 3 + bonus_turns
		return true
	return false


func perform_swap(a: Vector2i, b: Vector2i) -> Dictionary:
	if not in_combat or combat_won or run_defeated:
		return {"valid": false}
	var swap_res := board.execute_swap(a, b)
	if not bool(swap_res.get("valid", false)):
		return {"valid": false}

	total_matches_in_battle += 1
	var cascades := int(swap_res.cascades)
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
	var combo_mult := 1.0 + float(maxi(0, cascades - 1)) * 0.28
	var four_bonus := 1.30 if (int(swap_res.max_group_size) >= 4 and has_relic("obsidian_fang")) else 1.0
	var was_frenzy := frenzy_turns_left > 0
	var entered_frenzy := false

	_ensure_valid_target()

	# 1. Cursed gem backlash
	if int(swap_res.cursed_matched) > 0:
		var curse_dmg := int(swap_res.cursed_matched) * 4
		_damage_hero(curse_dmg, announcements)

	# 2. Storm Rod relic: every 5th swap spawns free Lightning Rune
	if has_relic("lightning_rod") and total_matches_in_battle % 5 == 0:
		board.spawn_special_gems(Board.Special.LIGHTNING, 1)
		announcements.append("Storm Rod forged Lightning!")

	# 3. Resolve each matched gem color -> Direct StS2 combat action + Vampire Survivors Weapon triggers!
	# CRIMSON: Direct Strike + Pyre Daggers
	var red := int(counts[Catalog.Gem.CRIMSON])
	if red > 0 and not living_enemies().is_empty():
		_ensure_valid_target()
		var base_strike := int(round(float(red) * 3.8 * combo_mult * four_bonus))
		_deal_damage_to_enemy(enemies[target_enemy_idx], base_strike, hit_events, "Pyre", Color("#ff5964"))
		if not first_crimson_triggered and has_relic("blood_compass"):
			first_crimson_triggered = true
			_ensure_valid_target()
			if not living_enemies().is_empty():
				_deal_damage_to_enemy(enemies[target_enemy_idx], 15, hit_events, "AMBUSH!", Color("#ff8a80"))
		var wlv := weapon_level("crimson_daggers")
		if wlv > 0:
			var wdmg := int(round(float(11 + (wlv - 1) * 6) * combo_mult))
			if wlv >= 6:
				announcements.append("HELLFIRE THOUSAND BLADES!")
				for foe: Dictionary in living_enemies():
					_deal_damage_to_enemy(foe, int(round(float(wdmg) * 1.45)), hit_events, "1000 BLADES", Color("#ff385c"))
				board.detonate_color(Catalog.Gem.CRIMSON, 4)
			else:
				var hits := 1 + mini(2, passive_level("prism_split"))
				for _h in range(hits):
					_ensure_valid_target()
					if not living_enemies().is_empty():
						_deal_damage_to_enemy(enemies[target_enemy_idx], int(round(float(wdmg) / float(hits) * 1.2)), hit_events, "Dagger", Color("#ff6b6b"))

	# AZURE: Ward + Crescent Aegis
	var blue := int(counts[Catalog.Gem.AZURE])
	if blue > 0:
		var ward_mult := 1.0 + float(passive_level("ward_mult")) * 0.20 + float(passive_level("iron_thorns")) * 0.20
		var gained_ward := int(round(float(blue) * 3.2 * combo_mult * ward_mult))
		var wlv := weapon_level("lunar_aegis")
		if wlv >= 6:
			gained_ward *= 2
			announcements.append("ECLIPSE BASTION!")
			for foe: Dictionary in living_enemies():
				foe.steps_left = int(foe.steps_left) + 1
		elif wlv > 0:
			gained_ward += 3 + wlv * 2
		ward += gained_ward
		if wlv > 0 and not living_enemies().is_empty():
			_ensure_valid_target()
			_deal_damage_to_enemy(enemies[target_enemy_idx], 8 + wlv * 5, hit_events, "Lunar Slash", Color("#38bdf8"))

	# JADE: Venom + Viper Hex
	var green := int(counts[Catalog.Gem.JADE])
	if green > 0 and not living_enemies().is_empty():
		_ensure_valid_target()
		var v_mult := 1.0 + float(passive_level("blight_vial")) * 0.25
		var stacks := maxi(1, int(round(float(green) * 1.4 * v_mult)) + passive_level("blight_vial"))
		var wlv := weapon_level("serpent_hex")
		if wlv > 0:
			stacks += 2 + wlv
		enemies[target_enemy_idx].venom = int(enemies[target_enemy_idx].venom) + stacks
		_deal_damage_to_enemy(enemies[target_enemy_idx], maxi(2, green * 2), hit_events, "+%d Venom" % stacks, Color("#2dd4bf"))
		if wlv >= 6:
			announcements.append("HYDRA PLAGUE ERUPTS!")
			for foe: Dictionary in living_enemies():
				if int(foe.venom) > 0:
					_deal_damage_to_enemy(foe, int(foe.venom) * 2, hit_events, "PLAGUE!", Color("#5eead4"), false)

	# GOLD: XP Gems + Gold + Sunbreaker Cleave
	var yellow := int(counts[Catalog.Gem.GOLD])
	if yellow > 0:
		grant_xp(yellow * 5 + cascades * 3)
		grant_gold(yellow * 3)
		var wlv := weapon_level("solar_cleaver")
		if wlv > 0 and not living_enemies().is_empty():
			var sdmg := int(round(float(10 + (wlv - 1) * 6 + mini(28, gold / 12)) * combo_mult))
			if wlv >= 6:
				announcements.append("MIDAS SUPERNOVA!")
				shards_earned_run += 2
				meta.add_shards(2)
				for foe: Dictionary in living_enemies():
					_deal_damage_to_enemy(foe, int(round(float(sdmg) * 1.5)), hit_events, "SUPERNOVA", Color("#fcd34d"))
			else:
				for foe: Dictionary in living_enemies():
					_deal_damage_to_enemy(foe, sdmg, hit_events, "Solar Cleave", Color("#fbbf24"))

	# VIOLET: Arcane Chain Lightning + Frenzy Charge + Vulnerable
	var purple := int(counts[Catalog.Gem.VIOLET])
	if purple > 0:
		if _add_frenzy(float(purple) * 6.5):
			entered_frenzy = true
		var wlv := weapon_level("void_lightning")
		var arc_dmg := int(round(float(purple * 3 + (10 + wlv * 6 if wlv > 0 else 0)) * combo_mult))
		var strikes := 2 if wlv >= 6 else 1
		if wlv >= 6:
			announcements.append("ZEUS TEMPEST WRATH!")
			if _add_frenzy(25.0):
				entered_frenzy = true
		for _s in range(strikes):
			for foe: Dictionary in living_enemies():
				foe.vulnerable = int(foe.vulnerable) + 1
				_deal_damage_to_enemy(foe, arc_dmg, hit_events, "Void Arc", Color("#c084fc"))

	# PEARL: Heal + Purify + Sanguine Nova
	var pearl := int(counts[Catalog.Gem.PEARL])
	if pearl > 0:
		heal_hero(maxi(2, int(round(float(pearl) * 1.6))))
		var wlv := weapon_level("blood_chalice")
		if wlv > 0 and not living_enemies().is_empty():
			var bdmg := int(round(float(9 + (wlv - 1) * 5) * combo_mult))
			for foe: Dictionary in living_enemies():
				_deal_damage_to_enemy(foe, bdmg * (2 if wlv >= 6 else 1), hit_events, "Blood Nova", Color("#fb7185"))

	# 4. General Combo & Special-Gem Weapons (Cascade Meteor + Runic Mortar)
	if cascades >= 2 and weapon_level("chain_meteor") > 0 and not living_enemies().is_empty():
		var mlv := weapon_level("chain_meteor")
		var mdmg := int(round(float(14 + (mlv - 1) * 8) * combo_mult))
		if mlv >= 6:
			announcements.append("APOCALYPSE STARFALL!")
			for foe: Dictionary in living_enemies():
				_deal_damage_to_enemy(foe, int(round(float(mdmg) * 1.6)), hit_events, "STARFALL", Color("#fb923c"))
		else:
			_ensure_valid_target()
			_deal_damage_to_enemy(enemies[target_enemy_idx], mdmg, hit_events, "Meteor", Color("#fb923c"))

	var sp_total := int(swap_res.specials_created) + int(swap_res.specials_detonated)
	if sp_total > 0 and not living_enemies().is_empty():
		var foundry_mult := 1.0 + float(meta.upgrade_level("runic_foundry")) * 0.15
		var base_blast := int(round(float(sp_total * 10) * foundry_mult))
		var rlv := weapon_level("rune_bomb_mortar")
		if rlv > 0:
			base_blast += int(round(float(18 + (rlv - 1) * 9) * (2.2 if rlv >= 6 else 1.0)))
			if rlv >= 6:
				announcements.append("OBLIVION SIEGE CANNON!")
				board.spawn_special_gems(Board.Special.LIGHTNING, 1)
		for foe: Dictionary in living_enemies():
			_deal_damage_to_enemy(foe, base_blast, hit_events, "Runic Blast", Color("#f43f5e"))

	# 5. Montezuma 4 Double-Match COLOR TOTEMS!
	for t_color_v in swap_res.totems_triggered:
		var tc := int(t_color_v)
		_trigger_totem(tc, hit_events, announcements)
		if has_relic("totem_resonator"):
			if _add_frenzy(15.0):
				entered_frenzy = true

	# 6. General XP & Frenzy from cleared count
	grant_xp(maxi(3, int(swap_res.total_cleared) * 2 + cascades * 4))
	if _add_frenzy(float(swap_res.total_cleared) * 2.8 + float(cascades) * 6.0):
		entered_frenzy = true
	if entered_frenzy:
		announcements.append("FRENZY UNLEASHED! FREE TURNS & 1.75× DMG!")

	# 7. Venom tick across living enemies
	for foe: Dictionary in living_enemies():
		if int(foe.venom) > 0:
			_deal_damage_to_enemy(foe, int(foe.venom), hit_events, "Venom", Color("#2dd4bf"), false)
			if not (has_relic("venom_crown") and str(foe.tier) == "boss"):
				foe.venom = maxi(0, int(foe.venom) - 1)

	# 8. Check victory BEFORE enemy turns
	if living_enemies().is_empty():
		_finish_combat_victory(announcements)
		return _build_swap_report(swap_res, hit_events, announcements, entered_frenzy, [])

	# 9. Hybrid Step-Pulse Enemy Countdown (FREE during Frenzy!)
	var enemy_actions: Array = []
	if was_frenzy:
		frenzy_turns_left = maxi(0, frenzy_turns_left - 1)
	elif not entered_frenzy:
		for foe: Dictionary in living_enemies():
			foe.steps_left = int(foe.steps_left) - 1
			if int(foe.steps_left) <= 0:
				_execute_enemy_intent(foe, hit_events, enemy_actions, announcements)
				if run_defeated:
					break
				foe.intent_idx = (int(foe.intent_idx) + 1) % foe.pattern.size()
				var next_intent := current_enemy_intent(foe)
				foe.steps_left = int(next_intent.steps)

	if living_enemies().is_empty() and not combat_won and not run_defeated:
		_finish_combat_victory(announcements)

	return _build_swap_report(swap_res, hit_events, announcements, entered_frenzy, enemy_actions)


func _trigger_totem(color: int, hit_events: Array, announcements: Array[String]) -> void:
	var gdef: Dictionary = Catalog.GEMS[color]
	var t_key := "totem_" + str(gdef.key)
	var t_rank: int = meta.upgrade_level(t_key)
	var t_mult := (1.0 + float(t_rank) * 0.25 + float(passive_level("storm_capacitor")) * 0.22) * (1.35 if has_relic("totem_resonator") else 1.0)
	announcements.append("%s AWAKENED!" % str(gdef.totem).to_upper())
	match color:
		Catalog.Gem.CRIMSON:
			var dmg := int(round(22.0 * t_mult))
			for foe: Dictionary in living_enemies():
				_deal_damage_to_enemy(foe, dmg, hit_events, "ARES METEOR", Color("#ff4d5a"))
			board.detonate_color(Catalog.Gem.CRIMSON, 4 + t_rank)
		Catalog.Gem.AZURE:
			ward += int(round(18.0 * t_mult))
			for foe: Dictionary in living_enemies():
				foe.steps_left = int(foe.steps_left) + (2 if t_rank >= 3 else 1)
		Catalog.Gem.JADE:
			var mult := 2.0 + float(t_rank) * 0.30
			for foe: Dictionary in living_enemies():
				foe.venom = int(foe.venom) + 4
				_deal_damage_to_enemy(foe, int(round(float(foe.venom) * mult)), hit_events, "HECATE HEX!", Color("#2dd4bf"), false)
		Catalog.Gem.GOLD:
			grant_xp(int(round(28.0 * t_mult)))
			grant_gold(int(round(24.0 * t_mult)))
			board.spawn_special_gems(Board.Special.BOMB, 2 if t_rank >= 3 else 1)
		Catalog.Gem.VIOLET:
			var dmg := int(round(20.0 * t_mult))
			for foe: Dictionary in living_enemies():
				foe.vulnerable = int(foe.vulnerable) + 2
				_deal_damage_to_enemy(foe, dmg, hit_events, "NYX STORM", Color("#c084fc"))
			_add_frenzy(18.0 + float(t_rank) * 6.0)
		Catalog.Gem.PEARL:
			heal_hero(10 + t_rank * 4)
			var purified := board.purify_board()
			if purified > 0:
				ward += purified * (3 + t_rank)


func _execute_enemy_intent(foe: Dictionary, hit_events: Array, enemy_actions: Array, announcements: Array[String]) -> void:
	var intent := current_enemy_intent(foe)
	var asc_dmg := 1.0 + float(ascension) * 0.10
	var itype := str(intent.type)
	enemy_actions.append({"enemy_uid": int(foe.uid), "name": str(foe.name), "label": str(intent.label), "type": itype})
	match itype:
		"attack":
			var dmg := int(round(float(intent.value) * asc_dmg))
			_apply_enemy_hit_to_hero(foe, dmg, hit_events, announcements)
		"multi_attack":
			var hits := int(intent.get("hits", 2))
			var each := int(round(float(intent.value) * asc_dmg))
			for _i in range(hits):
				if run_defeated:
					break
				_apply_enemy_hit_to_hero(foe, each, hit_events, announcements)
		"ward_attack":
			foe.ward = int(foe.ward) + int(intent.get("ward", 12))
			var dmg := int(round(float(intent.value) * asc_dmg))
			_apply_enemy_hit_to_hero(foe, dmg, hit_events, announcements)
		"lock_board":
			var locked := board.apply_enemy_locks(int(intent.value))
			announcements.append("%s sealed %d gems in Stone!" % [str(foe.name), locked])
		"curse_board":
			var cursed := board.apply_enemy_curses(int(intent.value))
			announcements.append("%s cursed %d gems!" % [str(foe.name), cursed])


func _apply_enemy_hit_to_hero(foe: Dictionary, dmg: int, hit_events: Array, announcements: Array[String]) -> void:
	var blocked := mini(ward, dmg)
	var remaining := dmg - blocked
	if has_relic("cracked_aegis"):
		ward = int(floor(float(ward - blocked) * 0.5))
	else:
		ward = maxi(0, ward - blocked)
	# Thorns & Eclipse Bastion reflection!
	var thorns := passive_level("iron_thorns") * 4
	if weapon_level("lunar_aegis") >= 6 and blocked > 0:
		thorns += blocked
	if thorns > 0 and int(foe.hp) > 0:
		_deal_damage_to_enemy(foe, thorns, hit_events, "THORNS!", Color("#7dd3fc"), false)
	if remaining > 0:
		_damage_hero(remaining, announcements)


func _damage_hero(amount: int, announcements: Array[String]) -> void:
	hp = maxi(0, hp - amount)
	if hp <= 0:
		if has_relic("phoenix_ash") and not phoenix_used:
			phoenix_used = true
			hp = maxi(1, int(round(float(max_hp) * 0.40)))
			frenzy_turns_left = 3
			announcements.append("PHOENIX ASH REVIVES YOU IN FRENZY!")
		else:
			run_defeated = true
			in_combat = false


func _finish_combat_victory(announcements: Array[String]) -> void:
	in_combat = false
	combat_won = true
	if has_relic("golden_scarab"):
		gold += 20
	announcements.append("VICTORY!")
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
		hp = mini(max_hp, hp + int(round(float(max_hp) * 0.50)))
		map_state = SpireMap.generate_act(act_index, rng.randi())
		return {"screen": "map", "new_act": act_index}
	return {"screen": "map"}


func _build_swap_report(swap_res: Dictionary, hit_events: Array, announcements: Array[String], entered_frenzy: bool, enemy_actions: Array) -> Dictionary:
	return {
		"valid": true,
		"swap": swap_res,
		"hit_events": hit_events,
		"announcements": announcements,
		"entered_frenzy": entered_frenzy,
		"enemy_actions": enemy_actions,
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
			"synergy_hint": ("Evolves with %s" % str(Catalog.passive_by_id(str(w.evo_passive)).name)) + (" [OWNED!]" if pair_owned else "")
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
			"synergy_hint": ("Evolves %s" % str(Catalog.weapon_by_id(str(p.pairs_with)).name)) + (" [OWNED!]" if pair_owned else "")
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
		picks.append({"kind": "heal_gold", "id": "ambrosia_boon", "name": "Ambrosia Overflow",
			"next_level": 1, "is_new": false, "desc": "Restore 25 HP and gain +40 Gold.",
			"color": Color("#fcd34d"), "synergy_hint": "Maxed Build Bonus"})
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
				return "Claimed Relic: %s!" % str(r.name)
			gold += 80
			return "All relics owned! Claimed +80 Gold instead."
		"gold_for_upgrade":
			var cost := int(choice.get("cost", 45))
			if gold < cost:
				return "Not enough Gold!"
			gold -= cost
			return _upgrade_random_weapon()
		"heal":
			var h := heal_hero(int(choice.get("value", 12)))
			return "Recovered +%d HP." % h
		"heal_pct":
			var h := heal_hero(int(round(float(max_hp) * float(choice.get("value", 0.35)))))
			return "Moonwater restored +%d HP." % h
		"grant_wealth":
			var g := grant_gold(int(choice.get("gold", 75)))
			var sh := int(choice.get("shards", 10))
			shards_earned_run += sh
			meta.add_shards(sh)
			return "Helios blessed you: +%d Gold & +%d Star Shards!" % [g, sh]
		"free_draft":
			pending_level_ups += 1
			return "Nyx granted an immediate Level-Up Draft!"
		"upgrade_top_weapon":
			return _upgrade_random_weapon()
		"upgrade_passive":
			if not passives.is_empty():
				var pid: String = passives.keys()[0]
				if int(passives[pid]) < 5:
					passives[pid] = int(passives[pid]) + 1
					return "Tempered %s to Lv%d!" % [str(Catalog.passive_by_id(pid).name), int(passives[pid])]
			var p: Dictionary = Catalog.PASSIVES[rng.randi_range(0, Catalog.PASSIVES.size() - 1)]
			passives[str(p.id)] = mini(5, passive_level(str(p.id)) + 1)
			return "Forged Passive: %s!" % str(p.name)
		"salvage":
			gold += int(choice.get("gold", 55))
			var hp_add := int(choice.get("hp", 8))
			max_hp += hp_add
			hp += hp_add
			return "Salvaged +%d Gold & +%d Max HP!" % [int(choice.get("gold", 55)), hp_add]
		"gold_for_relic_shards":
			var cost := int(choice.get("cost", 40))
			if gold < cost:
				return "Not enough Gold!"
			gold -= cost
			var sh := int(choice.get("shards", 25))
			shards_earned_run += sh
			meta.add_shards(sh)
			var r := _roll_unowned_relic()
			if not r.is_empty():
				add_relic(str(r.id))
				return "Won %s + %d Star Shards!" % [str(r.name), sh]
			return "Won +%d Star Shards!" % sh
		"heal_and_gold":
			var h := heal_hero(int(choice.get("heal", 25)))
			gold += int(choice.get("gold", 25))
			return "Restored +%d HP & +%d Gold." % [h, int(choice.get("gold", 25))]
	return "The shadows part..."


func _upgrade_random_weapon() -> String:
	for wid: String in weapons.keys():
		if int(weapons[wid]) < 5:
			weapons[wid] = int(weapons[wid]) + 1
			return "Tempered %s to Lv%d!" % [str(Catalog.weapon_by_id(wid).name), int(weapons[wid])]
	var evo := try_trigger_evolution()
	if not evo.is_empty():
		return "EVOLVED INTO %s!" % str(evo.evo_name)
	gold += 60
	return "Weapons maxed! Gained +60 Gold."


func resolve_shrine(option: String) -> String:
	if option == "rest":
		var h := heal_hero(int(round(float(max_hp) * 0.40)))
		return "Rested by the Pyre: +%d HP." % h
	elif option == "temper":
		return _upgrade_random_weapon()
	elif option == "evolve":
		var evo := try_trigger_evolution()
		if not evo.is_empty():
			return "MYTHIC EVOLUTION: %s!" % str(evo.evo_name)
		pending_level_ups += 1
		return "No Evolution ready yet — granted a Level-Up Draft!"
	return ""


func _generate_shop_stock() -> Array[Dictionary]:
	var stock: Array[Dictionary] = []
	for _i in range(2):
		var r := _roll_unowned_relic()
		if not r.is_empty() and not stock.any(func(it: Dictionary) -> bool: return it.id == r.id):
			var price := 75 if str(r.rarity) == "common" else (115 if str(r.rarity) == "uncommon" else 155)
			stock.append({"kind": "relic", "id": str(r.id), "name": str(r.name), "desc": str(r.desc), "price": price, "bought": false})
	stock.append({"kind": "draft", "id": "shop_scroll", "name": "Scroll of Ascension", "desc": "Trigger an immediate Level-Up Draft.", "price": 65, "bought": false})
	stock.append({"kind": "heal", "id": "shop_ambrosia", "name": "Ambrosia Flask", "desc": "Restore 35 HP immediately.", "price": 45, "bought": false})
	stock.append({"kind": "shards", "id": "shop_shards", "name": "Star Shard Satchel", "desc": "+20 Star Shards for Sanctum upgrades.", "price": 80, "bought": false})
	return stock


func buy_shop_item(item: Dictionary) -> String:
	if bool(item.get("bought", false)):
		return "Already purchased."
	var price := int(item.price)
	if gold < price:
		return "Need %d more Gold." % (price - gold)
	gold -= price
	item.bought = true
	match str(item.kind):
		"relic":
			add_relic(str(item.id))
			return "Equipped %s!" % str(item.name)
		"draft":
			pending_level_ups += 1
			return "Scroll read — Level-Up Draft ready!"
		"heal":
			var h := heal_hero(35)
			return "Drank Ambrosia: +%d HP." % h
		"shards":
			shards_earned_run += 20
			meta.add_shards(20)
			return "Gained +20 Star Shards!"
	return "Purchased."
