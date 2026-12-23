extends RefCounted
## Persistent Meta-Progression Store (Montezuma 4 Sanctum Upgrades + StS2 Unlocks & Ascension).
## Persists cleanly via localStorage on Web (through wordBuddiesHost) and ConfigFile on native desktop/headless.

const Catalog = preload("res://scripts/sanctum/core/sanctum_catalog.gd")

const STORAGE_KEY := "sanctumOfRunes.meta.v1"

var save_path: String = "user://sanctum-meta-v1.cfg"
var _host: Object = null

var star_shards: int = 35
var unlocked_heroes: Array[String] = ["nyx_ranger"]
var unlocked_relics: Array[String] = []
var completed_milestones: Array[String] = []
var building_levels: Dictionary = {} # upgrade_id -> int
var highest_ascension_unlocked: int = 0
var selected_hero: String = "nyx_ranger"
var selected_ascension: int = 0
var stats: Dictionary = {
	"runs": 0,
	"victories": 0,
	"elites_slain": 0,
	"evolutions_forged": 0,
	"best_combo": 0,
	"muted": false
}


func configure(path: String = "user://sanctum-meta-v1.cfg", host: Object = null) -> void:
	save_path = path
	_host = host
	_init_defaults()
	load_state()


func _init_defaults() -> void:
	star_shards = 35
	unlocked_heroes = ["nyx_ranger"]
	unlocked_relics.clear()
	for r: Dictionary in Catalog.RELICS:
		if bool(r.get("unlocked_default", false)):
			unlocked_relics.append(str(r.id))
	completed_milestones.clear()
	building_levels.clear()
	for u: Dictionary in Catalog.SANCTUM_UPGRADES:
		building_levels[str(u.id)] = 0
	highest_ascension_unlocked = 0
	selected_hero = "nyx_ranger"
	selected_ascension = 0
	stats = {"runs": 0, "victories": 0, "elites_slain": 0, "evolutions_forged": 0, "best_combo": 0, "muted": false}


func serialize() -> String:
	return JSON.stringify({
		"v": 1,
		"star_shards": star_shards,
		"unlocked_heroes": unlocked_heroes,
		"unlocked_relics": unlocked_relics,
		"completed_milestones": completed_milestones,
		"building_levels": building_levels,
		"highest_ascension_unlocked": highest_ascension_unlocked,
		"selected_hero": selected_hero,
		"selected_ascension": selected_ascension,
		"stats": stats
	})


func _apply_dict(d: Dictionary) -> void:
	star_shards = maxi(0, int(d.get("star_shards", 35)))
	unlocked_heroes.clear()
	for h in d.get("unlocked_heroes", ["nyx_ranger"]):
		var s := str(h)
		if not unlocked_heroes.has(s):
			unlocked_heroes.append(s)
	if not unlocked_heroes.has("nyx_ranger"):
		unlocked_heroes.append("nyx_ranger")
	for r in d.get("unlocked_relics", []):
		var s := str(r)
		if not unlocked_relics.has(s):
			unlocked_relics.append(s)
	completed_milestones.clear()
	for m in d.get("completed_milestones", []):
		var s := str(m)
		if not completed_milestones.has(s):
			completed_milestones.append(s)
	var b: Dictionary = d.get("building_levels", {})
	for u: Dictionary in Catalog.SANCTUM_UPGRADES:
		var uid := str(u.id)
		building_levels[uid] = clampi(int(b.get(uid, 0)), 0, int(u.max_level))
	highest_ascension_unlocked = clampi(int(d.get("highest_ascension_unlocked", 0)), 0, 10)
	selected_hero = str(d.get("selected_hero", "nyx_ranger"))
	if not unlocked_heroes.has(selected_hero):
		selected_hero = "nyx_ranger"
	selected_ascension = clampi(int(d.get("selected_ascension", 0)), 0, highest_ascension_unlocked)
	var st: Dictionary = d.get("stats", {})
	for k in stats.keys():
		if st.has(k):
			stats[k] = st[k]


func load_state() -> bool:
	var raw: String = ""
	if _host != null:
		var val = _host.loadSanctumMeta()
		if val is String:
			raw = val
	elif not save_path.is_empty() and FileAccess.file_exists(save_path):
		raw = FileAccess.get_file_as_string(save_path)
	if raw.is_empty():
		return true
	var parsed = JSON.parse_string(raw)
	if parsed is Dictionary:
		_apply_dict(parsed)
		return true
	return false


func save_state() -> bool:
	var text := serialize()
	if _host != null:
		return bool(_host.saveSanctumMeta(text))
	if save_path.is_empty():
		return true
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return true


func upgrade_level(id: String) -> int:
	return int(building_levels.get(id, 0))


func buy_upgrade(id: String) -> bool:
	var def := Catalog.upgrade_by_id(id)
	if def.is_empty():
		return false
	var lv := upgrade_level(id)
	if lv >= int(def.max_level):
		return false
	var cost := Catalog.upgrade_cost(id, lv)
	if star_shards < cost:
		return false
	star_shards -= cost
	building_levels[id] = lv + 1
	save_state()
	return true


func unlock_hero(hero_id: String, free_unlock: bool = false) -> bool:
	if unlocked_heroes.has(hero_id):
		return true
	var h := Catalog.hero_by_id(hero_id)
	if h.is_empty():
		return false
	var cost := 0 if free_unlock else int(h.unlock_cost)
	if star_shards < cost:
		return false
	star_shards -= cost
	unlocked_heroes.append(hero_id)
	save_state()
	return true


func select_hero(hero_id: String) -> bool:
	if not unlocked_heroes.has(hero_id):
		return false
	selected_hero = hero_id
	save_state()
	return true


func select_ascension(level: int) -> void:
	selected_ascension = clampi(level, 0, highest_ascension_unlocked)
	save_state()


func set_muted(muted: bool) -> void:
	stats["muted"] = muted
	save_state()


func is_muted() -> bool:
	return bool(stats.get("muted", false))


func add_shards(amount: int) -> void:
	if amount > 0:
		star_shards += amount
		save_state()


func complete_milestone(milestone_id: String) -> Dictionary:
	if completed_milestones.has(milestone_id):
		return {}
	for m: Dictionary in Catalog.MILESTONES:
		if m.id == milestone_id:
			completed_milestones.append(milestone_id)
			star_shards += int(m.reward_shards)
			# Unlock linked relics & heroes!
			for r: Dictionary in Catalog.RELICS:
				if str(r.get("unlock_milestone", "")) == milestone_id and not unlocked_relics.has(str(r.id)):
					unlocked_relics.append(str(r.id))
			if milestone_id == "act1_clear":
				unlock_hero("pyre_witch", true)
			elif milestone_id == "first_evo":
				unlock_hero("moon_warden", true)
			elif milestone_id == "act3_clear":
				unlock_hero("solar_berserker", true)
				highest_ascension_unlocked = maxi(highest_ascension_unlocked, 1)
			save_state()
			return m
	return {}


func record_victory(ascension_cleared: int) -> void:
	stats["victories"] = int(stats.get("victories", 0)) + 1
	if ascension_cleared >= highest_ascension_unlocked and highest_ascension_unlocked < 10:
		highest_ascension_unlocked += 1
	save_state()
