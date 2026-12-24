extends Control
## Montezuma-4 Concurrent Cell-Level 8x8 Match-3 Rune Gem Board View.
## Calibrated directly to 手感.mp4 measured frame timings (30 fps = 33.3 ms/frame):
## 1. Deliberate, readable Token Swap slide: 0.235s smooth cubic ease-out with subtle arc
##    (Invalid swap: 0.22s out -> 0.22s elastic return — never twitchy or rushed).
## 2. True 3-Step Match Cadence (NEVER fills immediately!):
##    - Step A (FX Glow, ~0.46s): Matched tokens flash with Montezuma's multi-pulse white-hot
##      starlight shimmer & halo WHILE staying in place.
##    - Step B (Shatter & Disappear, ~0.10s + Empty Well Hold, ~0.14s): Tokens burst into
##      faceted shards & shockwave rings, then vanish leaving crisp empty stone wells!
##    - Step C (Per-Column Independent Refill & Heavy Stone Bounce): Only the affected columns
##      drop & refill after their empty-hold finishes (~10.5 tiles/s + tactile -6.5% bounce).
## 3. TRUE Concurrent Free-Swap: During Step A (FX Glow), Step B (Disappear / Empty Hold), and
##    Step C (Column Falling), every OTHER non-busy token on the 8x8 board remains 100% live and
##    swappable — players can chain multiple simultaneous matches across the board just like
##    Treasures of Montezuma 4!
## 4. Box-Edge Crossing Input: Pressing a token anchors it firmly in its cell (zero drag-follow);
##    crossing its cell box edge triggers a single crisp swap in the crossed direction.

signal swap_attempted(a: Vector2i, b: Vector2i)
signal swap_started(a: Vector2i, b: Vector2i)
signal wave_shattered(wave_index: int, cleared_count: int)
signal match_wave_resolved(wave_payload: Dictionary, is_player_swap: bool, board_global_center: Vector2)
signal invalid_swap_triggered(a: Vector2i, b: Vector2i)
signal cell_selected(cell: Vector2i)
signal phase_changed(new_phase: int)
signal hint_shown
signal tiles_landed
signal special_forged
signal special_detonated(special_type: int)
signal wave_popped(wave_index: int, dominant_color: int, cleared_count: int, board_global_center: Vector2)
signal cascade_finished

const Catalog = preload("res://scripts/sanctum/core/sanctum_catalog.gd")
const Board = preload("res://scripts/sanctum/core/match3_board.gd")
const Hades = preload("res://scripts/sanctum/ui/hades_theme.gd")

# Calibrated Montezuma Kinematics (measured from 手感.mp4)
const SWAP_DURATION := 0.235           # ~7 frames @30fps — readable, weighty slide (not too fast!)
const INVALID_OUT_DURATION := 0.215    # ~6.5 frames out
const INVALID_BACK_DURATION := 0.225   # ~6.8 frames elastic return
const MATCH_FX_DURATION := 0.460       # Step 1: multi-pulse white-hot match glow FX
const MATCH_SHATTER_DURATION := 0.110  # Step 2a: crisp shatter collapse
const EMPTY_HOLD_DURATION := 0.140     # Step 2b: visible empty stone wells before refill!
const FALL_SPEED_TILES_PER_SEC := 10.6 # Step 3: weighty waterfall gravity
const FALL_ACCEL_TILES_PER_SEC2 := 26.0
const BOUNCE_DURATION := 0.130

enum AnimPhase { IDLE, SWAPPING, INVALID_SWAP, POPPING, FALLING }

var board_ref: Board
var gem_textures: Array[Texture2D] = []
var selected_cell := Vector2i(-1, -1)
var hover_cell := Vector2i(-1, -1)
var drag_start_cell := Vector2i(-1, -1)
var is_dragging := false
var input_enabled := true
var frenzy_active := false
var reduced_motion := false

var _grid_rect := Rect2()
var _cell_size: float = 48.0
var _elapsed: float = 0.0
var _idle_hint_timer: float = 0.0
var _hint_pair: Array[Vector2i] = []

# Concurrent Activity Pools (multiple independent swaps, FX groups, empty wells & column falls!)
var _phase: int = AnimPhase.IDLE # Summary phase for telemetry/status
var _active_swaps: Array[Dictionary] = []
#   {a, b, cell_a, cell_b, t, valid, invalid_phase}
var _active_matches: Array[Dictionary] = []
#   {wave_index, payload, cells_snapshot, positions, t, stage ("fx"|"shatter"|"empty"), cols}
var _falling_tiles: Array[Dictionary] = []
#   {id, col, from_row, to_row, cur_row, vel, delay, color, special, locked, cursed, landed}
var _falling_targets: Dictionary = {} # Vector2i(to_row, col) -> true
var _combo_chain_level: int = 0
var _combo_reset_timer: float = 0.0
var _had_activity: bool = false

# Tactile Micro-Juice Pools
var _pop_particles: Array[Dictionary] = []
var _shock_rings: Array[Dictionary] = []
var _combo_popups: Array[Dictionary] = []
var _flash_cells: Array[Dictionary] = []
var _land_squashes: Dictionary = {} # Vector2i -> float
var _neighbor_nudges: Dictionary = {} # Vector2i -> {offset: Vector2, t: float, max_t: float}
var _special_beams: Array[Dictionary] = []
var _select_pulse_t: float = 0.0
var _micro_dip_y: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	for g: Dictionary in Catalog.GEMS:
		gem_textures.append(load(str(g.texture)))


func bind(b: Board) -> void:
	board_ref = b
	selected_cell = Vector2i(-1, -1)
	hover_cell = Vector2i(-1, -1)
	drag_start_cell = Vector2i(-1, -1)
	is_dragging = false
	_hint_pair.clear()
	_idle_hint_timer = 0.0
	_active_swaps.clear()
	_active_matches.clear()
	_falling_tiles.clear()
	_falling_targets.clear()
	_combo_chain_level = 0
	_combo_reset_timer = 0.0
	_had_activity = false
	_land_squashes.clear()
	_neighbor_nudges.clear()
	_pop_particles.clear()
	_shock_rings.clear()
	_combo_popups.clear()
	_flash_cells.clear()
	_special_beams.clear()
	_micro_dip_y = 0.0
	_update_summary_phase()
	queue_redraw()


func is_animating() -> bool:
	return not _active_swaps.is_empty() or not _active_matches.is_empty() or not _falling_tiles.is_empty()


func _collect_busy_cells(exclude_falling: bool = false) -> Dictionary:
	## Returns Dictionary<Vector2i, true> of cells currently occupied by an active swap,
	## a glowing/shattering/empty-holding match group, or (optionally) a falling tile.
	var busy: Dictionary = {}
	for sw: Dictionary in _active_swaps:
		busy[sw.a] = true
		busy[sw.b] = true
	for mg: Dictionary in _active_matches:
		for p: Vector2i in mg.positions:
			busy[p] = true
	if not exclude_falling:
		for pos in _falling_targets.keys():
			busy[pos] = true
	# Also treat any currently empty cell in the board as busy for swaps/matches
	if board_ref != null and not board_ref.grid.is_empty():
		for r in range(Board.ROWS):
			for c in range(Board.COLS):
				if board_ref.grid[r][c].is_empty():
					busy[Vector2i(r, c)] = true
	return busy


func _collect_swap_or_match_busy_cells() -> Dictionary:
	var busy: Dictionary = {}
	for sw: Dictionary in _active_swaps:
		busy[sw.a] = true
		busy[sw.b] = true
	for mg: Dictionary in _active_matches:
		for p: Vector2i in mg.positions:
			busy[p] = true
	return busy


func _is_cell_swappable(pos: Vector2i) -> bool:
	if board_ref == null or pos.x < 0 or pos.x >= Board.ROWS or pos.y < 0 or pos.y >= Board.COLS:
		return false
	var cell: Dictionary = board_ref.grid[pos.x][pos.y]
	if cell.is_empty() or bool(cell.get("locked", false)):
		return false
	var busy := _collect_busy_cells(false)
	return not busy.has(pos)


func _update_summary_phase() -> void:
	var next_phase := AnimPhase.IDLE
	if not _active_matches.is_empty():
		next_phase = AnimPhase.POPPING
	elif not _falling_tiles.is_empty():
		next_phase = AnimPhase.FALLING
	elif not _active_swaps.is_empty():
		var any_valid := false
		for sw: Dictionary in _active_swaps:
			if bool(sw.valid):
				any_valid = true
				break
		next_phase = AnimPhase.SWAPPING if any_valid else AnimPhase.INVALID_SWAP
	if next_phase != _phase:
		_phase = next_phase
		phase_changed.emit(_phase)


func try_start_live_swap(a: Vector2i, b: Vector2i) -> bool:
	## Concurrent Montezuma entry point: allows swapping any two adjacent NON-BUSY tokens
	## even while other tokens on the board are glowing, disappearing, holding empty, or falling!
	if not input_enabled or board_ref == null:
		return false
	if not board_ref.are_adjacent(a, b):
		return false
	var busy := _collect_busy_cells(false)
	if busy.has(a) or busy.has(b):
		return false
	var ca: Dictionary = board_ref.grid[a.x][a.y]
	var cb: Dictionary = board_ref.grid[b.x][b.y]
	if ca.is_empty() or cb.is_empty() or bool(ca.get("locked", false)) or bool(cb.get("locked", false)):
		return false

	_idle_hint_timer = 0.0
	_hint_pair.clear()
	selected_cell = Vector2i(-1, -1)

	var valid := board_ref.can_swap_with_busy(a, b, busy)
	if reduced_motion:
		if not valid:
			invalid_swap_triggered.emit(a, b)
			return false
		_resolve_swap_immediately_reduced_motion(a, b)
		return true

	_had_activity = true
	_active_swaps.append({
		"a": a,
		"b": b,
		"cell_a": ca.duplicate(),
		"cell_b": cb.duplicate(),
		"t": 0.0,
		"valid": valid
	})
	if valid:
		swap_started.emit(a, b)
	else:
		invalid_swap_triggered.emit(a, b)
	_update_summary_phase()
	queue_redraw()
	return valid


func play_invalid_swap(a: Vector2i, b: Vector2i) -> void:
	## Preserved public helper for tests / external invalid swap triggers.
	_idle_hint_timer = 0.0
	selected_cell = Vector2i(-1, -1)
	if reduced_motion or board_ref == null:
		return
	var ca: Dictionary = board_ref.cell_at(a.x, a.y)
	var cb: Dictionary = board_ref.cell_at(b.x, b.y)
	if ca.is_empty() or cb.is_empty():
		return
	_had_activity = true
	_active_swaps.append({
		"a": a, "b": b,
		"cell_a": ca.duplicate(), "cell_b": cb.duplicate(),
		"t": 0.0, "valid": false
	})
	_update_summary_phase()
	queue_redraw()


func snap_animations_to_rest() -> void:
	## Safely resolves any in-flight swaps, FX groups, empty wells, and falling tiles to exact rest.
	if board_ref == null:
		_active_swaps.clear()
		_active_matches.clear()
		_falling_tiles.clear()
		_falling_targets.clear()
		_had_activity = false
		_update_summary_phase()
		queue_redraw()
		return

	var safety := 0
	while is_animating() and safety < 40:
		safety += 1
		# Finish active swaps
		var swaps := _active_swaps.duplicate()
		_active_swaps.clear()
		for sw: Dictionary in swaps:
			if bool(sw.valid):
				_finish_valid_swap(sw)
		# Finish active match FX -> erase cells
		var matches := _active_matches.duplicate()
		_active_matches.clear()
		for mg: Dictionary in matches:
			if str(mg.stage) != "empty":
				var payload: Dictionary = mg.payload
				board_ref.commit_erase_cells(payload.cleared, payload.unlock_positions, payload.spawned_specials)
		# Settle falling tiles
		_falling_tiles.clear()
		_falling_targets.clear()
		# Refill any empty columns
		var empty_busy := {}
		for col in range(Board.COLS):
			board_ref.apply_column_gravity_and_refill(col, empty_busy)
		# Check for auto-cascades
		var auto_m := board_ref.detect_live_matches({})
		if bool(auto_m.get("has_match", false)):
			_combo_chain_level += 1
			auto_m["cascades"] = _combo_chain_level
			var avg := _wave_avg_local(auto_m)
			match_wave_resolved.emit(auto_m, false, global_position + avg)
			board_ref.commit_erase_cells(auto_m.cleared, auto_m.unlock_positions, auto_m.spawned_specials)
			for col in range(Board.COLS):
				board_ref.apply_column_gravity_and_refill(col, {})
	if not board_ref.has_valid_move():
		board_ref.reshuffle()
	_had_activity = false
	_update_summary_phase()
	cascade_finished.emit()
	queue_redraw()


func _resolve_swap_immediately_reduced_motion(a: Vector2i, b: Vector2i) -> void:
	var wave := board_ref.commit_live_swap(a, b, {})
	if not bool(wave.get("valid", false)):
		return
	var cascade := 1
	wave["cascades"] = cascade
	var avg := _wave_avg_local(wave)
	wave_popped.emit(cascade, int(wave.dominant_color), int(wave.total_cleared), global_position + avg)
	match_wave_resolved.emit(wave, true, global_position + avg)
	board_ref.commit_erase_cells(wave.cleared, wave.unlock_positions, wave.spawned_specials)
	for col in range(Board.COLS):
		board_ref.apply_column_gravity_and_refill(col, {})
	while cascade < 14:
		var nxt := board_ref.detect_live_matches({})
		if not bool(nxt.get("has_match", false)):
			break
		cascade += 1
		nxt["cascades"] = cascade
		var avg2 := _wave_avg_local(nxt)
		wave_popped.emit(cascade, int(nxt.dominant_color), int(nxt.total_cleared), global_position + avg2)
		match_wave_resolved.emit(nxt, false, global_position + avg2)
		board_ref.commit_erase_cells(nxt.cleared, nxt.unlock_positions, nxt.spawned_specials)
		for col in range(Board.COLS):
			board_ref.apply_column_gravity_and_refill(col, {})
	if not board_ref.has_valid_move():
		board_ref.reshuffle()
	_update_summary_phase()
	cascade_finished.emit()
	queue_redraw()


func _finish_valid_swap(sw: Dictionary) -> void:
	var a: Vector2i = sw.a
	var b: Vector2i = sw.b
	var busy := _collect_busy_cells(false)
	var wave := board_ref.commit_live_swap(a, b, busy)
	if not bool(wave.get("valid", false)):
		# Rare race where another concurrent effect altered the neighborhood — bounce cleanly!
		_active_swaps.append({
			"a": a, "b": b,
			"cell_a": board_ref.grid[a.x][a.y].duplicate(),
			"cell_b": board_ref.grid[b.x][b.y].duplicate(),
			"t": INVALID_OUT_DURATION,
			"valid": false
		})
		return
	_enqueue_match_group(wave, true)


func _enqueue_match_group(wave: Dictionary, is_player_swap: bool) -> void:
	# Increment active combo chain if previous chain is still alive or concurrent!
	if _active_matches.is_empty() and _falling_tiles.is_empty() and _combo_reset_timer <= 0.0:
		_combo_chain_level = 1
	else:
		_combo_chain_level += 1
	_combo_reset_timer = 1.15
	wave["cascades"] = _combo_chain_level
	wave["wave_index"] = _combo_chain_level

	var positions: Array[Vector2i] = []
	var snap: Dictionary = {}
	var cols: Dictionary = {}
	for item: Dictionary in wave.get("cleared", []):
		var p: Vector2i = item.pos
		positions.append(p)
		cols[p.y] = true
		if board_ref != null and not board_ref.grid[p.x][p.y].is_empty():
			var dcell: Dictionary = board_ref.grid[p.x][p.y].duplicate()
			# Restore pre-disarm doom_steps for FX glow visual clarity!
			var item_doom := int(item.get("doom_steps", 0))
			if item_doom > 0:
				dcell["doom_steps"] = item_doom
				dcell["cursed"] = true
			snap[p] = dcell
		else:
			snap[p] = {"color": int(item.color), "special": int(item.special), "locked": false, "cursed": int(item.get("doom_steps", 0)) > 0, "doom_steps": int(item.get("doom_steps", 0))}

	_had_activity = true
	_active_matches.append({
		"wave_index": _combo_chain_level,
		"payload": wave,
		"cells_snapshot": snap,
		"positions": positions,
		"cols": cols,
		"t": 0.0,
		"stage": "fx"
	})

	# Step 1: Fire ignition FX + audio + combat damage/volley immediately on match glow start!
	var avg_local := _wave_avg_local(wave)
	var dom_col := clampi(int(wave.get("dominant_color", 0)), 0, 5)
	var cleared_cnt := int(wave.get("total_cleared", positions.size()))
	wave_popped.emit(_combo_chain_level, dom_col, cleared_cnt, global_position + avg_local)
	match_wave_resolved.emit(wave, is_player_swap, global_position + avg_local)
	_emit_fx_glow(wave)


func _wave_avg_local(wave: Dictionary) -> Vector2:
	_compute_layout()
	var cleared: Array = wave.get("cleared", [])
	if cleared.is_empty():
		return _grid_rect.get_center()
	var acc := Vector2.ZERO
	for item: Dictionary in cleared:
		acc += _cell_center(item.pos.x, item.pos.y)
	return acc / float(cleared.size())


func _emit_fx_glow(wave: Dictionary) -> void:
	if reduced_motion:
		return
	for item: Dictionary in wave.get("cleared", []):
		var p: Vector2i = item.pos
		var cidx := clampi(int(item.color), 0, 5)
		var col: Color = Catalog.GEMS[cidx].glow
		_flash_cells.append({"r": p.x, "c": p.y, "color": col, "life": MATCH_FX_DURATION, "max_life": MATCH_FX_DURATION})


func _emit_shatter_vfx(wave: Dictionary) -> void:
	var wave_idx := int(wave.get("wave_index", 1))
	var cleared: Array = wave.get("cleared", [])
	wave_shattered.emit(wave_idx, cleared.size())
	if reduced_motion:
		return
	var dom_col := clampi(int(wave.get("dominant_color", 0)), 0, 5)
	var avg_local := _wave_avg_local(wave)
	var gcol: Color = Catalog.GEMS[dom_col].glow

	if wave_idx >= 2 or cleared.size() >= 5:
		_micro_dip_y = minf(2.2, 0.8 + float(wave_idx) * 0.4)

	# Physical radial cushion-nudge on neighboring stones around every burst!
	var cleared_set: Dictionary = {}
	for item: Dictionary in cleared:
		cleared_set[item.pos] = true
	var push_strength := clampf(_cell_size * (0.11 if (wave_idx >= 2 or cleared.size() >= 4) else 0.065), 2.5, 7.0)
	for item: Dictionary in cleared:
		var bp: Vector2i = item.pos
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var np: Vector2i = bp + dir
			if np.x >= 0 and np.x < Board.ROWS and np.y >= 0 and np.y < Board.COLS and not cleared_set.has(np):
				var push_vec := Vector2(float(dir.y), float(dir.x)) * push_strength
				if _neighbor_nudges.has(np):
					var cur_off: Vector2 = Vector2(_neighbor_nudges[np].offset)
					_neighbor_nudges[np] = {"offset": (cur_off + push_vec).limit_length(7.5), "t": 0.19, "max_t": 0.19}
				else:
					_neighbor_nudges[np] = {"offset": push_vec, "t": 0.19, "max_t": 0.19}

	if wave_idx >= 2 or cleared.size() >= 4:
		var ctxt := ("%d 连消！" % wave_idx) if wave_idx >= 2 else ("%d 连爆！" % cleared.size())
		_combo_popups.append({
			"pos": avg_local + Vector2(0, -10.0),
			"text": ctxt,
			"color": Hades.GOLD if wave_idx >= 3 else gcol,
			"scale": clampf(1.0 + float(wave_idx - 1) * 0.15, 1.0, 1.55),
			"life": 0.72,
			"max_life": 0.72
		})

	_shock_rings.append({
		"pos": avg_local,
		"color": gcol,
		"max_r": _cell_size * (1.30 + minf(1.2, float(cleared.size()) * 0.12)),
		"life": 0.30,
		"max_life": 0.30
	})

	var spawned_list: Array = wave.get("spawned_specials", [])
	if not spawned_list.is_empty():
		special_forged.emit()
	for sp_new: Dictionary in spawned_list:
		var sp_pos: Vector2i = sp_new.pos
		_land_squashes[sp_pos] = BOUNCE_DURATION
		_shock_rings.append({
			"pos": _cell_center(sp_pos.x, sp_pos.y),
			"color": Hades.GOLD,
			"max_r": _cell_size * 1.65,
			"life": 0.34,
			"max_life": 0.34
		})

	var loudest_special := Board.Special.NONE
	for item: Dictionary in cleared:
		var p: Vector2i = item.pos
		var cidx := clampi(int(item.color), 0, 5)
		var col: Color = Catalog.GEMS[cidx].glow
		var center := _cell_center(p.x, p.y)

		var sp := int(item.get("special", Board.Special.NONE))
		if sp > loudest_special:
			loudest_special = sp
		if sp == Board.Special.LIGHTNING:
			_special_beams.append({"from": _cell_center(p.x, 0), "to": _cell_center(p.x, Board.COLS - 1), "color": Hades.AZURE, "life": 0.28, "max_life": 0.28})
			_special_beams.append({"from": _cell_center(0, p.y), "to": _cell_center(Board.ROWS - 1, p.y), "color": Hades.AZURE, "life": 0.28, "max_life": 0.28})
		elif sp == Board.Special.BOMB or sp == Board.Special.PRISM:
			_shock_rings.append({"pos": center, "color": Hades.GOLD, "max_r": _cell_size * 2.4, "life": 0.36, "max_life": 0.36})

		var shard_count := (8 if frenzy_active else 6) if (wave_idx >= 2 or sp != Board.Special.NONE) else (6 if frenzy_active else 5)
		for k in range(shard_count):
			var ang := (TAU * float(k) / float(shard_count)) + randf_range(-0.35, 0.35)
			var spd := randf_range(90.0, 230.0) * (1.15 if wave_idx >= 2 else 1.0)
			_pop_particles.append({
				"pos": center,
				"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0, -38.0),
				"color": Color.WHITE if k == 0 else col,
				"radius": randf_range(3.0, 6.4),
				"life": randf_range(0.30, 0.46),
				"max_life": 0.46,
				"shape": k % 2
			})
	if loudest_special != Board.Special.NONE:
		special_detonated.emit(loudest_special)


func play_doom_detonation_fx(positions: Array) -> void:
	if reduced_motion or positions.is_empty():
		return
	_compute_layout()
	_micro_dip_y = maxf(_micro_dip_y, 2.4)
	for pos_v in positions:
		var p: Vector2i = pos_v
		var center := _cell_center(float(p.x), float(p.y))
		_flash_cells.append({"r": p.x, "c": p.y, "color": Hades.CRIMSON, "life": 0.34, "max_life": 0.34})
		_shock_rings.append({"pos": center, "color": Hades.CRIMSON, "max_r": _cell_size * 2.1, "life": 0.36, "max_life": 0.36})
		_combo_popups.append({
			"pos": center + Vector2(0, -12.0),
			"text": "厄运引爆！",
			"color": Hades.CRIMSON,
			"scale": 1.18,
			"life": 0.78,
			"max_life": 0.78
		})
		for k in range(10):
			var ang := TAU * float(k) / 10.0 + randf_range(-0.3, 0.3)
			var spd := randf_range(110.0, 260.0)
			_pop_particles.append({
				"pos": center,
				"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0, -35.0),
				"color": Hades.GOLD if k % 3 == 0 else Hades.CRIMSON,
				"radius": randf_range(3.5, 6.8),
				"life": randf_range(0.30, 0.48),
				"max_life": 0.48,
				"shape": 0
			})
	queue_redraw()


func _spawn_column_falls(col: int) -> void:
	if board_ref == null:
		return
	var busy := _collect_swap_or_match_busy_cells()
	# Skip if this column already has in-flight falling tiles
	for ft: Dictionary in _falling_tiles:
		if int(ft.col) == col:
			return
	var falls := board_ref.apply_column_gravity_and_refill(col, busy)
	if falls.is_empty():
		return
	for item: Dictionary in falls:
		var from_r := float(item.from_row)
		var to_r := float(item.to_row)
		var row_order := maxf(0.0, float(Board.ROWS - 1) - to_r)
		var stagger := row_order * 0.015
		_falling_tiles.append({
			"id": int(item.id),
			"col": col,
			"from_row": from_r,
			"to_row": to_r,
			"cur_row": from_r,
			"vel": FALL_SPEED_TILES_PER_SEC * 0.62,
			"delay": stagger,
			"color": int(item.color),
			"special": int(item.special),
			"locked": bool(item.locked),
			"cursed": bool(item.cursed),
			"doom_steps": int(item.get("doom_steps", 0)),
			"landed": false
		})
		_falling_targets[Vector2i(int(round(to_r)), col)] = true


func _process(delta: float) -> void:
	var dt := minf(delta, 0.10)
	_elapsed += dt
	_select_pulse_t += dt

	if _combo_reset_timer > 0.0 and _active_matches.is_empty() and _falling_tiles.is_empty():
		_combo_reset_timer = maxf(0.0, _combo_reset_timer - dt)
		if _combo_reset_timer <= 0.0:
			_combo_chain_level = 0

	if input_enabled and board_ref != null and not is_animating():
		_idle_hint_timer += dt
		if _idle_hint_timer >= 3.8 and _hint_pair.is_empty():
			_hint_pair = board_ref.find_hint_move()
			if not _hint_pair.is_empty():
				hint_shown.emit()

	# 1. Advance all concurrent swaps (0.235s deliberate slide!)
	var finished_valid_swaps: Array[Dictionary] = []
	for i in range(_active_swaps.size() - 1, -1, -1):
		var sw: Dictionary = _active_swaps[i]
		sw.t = float(sw.t) + dt
		if bool(sw.valid):
			if float(sw.t) >= SWAP_DURATION:
				_active_swaps.remove_at(i)
				finished_valid_swaps.append(sw)
		else:
			if float(sw.t) >= INVALID_OUT_DURATION + INVALID_BACK_DURATION:
				_active_swaps.remove_at(i)
	for sw: Dictionary in finished_valid_swaps:
		_finish_valid_swap(sw)

	# 2. Advance all concurrent Match Groups: FX Glow -> Shatter & Erase -> Empty Well Hold -> Refill!
	var columns_ready_to_refill: Dictionary = {}
	for i in range(_active_matches.size() - 1, -1, -1):
		var mg: Dictionary = _active_matches[i]
		mg.t = float(mg.t) + dt
		var stg := str(mg.stage)
		if stg == "fx":
			if float(mg.t) >= MATCH_FX_DURATION:
				mg.stage = "shatter"
				mg.t = 0.0
				_emit_shatter_vfx(mg.payload)
		elif stg == "shatter":
			if float(mg.t) >= MATCH_SHATTER_DURATION:
				# Erase tokens from grid NOW — leaving clearly visible empty wells!
				var payload: Dictionary = mg.payload
				if board_ref != null:
					board_ref.commit_erase_cells(payload.cleared, payload.unlock_positions, payload.spawned_specials)
				mg.stage = "empty"
				mg.t = 0.0
		elif stg == "empty":
			if float(mg.t) >= EMPTY_HOLD_DURATION:
				for c_key in mg.cols.keys():
					columns_ready_to_refill[int(c_key)] = true
				_active_matches.remove_at(i)

	# Also check any column that still has orphaned empty cells once no match/swap blocks it
	if board_ref != null and not board_ref.grid.is_empty():
		var block_busy := _collect_swap_or_match_busy_cells()
		for col in range(Board.COLS):
			var has_empty := false
			var col_blocked := false
			for r in range(Board.ROWS):
				if block_busy.has(Vector2i(r, col)):
					col_blocked = true
					break
				if board_ref.grid[r][col].is_empty():
					has_empty = true
			if has_empty and not col_blocked:
				columns_ready_to_refill[col] = true

	for col_key in columns_ready_to_refill.keys():
		_spawn_column_falls(int(col_key))

	# 3. Advance all independently falling tiles & check for auto-cascades when a column lands!
	var any_just_landed := false
	var any_col_finished := false
	if not _falling_tiles.is_empty():
		var col_active: Dictionary = {}
		for ft: Dictionary in _falling_tiles:
			var col := int(ft.col)
			if bool(ft.landed):
				continue
			if float(ft.delay) > 0.0:
				ft.delay = maxf(0.0, float(ft.delay) - dt)
				col_active[col] = true
				continue
			var vel := minf(21.0, float(ft.vel) + FALL_ACCEL_TILES_PER_SEC2 * dt)
			ft.vel = vel
			var nr := float(ft.cur_row) + vel * dt
			if nr >= float(ft.to_row):
				ft.cur_row = float(ft.to_row)
				ft.landed = true
				any_just_landed = true
				_land_squashes[Vector2i(int(round(float(ft.to_row))), col)] = BOUNCE_DURATION
			else:
				ft.cur_row = nr
				col_active[col] = true
		# Clear finished columns' falling records immediately so those columns become live & cascade-ready!
		for i in range(_falling_tiles.size() - 1, -1, -1):
			var ft: Dictionary = _falling_tiles[i]
			var col := int(ft.col)
			if not col_active.has(col):
				_falling_targets.erase(Vector2i(int(round(float(ft.to_row))), col))
				_falling_tiles.remove_at(i)
				any_col_finished = true

	if any_just_landed:
		tiles_landed.emit()

	# 4. Auto-detect newly formed cascade matches on all non-busy settled cells!
	if any_col_finished and board_ref != null:
		var busy_now := _collect_busy_cells(false)
		var auto_wave := board_ref.detect_live_matches(busy_now)
		if bool(auto_wave.get("has_match", false)):
			_enqueue_match_group(auto_wave, false)

	# 5. If all concurrent activity settled to IDLE, ensure playable board and emit cascade_finished!
	if _had_activity and not is_animating():
		_had_activity = false
		if board_ref != null and not board_ref.has_valid_move():
			board_ref.reshuffle()
			if not reduced_motion:
				_compute_layout()
				_combo_popups.append({
					"pos": _grid_rect.get_center(),
					"text": "符文重排！",
					"color": Hades.AZURE,
					"scale": 1.15,
					"life": 0.85,
					"max_life": 0.85
				})
		_update_summary_phase()
		cascade_finished.emit()
	else:
		_update_summary_phase()

	# 6. Decay micro-dip, landing squashes & VFX pools
	if _micro_dip_y > 0.01:
		_micro_dip_y = move_toward(_micro_dip_y, 0.0, dt * 16.0)

	for pos_key in _land_squashes.keys():
		var rem := float(_land_squashes[pos_key]) - dt
		if rem <= 0.0:
			_land_squashes.erase(pos_key)
		else:
			_land_squashes[pos_key] = rem

	for pos_key in _neighbor_nudges.keys():
		var nd: Dictionary = _neighbor_nudges[pos_key]
		var rem := float(nd.t) - dt
		if rem <= 0.0:
			_neighbor_nudges.erase(pos_key)
		else:
			nd.t = rem

	for i in range(_flash_cells.size() - 1, -1, -1):
		_flash_cells[i].life = float(_flash_cells[i].life) - dt
		if float(_flash_cells[i].life) <= 0.0:
			_flash_cells.remove_at(i)

	for i in range(_shock_rings.size() - 1, -1, -1):
		_shock_rings[i].life = float(_shock_rings[i].life) - dt
		if float(_shock_rings[i].life) <= 0.0:
			_shock_rings.remove_at(i)

	for i in range(_special_beams.size() - 1, -1, -1):
		_special_beams[i].life = float(_special_beams[i].life) - dt
		if float(_special_beams[i].life) <= 0.0:
			_special_beams.remove_at(i)

	for i in range(_combo_popups.size() - 1, -1, -1):
		_combo_popups[i].life = float(_combo_popups[i].life) - dt
		_combo_popups[i].pos = Vector2(_combo_popups[i].pos) + Vector2(0, -32.0 * dt)
		if float(_combo_popups[i].life) <= 0.0:
			_combo_popups.remove_at(i)

	for i in range(_pop_particles.size() - 1, -1, -1):
		var pt: Dictionary = _pop_particles[i]
		pt.life = float(pt.life) - dt
		if float(pt.life) <= 0.0:
			_pop_particles.remove_at(i)
			continue
		var v := Vector2(pt.vel)
		v.y += 320.0 * dt
		v *= (1.0 - minf(0.9, dt * 3.2))
		pt.vel = v
		pt.pos = Vector2(pt.pos) + v * dt

	queue_redraw()


func _compute_layout() -> void:
	var pad := 4.0
	var avail_w := maxf(40.0, size.x - pad * 2.0)
	var avail_h := maxf(40.0, size.y - pad * 2.0)
	_cell_size = floorf(minf(avail_w / float(Board.COLS), avail_h / float(Board.ROWS)))
	var bw := _cell_size * float(Board.COLS)
	var bh := _cell_size * float(Board.ROWS)
	_grid_rect = Rect2((size.x - bw) * 0.5, (size.y - bh) * 0.5, bw, bh)


func _cell_rect(r: int, c: int) -> Rect2:
	return Rect2(_grid_rect.position + Vector2(float(c) * _cell_size, float(r) * _cell_size), Vector2.ONE * _cell_size)


func _cell_center(r: float, c: float) -> Vector2:
	return _grid_rect.position + Vector2((c + 0.5) * _cell_size, (r + 0.5) * _cell_size)


func _pos_to_cell(local_pos: Vector2) -> Vector2i:
	if not _grid_rect.has_point(local_pos):
		return Vector2i(-1, -1)
	var c := int(floor((local_pos.x - _grid_rect.position.x) / _cell_size))
	var r := int(floor((local_pos.y - _grid_rect.position.y) / _cell_size))
	if r >= 0 and r < Board.ROWS and c >= 0 and c < Board.COLS:
		return Vector2i(r, c)
	return Vector2i(-1, -1)


func _gui_input(event: InputEvent) -> void:
	if not input_enabled or board_ref == null:
		return
	_compute_layout()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var cell := _pos_to_cell(event.position)
			if cell.x >= 0 and _is_cell_swappable(cell):
				is_dragging = true
				drag_start_cell = cell
				_select_pulse_t = 0.0
				if selected_cell.x >= 0 and board_ref.are_adjacent(selected_cell, cell) and _is_cell_swappable(selected_cell):
					var a := selected_cell
					selected_cell = Vector2i(-1, -1)
					is_dragging = false
					drag_start_cell = Vector2i(-1, -1)
					swap_attempted.emit(a, cell)
				elif selected_cell == cell:
					selected_cell = Vector2i(-1, -1)
				else:
					selected_cell = cell
					cell_selected.emit(cell)
				queue_redraw()
				accept_event()
		else:
			is_dragging = false
			drag_start_cell = Vector2i(-1, -1)
	elif event is InputEventMouseMotion:
		hover_cell = _pos_to_cell(event.position)
		if is_dragging and drag_start_cell.x >= 0:
			var box := _cell_rect(drag_start_cell.x, drag_start_cell.y)
			# Trigger swap strictly when pointer crosses the token's cell box edge!
			# Token stays anchored in its cell before crossing (zero drag-follow).
			if not box.has_point(event.position):
				var from_center := box.get_center()
				var d: Vector2 = event.position - from_center
				var dir := Vector2i.ZERO
				if absf(d.x) >= absf(d.y):
					dir = Vector2i(0, 1 if d.x > 0.0 else -1)
				else:
					dir = Vector2i(1 if d.y > 0.0 else -1, 0)
				var start_cell := drag_start_cell
				var target := start_cell + dir
				is_dragging = false
				drag_start_cell = Vector2i(-1, -1)
				selected_cell = Vector2i(-1, -1)
				if target.x >= 0 and target.x < Board.ROWS and target.y >= 0 and target.y < Board.COLS:
					swap_attempted.emit(start_cell, target)
				queue_redraw()
				accept_event()


func _ease_out_cubic(t: float) -> float:
	var u := 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - u * u * u


func _ease_in_out_cubic(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) * 0.5


func _ease_out_back(t: float) -> float:
	var x := clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + 2.70158 * x * x * x + 1.70158 * x * x


func _draw_single_gem(center: Vector2, cell: Dictionary, scale_xy: Vector2, white_flash: float = 0.0, alpha: float = 1.0, glow_ring: float = 0.0) -> void:
	if cell.is_empty():
		return
	var col_idx := clampi(int(cell.color), 0, 5)
	var gdef: Dictionary = Catalog.GEMS[col_idx]
	var sp := int(cell.special)
	var gem_w := _cell_size * 0.84 * scale_xy.x
	var gem_h := _cell_size * 0.84 * scale_xy.y
	var gr := Rect2(center - Vector2(gem_w * 0.5, gem_h * 0.5), Vector2(gem_w, gem_h))

	# Special gem backdrop aura
	if sp != Board.Special.NONE:
		var sp_col := Hades.GOLD if sp == Board.Special.PRISM else (Hades.CRIMSON if sp == Board.Special.BOMB else Hades.AZURE)
		var sp_pulse := 0.48 + 0.28 * sin(_elapsed * 8.0 + center.x * 0.05)
		draw_circle(center, maxf(gem_w, gem_h) * 0.52, Color(sp_col.r, sp_col.g, sp_col.b, sp_pulse * alpha))

	# Montezuma match-FX luminous halo
	if glow_ring > 0.02:
		var glc: Color = gdef.glow
		draw_circle(center, maxf(gem_w, gem_h) * (0.48 + glow_ring * 0.16), Color(glc.r, glc.g, glc.b, glow_ring * 0.65 * alpha))

	# Bespoke Hades II faceted Rune Gem sprite
	if col_idx < gem_textures.size() and gem_textures[col_idx] != null:
		var base_tint := Color("#9988aa") if bool(cell.get("cursed", false)) else Color.WHITE
		var mod := Color(
			lerpf(base_tint.r, 2.25, white_flash),
			lerpf(base_tint.g, 2.25, white_flash),
			lerpf(base_tint.b, 2.25, white_flash),
			alpha
		)
		draw_texture_rect(gem_textures[col_idx], gr, false, mod)

	# Multi-pulse white-hot core + rotating 4-point Montezuma star glint during FX glow!
	if white_flash > 0.12:
		var sr := minf(gem_w, gem_h) * 0.34
		draw_circle(center, sr, Color(1.0, 0.98, 0.92, white_flash * 0.78 * alpha))
		if white_flash > 0.38:
			var ray := minf(gem_w, gem_h) * (0.46 + white_flash * 0.26)
			var arm := ray * 0.17
			var star := PackedVector2Array([
				center + Vector2(0, -ray), center + Vector2(arm, -arm),
				center + Vector2(ray, 0), center + Vector2(arm, arm),
				center + Vector2(0, ray), center + Vector2(-arm, arm),
				center + Vector2(-ray, 0), center + Vector2(-arm, -arm)
			])
			draw_colored_polygon(star, Color(1.0, 0.99, 0.94, (white_flash - 0.28) * 1.15 * alpha))

	# Special Rune overlay sigils
	if sp == Board.Special.LIGHTNING:
		draw_rect(gr.grow(1.0), Color(Hades.AZURE.r, Hades.AZURE.g, Hades.AZURE.b, alpha), false, 2.5)
		draw_line(center - Vector2(gem_w * 0.42, 0), center + Vector2(gem_w * 0.42, 0), Color(0.88, 0.97, 1.0, 0.92 * alpha), 2.5)
		draw_line(center - Vector2(0, gem_h * 0.42), center + Vector2(0, gem_h * 0.42), Color(0.88, 0.97, 1.0, 0.92 * alpha), 2.5)
	elif sp == Board.Special.BOMB:
		draw_arc(center, minf(gem_w, gem_h) * 0.44, 0, TAU, 24, Color(Hades.GOLD.r, Hades.GOLD.g, Hades.GOLD.b, alpha), 3.0)
		draw_circle(center, minf(gem_w, gem_h) * 0.16, Color(1.0, 0.95, 0.69, 0.92 * alpha))
	elif sp == Board.Special.PRISM:
		draw_arc(center, minf(gem_w, gem_h) * 0.47, 0, TAU, 24, Color(1, 1, 1, alpha), 3.5)
		draw_arc(center, minf(gem_w, gem_h) * 0.34, _elapsed * 4.0, _elapsed * 4.0 + PI * 1.4, 20, Color(Hades.VIOLET.r, Hades.VIOLET.g, Hades.VIOLET.b, alpha), 3.0)

	# Enemy Stone Lock overlay
	if bool(cell.get("locked", false)):
		draw_rect(gr.grow(2.0), Color("#3b354a", 0.58 * alpha), true)
		draw_rect(gr.grow(1.0), Color("#9e94b5", 0.92 * alpha), false, 3.2)
		draw_line(gr.position + Vector2(4, 4), gr.end - Vector2(4, 4), Color("#cfc6e0", 0.85 * alpha), 2.2)
		draw_line(Vector2(gr.end.x - 4, gr.position.y + 4), Vector2(gr.position.x + 4, gr.end.y - 4), Color("#cfc6e0", 0.85 * alpha), 2.2)

	# Enemy Cursed Gem rim + Ticking Doom-Curse Countdown Badge (MUST match to defuse!)
	var doom_s := int(cell.get("doom_steps", 0))
	if doom_s > 0:
		var urgent_d := doom_s <= 1
		var dpulse := 0.85 if reduced_motion else (0.55 + 0.45 * sin(_elapsed * (14.0 if urgent_d else 7.5)))
		draw_rect(gr.grow(2.5), Color("#7f1d1d", (0.55 if urgent_d else 0.35) * dpulse * alpha), true)
		draw_rect(gr.grow(2.0), Color("#ff2e55" if urgent_d else "#fb923c", (0.75 + 0.25 * dpulse) * alpha), false, 3.0 if urgent_d else 2.4)
		# Crisp dark corner badge showing exact countdown steps left!
		var badge_r := Rect2(gr.end - Vector2(18.0, 18.0), Vector2(18.0, 18.0))
		draw_rect(badge_r, Color("#450a14" if urgent_d else "#1c1229", 0.96 * alpha), true)
		draw_rect(badge_r, Color("#ff4d6d" if urgent_d else Hades.GOLD, alpha), false, 1.5)
		draw_string(Hades.HEADING_FONT, badge_r.position + Vector2(0, 14.0), str(doom_s), HORIZONTAL_ALIGNMENT_CENTER, 18.0, 13, Color("#fff5f5", alpha))
	elif bool(cell.get("cursed", false)):
		draw_rect(gr.grow(2.0), Color("#7f1d1d", 0.40 * alpha), true)
		draw_rect(gr.grow(1.5), Color("#ff385c", 0.95 * alpha), false, 2.4)


func _draw() -> void:
	_compute_layout()
	var dip := Vector2(0.0, _micro_dip_y if not reduced_motion else 0.0)
	var frame := _grid_rect.grow(5.0)
	frame.position += dip

	var rim_col := Hades.GOLD.lerp(Hades.CRIMSON, 0.5 + 0.5 * sin(_elapsed * 8.0)) if frenzy_active else Hades.BORDER_BRONZE
	draw_rect(frame.grow(3.0), Color("#05040a", 0.92), true)
	draw_rect(frame, Color("#120f20", 0.96), true)
	draw_rect(frame, rim_col, false, 3.0 if frenzy_active else 2.0)

	if board_ref == null or board_ref.grid.is_empty():
		return
	var grid_src: Array = board_ref.grid

	# Build fast lookup maps for cells drawn by concurrent overlay passes
	var swap_cells: Dictionary = {}
	for sw: Dictionary in _active_swaps:
		swap_cells[sw.a] = true
		swap_cells[sw.b] = true
	var match_cell_info: Dictionary = {} # Vector2i -> {mg, cell}
	for mg: Dictionary in _active_matches:
		var snap: Dictionary = mg.cells_snapshot
		for p: Vector2i in mg.positions:
			match_cell_info[p] = {"mg": mg, "cell": snap.get(p, {})}

	# 1. Draw recessed obsidian tile wells
	for r in range(Board.ROWS):
		for c in range(Board.COLS):
			var pos := Vector2i(r, c)
			var cr := Rect2(_grid_rect.position + dip + Vector2(float(c) * _cell_size, float(r) * _cell_size), Vector2.ONE * _cell_size)
			var tile_bg := Color("#19152b", 0.92) if (r + c) % 2 == 0 else Color("#141023", 0.92)
			draw_rect(cr.grow(-1.0), tile_bg, true)
			draw_rect(cr.grow(-1.0), Color("#2d2548", 0.55), false, 1.0)
			if _hint_pair.has(pos) and not is_animating():
				var hpulse := 0.35 + 0.40 * sin(_elapsed * 7.0)
				draw_rect(cr.grow(-2.0), Color(Hades.GOLD, hpulse), false, 2.5)
			if selected_cell == pos and _is_cell_swappable(pos):
				var cell: Dictionary = grid_src[r][c]
				var gc: Color = Catalog.GEMS[clampi(int(cell.get("color", 0)), 0, 5)].glow if not cell.is_empty() else Hades.GOLD
				draw_rect(cr.grow(-2.0), Color(gc, 0.24), true)
				draw_rect(cr.grow(-2.0), Hades.GOLD, false, 3.0)
			elif hover_cell == pos and input_enabled and _is_cell_swappable(pos):
				draw_rect(cr.grow(-2.0), Color(Hades.GOLD, 0.22), false, 1.5)

	# 2. Draw stationary live gems (skipping swapping, match-FX/empty, and falling targets)
	for r in range(Board.ROWS):
		for c in range(Board.COLS):
			var pos := Vector2i(r, c)
			if swap_cells.has(pos) or match_cell_info.has(pos) or _falling_targets.has(pos):
				continue
			var cell: Dictionary = grid_src[r][c]
			if cell.is_empty():
				continue
			var center := _cell_center(float(r), float(c)) + dip
			var scale_xy := Vector2.ONE
			var glow_ring := 0.0

			if selected_cell == pos:
				var spop := 1.0 + 0.09 * sin(_select_pulse_t * 9.0) + 0.06 * (1.0 - minf(1.0, _select_pulse_t / 0.12))
				scale_xy = Vector2(spop, spop)
				glow_ring = 0.35
			elif hover_cell == pos and input_enabled:
				scale_xy = Vector2(1.05, 1.05)

			if _land_squashes.has(pos):
				var prog := 1.0 - clampf(float(_land_squashes[pos]) / BOUNCE_DURATION, 0.0, 1.0)
				var rebound := -sin(prog * PI) * (_cell_size * 0.065) * (1.0 - prog)
				var sq := sin(prog * PI) * (1.0 - prog * 0.4)
				center.y += rebound
				scale_xy = Vector2(1.0 + 0.14 * sq, 1.0 - 0.12 * sq)

			if _neighbor_nudges.has(pos) and not reduced_motion:
				var nd: Dictionary = _neighbor_nudges[pos]
				var u := 1.0 - clampf(float(nd.t) / maxf(0.01, float(nd.max_t)), 0.0, 1.0)
				var pulse := sin(u * PI) * (1.0 - u * 0.35)
				center += Vector2(nd.offset) * pulse

			_draw_single_gem(center, cell, scale_xy, 0.0, 1.0, glow_ring)

	# 3a. Draw active Match FX -> Shatter -> Empty Hold (Step 1 & 2 of Montezuma cadence!)
	for pos_key in match_cell_info.keys():
		var info: Dictionary = match_cell_info[pos_key]
		var mg: Dictionary = info.mg
		var cell: Dictionary = info.cell
		var stg := str(mg.stage)
		if stg == "empty":
			# Visible empty stone well with a soft residual glow ring before gravity refills!
			var pos_e: Vector2i = pos_key
			var u_e := clampf(float(mg.t) / EMPTY_HOLD_DURATION, 0.0, 1.0)
			var cr_e := Rect2(_grid_rect.position + dip + Vector2(float(pos_e.y) * _cell_size, float(pos_e.x) * _cell_size), Vector2.ONE * _cell_size)
			var gc_e: Color = Catalog.GEMS[clampi(int(cell.get("color", 0)), 0, 5)].glow
			draw_rect(cr_e.grow(-2.0), Color(gc_e.r, gc_e.g, gc_e.b, (1.0 - u_e) * 0.22), false, 1.5)
			continue
		var pos: Vector2i = pos_key
		var center := _cell_center(float(pos.x), float(pos.y)) + dip
		if stg == "fx":
			var u := clampf(float(mg.t) / MATCH_FX_DURATION, 0.0, 1.0)
			# Montezuma's signature 3-beat rhythmic white-hot luminous shimmer before disappearing!
			var beat := 0.50 + 0.50 * sin(u * PI * 5.0)
			var white_flash := clampf(0.32 + u * 0.52 + beat * 0.34, 0.0, 1.0)
			var glow_ring := clampf(0.45 + 0.55 * beat, 0.0, 1.0)
			var inflate := 1.0 + 0.11 * sin(u * PI * 2.0) + 0.07 * u
			_draw_single_gem(center, cell, Vector2(inflate, inflate), white_flash, 1.0, glow_ring)
		elif stg == "shatter":
			var u := clampf(float(mg.t) / MATCH_SHATTER_DURATION, 0.0, 1.0)
			var pop_s := lerpf(1.18, 0.12, u * u)
			_draw_single_gem(center, cell, Vector2(pop_s, pop_s), 1.0 - u * 0.4, 1.0 - u, 1.0 - u)

	# 3b. Draw all concurrent Swapping & Invalid-Swap pairs (deliberate 0.235s glide!)
	for sw: Dictionary in _active_swaps:
		var a: Vector2i = sw.a
		var b: Vector2i = sw.b
		var ca: Dictionary = sw.cell_a
		var cb: Dictionary = sw.cell_b
		var pa := _cell_center(float(a.x), float(a.y)) + dip
		var pb := _cell_center(float(b.x), float(b.y)) + dip
		var t := 0.0
		if bool(sw.valid):
			t = _ease_in_out_cubic(float(sw.t) / SWAP_DURATION)
		else:
			if float(sw.t) < INVALID_OUT_DURATION:
				t = _ease_out_cubic(float(sw.t) / INVALID_OUT_DURATION) * 0.72
			else:
				var back_u := (float(sw.t) - INVALID_OUT_DURATION) / INVALID_BACK_DURATION
				t = 0.72 * (1.0 - _ease_out_back(back_u))
		var perp := Vector2(-(pb.y - pa.y), pb.x - pa.x).normalized() * (_cell_size * 0.09 * sin(clampf(t, 0.0, 1.0) * PI))
		var lift := 1.0 + 0.11 * sin(clampf(t, 0.0, 1.0) * PI)
		_draw_single_gem(pb.lerp(pa, t) - perp, cb, Vector2.ONE * (2.0 - lift * 0.96))
		_draw_single_gem(pa.lerp(pb, t) + perp, ca, Vector2.ONE * lift)

	# 3c. Draw independently Falling Waterfall Gems
	for ft: Dictionary in _falling_tiles:
		var r_val := float(ft.cur_row)
		var c_val := float(ft.col)
		var center := _cell_center(r_val, c_val) + dip
		var top_fade := clampf((r_val + 0.65) / 0.85, 0.0, 1.0)
		if top_fade <= 0.02:
			continue
		var pos_i := Vector2i(int(round(float(ft.to_row))), int(ft.col))
		var scale_xy := Vector2.ONE
		if bool(ft.landed) and _land_squashes.has(pos_i):
			var prog := 1.0 - clampf(float(_land_squashes[pos_i]) / BOUNCE_DURATION, 0.0, 1.0)
			center.y -= sin(prog * PI) * (_cell_size * 0.065) * (1.0 - prog)
			var sq := sin(prog * PI) * (1.0 - prog * 0.4)
			scale_xy = Vector2(1.0 + 0.14 * sq, 1.0 - 0.12 * sq)
		else:
			var vstretch := clampf((float(ft.vel) - 8.0) * 0.011, 0.0, 0.10)
			scale_xy = Vector2(1.0 - vstretch * 0.55, 1.0 + vstretch)
		_draw_single_gem(center, ft, scale_xy, 0.0, top_fade, 0.0)

	# 4. Impact Cell Flashes, Lightning Beams, Shockwave Rings & Faceted Shards
	for fc: Dictionary in _flash_cells:
		var cr := Rect2(_grid_rect.position + dip + Vector2(float(fc.c) * _cell_size, float(fc.r) * _cell_size), Vector2.ONE * _cell_size)
		var a := clampf(float(fc.life) / float(fc.max_life), 0.0, 1.0)
		var col: Color = fc.color
		var pulse := 0.5 + 0.5 * sin((1.0 - a) * PI * 4.0)
		draw_rect(cr.grow(-1.0), Color(col.r, col.g, col.b, a * (0.28 + 0.28 * pulse)), true)

	for bm: Dictionary in _special_beams:
		var a := clampf(float(bm.life) / float(bm.max_life), 0.0, 1.0)
		var col: Color = bm.color
		draw_line(Vector2(bm.from) + dip, Vector2(bm.to) + dip, Color(col.r, col.g, col.b, a * 0.85), 10.0 * a, true)
		draw_line(Vector2(bm.from) + dip, Vector2(bm.to) + dip, Color(1, 1, 1, a), 3.5 * a, true)

	for rg: Dictionary in _shock_rings:
		var u := 1.0 - clampf(float(rg.life) / float(rg.max_life), 0.0, 1.0)
		var rad := lerpf(_cell_size * 0.25, float(rg.max_r), _ease_out_cubic(u))
		var col: Color = rg.color
		draw_arc(Vector2(rg.pos) + dip, rad, 0, TAU, 32, Color(col.r, col.g, col.b, (1.0 - u) * 0.82), maxf(1.5, 4.5 * (1.0 - u)), true)

	for pt: Dictionary in _pop_particles:
		var a := clampf(float(pt.life) / float(pt.max_life), 0.0, 1.0)
		var col: Color = pt.color
		var p := Vector2(pt.pos) + dip
		var rad := float(pt.radius) * (0.4 + 0.6 * a)
		if int(pt.shape) == 0:
			var dia := PackedVector2Array([p + Vector2(0, -rad * 1.3), p + Vector2(rad, 0), p + Vector2(0, rad * 1.3), p + Vector2(-rad, 0)])
			draw_colored_polygon(dia, Color(col.r, col.g, col.b, a))
		else:
			draw_circle(p, rad, Color(col.r, col.g, col.b, a))

	# 5. Board-side Cascade Combo Callouts (explicit width=200 + X clamp so col 6-7 never clip on mobile!)
	for cp: Dictionary in _combo_popups:
		var a := clampf(float(cp.life) / float(cp.max_life), 0.0, 1.0)
		var pop_scale := _ease_out_back(minf(1.0, (1.0 - a) * 4.5))
		var px := int(round(19.0 * float(cp.scale) * maxf(0.8, pop_scale)))
		var col: Color = cp.color
		var box_w := 200.0
		var pos := Vector2(clampf(float(cp.pos.x), 68.0, size.x - 68.0) - box_w * 0.5, float(cp.pos.y)) + dip
		draw_string(Hades.DISPLAY_FONT, pos + Vector2(2, 2), str(cp.text), HORIZONTAL_ALIGNMENT_CENTER, box_w, px, Color(0, 0, 0, a * 0.9))
		draw_string(Hades.DISPLAY_FONT, pos, str(cp.text), HORIZONTAL_ALIGNMENT_CENTER, box_w, px, Color(col.r, col.g, col.b, a))
