extends RefCounted
## Pure Slay-the-Spire-2 style branching map generator for Acts 1–3.
## Generates 12 floors per Act with 3–4 lanes, guaranteed connected DAG paths,
## and strategic node placement: Combat, Elite, Event (?), Shrine (Rest/Upgrade), Shop, Treasure, Boss.

enum NodeType { COMBAT, ELITE, EVENT, SHRINE, SHOP, TREASURE, BOSS }

const TYPE_NAMES := {
	NodeType.COMBAT: "战斗",
	NodeType.ELITE: "精英",
	NodeType.EVENT: "神谕",
	NodeType.SHRINE: "营火",
	NodeType.SHOP: "商贩",
	NodeType.TREASURE: "秘宝",
	NodeType.BOSS: "领主",
}

const TYPE_ICONS := {
	NodeType.COMBAT: "res://assets/sanctum/art/icons/icon_sword.webp",
	NodeType.ELITE: "res://assets/sanctum/art/icons/icon_skull.webp",
	NodeType.EVENT: "res://assets/sanctum/art/icons/icon_oracle.webp",
	NodeType.SHRINE: "res://assets/sanctum/art/icons/icon_flame.webp",
	NodeType.SHOP: "res://assets/sanctum/art/icons/icon_gold.webp",
	NodeType.TREASURE: "res://assets/sanctum/art/icons/icon_sanctum.webp",
	NodeType.BOSS: "res://assets/sanctum/art/icons/icon_crown.webp",
}


static func generate_act(act_index: int, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + act_index * 997
	var floors := 11 # Floor 0..9 + Floor 10 = Boss
	var nodes: Dictionary = {} # node_id -> Dictionary
	var floor_ids: Array = []

	for f in range(floors):
		var row_ids: Array[String] = []
		if f == floors - 1:
			var bid := "a%d_f%d_0" % [act_index, f]
			nodes[bid] = {
				"id": bid, "floor": f, "lane": 1.5, "type": NodeType.BOSS,
				"next": [], "visited": false, "act": act_index
			}
			row_ids.append(bid)
		else:
			var lane_count := 3 if (f == 0 or f == floors - 2) else (4 if rng.randf() < 0.55 else 3)
			var lanes: Array[int] = []
			if lane_count == 3:
				lanes = [0, 1, 2]
			else:
				lanes = [0, 1, 2, 3]
			for idx in range(lanes.size()):
				var nid := "a%d_f%d_%d" % [act_index, f, idx]
				var ntype := _pick_node_type(f, floors, rng)
				var norm_lane := float(idx) * (3.0 / maxf(1.0, float(lanes.size() - 1))) if lanes.size() > 1 else 1.5
				nodes[nid] = {
					"id": nid, "floor": f, "lane": norm_lane, "type": ntype,
					"next": [], "visited": false, "act": act_index
				}
				row_ids.append(nid)
		floor_ids.append(row_ids)

	# Wire DAG edges floor f -> floor f+1 with no crossing dead-ends
	for f in range(floors - 1):
		var cur: Array = floor_ids[f]
		var nxt: Array = floor_ids[f + 1]
		var incoming: Dictionary = {}
		for cid: String in cur:
			var clane: float = float(nodes[cid].lane)
			# Connect to nearest 1–2 lanes above
			var sorted_nxt: Array = nxt.duplicate()
			sorted_nxt.sort_custom(func(a: String, b: String) -> bool:
				return absf(float(nodes[a].lane) - clane) < absf(float(nodes[b].lane) - clane))
			var primary: String = sorted_nxt[0]
			nodes[cid].next.append(primary)
			incoming[primary] = true
			if sorted_nxt.size() > 1 and rng.randf() < 0.62:
				var sec: String = sorted_nxt[1]
				if absf(float(nodes[sec].lane) - clane) <= 1.65:
					nodes[cid].next.append(sec)
					incoming[sec] = true
		# Ensure every node on f+1 has at least one incoming edge
		for nid: String in nxt:
			if not incoming.has(nid):
				var nlane: float = float(nodes[nid].lane)
				var best_c: String = cur[0]
				var best_d := INF
				for cid: String in cur:
					var d := absf(float(nodes[cid].lane) - nlane)
					if d < best_d:
						best_d = d
						best_c = cid
				if not nodes[best_c].next.has(nid):
					nodes[best_c].next.append(nid)

	return {
		"act": act_index,
		"floors": floors,
		"floor_ids": floor_ids,
		"nodes": nodes,
		"current_node_id": "",
		"available_ids": floor_ids[0].duplicate()
	}


static func _pick_node_type(floor_idx: int, total_floors: int, rng: RandomNumberGenerator) -> int:
	if floor_idx == 0:
		return NodeType.COMBAT
	if floor_idx == total_floors - 2:
		return NodeType.SHRINE
	if floor_idx == 5:
		return NodeType.TREASURE
	var roll := rng.randf()
	if floor_idx >= 3 and roll < 0.22:
		return NodeType.ELITE
	if roll < 0.42:
		return NodeType.EVENT
	if roll < 0.54:
		return NodeType.SHOP
	if floor_idx >= 4 and roll < 0.66:
		return NodeType.SHRINE
	return NodeType.COMBAT
