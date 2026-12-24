extends Control
## Authentic Slay-the-Spire-2 style Hand-Inked Parchment Branching Act Map View.
## Interactive Cartography Table:
## - Scroll wheel (or trackpad pinch / +/- keys / HUD zoom buttons) zooms in & out smoothly around the cursor.
## - Left/Middle-button drag (or touch drag) pans the parchment map freely in 2D across the oak war table.
## - Dragging that starts over a map node cleanly pans without accidentally triggering node entry.
## - Right-wing Cartographer's Legend and bottom-right Zoom Pill remain crisp & unscaled in screen space.

signal node_selected(node_id: String)
signal layout_settled
signal view_transformed(zoom_val: float, pan_val: Vector2)

const SpireMap = preload("res://scripts/sanctum/core/spire_map.gd")
const Catalog = preload("res://scripts/sanctum/core/sanctum_catalog.gd")
const Hades = preload("res://scripts/sanctum/ui/hades_theme.gd")

const INK_DARK := Color("#2a1d12")
const INK_TRAIL := Color("#543d27", 0.78)
const INK_VISITED := Color("#245946", 0.92)
const INK_ACTIVE := Color("#a8241d", 0.96)
const WAX_GOLD := Color("#c68624")
const ICON_CHECK := preload("res://assets/sanctum/art/icons/icon_check.webp")

const WORLD_SCROLL_X := 24.0
const WORLD_SCROLL_W := 500.0
const WORLD_W := 548.0
const ROW_H := 92.0
const TOP_PAD := 78.0
const BOT_PAD := 84.0

const MIN_ZOOM := 0.45
const MAX_ZOOM := 1.90
const WHEEL_ZOOM_STEP := 1.13
const DRAG_THRESHOLD := 6.0

var map_data: Dictionary = {}
var act_index: int = 1
var reduced_motion: bool = false

var _world: Control
var _hud_overlay: Control
var _zoom_dock: PanelContainer
var _zoom_reset_btn: Button
var _hint_pill: PanelContainer

var _node_buttons: Dictionary = {} # node_id -> Button
var _node_centers: Dictionary = {} # node_id -> Vector2 (in _world local coordinates)
var _elapsed: float = 0.0
var _legend_icons: Dictionary = {}

# Interactive 2D camera state (zoom + pan)
var _world_h: float = 1174.0
var _zoom: float = 1.0
var _pan: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _drag_moved: bool = false
var _drag_start_pos: Vector2 = Vector2.ZERO
var _drag_last_pos: Vector2 = Vector2.ZERO
var _suppress_node_click: bool = false
var _touch_points: Dictionary = {} # touch_idx -> Vector2
var _pinch_prev_dist: float = 0.0
var _has_framed_map: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_MOVE
	for ntype in SpireMap.TYPE_ICONS.keys():
		_legend_icons[ntype] = load(str(SpireMap.TYPE_ICONS[ntype]))

	# Zoomable & pannable parchment world container
	_world = Control.new()
	_world.name = "MapWorld"
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.draw.connect(_draw_parchment_and_edges)
	add_child(_world)

	# Unscaled screen-space HUD overlay (Cartographer's Legend + Zoom Controls + Hint)
	_hud_overlay = Control.new()
	_hud_overlay.name = "MapHudOverlay"
	_hud_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_overlay.draw.connect(_draw_hud_legend)
	add_child(_hud_overlay)

	_build_zoom_controls()
	resized.connect(_on_view_resized)


func _build_zoom_controls() -> void:
	# Subtle discoverability hint pill (bottom-left)
	_hint_pill = PanelContainer.new()
	_hint_pill.name = "MapHintPill"
	_hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_pill.add_theme_stylebox_override("panel", Hades.pill_box(Color("#1a1410", 0.86), Color("#7d633d", 0.72), 6))
	_hud_overlay.add_child(_hint_pill)
	var hint_lbl := Hades.make_label("滚轮缩放 · 拖动移动", 11, Hades.INK_MUTED)
	_hint_pill.add_child(hint_lbl)

	# Sculpted Zoom Controls Pill (bottom-right: [ − ] [ 100% ] [ + ])
	_zoom_dock = PanelContainer.new()
	_zoom_dock.name = "MapZoomDock"
	_zoom_dock.add_theme_stylebox_override("panel", Hades.pill_box(Color("#1a1410", 0.92), Color("#8a6d43", 0.84), 7))
	_hud_overlay.add_child(_zoom_dock)

	var zrow := HBoxContainer.new()
	zrow.add_theme_constant_override("separation", 4)
	_zoom_dock.add_child(zrow)

	var z_out := Button.new()
	z_out.name = "MapZoomOutBtn"
	z_out.text = "−"
	z_out.custom_minimum_size = Vector2(34, 34)
	Hades.style_button(z_out, Hades.BORDER_BRONZE, false, true)
	z_out.pressed.connect(func() -> void: zoom_by(1.0 / 1.18))
	zrow.add_child(z_out)

	_zoom_reset_btn = Button.new()
	_zoom_reset_btn.name = "MapZoomResetBtn"
	_zoom_reset_btn.text = "100%"
	_zoom_reset_btn.custom_minimum_size = Vector2(56, 34)
	Hades.style_button(_zoom_reset_btn, Hades.GOLD, false, true)
	_zoom_reset_btn.add_theme_font_size_override("font_size", 12)
	_zoom_reset_btn.pressed.connect(reset_view)
	zrow.add_child(_zoom_reset_btn)

	var z_in := Button.new()
	z_in.name = "MapZoomInBtn"
	z_in.text = "+"
	z_in.custom_minimum_size = Vector2(34, 34)
	Hades.style_button(z_in, Hades.BORDER_BRONZE, false, true)
	z_in.pressed.connect(func() -> void: zoom_by(1.18))
	zrow.add_child(z_in)


func _position_hud_controls() -> void:
	if _zoom_dock != null:
		var zsz := _zoom_dock.get_combined_minimum_size()
		_zoom_dock.size = zsz
		_zoom_dock.position = Vector2(maxf(10.0, size.x - zsz.x - 14.0), maxf(10.0, size.y - zsz.y - 12.0))
	if _hint_pill != null:
		var hsz := _hint_pill.get_combined_minimum_size()
		_hint_pill.size = hsz
		_hint_pill.position = Vector2(14.0, maxf(10.0, size.y - hsz.y - 14.0))
		_hint_pill.visible = size.x >= 460.0


func _process(delta: float) -> void:
	if not visible or map_data.is_empty():
		return
	if reduced_motion:
		return
	_elapsed += minf(delta, 0.08)
	_world.queue_redraw()


func _draw() -> void:
	# Seamless full-bleed weathered dark-oak/stone war table backdrop beneath the zoomable scroll!
	draw_texture_rect(Hades.TEX_BOARD_STONE, Rect2(Vector2.ZERO, size), false, Color(0.55, 0.48, 0.40, 1.0))
	draw_circle(size * 0.5, maxf(size.x, size.y) * 0.58, Color("#6b4a22", 0.14))


func set_map(data: Dictionary, act_idx: int) -> void:
	map_data = data
	act_index = act_idx
	_has_framed_map = false
	_dragging = false
	_drag_moved = false
	_suppress_node_click = false
	_touch_points.clear()
	_rebuild_nodes()
	_rebuild_layout.call_deferred()


func get_zoom() -> float:
	return _zoom


func get_pan() -> Vector2:
	return _pan


func get_node_global_rect(nid: String) -> Rect2:
	if not _node_buttons.has(nid):
		return Rect2()
	var btn: Button = _node_buttons[nid]
	if not is_instance_valid(btn):
		return Rect2()
	var xform := btn.get_global_transform_with_canvas()
	var tl: Vector2 = xform * Vector2.ZERO
	var br: Vector2 = xform * btn.size
	return Rect2(tl, br - tl)


func _legend_width_for(view_w: float) -> float:
	if view_w >= 860.0:
		return 184.0
	if view_w >= 680.0:
		return 148.0
	return 0.0


func _usable_width() -> float:
	return maxf(260.0, size.x - _legend_width_for(size.x))


func _scroll_bounds(w: float) -> Vector2:
	## Helper retained for layout diagnostics: reports current screen-space scroll [x, width].
	var lw := _legend_width_for(w)
	var usable := maxf(260.0, w - lw)
	var sw := WORLD_SCROLL_W * _zoom
	var sx := _pan.x + WORLD_SCROLL_X * _zoom
	if not _has_framed_map:
		var def_z := clampf(minf((usable - 28.0) / WORLD_W, 1.08), 0.72, 1.08)
		sw = WORLD_SCROLL_W * def_z
		sx = (usable - WORLD_W * def_z) * 0.5 + WORLD_SCROLL_X * def_z
	return Vector2(sx, sw)


func zoom_by(factor: float, pivot: Vector2 = Vector2(-1.0, -1.0)) -> void:
	if size.x <= 10.0 or size.y <= 10.0:
		return
	var p := pivot
	if p.x < 0.0 or p.y < 0.0:
		p = Vector2(_usable_width() * 0.5, size.y * 0.5)
	var old_zoom := _zoom
	var next_zoom := clampf(old_zoom * factor, MIN_ZOOM, MAX_ZOOM)
	if absf(next_zoom - old_zoom) < 0.0005:
		return
	var world_pt := (p - _pan) / old_zoom
	_zoom = next_zoom
	_pan = p - world_pt * _zoom
	_clamp_pan()
	_apply_transform()
	layout_settled.emit()


func pan_by(delta: Vector2) -> void:
	if delta.length_squared() <= 0.0001:
		return
	_pan += delta
	_clamp_pan()
	_apply_transform()


func reset_view() -> void:
	if map_data.is_empty() or size.x <= 10.0 or size.y <= 10.0:
		return
	var usable_w := _usable_width()
	_zoom = clampf(minf((usable_w - 28.0) / WORLD_W, 1.08), 0.72, 1.08)
	var target_y := _available_target_world_y()
	_pan = Vector2((usable_w - WORLD_W * _zoom) * 0.5, size.y * 0.65 - target_y * _zoom)
	_clamp_pan()
	_has_framed_map = true
	_apply_transform()
	layout_settled.emit()


func _available_target_world_y() -> float:
	var avail: Array = map_data.get("available_ids", [])
	var target_y := _world_h * 0.85
	var found := false
	for nid: String in avail:
		if _node_centers.has(nid):
			var cy := float(_node_centers[nid].y)
			if not found or cy < target_y:
				target_y = cy
				found = true
	return target_y


func _clamp_pan() -> void:
	var usable_w := _usable_width()
	var scaled_w := WORLD_W * _zoom
	var scaled_h := _world_h * _zoom

	# Allow smooth 2D dragging at every zoom level while keeping the parchment scroll comfortably reachable!
	var min_x := minf(usable_w * 0.5 - scaled_w * 0.85, usable_w - scaled_w - 24.0)
	var max_x := maxf(usable_w * 0.5 - scaled_w * 0.15, 24.0)
	var min_y := minf(size.y * 0.5 - scaled_h * 0.85, size.y - scaled_h - 32.0)
	var max_y := maxf(size.y * 0.5 - scaled_h * 0.15, 32.0)

	_pan.x = clampf(_pan.x, min_x, max_x)
	_pan.y = clampf(_pan.y, min_y, max_y)


func _apply_transform() -> void:
	if _world == null:
		return
	_world.scale = Vector2(_zoom, _zoom)
	_world.position = _pan
	if _zoom_reset_btn != null:
		_zoom_reset_btn.text = "%d%%" % int(round(_zoom * 100.0))
	_world.queue_redraw()
	_hud_overlay.queue_redraw()
	queue_redraw()
	view_transformed.emit(_zoom, _pan)


func _handle_pan_zoom_input(event: InputEvent, local_pos: Vector2, from_node_btn: Button = null) -> bool:
	# 1. Scroll wheel zoom around cursor
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			var step := pow(WHEEL_ZOOM_STEP, clampf(mb.factor if mb.factor > 0.0 else 1.0, 0.25, 2.0))
			zoom_by(step, local_pos)
			return true
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var step := pow(WHEEL_ZOOM_STEP, clampf(mb.factor if mb.factor > 0.0 else 1.0, 0.25, 2.0))
			zoom_by(1.0 / step, local_pos)
			return true
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			if mb.pressed:
				_dragging = true
				_drag_moved = false
				_drag_start_pos = local_pos
				_drag_last_pos = local_pos
				if from_node_btn == null:
					mouse_default_cursor_shape = Control.CURSOR_DRAG
					return true
				# Do NOT consume press on an available node yet so normal clicks still fire!
				return false
			else:
				var was_drag := _drag_moved
				_dragging = false
				_drag_moved = false
				mouse_default_cursor_shape = Control.CURSOR_MOVE
				if was_drag:
					_suppress_node_click = (from_node_btn != null)
					layout_settled.emit()
					return true
				return from_node_btn == null

	# 2. Mouse drag to pan
	if event is InputEventMouseMotion and _dragging:
		var delta := local_pos - _drag_last_pos
		_drag_last_pos = local_pos
		if not _drag_moved and (local_pos - _drag_start_pos).length() >= DRAG_THRESHOLD:
			_drag_moved = true
			if from_node_btn != null:
				_suppress_node_click = true
			mouse_default_cursor_shape = Control.CURSOR_DRAG
		if _drag_moved:
			pan_by(delta)
			return true
		return false

	# 3. Precision touchpad pinch-to-zoom & pan gesture
	if event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		zoom_by(clampf(mg.factor, 0.75, 1.35), local_pos)
		return true
	if event is InputEventPanGesture:
		var pg := event as InputEventPanGesture
		if absf(pg.delta.y) > 0.01:
			var factor := clampf(1.0 - pg.delta.y * 0.08, 0.80, 1.25)
			zoom_by(factor, local_pos)
			return true

	# 4. Touch drag & two-finger pinch-to-zoom (Mobile / Tablet)
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touch_points[st.index] = local_pos
			if _touch_points.size() == 2:
				var pts := _touch_points.values()
				_pinch_prev_dist = Vector2(pts[0]).distance_to(Vector2(pts[1]))
		else:
			_touch_points.erase(st.index)
			_pinch_prev_dist = 0.0
			if _touch_points.is_empty():
				layout_settled.emit()
		return from_node_btn == null
	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touch_points[sd.index] = local_pos
		if _touch_points.size() == 2:
			var pts := _touch_points.values()
			var p0: Vector2 = pts[0]
			var p1: Vector2 = pts[1]
			var dist := p0.distance_to(p1)
			if _pinch_prev_dist > 12.0 and dist > 12.0:
				zoom_by(clampf(dist / _pinch_prev_dist, 0.82, 1.22), (p0 + p1) * 0.5)
			_pinch_prev_dist = dist
			return true
		elif _touch_points.size() == 1:
			pan_by(sd.relative)
			return true

	return false


func _gui_input(event: InputEvent) -> void:
	var local_pos := get_local_mouse_position()
	if event is InputEventMouseButton:
		local_pos = (event as InputEventMouseButton).position
	elif event is InputEventMouseMotion:
		local_pos = (event as InputEventMouseMotion).position
	elif event is InputEventScreenTouch:
		local_pos = (event as InputEventScreenTouch).position
	elif event is InputEventScreenDrag:
		local_pos = (event as InputEventScreenDrag).position
	if _handle_pan_zoom_input(event, local_pos, null):
		accept_event()


func _on_node_gui_input(event: InputEvent, btn: Button) -> void:
	var local_in_map: Vector2 = _pan + (btn.position + get_local_mouse_position()) * _zoom
	if event is InputEventMouseButton:
		local_in_map = _pan + (btn.position + (event as InputEventMouseButton).position) * _zoom
	elif event is InputEventMouseMotion:
		local_in_map = _pan + (btn.position + (event as InputEventMouseMotion).position) * _zoom
	elif event is InputEventScreenTouch:
		local_in_map = _pan + (btn.position + (event as InputEventScreenTouch).position) * _zoom
	elif event is InputEventScreenDrag:
		local_in_map = _pan + (btn.position + (event as InputEventScreenDrag).position) * _zoom
	if _handle_pan_zoom_input(event, local_in_map, btn):
		btn.accept_event()


func _transparent_box(fill: Color = Color(0, 0, 0, 0), border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.draw_center = fill.a > 0.01
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(18)
	s.shadow_size = 0
	s.content_margin_left = 4
	s.content_margin_right = 4
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	return s


func _style_map_node(btn: Button, ntype: int, is_avail: bool, is_visited: bool, is_current: bool) -> void:
	## True StS2 cartography: ZERO opaque rectangular boxes on parchment!
	btn.focus_mode = Control.FOCUS_ALL if is_avail else Control.FOCUS_NONE
	btn.flat = false
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	btn.mouse_filter = Control.MOUSE_FILTER_STOP if is_avail else Control.MOUSE_FILTER_PASS
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_avail else Control.CURSOR_MOVE
	btn.add_theme_font_override("font", Hades.HEADING_FONT)
	var is_boss := ntype == SpireMap.NodeType.BOSS
	btn.add_theme_font_size_override("font_size", 13 if is_boss else 11)

	var normal := _transparent_box(Color("#472617", 0.14) if is_avail else Color(0, 0, 0, 0))
	var hover := _transparent_box(Color("#a8241d", 0.22), Color("#a8241d", 0.72), 2)
	var pressed := _transparent_box(Color("#6e1812", 0.32), Color("#c68624", 0.85), 2)
	var disabled := _transparent_box(Color(0, 0, 0, 0))
	var focus := Hades.focus_box(Color("#a8241d"), 18)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", focus)

	var fg := Color("#54130e") if (is_avail or is_current) else (Color("#275240") if is_visited else Color("#3c2a19", 0.88))
	for st in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		btn.add_theme_color_override(st, fg)
	btn.add_theme_color_override("font_disabled_color", fg)
	btn.add_theme_color_override("font_shadow_color", Color("#efe2c3", 0.65))
	btn.add_theme_constant_override("shadow_offset_x", 0)
	btn.add_theme_constant_override("shadow_offset_y", 1)

	if is_visited and not is_current:
		btn.modulate = Color(0.86, 0.92, 0.84, 0.82)
	elif not is_avail and not is_visited:
		btn.modulate = Color(0.76, 0.70, 0.60, 0.86)
	else:
		btn.modulate = Color.WHITE


func _rebuild_nodes() -> void:
	for child in _world.get_children():
		child.queue_free()
	_node_buttons.clear()
	if map_data.is_empty():
		return
	var nodes: Dictionary = map_data.get("nodes", {})
	var avail: Array = map_data.get("available_ids", [])
	var cur_id: String = str(map_data.get("current_node_id", ""))
	for nid: String in nodes.keys():
		var nd: Dictionary = nodes[nid]
		var btn := Button.new()
		btn.name = "MapNode_" + nid
		var ntype := int(nd.type)
		var icon_path := str(SpireMap.TYPE_ICONS.get(ntype, "res://assets/sanctum/art/icons/icon_sword.webp"))
		var label_name := str(SpireMap.TYPE_NAMES.get(ntype, "节点"))
		btn.text = label_name
		btn.icon = load(icon_path)
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 36 if ntype == SpireMap.NodeType.BOSS else 26)
		var is_avail := avail.has(nid)
		var is_visited := bool(nd.visited)
		var is_current := nid == cur_id
		btn.disabled = not is_avail
		_style_map_node(btn, ntype, is_avail, is_visited, is_current)
		if is_avail:
			var btn_ref: Button = btn
			btn.gui_input.connect(func(ev: InputEvent) -> void: _on_node_gui_input(ev, btn_ref))
		var node_id: String = nid
		btn.pressed.connect(func() -> void:
			if _suppress_node_click:
				_suppress_node_click = false
				return
			node_selected.emit(node_id))
		_world.add_child(btn)
		_node_buttons[nid] = btn


func _on_view_resized() -> void:
	_position_hud_controls()
	if map_data.is_empty() or size.x <= 10.0:
		return
	if not _has_framed_map:
		_rebuild_layout()
	else:
		_clamp_pan()
		_apply_transform()
		layout_settled.emit()


func _rebuild_layout() -> void:
	_position_hud_controls()
	if map_data.is_empty() or size.x <= 10.0:
		return
	var floors := int(map_data.get("floors", 11))
	_world_h = TOP_PAD + float(floors) * ROW_H + BOT_PAD
	_world.custom_minimum_size = Vector2(WORLD_W, _world_h)
	_world.size = Vector2(WORLD_W, _world_h)
	_node_centers.clear()

	var scroll_left := WORLD_SCROLL_X
	var scroll_w := WORLD_SCROLL_W
	var lane_margin := clampf(scroll_w * 0.16, 46.0, 84.0)
	var usable_w := maxf(180.0, scroll_w - lane_margin * 2.0)

	var nodes: Dictionary = map_data.get("nodes", {})
	for nid: String in _node_buttons.keys():
		var nd: Dictionary = nodes[nid]
		var btn: Button = _node_buttons[nid]
		var f := int(nd.floor)
		var lane := float(nd.lane)
		var hval: int = absi(hash(nid + str(act_index)))
		var is_boss := int(nd.type) == SpireMap.NodeType.BOSS
		var jx := 0.0 if is_boss else (float(hval % 25) - 12.0) * minf(1.0, usable_w / 300.0)
		var jy := 0.0 if is_boss else (float((hval / 29) % 15) - 7.0)
		var cx := scroll_left + lane_margin + (lane / 3.0) * usable_w + jx
		var cy := TOP_PAD + float(floors - 1 - f) * ROW_H + jy
		var bsz := Vector2(104, 62) if is_boss else Vector2(68, 52)
		cx = clampf(cx, scroll_left + bsz.x * 0.5 + 16.0, scroll_left + scroll_w - bsz.x * 0.5 - 16.0)
		btn.size = bsz
		btn.position = Vector2(cx - bsz.x * 0.5, cy - bsz.y * 0.5)
		_node_centers[nid] = Vector2(cx, cy)

	reset_view()


func _draw_ink_dashed_curve(a: Vector2, b: Vector2, col: Color, width: float, seed_id: int) -> void:
	var mid := (a + b) * 0.5
	var dir := b - a
	var dist := dir.length()
	if dist < 4.0:
		return
	var perp := Vector2(-dir.y, dir.x) / dist
	var bow := (1.0 if (seed_id % 2 == 0) else -1.0) * minf(16.0, dist * 0.14)
	var ctrl := mid + perp * bow
	var step_px := 13.0
	var count := maxi(4, int(floor(dist / step_px)))
	for i in range(count):
		var u0 := (float(i) + 0.18) / float(count)
		var u1 := minf(1.0, (float(i) + 0.70) / float(count))
		var p0 := (1.0 - u0) * (1.0 - u0) * a + 2.0 * (1.0 - u0) * u0 * ctrl + u0 * u0 * b
		var p1 := (1.0 - u1) * (1.0 - u1) * a + 2.0 * (1.0 - u1) * u1 * ctrl + u1 * u1 * b
		_world.draw_line(p0, p1, col, width, true)


func _draw_scroll_roller(y: float, scroll_x: float, scroll_w: float) -> void:
	var rod_l := scroll_x - 10.0
	var rod_r := scroll_x + scroll_w + 10.0
	var rod_r_rect := Rect2(rod_l, y - 7.0, maxf(20.0, rod_r - rod_l), 14.0)
	_world.draw_rect(Rect2(rod_r_rect.position + Vector2(0, 3), rod_r_rect.size), Color("#050403", 0.62), true)
	_world.draw_rect(rod_r_rect, Color("#3a2618"), true)
	_world.draw_rect(Rect2(rod_r_rect.position, Vector2(rod_r_rect.size.x, 4.0)), Color("#69482e", 0.72), true)
	_world.draw_rect(rod_r_rect, Color("#1a1009"), false, 1.5)
	for cap_x in [rod_l - 8.0, rod_r - 4.0]:
		var cap := Rect2(cap_x, y - 9.0, 12.0, 18.0)
		_world.draw_rect(cap, Color("#b8893c"), true)
		_world.draw_rect(Rect2(cap.position, Vector2(cap.size.x, 5.0)), Color("#f0cc7a", 0.65), true)
		_world.draw_rect(cap, Color("#2a1b0d"), false, 1.4)


func _draw_parchment_and_edges() -> void:
	var ch := _world_h
	var scroll_x := WORLD_SCROLL_X
	var scroll_w := WORLD_SCROLL_W

	# Unrolled StS2 Hand-Stained Parchment Scroll Sheet (in zoomable world coordinates!)
	var scroll_rect := Rect2(scroll_x, 18.0, scroll_w, maxf(100.0, ch - 36.0))
	_world.draw_rect(scroll_rect.grow(7.0), Color("#060402", 0.52), true)
	_world.draw_rect(scroll_rect.grow(3.0), Color("#090604", 0.68), true)
	var act_tint := Color(1.0, 0.98, 0.94) if act_index == 1 else (Color(0.92, 0.98, 0.93) if act_index == 2 else Color(0.98, 0.92, 0.90))
	_world.draw_texture_rect(Hades.TEX_PARCHMENT_MAP, scroll_rect, false, act_tint)
	_world.draw_rect(scroll_rect, Color("#4a331d", 0.90), false, 2.5)
	_world.draw_rect(scroll_rect.grow(-6.0), Color("#805d36", 0.50), false, 1.0)
	_draw_scroll_roller(scroll_rect.position.y, scroll_x, scroll_w)
	_draw_scroll_roller(scroll_rect.end.y, scroll_x, scroll_w)

	if map_data.is_empty():
		return

	var floors := int(map_data.get("floors", 11))
	for f in range(floors):
		var fy := TOP_PAD + float(floors - 1 - f) * ROW_H
		_world.draw_line(Vector2(scroll_x + 14.0, fy), Vector2(scroll_x + 24.0, fy), Color("#6b4e2f", 0.45), 1.0)
		_world.draw_string(Hades.HEADING_FONT, Vector2(scroll_x + 15.0, fy - 4.0), "%d" % (f + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#5c4024", 0.72))

	var nodes: Dictionary = map_data.get("nodes", {})
	var avail: Array = map_data.get("available_ids", [])
	var cur_id: String = str(map_data.get("current_node_id", ""))

	# Hand-inked dotted cartography trails connecting nodes upward
	for nid: String in nodes.keys():
		if not _node_centers.has(nid):
			continue
		var from_pt: Vector2 = _node_centers[nid]
		var nd: Dictionary = nodes[nid]
		for next_id: String in nd.next:
			if not _node_centers.has(next_id):
				continue
			var to_pt: Vector2 = _node_centers[next_id]
			var active_edge := (nid == cur_id and avail.has(next_id))
			var visited_edge := bool(nd.visited) and bool(nodes[next_id].visited)
			var col := INK_ACTIVE if active_edge else (INK_VISITED if visited_edge else INK_TRAIL)
			var width := 3.4 if active_edge else (2.8 if visited_edge else 2.2)
			_draw_ink_dashed_curve(from_pt, to_pt, col, width, absi(hash(nid + next_id)))

	# Boss Summit Seal & Visited Moss-Ink Stamps
	for nid: String in nodes.keys():
		if not _node_centers.has(nid):
			continue
		var nd: Dictionary = nodes[nid]
		var ctr: Vector2 = _node_centers[nid]
		var ntype := int(nd.type)
		if ntype == SpireMap.NodeType.BOSS:
			_world.draw_circle(ctr, 36.0, Color("#8f1e1a", 0.14))
			_world.draw_arc(ctr, 36.0, 0.0, TAU, 36, Color("#7d2219", 0.68), 2.2, true)
			_world.draw_arc(ctr, 40.0, 0.0, TAU, 36, Color("#966927", 0.48), 1.2, true)
		elif bool(nd.visited):
			_world.draw_arc(ctr, 22.0, 0.2, TAU - 0.15, 24, Color("#245946", 0.72), 2.2, true)
			_world.draw_texture_rect(ICON_CHECK, Rect2(ctr + Vector2(10, -22), Vector2(14, 14)), false, Color(0.95, 1.0, 0.95, 0.92))

	# Hand-drawn crimson-ink circling brush ring pulsing gently around selectable nodes!
	var pulse := 0.0 if reduced_motion else sin(_elapsed * 3.8)
	for nid: String in avail:
		if not _node_centers.has(nid) or not _node_buttons.has(nid):
			continue
		var btn: Button = _node_buttons[nid]
		var ctr: Vector2 = _node_centers[nid]
		var rad := maxf(btn.size.x, btn.size.y) * 0.44 + pulse * 2.2
		_world.draw_circle(ctr, rad, Color("#c68624", 0.13 + 0.05 * pulse))
		_world.draw_arc(ctr, rad, 0.0, TAU, 32, Color(INK_ACTIVE.r, INK_ACTIVE.g, INK_ACTIVE.b, 0.78 + 0.20 * pulse), 2.8, true)
		_world.draw_arc(ctr + Vector2(1.4, -1.0), rad + 2.4, 0.35, TAU - 0.25, 28, Color(WAX_GOLD.r, WAX_GOLD.g, WAX_GOLD.b, 0.56), 1.3, true)


func _draw_hud_legend() -> void:
	# Fixed screen-space Cartographer's Legend on Right Wing (stays sharp regardless of map zoom/pan!)
	var lw := _legend_width_for(size.x)
	if lw < 120.0:
		return
	var leg_w := lw - 18.0
	var leg_x := size.x - leg_w - 14.0
	var leg_y := 18.0
	var leg_h := 228.0
	var lr := Rect2(leg_x, leg_y, leg_w, leg_h)
	_hud_overlay.draw_rect(Rect2(lr.position + Vector2(0, 3), lr.size), Color("#050403", 0.58), true)
	_hud_overlay.draw_rect(lr, Color("#1c1612", 0.92), true)
	_hud_overlay.draw_rect(lr, Color("#8a6d43", 0.82), false, 1.5)
	_hud_overlay.draw_string(Hades.HEADING_FONT, lr.position + Vector2(12, 22), "图例", HORIZONTAL_ALIGNMENT_LEFT, leg_w - 24.0, 14, Hades.GOLD)
	_hud_overlay.draw_line(lr.position + Vector2(10, 29), Vector2(lr.end.x - 10, lr.position.y + 29), Color("#8a6d43", 0.55), 1.0)
	var ly := lr.position.y + 38.0
	for ntype in [
		SpireMap.NodeType.COMBAT, SpireMap.NodeType.ELITE, SpireMap.NodeType.SHRINE,
		SpireMap.NodeType.EVENT, SpireMap.NodeType.SHOP, SpireMap.NodeType.TREASURE, SpireMap.NodeType.BOSS
	]:
		var ico: Texture2D = _legend_icons.get(ntype, null)
		if ico != null:
			_hud_overlay.draw_texture_rect(ico, Rect2(leg_x + 12.0, ly, 18, 18), false)
		_hud_overlay.draw_string(Hades.BODY_FONT, Vector2(leg_x + 36.0, ly + 14.0), str(SpireMap.TYPE_NAMES.get(ntype, "")), HORIZONTAL_ALIGNMENT_LEFT, leg_w - 42.0, 12, Hades.INK_IVORY)
		ly += 25.0
