extends Control
## Montezuma-4-grade Tactile 7x7 Match-3 Rune Gem Board View.
## Kinematics calibrated directly from reference video (手感.mp4):
## - Swap slide: 0.125s cubic ease-out with slight perpendicular arc & scale lift (1.0 -> 1.12 -> 1.0)
## - Invalid swap bounce-back: 0.11s out + 0.13s snappy elastic return (zero confusion!)
## - Match Ignition -> White-Hot Pulse -> Shatter Pop: 0.165s escalating bright rim + squash/pop
##   (0.165s for crisp rapid-play pacing while preserving Montezuma's signature luminous pop!)
## - Gravity Cascade Drop: ~10.8 tiles/s accelerated fall with per-column micro-stagger & tactile
##   heavy stone landing bounce (-7% upward rebound + volume-preserving squash 1.14x0.88 -> 1.0x1.0)
## - Free-Swap Input Buffering & Interruptibility: player can drag/click the next swap mid-fall
##   and it seamlessly snaps & fires without sluggish animation lockouts!
## - Rock-steady board frame (zero dizzying camera shake, matching reference video's 0px shake).

signal swap_attempted(a: Vector2i, b: Vector2i)
signal cell_selected(cell: Vector2i)
signal phase_changed(new_phase: int)
signal wave_popped(wave_index: int, dominant_color: int, cleared_count: int, board_global_center: Vector2)
signal cascade_finished

const Catalog = preload("res://scripts/sanctum/core/sanctum_catalog.gd")
const Board = preload("res://scripts/sanctum/core/match3_board.gd")
const Hades = preload("res://scripts/sanctum/ui/hades_theme.gd")

# Feel Timing Constants (calibrated to 手感.mp4 kinematics & adult snappy cadence)
const SWAP_DURATION := 0.125
const INVALID_OUT_DURATION := 0.105
const INVALID_BACK_DURATION := 0.125
const POP_IGNITE_DURATION := 0.135
const POP_SHATTER_DURATION := 0.080
const FALL_SPEED_TILES_PER_SEC := 11.4
const FALL_ACCEL_TILES_PER_SEC2 := 30.0
const BOUNCE_DURATION := 0.120
const DRAG_THRESHOLD_RATIO := 0.24 # Ultra-responsive swipe threshold!

enum AnimPhase { IDLE, SWAPPING, INVALID_SWAP, POPPING, FALLING }

var board_ref: Board
var gem_textures: Array[Texture2D] = []
var selected_cell := Vector2i(-1, -1)
var hover_cell := Vector2i(-1, -1)
var drag_start_cell := Vector2i(-1, -1)
var drag_start_pos := Vector2.ZERO
var drag_current_pos := Vector2.ZERO
var is_dragging := false
var input_enabled := true
var frenzy_active := false
var reduced_motion := false

var _grid_rect := Rect2()
var _cell_size: float = 48.0
var _elapsed: float = 0.0
var _idle_hint_timer: float = 0.0
var _hint_pair: Array[Vector2i] = []

# Sequenced Montezuma Animation State Machine
var _phase: int = AnimPhase.IDLE
var _phase_t: float = 0.0
var _was_drag_swap: bool = false
var _display_grid: Array = [] # Snapshot currently being drawn during animation
var _swap_a := Vector2i(-1, -1)
var _swap_b := Vector2i(-1, -1)
var _pending_waves: Array = []
var _active_wave: Dictionary = {}
var _active_wave_shattered: bool = false
var _pending_reshuffle_notice: bool = false
var _cleared_map: Dictionary = {} # Vector2i -> {color, special}
var _falling_tiles: Array = [] # {id, col, from_row, to_row, cur_row, vel, delay, color, special, locked, cursed, landed, bounce_t}
var _falling_targets: Dictionary = {} # Vector2i(to_row, col) -> true
var _buffered_swap: Array[Vector2i] = [] # Free-Swap 1-move input buffer!

# Tactile Micro-Juice Pools
var _pop_particles: Array[Dictionary] = [] # {pos, vel, color, radius, life, max_life, shape}
var _shock_rings: Array[Dictionary] = [] # {pos, color, max_r, life, max_life}
var _combo_popups: Array[Dictionary] = [] # {pos, text, color, scale, life, max_life}
var _flash_cells: Array[Dictionary] = [] # {r, c, color, life, max_life}
var _land_squashes: Dictionary = {} # Vector2i -> float (timer 0..BOUNCE_DURATION)
var _special_beams: Array[Dictionary] = [] # {from, to, color, life, max_life}
var _select_pulse_t: float = 0.0
var _micro_dip_y: float = 0.0 # Strictly <= 2.4px critically damped vertical dip on huge blasts


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	for g: Dictionary in Catalog.GEMS:
		gem_textures.append(load(str(g.texture)))


func _set_phase(next_phase: int, initial_t: float = 0.0) -> void:
	var changed := _phase != next_phase
	_phase = next_phase
	_phase_t = initial_t
	if changed:
		phase_changed.emit(_phase)


func bind(b: Board) -> void:
	board_ref = b
	selected_cell = Vector2i(-1, -1)
	hover_cell = Vector2i(-1, -1)
	_hint_pair.clear()
	_idle_hint_timer = 0.0
	_set_phase(AnimPhase.IDLE, 0.0)
	_was_drag_swap = false
	_pending_waves.clear()
	_active_wave.clear()
	_active_wave_shattered = false
	_pending_reshuffle_notice = false
	_cleared_map.clear()
	_falling_tiles.clear()
	_falling_targets.clear()
	_buffered_swap.clear()
	_land_squashes.clear()
	_pop_particles.clear()
	_shock_rings.clear()
	_combo_popups.clear()
	_flash_cells.clear()
	_special_beams.clear()
	_micro_dip_y = 0.0
	_display_grid = board_ref.snapshot_grid() if board_ref != null else []
	queue_redraw()


func is_animating() -> bool:
	return _phase != AnimPhase.IDLE


func snap_animations_to_rest() -> void:
	if _phase == AnimPhase.IDLE:
		return
	if _phase == AnimPhase.POPPING and not _active_wave_shattered and not _active_wave.is_empty():
		_active_wave_shattered = true
		_emit_wave_shatter(_active_wave)
	# Fire any remaining wave_popped notifications immediately so audio/arena stay synced
	while not _pending_waves.is_empty():
		var w: Dictionary = _pending_waves.pop_front()
		_emit_wave_ignite(w)
		_emit_wave_shatter(w)
	_set_phase(AnimPhase.IDLE, 0.0)
	_active_wave.clear()
	_active_wave_shattered = false
	_pending_reshuffle_notice = false
	_cleared_map.clear()
	_falling_tiles.clear()
	_falling_targets.clear()
	if board_ref != null:
		_display_grid = board_ref.snapshot_grid()
	cascade_finished.emit()
	queue_redraw()


func play_invalid_swap(a: Vector2i, b: Vector2i) -> void:
	_idle_hint_timer = 0.0
	selected_cell = Vector2i(-1, -1)
	var from_drag := _was_drag_swap
	_was_drag_swap = false
	if reduced_motion or board_ref == null:
		return
	if _phase != AnimPhase.IDLE:
		snap_animations_to_rest()
	_display_grid = board_ref.snapshot_grid()
	_swap_a = a
	_swap_b = b
	_set_phase(AnimPhase.INVALID_SWAP, INVALID_OUT_DURATION * 0.16 if from_drag else 0.0)
	queue_redraw()


func trigger_swap_fx(swap_res: Dictionary, frenzy_now: bool) -> void:
	frenzy_active = frenzy_now
	_idle_hint_timer = 0.0
	_hint_pair.clear()
	selected_cell = Vector2i(-1, -1)
	var from_drag := _was_drag_swap
	_was_drag_swap = false

	var waves: Array = swap_res.get("waves", [])
	_pending_reshuffle_notice = bool(swap_res.get("reshuffled", false))
	if reduced_motion or waves.is_empty():
		_set_phase(AnimPhase.IDLE, 0.0)
		_pending_reshuffle_notice = false
		_display_grid = board_ref.snapshot_grid() if board_ref != null else []
		for w: Dictionary in waves:
			_emit_wave_ignite(w)
		cascade_finished.emit()
		queue_redraw()
		return

	_pending_waves = waves.duplicate()
	_swap_a = swap_res.get("swap_a", Vector2i(-1, -1))
	_swap_b = swap_res.get("swap_b", Vector2i(-1, -1))
	var pre_grid: Array = swap_res.get("pre_swap_grid", [])
	if not pre_grid.is_empty() and _swap_a.x >= 0 and _swap_b.x >= 0:
		_display_grid = pre_grid
		# Seamlessly inherit drag pull momentum so drag-swaps never snap backwards!
		_set_phase(AnimPhase.SWAPPING, SWAP_DURATION * 0.16 if from_drag else 0.0)
	else:
		_begin_next_wave()
	queue_redraw()


func _begin_next_wave() -> void:
	if _pending_waves.is_empty():
		_set_phase(AnimPhase.IDLE, 0.0)
		_active_wave.clear()
		_active_wave_shattered = false
		_cleared_map.clear()
		_falling_tiles.clear()
		_falling_targets.clear()
		if board_ref != null:
			_display_grid = board_ref.snapshot_grid()
		if _pending_reshuffle_notice and not reduced_motion:
			_pending_reshuffle_notice = false
			_compute_layout()
			_combo_popups.append({
				"pos": _grid_rect.get_center(),
				"text": "符文重排！",
				"color": Hades.AZURE,
				"scale": 1.15,
				"life": 0.85,
				"max_life": 0.85
			})
		else:
			_pending_reshuffle_notice = false
		cascade_finished.emit()
		# Free-Swap: execute buffered player move immediately upon settle if still allowed!
		if _buffered_swap.size() == 2 and input_enabled:
			var next_a := _buffered_swap[0]
			var next_b := _buffered_swap[1]
			_buffered_swap.clear()
			swap_attempted.emit(next_a, next_b)
		else:
			_buffered_swap.clear()
		return

	_active_wave = _pending_waves.pop_front()
	_active_wave_shattered = false
	_display_grid = _active_wave.get("before_grid", _display_grid)
	_cleared_map.clear()
	for item: Dictionary in _active_wave.get("cleared", []):
		_cleared_map[item.pos] = item
	_set_phase(AnimPhase.POPPING, 0.0)
	_emit_wave_ignite(_active_wave)


func _wave_avg_local(wave: Dictionary) -> Vector2:
	_compute_layout()
	var cleared: Array = wave.get("cleared", [])
	if cleared.is_empty():
		return _grid_rect.get_center()
	var acc := Vector2.ZERO
	for item: Dictionary in cleared:
		acc += _cell_center(item.pos.x, item.pos.y)
	return acc / float(cleared.size())


func _emit_wave_ignite(wave: Dictionary) -> void:
	var wave_idx := int(wave.get("wave_index", 1))
	var cleared: Array = wave.get("cleared", [])
	var dom_col := clampi(int(wave.get("dominant_color", 0)), 0, 5)
	var avg_local := _wave_avg_local(wave)
	wave_popped.emit(wave_idx, dom_col, cleared.size(), global_position + avg_local)
	if reduced_motion:
		return
	# Luminous tile well flash on ignition start
	for item: Dictionary in cleared:
		var p: Vector2i = item.pos
		var cidx := clampi(int(item.color), 0, 5)
		var col: Color = Catalog.GEMS[cidx].glow
		_flash_cells.append({"r": p.x, "c": p.y, "color": col, "life": 0.22, "max_life": 0.22})


func _emit_wave_shatter(wave: Dictionary) -> void:
	if reduced_motion:
		return
	var wave_idx := int(wave.get("wave_index", 1))
	var cleared: Array = wave.get("cleared", [])
	var dom_col := clampi(int(wave.get("dominant_color", 0)), 0, 5)
	var avg_local := _wave_avg_local(wave)
	var gcol: Color = Catalog.GEMS[dom_col].glow

	# Subtle critically-damped vertical micro-dip only on big bursts (<= 2.4px, zero nausea!)
	if wave_idx >= 2 or cleared.size() >= 5:
		_micro_dip_y = minf(2.4, 0.9 + float(wave_idx) * 0.45)

	# Combo callout badge directly at the shatter center for cascades & big clears!
	if wave_idx >= 2 or cleared.size() >= 4:
		var ctxt := ("%d 连消！" % wave_idx) if wave_idx >= 2 else ("%d 连爆！" % cleared.size())
		_combo_popups.append({
			"pos": avg_local + Vector2(0, -10.0),
			"text": ctxt,
			"color": Hades.GOLD if wave_idx >= 3 else gcol,
			"scale": clampf(1.0 + float(wave_idx - 1) * 0.16, 1.0, 1.55),
			"life": 0.70,
			"max_life": 0.70
		})

	# Shockwave ring + directional shard bursts + lightning beams for special gems
	_shock_rings.append({
		"pos": avg_local,
		"color": gcol,
		"max_r": _cell_size * (1.28 + minf(1.2, float(cleared.size()) * 0.12)),
		"life": 0.28,
		"max_life": 0.28
	})

	# Golden forging ring on newly created Special Runes!
	for sp_new: Dictionary in wave.get("spawned_specials", []):
		var sp_pos: Vector2i = sp_new.pos
		_land_squashes[sp_pos] = BOUNCE_DURATION
		_shock_rings.append({
			"pos": _cell_center(sp_pos.x, sp_pos.y),
			"color": Hades.GOLD,
			"max_r": _cell_size * 1.65,
			"life": 0.34,
			"max_life": 0.34
		})

	for item: Dictionary in cleared:
		var p: Vector2i = item.pos
		var cidx := clampi(int(item.color), 0, 5)
		var col: Color = Catalog.GEMS[cidx].glow
		var center := _cell_center(p.x, p.y)

		# Special rune detonation beams (Lightning cross / Bomb shockwave)
		var sp := int(item.get("special", Board.Special.NONE))
		if sp == Board.Special.LIGHTNING:
			_special_beams.append({"from": _cell_center(p.x, 0), "to": _cell_center(p.x, Board.COLS - 1), "color": Hades.AZURE, "life": 0.24, "max_life": 0.24})
			_special_beams.append({"from": _cell_center(0, p.y), "to": _cell_center(Board.ROWS - 1, p.y), "color": Hades.AZURE, "life": 0.24, "max_life": 0.24})
		elif sp == Board.Special.BOMB or sp == Board.Special.PRISM:
			_shock_rings.append({"pos": center, "color": Hades.GOLD, "max_r": _cell_size * 2.4, "life": 0.34, "max_life": 0.34})

		# Crisp faceted jewel shards + luminous glints
		var shard_count := (8 if frenzy_active else 6) if (wave_idx >= 2 or sp != Board.Special.NONE) else (6 if frenzy_active else 4)
		for k in range(shard_count):
			var ang := (TAU * float(k) / float(shard_count)) + randf_range(-0.35, 0.35)
			var spd := randf_range(90.0, 230.0) * (1.15 if wave_idx >= 2 else 1.0)
			_pop_particles.append({
				"pos": center,
				"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0, -38.0),
				"color": Color.WHITE if k == 0 else col,
				"radius": randf_range(3.0, 6.4),
				"life": randf_range(0.28, 0.44),
				"max_life": 0.44,
				"shape": k % 2 # 0 = diamond shard, 1 = spark orb
			})


func _begin_wave_fall() -> void:
	var falls: Array = _active_wave.get("falls", [])
	_display_grid = _active_wave.get("after_grid", _display_grid)
	_cleared_map.clear()
	_falling_tiles.clear()
	_falling_targets.clear()

	if falls.is_empty():
		_begin_next_wave()
		return

	for item: Dictionary in falls:
		var col := int(item.col)
		var from_r := float(item.from_row)
		var to_r := float(item.to_row)
		# Tiny per-column & bottom-up stagger creates Montezuma's waterfall rhythm!
		var row_order := maxf(0.0, float(Board.ROWS - 1) - to_r)
		var stagger := row_order * 0.012 + float(col % 3) * 0.006
		_falling_tiles.append({
			"id": int(item.id),
			"col": col,
			"from_row": from_r,
			"to_row": to_r,
			"cur_row": from_r,
			"vel": FALL_SPEED_TILES_PER_SEC * 0.65,
			"delay": stagger,
			"color": int(item.color),
			"special": int(item.special),
			"locked": bool(item.locked),
			"cursed": bool(item.cursed),
			"landed": false
		})
		_falling_targets[Vector2i(int(round(to_r)), col)] = true

	_set_phase(AnimPhase.FALLING, 0.0)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.10)
	_elapsed += dt
	_select_pulse_t += dt

	if input_enabled and board_ref != null and _phase == AnimPhase.IDLE:
		_idle_hint_timer += dt
		if _idle_hint_timer >= 3.8 and _hint_pair.is_empty():
			_hint_pair = board_ref.find_hint_move()

	# Advance animation phases
	if _phase == AnimPhase.SWAPPING:
		_phase_t += dt
		if _phase_t >= SWAP_DURATION:
			_begin_next_wave()
	elif _phase == AnimPhase.INVALID_SWAP:
		_phase_t += dt
		if _phase_t >= INVALID_OUT_DURATION + INVALID_BACK_DURATION:
			_set_phase(AnimPhase.IDLE, 0.0)
			if board_ref != null:
				_display_grid = board_ref.snapshot_grid()
	elif _phase == AnimPhase.POPPING:
		_phase_t += dt
		if not _active_wave_shattered and _phase_t >= POP_IGNITE_DURATION:
			_active_wave_shattered = true
			_emit_wave_shatter(_active_wave)
		if _phase_t >= POP_IGNITE_DURATION + POP_SHATTER_DURATION:
			_begin_wave_fall()
	elif _phase == AnimPhase.FALLING:
		_phase_t += dt
		var all_landed := true
		for ft: Dictionary in _falling_tiles:
			if bool(ft.landed):
				continue
			if float(ft.delay) > 0.0:
				ft.delay = maxf(0.0, float(ft.delay) - dt)
				all_landed = false
				continue
			var vel := minf(22.0, float(ft.vel) + FALL_ACCEL_TILES_PER_SEC2 * dt)
			ft.vel = vel
			var nr := float(ft.cur_row) + vel * dt
			if nr >= float(ft.to_row):
				ft.cur_row = float(ft.to_row)
				ft.landed = true
				# Trigger Montezuma heavy stone landing bounce & squash!
				_land_squashes[Vector2i(int(round(float(ft.to_row))), int(ft.col))] = BOUNCE_DURATION
			else:
				ft.cur_row = nr
				all_landed = false
		if all_landed:
			_begin_next_wave()

	# Critically damped micro-dip decay
	if _micro_dip_y > 0.01:
		_micro_dip_y = move_toward(_micro_dip_y, 0.0, dt * 16.0)

	# Decay landing squashes
	for pos_key in _land_squashes.keys():
		var rem := float(_land_squashes[pos_key]) - dt
		if rem <= 0.0:
			_land_squashes.erase(pos_key)
		else:
			_land_squashes[pos_key] = rem

	# Update VFX pools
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
		v.y += 320.0 * dt # Snappy gravity arc on gem shards
		v *= (1.0 - minf(0.9, dt * 3.2))
		pt.vel = v
		pt.pos = Vector2(pt.pos) + v * dt

	queue_redraw()


func _compute_layout() -> void:
	var pad := 6.0
	var avail_w := maxf(40.0, size.x - pad * 2.0)
	var avail_h := maxf(40.0, size.y - pad * 2.0)
	_cell_size = floorf(minf(avail_w / float(Board.COLS), avail_h / float(Board.ROWS)))
	var bw := _cell_size * float(Board.COLS)
	var bh := _cell_size * float(Board.ROWS)
	_grid_rect = Rect2((size.x - bw) * 0.5, (size.y - bh) * 0.5, bw, bh)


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


func _dispatch_or_buffer_swap(a: Vector2i, b: Vector2i) -> void:
	if _phase == AnimPhase.IDLE:
		swap_attempted.emit(a, b)
	elif _phase == AnimPhase.FALLING and _pending_waves.is_empty():
		# Montezuma-4 Free-Swap! Fast-settle current drop and execute next swap immediately!
		snap_animations_to_rest()
		if input_enabled:
			swap_attempted.emit(a, b)
	else:
		# Buffer 1 swap during brief pop/swap phase so zero inputs are ever dropped!
		_buffered_swap = [a, b]


func _gui_input(event: InputEvent) -> void:
	if not input_enabled or board_ref == null:
		return
	_compute_layout()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var cell := _pos_to_cell(event.position)
			if cell.x >= 0:
				is_dragging = true
				drag_start_cell = cell
				drag_start_pos = event.position
				drag_current_pos = event.position
				_select_pulse_t = 0.0
				if selected_cell.x >= 0 and board_ref.are_adjacent(selected_cell, cell):
					var a := selected_cell
					selected_cell = Vector2i(-1, -1)
					is_dragging = false
					_dispatch_or_buffer_swap(a, cell)
				elif selected_cell == cell:
					selected_cell = Vector2i(-1, -1)
				else:
					selected_cell = cell
					cell_selected.emit(cell)
				queue_redraw()
				accept_event()
		else:
			is_dragging = false
	elif event is InputEventMouseMotion:
		hover_cell = _pos_to_cell(event.position)
		if is_dragging and drag_start_cell.x >= 0:
			drag_current_pos = event.position
			var delta_vec: Vector2 = event.position - drag_start_pos
			if delta_vec.length() >= _cell_size * DRAG_THRESHOLD_RATIO:
				var dir := Vector2i.ZERO
				if absf(delta_vec.x) > absf(delta_vec.y):
					dir = Vector2i(0, 1 if delta_vec.x > 0 else -1)
				else:
					dir = Vector2i(1 if delta_vec.y > 0 else -1, 0)
				var target := drag_start_cell + dir
				is_dragging = false
				selected_cell = Vector2i(-1, -1)
				if target.x >= 0 and target.x < Board.ROWS and target.y >= 0 and target.y < Board.COLS:
					_was_drag_swap = true
					_dispatch_or_buffer_swap(drag_start_cell, target)
				accept_event()


func _ease_out_cubic(t: float) -> float:
	var u := 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - u * u * u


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

	# Montezuma match-ignition white-hot halo!
	if glow_ring > 0.02:
		var glc: Color = gdef.glow
		draw_circle(center, maxf(gem_w, gem_h) * (0.48 + glow_ring * 0.14), Color(glc.r, glc.g, glc.b, glow_ring * 0.62 * alpha))

	# Bespoke Hades II faceted Rune Gem sprite
	if col_idx < gem_textures.size() and gem_textures[col_idx] != null:
		var base_tint := Color("#9988aa") if bool(cell.get("cursed", false)) else Color.WHITE
		var mod := Color(
			lerpf(base_tint.r, 2.2, white_flash),
			lerpf(base_tint.g, 2.2, white_flash),
			lerpf(base_tint.b, 2.2, white_flash),
			alpha
		)
		draw_texture_rect(gem_textures[col_idx], gr, false, mod)

	# White-hot specular core flash + crisp 4-point Montezuma star glint on ignition peak!
	if white_flash > 0.12:
		var sr := minf(gem_w, gem_h) * 0.34
		draw_circle(center, sr, Color(1.0, 0.98, 0.92, white_flash * 0.78 * alpha))
		if white_flash > 0.42:
			var ray := minf(gem_w, gem_h) * (0.46 + white_flash * 0.24)
			var arm := ray * 0.17
			var star := PackedVector2Array([
				center + Vector2(0, -ray), center + Vector2(arm, -arm),
				center + Vector2(ray, 0), center + Vector2(arm, arm),
				center + Vector2(0, ray), center + Vector2(-arm, arm),
				center + Vector2(-ray, 0), center + Vector2(-arm, -arm)
			])
			draw_colored_polygon(star, Color(1.0, 0.99, 0.94, (white_flash - 0.30) * 1.15 * alpha))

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

	# Enemy Cursed Gem rim
	if bool(cell.get("cursed", false)):
		draw_rect(gr.grow(2.0), Color("#7f1d1d", 0.40 * alpha), true)
		draw_rect(gr.grow(1.5), Color("#ff385c", 0.95 * alpha), false, 2.4)


func _draw() -> void:
	_compute_layout()
	# Rock-steady board frame with only tiny critically-damped vertical micro-dip on huge chains (<=2.4px)
	var dip := Vector2(0.0, _micro_dip_y if not reduced_motion else 0.0)
	var frame := _grid_rect.grow(7.0)
	frame.position += dip

	var rim_col := Hades.GOLD.lerp(Hades.CRIMSON, 0.5 + 0.5 * sin(_elapsed * 8.0)) if frenzy_active else Hades.BORDER_BRONZE
	draw_rect(frame.grow(3.0), Color("#05040a", 0.92), true)
	draw_rect(frame, Color("#120f20", 0.96), true)
	draw_rect(frame, rim_col, false, 3.0 if frenzy_active else 2.0)

	var grid_src: Array = _display_grid if not _display_grid.is_empty() else (board_ref.grid if board_ref != null else [])
	if grid_src.is_empty():
		return

	# 1. Draw recessed obsidian tile wells
	for r in range(Board.ROWS):
		for c in range(Board.COLS):
			var cr := Rect2(_grid_rect.position + dip + Vector2(float(c) * _cell_size, float(r) * _cell_size), Vector2.ONE * _cell_size)
			var tile_bg := Color("#19152b", 0.92) if (r + c) % 2 == 0 else Color("#141023", 0.92)
			draw_rect(cr.grow(-1.0), tile_bg, true)
			draw_rect(cr.grow(-1.0), Color("#2d2548", 0.55), false, 1.0)
			if _hint_pair.has(Vector2i(r, c)) and _phase == AnimPhase.IDLE:
				var hpulse := 0.35 + 0.40 * sin(_elapsed * 7.0)
				draw_rect(cr.grow(-2.0), Color(Hades.GOLD, hpulse), false, 2.5)
			if selected_cell == Vector2i(r, c):
				var cell: Dictionary = grid_src[r][c]
				var gc: Color = Catalog.GEMS[clampi(int(cell.get("color", 0)), 0, 5)].glow if not cell.is_empty() else Hades.GOLD
				draw_rect(cr.grow(-2.0), Color(gc, 0.24), true)
				draw_rect(cr.grow(-2.0), Hades.GOLD, false, 3.0)
			elif hover_cell == Vector2i(r, c) and _phase == AnimPhase.IDLE and input_enabled:
				draw_rect(cr.grow(-2.0), Color(Hades.GOLD, 0.24), false, 1.5)

	# 2. Draw stationary gems (skipping swapping / falling gems drawn in pass 3)
	for r in range(Board.ROWS):
		for c in range(Board.COLS):
			var pos := Vector2i(r, c)
			if (_phase == AnimPhase.SWAPPING or _phase == AnimPhase.INVALID_SWAP) and (pos == _swap_a or pos == _swap_b):
				continue
			if _phase == AnimPhase.FALLING and _falling_targets.has(pos):
				continue
			var cell: Dictionary = grid_src[r][c]
			if cell.is_empty():
				continue
			var center := _cell_center(float(r), float(c)) + dip
			var scale_xy := Vector2.ONE
			var white_flash := 0.0
			var alpha := 1.0
			var glow_ring := 0.0

			# Immediate 1-frame finger-follow anticipation while dragging + selection squash-pop
			if is_dragging and drag_start_cell == pos and _phase == AnimPhase.IDLE and not reduced_motion:
				var pull := (drag_current_pos - drag_start_pos).limit_length(_cell_size * 0.18)
				center += pull
				scale_xy = Vector2(1.10, 1.10)
				glow_ring = 0.42
			elif selected_cell == pos and _phase == AnimPhase.IDLE:
				var spop := 1.0 + 0.09 * sin(_select_pulse_t * 9.0) + 0.06 * (1.0 - minf(1.0, _select_pulse_t / 0.12))
				scale_xy = Vector2(spop, spop)
				glow_ring = 0.35
			elif hover_cell == pos and _phase == AnimPhase.IDLE and input_enabled:
				scale_xy = Vector2(1.05, 1.05)

			# Heavy stone landing bounce & squash (Montezuma signature!)
			if _land_squashes.has(pos):
				var prog := 1.0 - clampf(float(_land_squashes[pos]) / BOUNCE_DURATION, 0.0, 1.0)
				# Brief upward rebound (-6% cell) + squash (1.14x0.88) -> settle to 1.0!
				var rebound := -sin(prog * PI) * (_cell_size * 0.065) * (1.0 - prog)
				var sq := sin(prog * PI) * (1.0 - prog * 0.4)
				center.y += rebound
				scale_xy = Vector2(1.0 + 0.14 * sq, 1.0 - 0.12 * sq)

			# Match Ignition -> White-Hot Pulse -> Shatter Pop!
			if _phase == AnimPhase.POPPING and _cleared_map.has(pos):
				if _phase_t < POP_IGNITE_DURATION:
					var u := _phase_t / POP_IGNITE_DURATION
					# Dual high-energy shimmer pulse like 手感.mp4 (lum 92 -> 253)!
					var pulse := 0.55 + 0.45 * sin(u * PI * 3.0)
					white_flash = clampf(u * 0.95 + pulse * 0.25, 0.0, 1.0)
					glow_ring = clampf(0.5 + u * 0.5, 0.0, 1.0)
					var inflate := 1.0 + 0.15 * sin(u * PI)
					scale_xy = Vector2(inflate, inflate)
				else:
					var u := clampf((_phase_t - POP_IGNITE_DURATION) / POP_SHATTER_DURATION, 0.0, 1.0)
					white_flash = 1.0 - u * 0.5
					glow_ring = 1.0 - u
					var pop_s := lerpf(1.18, 0.15, u * u)
					scale_xy = Vector2(pop_s, pop_s)
					alpha = 1.0 - u

			_draw_single_gem(center, cell, scale_xy, white_flash, alpha, glow_ring)

	# 3a. Draw Swapping / Invalid-Swap Gems (cubic ease-out + subtle depth arc!)
	if _phase == AnimPhase.SWAPPING or _phase == AnimPhase.INVALID_SWAP:
		var ca: Dictionary = grid_src[_swap_a.x][_swap_a.y]
		var cb: Dictionary = grid_src[_swap_b.x][_swap_b.y]
		var pa := _cell_center(float(_swap_a.x), float(_swap_a.y)) + dip
		var pb := _cell_center(float(_swap_b.x), float(_swap_b.y)) + dip
		var t := 0.0
		if _phase == AnimPhase.SWAPPING:
			t = _ease_out_cubic(_phase_t / SWAP_DURATION)
		else:
			if _phase_t < INVALID_OUT_DURATION:
				t = _ease_out_cubic(_phase_t / INVALID_OUT_DURATION) * 0.72
			else:
				var back_u := (_phase_t - INVALID_OUT_DURATION) / INVALID_BACK_DURATION
				t = 0.72 * (1.0 - _ease_out_back(back_u))
		var perp := Vector2(-(pb.y - pa.y), pb.x - pa.x).normalized() * (_cell_size * 0.10 * sin(clampf(t, 0.0, 1.0) * PI))
		var lift := 1.0 + 0.12 * sin(clampf(t, 0.0, 1.0) * PI)
		_draw_single_gem(pb.lerp(pa, t) - perp, cb, Vector2.ONE * (2.0 - lift * 0.96))
		_draw_single_gem(pa.lerp(pb, t) + perp, ca, Vector2.ONE * lift)

	# 3b. Draw Falling Waterfall Gems (clipped cleanly to board top edge)
	if _phase == AnimPhase.FALLING:
		for ft: Dictionary in _falling_tiles:
			var r_val := float(ft.cur_row)
			var c_val := float(ft.col)
			var center := _cell_center(r_val, c_val) + dip
			# Clip gems above top of board gently via alpha ramp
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
				# Crisp velocity stretch while falling fast!
				var vstretch := clampf((float(ft.vel) - 8.0) * 0.012, 0.0, 0.11)
				scale_xy = Vector2(1.0 - vstretch * 0.55, 1.0 + vstretch)
			_draw_single_gem(center, ft, scale_xy, 0.0, top_fade, 0.0)

	# 4. Impact Cell Flashes, Lightning Beams, Shockwave Rings & Faceted Shards
	for fc: Dictionary in _flash_cells:
		var cr := Rect2(_grid_rect.position + dip + Vector2(float(fc.c) * _cell_size, float(fc.r) * _cell_size), Vector2.ONE * _cell_size)
		var a := clampf(float(fc.life) / float(fc.max_life), 0.0, 1.0)
		var col: Color = fc.color
		draw_rect(cr.grow(-1.0), Color(col.r, col.g, col.b, a * 0.55), true)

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

	# 5. Board-side Cascade Combo Callouts
	for cp: Dictionary in _combo_popups:
		var a := clampf(float(cp.life) / float(cp.max_life), 0.0, 1.0)
		var pop_scale := _ease_out_back(minf(1.0, (1.0 - a) * 4.5))
		var px := int(round(19.0 * float(cp.scale) * maxf(0.8, pop_scale)))
		var col: Color = cp.color
		var pos := Vector2(cp.pos) + dip
		draw_string(Hades.DISPLAY_FONT, pos + Vector2(2, 2), str(cp.text), HORIZONTAL_ALIGNMENT_CENTER, -1, px, Color(0, 0, 0, a * 0.9))
		draw_string(Hades.DISPLAY_FONT, pos, str(cp.text), HORIZONTAL_ALIGNMENT_CENTER, -1, px, Color(col.r, col.g, col.b, a))
