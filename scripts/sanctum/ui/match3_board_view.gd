extends Control
## Interactive Montezuma-4-style 7x7 Match-3 Rune Gem Board View.
## Supports tap-to-swap AND swipe/drag-to-swap (desktop mouse + mobile touch),
## zero-lag visual pops, special rune auras (Lightning / Bomb / Prism), Stone Locks, Cursed Gems,
## and idle hint shimmer.

signal swap_attempted(a: Vector2i, b: Vector2i)

const Catalog = preload("res://scripts/sanctum/core/sanctum_catalog.gd")
const Board = preload("res://scripts/sanctum/core/match3_board.gd")
const Hades = preload("res://scripts/sanctum/ui/hades_theme.gd")

var board_ref: Board
var gem_textures: Array[Texture2D] = []
var selected_cell := Vector2i(-1, -1)
var drag_start_cell := Vector2i(-1, -1)
var drag_start_pos := Vector2.ZERO
var is_dragging := false
var input_enabled := true
var frenzy_active := false
var reduced_motion := false

var _grid_rect := Rect2()
var _cell_size: float = 48.0
var _elapsed: float = 0.0
var _idle_hint_timer: float = 0.0
var _hint_pair: Array[Vector2i] = []
var _pop_particles: Array[Dictionary] = [] # {pos, vel, color, radius, life, max_life}
var _flash_cells: Array[Dictionary] = [] # {r, c, color, life}
var _shake_amp: float = 0.0
var _last_color_badge: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	for g: Dictionary in Catalog.GEMS:
		gem_textures.append(load(str(g.texture)))


func bind(b: Board) -> void:
	board_ref = b
	selected_cell = Vector2i(-1, -1)
	_hint_pair.clear()
	_idle_hint_timer = 0.0
	queue_redraw()


func trigger_swap_fx(swap_res: Dictionary, frenzy_now: bool) -> void:
	frenzy_active = frenzy_now
	_idle_hint_timer = 0.0
	_hint_pair.clear()
	selected_cell = Vector2i(-1, -1)
	_last_color_badge = board_ref.last_matched_color if board_ref != null else -1
	if not reduced_motion:
		var cascades := int(swap_res.get("cascades", 1))
		_shake_amp = minf(3.0, 0.9 + float(cascades) * 0.55)
		for wave: Dictionary in swap_res.get("waves", []):
			for item: Dictionary in wave.get("cleared", []):
				var p: Vector2i = item.pos
				var col_idx := clampi(int(item.color), 0, 5)
				var gcol: Color = Catalog.GEMS[col_idx].glow
				_flash_cells.append({"r": p.x, "c": p.y, "color": gcol, "life": 0.28})
				var center := _cell_center(p.x, p.y)
				for k in range(4):
					var ang := randf() * TAU
					var spd := randf_range(55.0, 165.0)
					_pop_particles.append({
						"pos": center,
						"vel": Vector2(cos(ang), sin(ang)) * spd,
						"color": gcol,
						"radius": randf_range(2.8, 5.5),
						"life": 0.36,
						"max_life": 0.36
					})
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if input_enabled and board_ref != null:
		_idle_hint_timer += delta
		if _idle_hint_timer >= 4.2 and _hint_pair.is_empty():
			_hint_pair = board_ref.find_hint_move()
	if _shake_amp > 0.01:
		_shake_amp = move_toward(_shake_amp, 0.0, delta * 14.0)
	for i in range(_flash_cells.size() - 1, -1, -1):
		_flash_cells[i].life = float(_flash_cells[i].life) - delta
		if float(_flash_cells[i].life) <= 0.0:
			_flash_cells.remove_at(i)
	for i in range(_pop_particles.size() - 1, -1, -1):
		var pt: Dictionary = _pop_particles[i]
		pt.life = float(pt.life) - delta
		if float(pt.life) <= 0.0:
			_pop_particles.remove_at(i)
			continue
		pt.pos = Vector2(pt.pos) + Vector2(pt.vel) * delta
		pt.vel = Vector2(pt.vel) * (1.0 - minf(0.9, delta * 4.5))
	queue_redraw()


func _compute_layout() -> void:
	var pad := 6.0
	var avail_w := maxf(40.0, size.x - pad * 2.0)
	var avail_h := maxf(40.0, size.y - pad * 2.0)
	_cell_size = floorf(minf(avail_w / float(Board.COLS), avail_h / float(Board.ROWS)))
	var bw := _cell_size * float(Board.COLS)
	var bh := _cell_size * float(Board.ROWS)
	_grid_rect = Rect2((size.x - bw) * 0.5, (size.y - bh) * 0.5, bw, bh)


func _cell_center(r: int, c: int) -> Vector2:
	return _grid_rect.position + Vector2((float(c) + 0.5) * _cell_size, (float(r) + 0.5) * _cell_size)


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
			if cell.x >= 0:
				is_dragging = true
				drag_start_cell = cell
				drag_start_pos = event.position
				if selected_cell.x >= 0 and board_ref.are_adjacent(selected_cell, cell):
					var a := selected_cell
					selected_cell = Vector2i(-1, -1)
					is_dragging = false
					swap_attempted.emit(a, cell)
				elif selected_cell == cell:
					selected_cell = Vector2i(-1, -1)
				else:
					selected_cell = cell
				queue_redraw()
				accept_event()
		else:
			is_dragging = false
	elif event is InputEventMouseMotion and is_dragging and drag_start_cell.x >= 0:
		var delta_vec: Vector2 = event.position - drag_start_pos
		if delta_vec.length() >= _cell_size * 0.34:
			var dir := Vector2i.ZERO
			if absf(delta_vec.x) > absf(delta_vec.y):
				dir = Vector2i(0, 1 if delta_vec.x > 0 else -1)
			else:
				dir = Vector2i(1 if delta_vec.y > 0 else -1, 0)
			var target := drag_start_cell + dir
			is_dragging = false
			selected_cell = Vector2i(-1, -1)
			if target.x >= 0 and target.x < Board.ROWS and target.y >= 0 and target.y < Board.COLS:
				swap_attempted.emit(drag_start_cell, target)
			accept_event()


func _draw() -> void:
	_compute_layout()
	var offset := Vector2(0.0, sin(_elapsed * 45.0) * _shake_amp) if (_shake_amp > 0.05 and not reduced_motion) else Vector2.ZERO
	var frame := _grid_rect.grow(7.0)
	frame.position += offset

	# Outer Hades II carved obsidian + burnished bronze bezel (flames golden-crimson in Frenzy!)
	var rim_col := Hades.GOLD.lerp(Hades.CRIMSON, 0.5 + 0.5 * sin(_elapsed * 8.0)) if frenzy_active else Hades.BORDER_BRONZE
	draw_rect(frame.grow(3.0), Color("#05040a", 0.92), true)
	draw_rect(frame, Color("#120f20", 0.96), true)
	draw_rect(frame, rim_col, false, 3.0 if frenzy_active else 2.0)

	if board_ref == null or board_ref.grid.is_empty():
		return

	# Checkered recessed obsidian rune tiles
	for r in range(Board.ROWS):
		for c in range(Board.COLS):
			var cr := Rect2(_grid_rect.position + offset + Vector2(float(c) * _cell_size, float(r) * _cell_size), Vector2.ONE * _cell_size)
			var tile_bg := Color("#19152b", 0.92) if (r + c) % 2 == 0 else Color("#141023", 0.92)
			draw_rect(cr.grow(-1.0), tile_bg, true)
			draw_rect(cr.grow(-1.0), Color("#2d2548", 0.55), false, 1.0)

			var cell: Dictionary = board_ref.cell_at(r, c)
			if cell.is_empty():
				continue
			var col_idx := clampi(int(cell.color), 0, 5)
			var gdef: Dictionary = Catalog.GEMS[col_idx]
			var sp := int(cell.special)

			# Hint shimmer highlight
			if _hint_pair.has(Vector2i(r, c)):
				var hpulse := 0.35 + 0.35 * sin(_elapsed * 6.0)
				draw_rect(cr.grow(-2.0), Color(Hades.GOLD, hpulse), false, 2.5)

			# Selected glowing rim
			if selected_cell == Vector2i(r, c):
				draw_rect(cr.grow(-2.0), Color(gdef.glow, 0.25), true)
				draw_rect(cr.grow(-2.0), Hades.GOLD, false, 3.0)

			# Special gem backdrop aura
			if sp != Board.Special.NONE:
				var sp_col := Hades.GOLD if sp == Board.Special.PRISM else (Hades.CRIMSON if sp == Board.Special.BOMB else Hades.AZURE)
				var sp_pulse := 0.45 + 0.25 * sin(_elapsed * 7.5 + float(r + c))
				draw_circle(cr.get_center(), _cell_size * 0.42, Color(sp_col, sp_pulse))

			# Draw bespoke faceted Hades II Rune Gem artwork
			var pad := _cell_size * 0.08
			var gr := Rect2(cr.position + Vector2(pad, pad), cr.size - Vector2(pad * 2.0, pad * 2.0))
			if col_idx < gem_textures.size() and gem_textures[col_idx] != null:
				draw_texture_rect(gem_textures[col_idx], gr, false, Color("#9988aa") if cell.cursed else Color.WHITE)

			# Special Rune overlay sigil (Lightning / Bomb / Prism)
			if sp == Board.Special.LIGHTNING:
				draw_rect(cr.grow(-3.0), Hades.AZURE, false, 2.5)
				draw_line(cr.position + Vector2(_cell_size * 0.15, _cell_size * 0.5), cr.position + Vector2(_cell_size * 0.85, _cell_size * 0.5), Color("#e0f7ff", 0.9), 2.5)
				draw_line(cr.position + Vector2(_cell_size * 0.5, _cell_size * 0.15), cr.position + Vector2(_cell_size * 0.5, _cell_size * 0.85), Color("#e0f7ff", 0.9), 2.5)
			elif sp == Board.Special.BOMB:
				draw_arc(cr.get_center(), _cell_size * 0.36, 0, TAU, 24, Hades.GOLD, 3.0)
				draw_circle(cr.get_center(), _cell_size * 0.14, Color("#fff3b0", 0.92))
			elif sp == Board.Special.PRISM:
				draw_arc(cr.get_center(), _cell_size * 0.40, 0, TAU, 24, Color.WHITE, 3.5)
				draw_arc(cr.get_center(), _cell_size * 0.28, _elapsed * 3.0, _elapsed * 3.0 + PI * 1.4, 20, Hades.VIOLET, 3.0)

			# Enemy Stone Lock overlay
			if cell.locked:
				draw_rect(cr.grow(-2.0), Color("#3b354a", 0.55), true)
				draw_rect(cr.grow(-3.0), Color("#9e94b5", 0.92), false, 3.5)
				draw_line(cr.position + Vector2(6, 6), cr.end - Vector2(6, 6), Color("#cfc6e0", 0.85), 2.5)
				draw_line(Vector2(cr.end.x - 6, cr.position.y + 6), Vector2(cr.position.x + 6, cr.end.y - 6), Color("#cfc6e0", 0.85), 2.5)

			# Enemy Cursed Gem skull/thorn rim
			if cell.cursed:
				draw_rect(cr.grow(-2.0), Color("#7f1d1d", 0.42), true)
				draw_rect(cr.grow(-2.5), Color("#ff385c", 0.95), false, 2.5)

	# Impact flashes
	for fc: Dictionary in _flash_cells:
		var cr := Rect2(_grid_rect.position + offset + Vector2(float(fc.c) * _cell_size, float(fc.r) * _cell_size), Vector2.ONE * _cell_size)
		var a := clampf(float(fc.life) / 0.28, 0.0, 1.0)
		draw_rect(cr.grow(-1.0), Color(Color(fc.color).r, Color(fc.color).g, Color(fc.color).b, a * 0.65), true)

	# Pop particles
	for pt: Dictionary in _pop_particles:
		var a := clampf(float(pt.life) / float(pt.max_life), 0.0, 1.0)
		var col: Color = pt.color
		draw_circle(Vector2(pt.pos) + offset, float(pt.radius) * a, Color(col.r, col.g, col.b, a))
