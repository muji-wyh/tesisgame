extends RefCounted
## Pure headless Montezuma-4-inspired Match-3 Engine (8x8 board).
## Supports:
## - 6 elemental rune gems with hero-weighted spawning
## - Guaranteed playable board (zero initial auto-matches, auto-reshuffle on deadlock)
## - Special Gems: Lightning (4-match clears row/col), Rune Bomb (L/T clears 3x3), Prism (5-match clears whole color)
## - Enemy board hazards: Stone Lock (unlocks on adjacent match) and Cursed Gem (hurts hero if matched, purified by Pearl/Totem)
## - Consecutive same-color matching triggers Color Totems (Montezuma 4 signature!)
## - Cascade chain tracking + Frenzy charge calculation.

const ROWS := 8
const COLS := 8
const COLOR_COUNT := 5 # Polarized 5-gem system (Crimson/Azure/Jade/Gold/Violet) for higher 4/5-match planning!

enum Special { NONE = 0, LIGHTNING = 1, BOMB = 2, PRISM = 3 }

var rng := RandomNumberGenerator.new()
var grid: Array = [] # [row][col] -> Dictionary {id, color, special, locked, cursed, doom_steps}
var _next_tile_id: int = 1
var gem_weights: Array[float] = [1.0, 1.0, 1.0, 0.85, 1.0]
var last_matched_color: int = -1
var double_prism_relic: bool = false
var altar_cells: Dictionary = {} # Vector2i -> true (Glowing Altar Tiles: matches here deal 2x potency + bonus mana!)
var threatened_row: int = -1     # Enemy row-beam telegraph highlight (0..7 or -1)


func setup(seed_value: int = 0, weights: Array = [], extra_altars: int = 0) -> void:
	rng.seed = seed_value if seed_value != 0 else int(Time.get_ticks_usec())
	gem_weights = [1.0, 1.0, 1.0, 0.85, 1.0]
	for i in range(mini(COLOR_COUNT, weights.size())):
		gem_weights[i] = maxf(0.2, float(weights[i]))
	last_matched_color = -1
	threatened_row = -1
	_build_altar_cells(2 + maxi(0, extra_altars))
	_build_clean_board()


func _build_altar_cells(count: int) -> void:
	altar_cells.clear()
	var pool: Array[Vector2i] = []
	for r in range(1, ROWS - 1):
		for c in range(1, COLS - 1):
			pool.append(Vector2i(r, c))
	for _i in range(mini(count, pool.size())):
		var idx := rng.randi_range(0, pool.size() - 1)
		altar_cells[pool[idx]] = true
		pool.remove_at(idx)


func _new_cell(color: int, special: int = Special.NONE) -> Dictionary:
	var cid := _next_tile_id
	_next_tile_id += 1
	return {
		"id": cid,
		"color": color,
		"special": special,
		"locked": false,
		"cursed": false,
		"doom_steps": 0
	}


func _pick_weighted_color(forbidden: Array[int] = []) -> int:
	var total := 0.0
	for c in range(COLOR_COUNT):
		if c not in forbidden:
			total += gem_weights[c]
	if total <= 0.0:
		return rng.randi_range(0, COLOR_COUNT - 1)
	var roll := rng.randf() * total
	var acc := 0.0
	for c in range(COLOR_COUNT):
		if c in forbidden:
			continue
		acc += gem_weights[c]
		if roll <= acc:
			return c
	return 0


func _build_clean_board() -> void:
	grid.clear()
	for r in range(ROWS):
		var row: Array = []
		for c in range(COLS):
			var forbidden: Array[int] = []
			if c >= 2 and row[c - 1].color == row[c - 2].color:
				forbidden.append(int(row[c - 1].color))
			if r >= 2 and grid[r - 1][c].color == grid[r - 2][c].color:
				forbidden.append(int(grid[r - 1][c].color))
			row.append(_new_cell(_pick_weighted_color(forbidden)))
		grid.append(row)
	if not has_valid_move():
		reshuffle()


func cell_at(r: int, c: int) -> Dictionary:
	if r < 0 or r >= ROWS or c < 0 or c >= COLS:
		return {}
	return grid[r][c]


func are_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) + absi(a.y - b.y) == 1


func can_swap(a: Vector2i, b: Vector2i) -> bool:
	if not are_adjacent(a, b):
		return false
	if a.x < 0 or a.x >= ROWS or a.y < 0 or a.y >= COLS:
		return false
	if b.x < 0 or b.x >= ROWS or b.y < 0 or b.y >= COLS:
		return false
	var ca: Dictionary = grid[a.x][a.y]
	var cb: Dictionary = grid[b.x][b.y]
	if ca.is_empty() or cb.is_empty() or ca.locked or cb.locked:
		return false
	if int(ca.special) == Special.PRISM or int(cb.special) == Special.PRISM:
		return true
	if int(ca.special) != Special.NONE and int(cb.special) != Special.NONE:
		return true
	_swap_cells(a, b)
	var valid := not _find_match_groups().is_empty()
	_swap_cells(a, b)
	return valid


func _swap_cells(a: Vector2i, b: Vector2i) -> void:
	var tmp = grid[a.x][a.y]
	grid[a.x][a.y] = grid[b.x][b.y]
	grid[b.x][b.y] = tmp


func has_valid_move() -> bool:
	for r in range(ROWS):
		for c in range(COLS):
			if c + 1 < COLS and can_swap(Vector2i(r, c), Vector2i(r, c + 1)):
				return true
			if r + 1 < ROWS and can_swap(Vector2i(r, c), Vector2i(r + 1, c)):
				return true
	return false


func find_hint_move(busy_cells: Dictionary = {}) -> Array[Vector2i]:
	for r in range(ROWS):
		for c in range(COLS):
			if c + 1 < COLS:
				var a := Vector2i(r, c)
				var b := Vector2i(r, c + 1)
				if (busy_cells.is_empty() and can_swap(a, b)) or (not busy_cells.is_empty() and can_swap_with_busy(a, b, busy_cells)):
					return [a, b]
			if r + 1 < ROWS:
				var a := Vector2i(r, c)
				var b := Vector2i(r + 1, c)
				if (busy_cells.is_empty() and can_swap(a, b)) or (not busy_cells.is_empty() and can_swap_with_busy(a, b, busy_cells)):
					return [a, b]
	return []


func reshuffle() -> void:
	for attempt in range(25):
		var colors: Array[int] = []
		for r in range(ROWS):
			for c in range(COLS):
				if not grid[r][c].is_empty() and not grid[r][c].locked:
					colors.append(int(grid[r][c].color))
		for i in range(colors.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp := colors[i]
			colors[i] = colors[j]
			colors[j] = tmp
		var idx := 0
		for r in range(ROWS):
			for c in range(COLS):
				if not grid[r][c].is_empty() and not grid[r][c].locked:
					grid[r][c].color = colors[idx]
					idx += 1
		if _find_match_groups().is_empty() and has_valid_move():
			return
	_build_clean_board()


func snapshot_grid() -> Array:
	var out: Array = []
	for r in range(ROWS):
		var row: Array = []
		for c in range(COLS):
			var cell: Dictionary = grid[r][c]
			row.append(cell.duplicate() if not cell.is_empty() else {})
		out.append(row)
	return out


func can_swap_with_busy(a: Vector2i, b: Vector2i, busy_cells: Dictionary) -> bool:
	if busy_cells.has(a) or busy_cells.has(b):
		return false
	if not are_adjacent(a, b):
		return false
	if a.x < 0 or a.x >= ROWS or a.y < 0 or a.y >= COLS:
		return false
	if b.x < 0 or b.x >= ROWS or b.y < 0 or b.y >= COLS:
		return false
	var ca: Dictionary = grid[a.x][a.y]
	var cb: Dictionary = grid[b.x][b.y]
	if ca.is_empty() or cb.is_empty() or ca.locked or cb.locked:
		return false
	if int(ca.special) == Special.PRISM or int(cb.special) == Special.PRISM:
		return true
	if int(ca.special) != Special.NONE and int(cb.special) != Special.NONE:
		return true
	_swap_cells(a, b)
	var valid := not _find_match_groups(busy_cells).is_empty()
	_swap_cells(a, b)
	return valid


func commit_live_swap(a: Vector2i, b: Vector2i, busy_cells: Dictionary) -> Dictionary:
	## Executes ONLY the swap + immediate match identification (leaving matched cells intact
	## in grid until the FX + disappear phase finishes, then columns refill independently!).
	if not can_swap_with_busy(a, b, busy_cells):
		return {"valid": false}
	var ca: Dictionary = grid[a.x][a.y]
	var cb: Dictionary = grid[b.x][b.y]
	var prism_combo: bool = int(ca.special) == Special.PRISM or int(cb.special) == Special.PRISM
	var dual_special: bool = int(ca.special) != Special.NONE and int(cb.special) != Special.NONE
	_swap_cells(a, b)

	var forced: Dictionary = {}
	var extra_detonated := 0
	if prism_combo:
		var target_color: int = int(cb.color) if int(ca.special) == Special.PRISM else int(ca.color)
		forced[a] = true
		forced[b] = true
		if int(ca.special) == Special.PRISM and int(cb.special) == Special.PRISM:
			for r in range(ROWS):
				for c in range(COLS):
					var p := Vector2i(r, c)
					if not busy_cells.has(p) and not grid[r][c].is_empty():
						forced[p] = true
		else:
			for r in range(ROWS):
				for c in range(COLS):
					var p := Vector2i(r, c)
					if not busy_cells.has(p) and not grid[r][c].is_empty() and int(grid[r][c].color) == target_color:
						forced[p] = true
		extra_detonated = 1
	elif dual_special:
		for dr in range(-2, 3):
			for dc in range(-2, 3):
				var nr := b.x + dr
				var nc := b.y + dc
				if nr >= 0 and nr < ROWS and nc >= 0 and nc < COLS:
					var p := Vector2i(nr, nc)
					if not busy_cells.has(p) and not grid[nr][nc].is_empty():
						forced[p] = true
		for i in range(COLS):
			var p := Vector2i(b.x, i)
			if not busy_cells.has(p) and not grid[b.x][i].is_empty():
				forced[p] = true
		for i in range(ROWS):
			var p := Vector2i(i, b.y)
			if not busy_cells.has(p) and not grid[i][b.y].is_empty():
				forced[p] = true
		extra_detonated = 2

	var wave := detect_live_matches(busy_cells, a, b, forced, extra_detonated)
	if not bool(wave.get("has_match", false)):
		# Defensive rollback
		_swap_cells(a, b)
		return {"valid": false}
	wave["valid"] = true
	wave["swap_a"] = a
	wave["swap_b"] = b
	return wave


func detect_live_matches(busy_cells: Dictionary, swap_a: Vector2i = Vector2i(-1, -1), swap_b: Vector2i = Vector2i(-1, -1), forced: Dictionary = {}, extra_detonated: int = 0) -> Dictionary:
	## Detects all match groups on currently non-busy, non-empty cells WITHOUT clearing them yet.
	## Returns match metadata so the board view can play the full Montezuma FX glow before erasing!
	var groups := _find_match_groups(busy_cells)
	if groups.is_empty() and forced.is_empty():
		return {"has_match": false}

	var to_clear: Dictionary = forced.duplicate()
	var spawn_specials: Array = []
	var wave_colors: Dictionary = {}
	var max_group_size := 0

	for group: Dictionary in groups:
		var gcells: Array = group.cells
		var gcolor: int = int(group.color)
		wave_colors[gcolor] = true
		if gcells.size() > max_group_size:
			max_group_size = gcells.size()
		for pos: Vector2i in gcells:
			to_clear[pos] = true
		var anchor: Vector2i = swap_b if (swap_b.x >= 0 and gcells.has(swap_b)) else (swap_a if (swap_a.x >= 0 and gcells.has(swap_a)) else gcells[0])
		if gcells.size() >= 5 and bool(group.straight):
			spawn_specials.append({"pos": anchor, "color": gcolor, "special": Special.PRISM})
			if double_prism_relic and gcells.size() > 1:
				spawn_specials.append({"pos": gcells[1], "color": gcolor, "special": Special.PRISM})
		elif gcells.size() >= 5 or bool(group.is_lt):
			spawn_specials.append({"pos": anchor, "color": gcolor, "special": Special.BOMB})
		elif gcells.size() == 4:
			spawn_specials.append({"pos": anchor, "color": gcolor, "special": Special.LIGHTNING})

	var totems_triggered: Array = []
	for gcolor_key in wave_colors.keys():
		var gc := int(gcolor_key)
		if gc == last_matched_color and not totems_triggered.has(gc):
			totems_triggered.append(gc)
			last_matched_color = -1
		else:
			last_matched_color = gc

	# Chain-propagate special runes (only across non-busy non-empty cells)
	var specials_detonated := extra_detonated
	var queue: Array[Vector2i] = []
	for pos in to_clear.keys():
		queue.append(pos)
	var processed_specials: Dictionary = {}
	while not queue.is_empty():
		var p: Vector2i = queue.pop_front()
		var cell: Dictionary = grid[p.x][p.y]
		if cell.is_empty():
			continue
		var sp: int = int(cell.special)
		if sp == Special.NONE or processed_specials.has(p):
			continue
		processed_specials[p] = true
		specials_detonated += 1
		if sp == Special.LIGHTNING:
			for c in range(COLS):
				var np := Vector2i(p.x, c)
				if not to_clear.has(np) and not busy_cells.has(np) and not grid[np.x][np.y].is_empty():
					to_clear[np] = true
					queue.append(np)
			for r in range(ROWS):
				var np := Vector2i(r, p.y)
				if not to_clear.has(np) and not busy_cells.has(np) and not grid[np.x][np.y].is_empty():
					to_clear[np] = true
					queue.append(np)
		elif sp == Special.BOMB:
			for dr in range(-1, 2):
				for dc in range(-1, 2):
					var nr := p.x + dr
					var nc := p.y + dc
					if nr >= 0 and nr < ROWS and nc >= 0 and nc < COLS:
						var np := Vector2i(nr, nc)
						if not to_clear.has(np) and not busy_cells.has(np) and not grid[np.x][np.y].is_empty():
							to_clear[np] = true
							queue.append(np)
		elif sp == Special.PRISM:
			var tc := int(cell.color)
			for r in range(ROWS):
				for c in range(COLS):
					var np := Vector2i(r, c)
					if not to_clear.has(np) and not busy_cells.has(np) and not grid[r][c].is_empty() and int(grid[r][c].color) == tc:
						to_clear[np] = true
						queue.append(np)

	# Tally stats & collect matched cell descriptors (do NOT erase from grid yet!)
	var cleared_list: Array = []
	var color_counts := [0, 0, 0, 0, 0]
	var dominant_color := 0
	var max_c := -1
	var cursed_matched := 0
	var doom_defused := 0
	var locks_broken := 0
	var altar_hits := 0
	var unlock_positions: Array[Vector2i] = []

	for pos in to_clear.keys():
		var cell: Dictionary = grid[pos.x][pos.y]
		if cell.is_empty():
			continue
		if cell.locked:
			unlock_positions.append(pos)
			locks_broken += 1
			continue
		var col := clampi(int(cell.color), 0, COLOR_COUNT - 1)
		color_counts[col] = int(color_counts[col]) + 1
		if altar_cells.has(pos):
			altar_hits += 1
		if int(color_counts[col]) > max_c:
			max_c = int(color_counts[col])
			dominant_color = col
		var prev_doom := int(cell.get("doom_steps", 0))
		if prev_doom > 0:
			doom_defused += 1
			# Disarm immediately on grid so concurrent tick_doom_bombs() NEVER explodes a defused bomb!
			# (cleared_list carries `doom_steps` so the Board View still renders the badge during FX glow!)
			cell["doom_steps"] = 0
			cell.cursed = false
		elif cell.cursed:
			cursed_matched += 1
		cleared_list.append({"pos": pos, "color": col, "special": int(cell.special), "id": int(cell.id), "doom_steps": prev_doom})
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var np: Vector2i = pos + dir
			if np.x >= 0 and np.x < ROWS and np.y >= 0 and np.y < COLS:
				if not grid[np.x][np.y].is_empty() and grid[np.x][np.y].locked:
					if not unlock_positions.has(np):
						unlock_positions.append(np)
						locks_broken += 1

	return {
		"has_match": not cleared_list.is_empty() or not unlock_positions.is_empty(),
		"cleared": cleared_list,
		"unlock_positions": unlock_positions,
		"spawned_specials": spawn_specials,
		"color_counts": color_counts,
		"dominant_color": dominant_color,
		"total_cleared": cleared_list.size(),
		"specials_created": spawn_specials.size(),
		"specials_detonated": specials_detonated,
		"totems_triggered": totems_triggered,
		"cursed_matched": cursed_matched,
		"doom_defused": doom_defused,
		"locks_broken": locks_broken,
		"altar_hits": altar_hits,
		"max_group_size": max_group_size
	}


func commit_erase_cells(cleared_list: Array, unlock_positions: Array, spawned_specials: Array) -> void:
	## Step 2 of Montezuma rhythm: called AFTER the glow/FX phase finishes so tokens vanish
	## and leave visible empty wells for a crisp beat before gravity fills them!
	for p: Vector2i in unlock_positions:
		if p.x >= 0 and p.x < ROWS and p.y >= 0 and p.y < COLS and not grid[p.x][p.y].is_empty():
			grid[p.x][p.y].locked = false
	for item: Dictionary in cleared_list:
		var p: Vector2i = item.pos
		if p.x >= 0 and p.x < ROWS and p.y >= 0 and p.y < COLS:
			grid[p.x][p.y] = {}
	for sp_item: Dictionary in spawned_specials:
		var p: Vector2i = sp_item.pos
		if p.x >= 0 and p.x < ROWS and p.y >= 0 and p.y < COLS:
			grid[p.x][p.y] = _new_cell(int(sp_item.color), int(sp_item.special))


func apply_column_gravity_and_refill(col: int, busy_cells: Dictionary) -> Array:
	## Step 3 of Montezuma rhythm: independently drops & refills a single column once its
	## erased wells finish their empty hold beat (never disturbs busy cells in other columns,
	## and never pulls a currently-busy cell inside this column!).
	var falls: Array = []
	if col < 0 or col >= COLS:
		return falls
	# If any cell in this column is actively swapping or playing match-FX, wait until it clears!
	for r in range(ROWS):
		if busy_cells.has(Vector2i(r, col)):
			return falls
	var has_empty := false
	for r in range(ROWS):
		if grid[r][col].is_empty():
			has_empty = true
			break
	if not has_empty:
		return falls

	var write_r := ROWS - 1
	for r in range(ROWS - 1, -1, -1):
		if not grid[r][col].is_empty():
			var cell: Dictionary = grid[r][col]
			if write_r != r:
				grid[write_r][col] = cell
				grid[r][col] = {}
				falls.append({
					"id": int(cell.id), "col": col, "from_row": float(r), "to_row": float(write_r),
					"color": int(cell.color), "special": int(cell.special),
					"locked": bool(cell.locked), "cursed": bool(cell.cursed),
					"doom_steps": int(cell.get("doom_steps", 0))
				})
			write_r -= 1
	var spawn_count := write_r + 1
	for r in range(write_r, -1, -1):
		var fresh := _new_cell(_pick_weighted_color())
		grid[r][col] = fresh
		var from_r := float(r - spawn_count)
		falls.append({
			"id": int(fresh.id), "col": col, "from_row": from_r, "to_row": float(r),
			"color": int(fresh.color), "special": int(fresh.special),
			"locked": false, "cursed": false, "doom_steps": 0
		})
	return falls


func execute_swap(a: Vector2i, b: Vector2i) -> Dictionary:
	if not can_swap(a, b):
		return {"valid": false}
	var pre_swap_grid := snapshot_grid()
	var ca: Dictionary = grid[a.x][a.y]
	var cb: Dictionary = grid[b.x][b.y]
	var prism_combo: bool = int(ca.special) == Special.PRISM or int(cb.special) == Special.PRISM
	var dual_special: bool = int(ca.special) != Special.NONE and int(cb.special) != Special.NONE
	_swap_cells(a, b)
	var post_swap_grid := snapshot_grid()

	var result := {
		"valid": true,
		"swap_a": a,
		"swap_b": b,
		"pre_swap_grid": pre_swap_grid,
		"post_swap_grid": post_swap_grid,
		"cascades": 0,
		"total_cleared": 0,
		"color_counts": [0, 0, 0, 0, 0],
		"specials_created": 0,
		"specials_detonated": 0,
		"totems_triggered": [], # Array of color ints
		"cursed_matched": 0,
		"doom_defused": 0,
		"locks_broken": 0,
		"altar_hits": 0,
		"max_group_size": 0,
		"waves": [], # Visual replay waves: {wave_index, before_grid, cleared, spawned_specials, dominant_color, falls, after_grid}
		"reshuffled": false
	}

	var first_wave_forced: Dictionary = {} # pos -> true
	if prism_combo:
		var target_color: int = int(cb.color) if int(ca.special) == Special.PRISM else int(ca.color)
		first_wave_forced[a] = true
		first_wave_forced[b] = true
		if int(ca.special) == Special.PRISM and int(cb.special) == Special.PRISM:
			# Double Prism: obliterate entire board!
			for r in range(ROWS):
				for c in range(COLS):
					first_wave_forced[Vector2i(r, c)] = true
		else:
			for r in range(ROWS):
				for c in range(COLS):
					if int(grid[r][c].color) == target_color:
						first_wave_forced[Vector2i(r, c)] = true
		result.specials_detonated += 1
	elif dual_special:
		# Detonate 5x5 + cross around b!
		for dr in range(-2, 3):
			for dc in range(-2, 3):
				var nr := b.x + dr
				var nc := b.y + dc
				if nr >= 0 and nr < ROWS and nc >= 0 and nc < COLS:
					first_wave_forced[Vector2i(nr, nc)] = true
		for i in range(COLS):
			first_wave_forced[Vector2i(b.x, i)] = true
		for i in range(ROWS):
			first_wave_forced[Vector2i(i, b.y)] = true
		result.specials_detonated += 2

	var wave_index := 0
	var primary_swap_pos := b
	while true:
		var groups: Array = _find_match_groups()
		if groups.is_empty() and first_wave_forced.is_empty():
			break
		wave_index += 1
		result.cascades = wave_index
		var wave_before_grid := snapshot_grid()
		var to_clear: Dictionary = first_wave_forced.duplicate()
		first_wave_forced.clear()
		var spawn_specials: Array = []
		var wave_colors: Dictionary = {}

		for group: Dictionary in groups:
			var gcells: Array = group.cells
			var gcolor: int = int(group.color)
			wave_colors[gcolor] = true
			if gcells.size() > int(result.max_group_size):
				result.max_group_size = gcells.size()
			for pos: Vector2i in gcells:
				to_clear[pos] = true
			# Determine special gem creation (Montezuma 4 rules)
			var anchor: Vector2i = primary_swap_pos if gcells.has(primary_swap_pos) else (a if gcells.has(a) else gcells[0])
			if gcells.size() >= 5 and bool(group.straight):
				spawn_specials.append({"pos": anchor, "color": gcolor, "special": Special.PRISM})
				if double_prism_relic and gcells.size() > 1:
					spawn_specials.append({"pos": gcells[1], "color": gcolor, "special": Special.PRISM})
			elif gcells.size() >= 5 or bool(group.is_lt):
				spawn_specials.append({"pos": anchor, "color": gcolor, "special": Special.BOMB})
			elif gcells.size() == 4:
				spawn_specials.append({"pos": anchor, "color": gcolor, "special": Special.LIGHTNING})

		# Check Montezuma-4 Double-Match Totem trigger on wave 1 (and cascades!)
		for gcolor_key in wave_colors.keys():
			var gc := int(gcolor_key)
			if gc == last_matched_color and not result.totems_triggered.has(gc):
				result.totems_triggered.append(gc)
				last_matched_color = -1
			else:
				last_matched_color = gc

		# Propagate special gem chain detonations!
		var queue: Array[Vector2i] = []
		for pos in to_clear.keys():
			queue.append(pos)
		var processed_specials: Dictionary = {}
		while not queue.is_empty():
			var p: Vector2i = queue.pop_front()
			var cell: Dictionary = grid[p.x][p.y]
			if cell.is_empty():
				continue
			var sp: int = int(cell.special)
			if sp == Special.NONE or processed_specials.has(p):
				continue
			processed_specials[p] = true
			result.specials_detonated += 1
			if sp == Special.LIGHTNING:
				for c in range(COLS):
					var np := Vector2i(p.x, c)
					if not to_clear.has(np):
						to_clear[np] = true
						queue.append(np)
				for r in range(ROWS):
					var np := Vector2i(r, p.y)
					if not to_clear.has(np):
						to_clear[np] = true
						queue.append(np)
			elif sp == Special.BOMB:
				for dr in range(-1, 2):
					for dc in range(-1, 2):
						var nr := p.x + dr
						var nc := p.y + dc
						if nr >= 0 and nr < ROWS and nc >= 0 and nc < COLS:
							var np := Vector2i(nr, nc)
							if not to_clear.has(np):
								to_clear[np] = true
								queue.append(np)
			elif sp == Special.PRISM:
				var tc := int(cell.color)
				for r in range(ROWS):
					for c in range(COLS):
						if int(grid[r][c].color) == tc:
							var np := Vector2i(r, c)
							if not to_clear.has(np):
								to_clear[np] = true
								queue.append(np)

		# Break adjacent stone locks & tally cleared colors/curses
		var wave_cleared_list: Array = []
		var dominant_color := 0
		var max_c := -1
		var wave_color_tally := [0, 0, 0, 0, 0]
		for pos in to_clear.keys():
			var cell: Dictionary = grid[pos.x][pos.y]
			if cell.is_empty():
				continue
			if cell.locked:
				cell.locked = false
				result.locks_broken += 1
				continue
			var col := clampi(int(cell.color), 0, COLOR_COUNT - 1)
			result.color_counts[col] = int(result.color_counts[col]) + 1
			wave_color_tally[col] += 1
			if altar_cells.has(pos):
				result.altar_hits = int(result.altar_hits) + 1
			if wave_color_tally[col] > max_c:
				max_c = wave_color_tally[col]
				dominant_color = col
			if int(cell.get("doom_steps", 0)) > 0:
				result.doom_defused += 1
			elif cell.cursed:
				result.cursed_matched += 1
			result.total_cleared += 1
			wave_cleared_list.append({"pos": pos, "color": col, "special": int(cell.special)})
			# Unlock adjacent locked cells
			for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var np: Vector2i = pos + dir
				if np.x >= 0 and np.x < ROWS and np.y >= 0 and np.y < COLS:
					if not grid[np.x][np.y].is_empty() and grid[np.x][np.y].locked:
						grid[np.x][np.y].locked = false
						result.locks_broken += 1
			grid[pos.x][pos.y] = {}

		# Place newly forged special gems
		for sp_item: Dictionary in spawn_specials:
			var p: Vector2i = sp_item.pos
			grid[p.x][p.y] = _new_cell(int(sp_item.color), int(sp_item.special))
			result.specials_created += 1

		var wave_falls: Array = _apply_gravity_and_refill()
		var wave_after_grid := snapshot_grid()
		result.waves.append({
			"wave_index": wave_index,
			"before_grid": wave_before_grid,
			"cleared": wave_cleared_list,
			"spawned_specials": spawn_specials,
			"dominant_color": dominant_color,
			"falls": wave_falls,
			"after_grid": wave_after_grid
		})
		if wave_index >= 14:
			break

	if not has_valid_move():
		reshuffle()
		result.reshuffled = true
	return result


func _find_match_groups(excluded_cells: Dictionary = {}) -> Array:
	var h_runs: Array = []
	var v_runs: Array = []
	# Horizontal runs
	for r in range(ROWS):
		var c := 0
		while c < COLS:
			var p0 := Vector2i(r, c)
			var cell: Dictionary = grid[r][c]
			if cell.is_empty() or excluded_cells.has(p0):
				c += 1
				continue
			var col := int(cell.color)
			var run: Array[Vector2i] = [p0]
			var nc := c + 1
			while nc < COLS and not excluded_cells.has(Vector2i(r, nc)) and not grid[r][nc].is_empty() and int(grid[r][nc].color) == col:
				run.append(Vector2i(r, nc))
				nc += 1
			if run.size() >= 3:
				h_runs.append({"color": col, "cells": run, "straight": true})
			c = nc
	# Vertical runs
	for c in range(COLS):
		var r := 0
		while r < ROWS:
			var p0 := Vector2i(r, c)
			var cell: Dictionary = grid[r][c]
			if cell.is_empty() or excluded_cells.has(p0):
				r += 1
				continue
			var col := int(cell.color)
			var run: Array[Vector2i] = [p0]
			var nr := r + 1
			while nr < ROWS and not excluded_cells.has(Vector2i(nr, c)) and not grid[nr][c].is_empty() and int(grid[nr][c].color) == col:
				run.append(Vector2i(nr, c))
				nr += 1
			if run.size() >= 3:
				v_runs.append({"color": col, "cells": run, "straight": true})
			r = nr

	# Merge intersecting same-color runs (L / T / Cross shapes)
	var all_runs: Array = h_runs + v_runs
	var merged: Array = []
	var used: Array[bool] = []
	used.resize(all_runs.size())
	used.fill(false)

	for i in range(all_runs.size()):
		if used[i]:
			continue
		used[i] = true
		var col: int = int(all_runs[i].color)
		var cell_map: Dictionary = {}
		for p: Vector2i in all_runs[i].cells:
			cell_map[p] = true
		var is_lt := false
		var straight := true
		var changed := true
		while changed:
			changed = false
			for j in range(all_runs.size()):
				if used[j] or int(all_runs[j].color) != col:
					continue
				var overlaps := false
				for p: Vector2i in all_runs[j].cells:
					if cell_map.has(p):
						overlaps = true
						break
				if overlaps:
					used[j] = true
					is_lt = true
					straight = false
					for p: Vector2i in all_runs[j].cells:
						cell_map[p] = true
					changed = true
		var final_cells: Array[Vector2i] = []
		for p in cell_map.keys():
			final_cells.append(p)
		merged.append({"color": col, "cells": final_cells, "is_lt": is_lt, "straight": straight})
	return merged


func _apply_gravity_and_refill() -> Array:
	var falls: Array = [] # {id, col, from_row, to_row, color, special, locked, cursed}
	for c in range(COLS):
		var write_r := ROWS - 1
		for r in range(ROWS - 1, -1, -1):
			if not grid[r][c].is_empty():
				var cell: Dictionary = grid[r][c]
				if write_r != r:
					grid[write_r][c] = cell
					grid[r][c] = {}
					falls.append({
						"id": int(cell.id), "col": c, "from_row": float(r), "to_row": float(write_r),
						"color": int(cell.color), "special": int(cell.special),
						"locked": bool(cell.locked), "cursed": bool(cell.cursed),
						"doom_steps": int(cell.get("doom_steps", 0))
					})
				write_r -= 1
		var spawn_count := write_r + 1
		for r in range(write_r, -1, -1):
			var fresh := _new_cell(_pick_weighted_color())
			grid[r][c] = fresh
			var from_r := float(r - spawn_count)
			falls.append({
				"id": int(fresh.id), "col": c, "from_row": from_r, "to_row": float(r),
				"color": int(fresh.color), "special": int(fresh.special),
				"locked": false, "cursed": false, "doom_steps": 0
			})
	return falls


func apply_enemy_locks(count: int, excluded_cells: Dictionary = {}) -> int:
	var candidates: Array[Vector2i] = []
	for r in range(ROWS):
		for c in range(COLS):
			var pos := Vector2i(r, c)
			if excluded_cells.has(pos):
				continue
			var cell: Dictionary = grid[r][c]
			if not cell.is_empty() and not cell.locked and int(cell.special) == Special.NONE:
				candidates.append(pos)
	var applied := 0
	for _i in range(mini(count, candidates.size())):
		var idx := rng.randi_range(0, candidates.size() - 1)
		var p := candidates[idx]
		candidates.remove_at(idx)
		grid[p.x][p.y].locked = true
		applied += 1
	if excluded_cells.is_empty() and not has_valid_move():
		reshuffle()
	return applied


func apply_enemy_curses(count: int, doom_countdown: int = 3, excluded_cells: Dictionary = {}) -> int:
	## Plants ticking Doom-Curse Bombs on the board! Players MUST match them within `doom_countdown`
	## swaps to DEFUSE (earning bonus Frenzy + clean clear) — or they detonate for heavy damage!
	var candidates: Array[Vector2i] = []
	for r in range(ROWS):
		for c in range(COLS):
			var pos := Vector2i(r, c)
			if excluded_cells.has(pos):
				continue
			var cell: Dictionary = grid[r][c]
			if not cell.is_empty() and not cell.cursed and int(cell.get("doom_steps", 0)) <= 0 and not cell.locked and int(cell.special) == Special.NONE:
				candidates.append(pos)
	var applied := 0
	for _i in range(mini(count, candidates.size())):
		var idx := rng.randi_range(0, candidates.size() - 1)
		var p := candidates[idx]
		candidates.remove_at(idx)
		grid[p.x][p.y].cursed = true
		grid[p.x][p.y]["doom_steps"] = maxi(2, doom_countdown)
		applied += 1
	return applied


func tick_doom_bombs(excluded_cells: Dictionary = {}) -> Array[Vector2i]:
	## Decrements every active non-busy Doom-Curse Bomb by 1 step; clears and returns positions of any that hit 0!
	var exploded: Array[Vector2i] = []
	for r in range(ROWS):
		for c in range(COLS):
			var pos := Vector2i(r, c)
			if excluded_cells.has(pos):
				continue
			var cell: Dictionary = grid[r][c]
			if cell.is_empty():
				continue
			var ds := int(cell.get("doom_steps", 0))
			if ds > 0:
				ds -= 1
				if ds <= 0:
					cell.cursed = false
					cell["doom_steps"] = 0
					exploded.append(pos)
				else:
					cell["doom_steps"] = ds
	return exploded


func purify_board() -> int:
	var purified := 0
	for r in range(ROWS):
		for c in range(COLS):
			var cell: Dictionary = grid[r][c]
			if cell.is_empty():
				continue
			if cell.locked:
				cell.locked = false
				purified += 1
			if cell.cursed or int(cell.get("doom_steps", 0)) > 0:
				cell.cursed = false
				cell["doom_steps"] = 0
				purified += 1
	return purified


func spawn_special_gems(special_type: int, count: int, excluded_cells: Dictionary = {}) -> Array[Vector2i]:
	var spawned: Array[Vector2i] = []
	var candidates: Array[Vector2i] = []
	for r in range(ROWS):
		for c in range(COLS):
			var pos := Vector2i(r, c)
			if excluded_cells.has(pos):
				continue
			var cell: Dictionary = grid[r][c]
			if not cell.is_empty() and not cell.locked and int(cell.special) == Special.NONE:
				candidates.append(pos)
	for _i in range(mini(count, candidates.size())):
		var idx := rng.randi_range(0, candidates.size() - 1)
		var p := candidates[idx]
		candidates.remove_at(idx)
		grid[p.x][p.y].special = special_type
		spawned.append(p)
	return spawned


func detonate_color_positions(color: int, max_cells: int = 8, auto_refill: bool = true, excluded_cells: Dictionary = {}) -> Array[Vector2i]:
	var positions: Array[Vector2i] = []
	for r in range(ROWS):
		for c in range(COLS):
			if positions.size() >= max_cells:
				break
			var pos := Vector2i(r, c)
			if excluded_cells.has(pos):
				continue
			var cell: Dictionary = grid[r][c]
			if not cell.is_empty() and int(cell.color) == color and not cell.locked:
				grid[r][c] = {}
				positions.append(pos)
	if not positions.is_empty() and auto_refill:
		_apply_gravity_and_refill()
	return positions


func detonate_color(color: int, max_cells: int = 8, auto_refill: bool = true, excluded_cells: Dictionary = {}) -> int:
	return detonate_color_positions(color, max_cells, auto_refill, excluded_cells).size()


func transmute_gems(target_color: int, count: int, near_positions: Array = [], excluded_cells: Dictionary = {}) -> Array[Vector2i]:
	## Board-bending relic/skill primitive: paints `count` gems into `target_color` (preferring neighbors of `near_positions`)!
	var col := clampi(target_color, 0, COLOR_COUNT - 1)
	var preferred: Array[Vector2i] = []
	var fallback: Array[Vector2i] = []
	var seen: Dictionary = {}
	for p_v in near_positions:
		var p: Vector2i = p_v
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var np: Vector2i = p + d
			if np.x >= 0 and np.x < ROWS and np.y >= 0 and np.y < COLS and not seen.has(np) and not excluded_cells.has(np):
				seen[np] = true
				var cell: Dictionary = grid[np.x][np.y]
				if not cell.is_empty() and not cell.locked and int(cell.color) != col:
					preferred.append(np)
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(r, c)
			if seen.has(p) or excluded_cells.has(p):
				continue
			var cell: Dictionary = grid[r][c]
			if not cell.is_empty() and not cell.locked and int(cell.color) != col:
				fallback.append(p)
	var changed: Array[Vector2i] = []
	while changed.size() < count and not preferred.is_empty():
		var idx := rng.randi_range(0, preferred.size() - 1)
		var p := preferred[idx]
		preferred.remove_at(idx)
		grid[p.x][p.y].color = col
		changed.append(p)
	while changed.size() < count and not fallback.is_empty():
		var idx := rng.randi_range(0, fallback.size() - 1)
		var p := fallback[idx]
		fallback.remove_at(idx)
		grid[p.x][p.y].color = col
		changed.append(p)
	if excluded_cells.is_empty() and not has_valid_move():
		reshuffle()
	return changed


func detonate_row(row_idx: int, auto_refill: bool = true, excluded_cells: Dictionary = {}) -> Dictionary:
	## Clears an entire row (used by Gravity Breaker relic & Enemy Row-Beam!) and refills cleanly.
	var r := clampi(row_idx, 0, ROWS - 1)
	var color_counts := [0, 0, 0, 0, 0]
	var positions: Array[Vector2i] = []
	for c in range(COLS):
		var pos := Vector2i(r, c)
		if excluded_cells.has(pos):
			continue
		var cell: Dictionary = grid[r][c]
		if cell.is_empty():
			continue
		if cell.locked:
			cell.locked = false
			continue
		var col := clampi(int(cell.color), 0, COLOR_COUNT - 1)
		color_counts[col] += 1
		positions.append(pos)
		grid[r][c] = {}
	if not positions.is_empty() and auto_refill:
		_apply_gravity_and_refill()
	return {"cleared": positions.size(), "positions": positions, "color_counts": color_counts}


func detonate_center_cross(auto_refill: bool = true, excluded_cells: Dictionary = {}) -> Dictionary:
	## Crimson Cross active skill: obliterates row 3 + col 4 (15 tiles!) for explosive board manipulation!
	var positions: Array[Vector2i] = []
	var color_counts := [0, 0, 0, 0, 0]
	var seen: Dictionary = {}
	for i in range(COLS):
		seen[Vector2i(3, i)] = true
	for i in range(ROWS):
		seen[Vector2i(i, 4)] = true
	for p: Vector2i in seen.keys():
		if excluded_cells.has(p):
			continue
		var cell: Dictionary = grid[p.x][p.y]
		if cell.is_empty():
			continue
		if cell.locked:
			cell.locked = false
		var col := clampi(int(cell.color), 0, COLOR_COUNT - 1)
		color_counts[col] += 1
		positions.append(p)
		grid[p.x][p.y] = {}
	if not positions.is_empty() and auto_refill:
		_apply_gravity_and_refill()
	return {"cleared": positions.size(), "positions": positions, "color_counts": color_counts}


func most_abundant_color() -> int:
	## Used by Gem-Devourer enemies (Ember Hound / Void Reaper) to eat the most plentiful color on the board!
	var tally := [0, 0, 0, 0, 0]
	for r in range(ROWS):
		for c in range(COLS):
			var cell: Dictionary = grid[r][c]
			if not cell.is_empty() and not cell.locked:
				tally[clampi(int(cell.color), 0, COLOR_COUNT - 1)] += 1
	var best_c := 0
	var best_n := -1
	for c in range(COLOR_COUNT):
		if tally[c] > best_n:
			best_n = tally[c]
			best_c = c
	return best_c


func devour_abundant_color(max_cells: int = 5, auto_refill: bool = true, excluded_cells: Dictionary = {}) -> Dictionary:
	var tc := most_abundant_color()
	var positions: Array[Vector2i] = []
	for r in range(ROWS):
		for c in range(COLS):
			if positions.size() >= max_cells:
				break
			var pos := Vector2i(r, c)
			if excluded_cells.has(pos):
				continue
			var cell: Dictionary = grid[r][c]
			if not cell.is_empty() and not cell.locked and int(cell.color) == tc:
				positions.append(pos)
				grid[r][c] = {}
	if not positions.is_empty() and auto_refill:
		_apply_gravity_and_refill()
	return {"color": tc, "eaten": positions.size(), "positions": positions}
