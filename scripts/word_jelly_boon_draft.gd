extends Control
## Exaggerated Roguelite 3-pick Boon Draft shown every 5 Challenge waves.
## Pauses stage & combo clocks via model's pending_boon_options until one boon is picked.

signal boon_selected(boon_id: String)

const Style = preload("res://scripts/ui_style.gd")
const UiClick = preload("res://scripts/ui_click.gd")

var _shade := ColorRect.new()
var _panel := Panel.new()
var _heading: Label
var _subtitle: Label
var _scroll := ScrollContainer.new()
var _cards_box := VBoxContainer.new()
var _options: Array[Dictionary] = []
var _buttons: Array[Button] = []


func _init() -> void:
	name = "ChallengeBoonDraft"
	z_index = 130
	mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.color = Color(Style.INK, 0.58)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.name = "BoonDraftPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	add_child(_panel)
	_heading = Style.display_heading("Choose a Power Boon!", 24)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.clip_text = true
	_panel.add_child(_heading)
	_subtitle = Style.label("Wave milestone! Pick 1 boost for this Challenge run.", 13)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.add_theme_color_override("font_color", Style.MUTED)
	_panel.add_child(_subtitle)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.follow_focus = true
	_panel.add_child(_scroll)
	_cards_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_cards_box)
	resized.connect(_layout)
	hide()


func present(options: Array) -> void:
	_options.clear()
	for opt: Variant in options:
		if opt is Dictionary:
			_options.append(opt.duplicate(true))
	_rebuild_cards()
	visible = not _options.is_empty()
	_layout()
	if not _buttons.is_empty():
		_buttons[0].grab_focus.call_deferred()


func dismiss() -> void:
	_options.clear()
	hide()


func _rebuild_cards() -> void:
	for child: Node in _cards_box.get_children():
		child.free()
	_buttons.clear()
	var s: float = Style.ui_scale(self)
	var compact: bool = size.x * s < 360.0 or size.y * s < 480.0
	_cards_box.add_theme_constant_override("separation", ceili((8.0 if compact else 10.0) / s))
	for opt: Dictionary in _options:
		var bid: String = str(opt.get("id", ""))
		var accent: Color = opt.get("accent", Style.GOOD)
		var btn := Button.new()
		btn.name = "BoonOption_" + bid
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.accessibility_name = "%s. %s" % [str(opt.get("name", "")), str(opt.get("desc", ""))]
		Style.action_button(btn, accent, false)
		btn.custom_minimum_size = Vector2(0, (78.0 if compact else 90.0) / s)
		UiClick.bind_button(btn)
		btn.pressed.connect(func() -> void: boon_selected.emit(bid))
		var margin := MarginContainer.new()
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for side: String in ["left", "right"]:
			margin.add_theme_constant_override("margin_" + side, ceili((10.0 if compact else 14.0) / s))
		for side: String in ["top", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, ceili((6.0 if compact else 8.0) / s))
		btn.add_child(margin)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", ceili((8.0 if compact else 10.0) / s))
		margin.add_child(row)
		var icon_path: String = str(opt.get("icon", ""))
		if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
			var icon := TextureRect.new()
			icon.texture = load(icon_path)
			icon.custom_minimum_size = Vector2.ONE * (36.0 if compact else 44.0) / s
			icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(icon)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col.add_theme_constant_override("separation", ceili(3.0 / s))
		row.add_child(col)
		var header_row := HBoxContainer.new()
		header_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header_row.add_theme_constant_override("separation", ceili(6.0 / s))
		var title := Style.label(str(opt.get("name", "")), ceili((14.5 if compact else 16.0) / s))
		title.add_theme_font_override("font", Style.HEADING_FONT)
		title.add_theme_color_override("font_color", accent)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.clip_text = true
		header_row.add_child(title)
		var tag := Style.label(str(opt.get("tag", "BOON")), ceili(11.0 / s))
		tag.add_theme_font_override("font", Style.HEADING_FONT)
		tag.add_theme_color_override("font_color", accent)
		var tag_pill := Style.box(accent.lightened(0.88), accent.lightened(0.55), ceili(7.0 / s), maxi(1, roundi(1.0 / s)))
		tag_pill.content_margin_left = 7.0 / s
		tag_pill.content_margin_right = 7.0 / s
		tag_pill.content_margin_top = 1.0 / s
		tag_pill.content_margin_bottom = 1.0 / s
		tag.add_theme_stylebox_override("normal", tag_pill)
		header_row.add_child(tag)
		var desc := Style.label(str(opt.get("desc", "")), ceili((11.5 if compact else 12.5) / s))
		desc.add_theme_color_override("font_color", Style.INK)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(header_row)
		col.add_child(desc)
		_cards_box.add_child(btn)
		_buttons.append(btn)


func _layout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var s: float = Style.ui_scale(self)
	var compact: bool = size.x * s < 360.0 or size.y * s < 480.0
	var pad: float = (12.0 if compact else 16.0) / s
	var w: float = minf(480.0 / s, maxf(240.0 / s, size.x - 24.0 / s))
	var h: float = minf(456.0 / s, maxf(240.0 / s, size.y - 24.0 / s))
	_panel.size = Vector2(w, h)
	_panel.position = (size - _panel.size) * 0.5
	_panel.add_theme_stylebox_override("panel", Style.parchment_panel(s, 14.0, 12.0))
	_heading.position = Vector2(pad, pad)
	_heading.size = Vector2(w - pad * 2.0, (28.0 if compact else 34.0) / s)
	_heading.add_theme_font_size_override("font_size", ceili((20.0 if compact else 24.0) / s))
	_subtitle.position = Vector2(pad, _heading.position.y + _heading.size.y + 2.0 / s)
	var sub_h: float = (34.0 if compact else 36.0) / s
	_subtitle.size = Vector2(w - pad * 2.0, sub_h)
	_subtitle.add_theme_font_size_override("font_size", ceili((11.5 if compact else 12.5) / s))
	var list_top: float = _subtitle.position.y + sub_h + (6.0 if compact else 8.0) / s
	var list_h: float = maxf(60.0 / s, h - list_top - pad)
	_scroll.position = Vector2(pad, list_top)
	_scroll.size = Vector2(w - pad * 2.0, list_h)
	_scroll.custom_minimum_size = Vector2.ZERO
	_cards_box.custom_minimum_size = Vector2.ZERO
	var vbar: VScrollBar = _scroll.get_v_scroll_bar()
	var grabber := Style.box(Color("#b2c0b5", 0.72), Color.TRANSPARENT, maxi(2, ceili(4.0 / s)), 0)
	var grabber_hi := Style.box(Color("#84a392", 0.92), Color.TRANSPARENT, maxi(2, ceili(4.0 / s)), 0)
	var track := Style.box(Color("#e8e2d2", 0.36), Color.TRANSPARENT, maxi(2, ceili(4.0 / s)), 0)
	vbar.add_theme_stylebox_override("grabber", grabber)
	vbar.add_theme_stylebox_override("grabber_highlight", grabber_hi)
	vbar.add_theme_stylebox_override("grabber_pressed", grabber_hi)
	vbar.add_theme_stylebox_override("scroll", track)
	vbar.custom_minimum_size.x = 6.0 / s
	if not _buttons.is_empty():
		var sep: float = (8.0 if compact else 10.0) / s
		var card_w: float = maxf(180.0 / s, _scroll.size.x - 4.0 / s)
		var min_card_h: float = (92.0 if card_w * s < 290.0 else 82.0 if compact else 92.0) / s
		var fit_h: float = (list_h - sep * float(_buttons.size() - 1)) / float(_buttons.size())
		var target_h: float = maxf(min_card_h, minf(fit_h, 114.0 / s))
		for btn: Button in _buttons:
			btn.custom_minimum_size = Vector2(0, target_h)


func navigation_controls() -> Array[Control]:
	var result: Array[Control] = []
	for btn: Button in _buttons:
		if is_instance_valid(btn) and btn.visible and not btn.disabled:
			result.append(btn)
	return result


func snapshot() -> Dictionary:
	return {"visible": is_visible_in_tree(), "options": _options.duplicate(true)}
