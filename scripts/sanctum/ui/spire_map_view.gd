extends Control
## Interactive Slay-the-Spire-2 style Branching Act Map View.
## Draws connected DAG paths climbing upwards from Floor 1 to the Act Boss, with clickable Hades II rune medallions.

signal node_selected(node_id: String)
signal layout_settled

const SpireMap = preload("res://scripts/sanctum/core/spire_map.gd")
const Catalog = preload("res://scripts/sanctum/core/sanctum_catalog.gd")
const Hades = preload("res://scripts/sanctum/ui/hades_theme.gd")

var map_data: Dictionary = {}
var act_index: int = 1
var _scroll: ScrollContainer
var _canvas: Control
var _node_buttons: Dictionary = {} # node_id -> Button
var _node_centers: Dictionary = {} # node_id -> Vector2


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_canvas = Control.new()
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.draw.connect(_draw_edges)
	_scroll.add_child(_canvas)
	resized.connect(_rebuild_layout)


func set_map(data: Dictionary, act_idx: int) -> void:
	map_data = data
	act_index = act_idx
	_rebuild_nodes()
	_rebuild_layout.call_deferred()


func _rebuild_nodes() -> void:
	for child in _canvas.get_children():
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
		btn.add_theme_constant_override("icon_max_width", 26 if ntype == SpireMap.NodeType.BOSS else 20)
		btn.focus_mode = Control.FOCUS_ALL
		var is_avail := avail.has(nid)
		var is_visited := bool(nd.visited)
		var is_current := nid == cur_id
		btn.disabled = not is_avail
		var accent := Hades.GOLD if ntype == SpireMap.NodeType.BOSS else (
			Hades.CRIMSON if ntype == SpireMap.NodeType.ELITE else (
			Hades.JADE if ntype == SpireMap.NodeType.SHRINE else (
			Hades.VIOLET if ntype == SpireMap.NodeType.EVENT else (
			Hades.GOLD if ntype in [SpireMap.NodeType.TREASURE, SpireMap.NodeType.SHOP] else Hades.AZURE))))
		Hades.style_button(btn, accent, is_avail or is_current)
		if is_visited and not is_current:
			btn.modulate = Color(0.62, 0.58, 0.72, 0.85)
		elif not is_avail and not is_visited:
			btn.modulate = Color(0.75, 0.72, 0.84, 0.88)
		btn.add_theme_font_size_override("font_size", 13 if ntype != SpireMap.NodeType.BOSS else 15)
		btn.pressed.connect(func() -> void: node_selected.emit(nid))
		_canvas.add_child(btn)
		_node_buttons[nid] = btn


func _rebuild_layout() -> void:
	if map_data.is_empty() or size.x <= 10.0:
		return
	var floors := int(map_data.get("floors", 11))
	var w := maxf(300.0, size.x)
	var row_h := 92.0
	var top_pad := 58.0
	var bot_pad := 68.0
	var total_h := top_pad + float(floors) * row_h + bot_pad
	_canvas.custom_minimum_size = Vector2(w, total_h)
	_canvas.size = Vector2(w, total_h)
	_node_centers.clear()

	var lane_margin := clampf(w * 0.14, 48.0, 140.0)
	var usable_w := maxf(180.0, w - lane_margin * 2.0)
	var nodes: Dictionary = map_data.get("nodes", {})
	var avail: Array = map_data.get("available_ids", [])
	var scroll_target_y := total_h

	for nid: String in _node_buttons.keys():
		var nd: Dictionary = nodes[nid]
		var btn: Button = _node_buttons[nid]
		var f := int(nd.floor)
		var lane := float(nd.lane)
		var cx := lane_margin + (lane / 3.0) * usable_w
		var cy := top_pad + float(floors - 1 - f) * row_h
		var is_boss := int(nd.type) == SpireMap.NodeType.BOSS
		var bsz := Vector2(118, 62) if is_boss else Vector2(80, 56)
		btn.size = bsz
		btn.position = Vector2(cx - bsz.x * 0.5, cy - bsz.y * 0.5)
		_node_centers[nid] = Vector2(cx, cy)
		if avail.has(nid):
			scroll_target_y = minf(scroll_target_y, cy)

	_canvas.queue_redraw()
	_scroll_to_available.call_deferred(scroll_target_y)


func _scroll_to_available(target_y: float) -> void:
	await get_tree().process_frame
	var vbar := _scroll.get_v_scroll_bar()
	var max_scroll := maxi(0, int(vbar.max_value - vbar.page))
	_scroll.scroll_vertical = clampi(int(target_y - size.y * 0.65), 0, max_scroll)
	await get_tree().process_frame
	layout_settled.emit()


func _draw_edges() -> void:
	if map_data.is_empty():
		return
	var nodes: Dictionary = map_data.get("nodes", {})
	var avail: Array = map_data.get("available_ids", [])
	var cur_id: String = str(map_data.get("current_node_id", ""))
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
			var col := Hades.GOLD if active_edge else (Hades.JADE if visited_edge else Color("#4a4068", 0.72))
			var width := 4.0 if active_edge else (3.0 if visited_edge else 2.2)
			_canvas.draw_line(from_pt, to_pt, col, width, true)
