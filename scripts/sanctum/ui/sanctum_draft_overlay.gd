extends Control
## Slay-the-Spire-2 inspired Level-Up Boon Card Draft Overlay (Sanctum of Runes original dark-fantasy craft).
## - Zero heavy outer popup box: dark atmospheric scrim lets the dungeon stay subtly visible behind floating cards!
## - Top arched antique-vellum scroll ribbon ("升至 LvX · 抉择神赐") with notched swallowtail ends.
## - 3 directly clickable tall Tarot/Relic Cards (no nested "契约" button inside cards):
##     * Layered sculpted brass/terracotta/amethyst/viridian border frame (golden aura burst when Synergy is owned!)
##     * Corner level/rank seal medallion ("新" or "Lv2..5")
##     * Top curved title plaque + rich dark emblem art bay (gem/icon + radial elemental glow + starburst)
##     * Chevron divider + concise category tag ("神技" / "圣物" / "赐福")
##     * Centered scannable description + golden synergy tag
## - Rich tactile hover motion (respecting `reduced_motion`):
##     * Spring-damped scale-up (1.0 -> 1.095), upward elevation (-12px), subtle cursor-tracking tilt,
##       warm golden aura halo, diagonal metallic sheen sweep, and sibling cards gently receding (0.97×)!
##     * Hovering a card also pops a crisp dark-slate floating Synergy/Evolution detail card neatly beside it!
## - Clean hexagonal-beveled bottom action bar: Reroll ("重随 (N)") + optional subtle Banish ("禁用") chip below each card.

signal choice_picked(choice: Dictionary)
signal choice_banished(choice_id: String)
signal reroll_requested
signal card_hovered(index: int)

const Catalog = preload("res://scripts/sanctum/core/sanctum_catalog.gd")
const Hades = preload("res://scripts/sanctum/ui/hades_theme.gd")

const ICON_SWORD := preload("res://assets/sanctum/art/icons/icon_sword.webp")
const ICON_SHIELD := preload("res://assets/sanctum/art/icons/icon_shield.webp")
const ICON_HEART := preload("res://assets/sanctum/art/icons/icon_heart.webp")
const ICON_DICE := preload("res://assets/sanctum/art/icons/icon_dice.webp")
const ICON_STAR := preload("res://assets/sanctum/art/icons/icon_star.webp")
const VFX_GLOW := preload("res://assets/sanctum/art/vfx/vfx_glow.webp")
const VFX_STAR := preload("res://assets/sanctum/art/vfx/vfx_star.webp")
const VFX_BURST := preload("res://assets/sanctum/art/vfx/vfx_burst.webp")

var reduced_motion: bool = false
var _level: int = 2
var _choices: Array[Dictionary] = []
var _gem_icons: Array[Texture2D] = []
var _rerolls_left: int = 0
var _banishes_left: int = 0

var _banner_ctrl: Control
var _cards_row: Control
var _footer_row: HBoxContainer
var _card_nodes: Array[Control] = []
var _banish_btns: Array[Button] = []
var _card_base_pos: Array[Vector2] = []
var _card_base_size: Vector2 = Vector2(150.0, 212.0)
var _card_hover_t: Array[float] = [] # 0.0 .. 1.0 smooth spring state
var _card_scale_cur: Array[float] = [] # spring-damped scale with subtle overshoot!
var _card_scale_vel: Array[float] = [] # spring velocity
var _card_sheen_t: Array[float] = [] # 0.0 .. 1.0 diagonal gloss sweep on hover enter
var _card_tilt: Array[float] = []    # fan-out rotation (left tilts left, right tilts right!)
var _card_appear_t: Array[float] = [] # staggered entrance 0..1
var _hovered_idx: int = -1
var _elapsed: float = 0.0

var _syn_panel: PanelContainer
var _syn_title_lbl: Label
var _syn_body_lbl: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for g: Dictionary in Catalog.GEMS:
		_gem_icons.append(load(str(g.texture)))

	# Atmospheric translucent dark vignette (dungeon & board stay subtly visible like StS2!)
	var scrim := ColorRect.new()
	scrim.color = Color("#080605", 0.78)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)

	# Top arched parchment scroll banner (custom drawn!)
	_banner_ctrl = Control.new()
	_banner_ctrl.name = "DraftScrollBanner"
	_banner_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_ctrl.draw.connect(_draw_scroll_banner)
	add_child(_banner_ctrl)

	# Free-positioned floating card stage (so hovered card can scale, lift, and rise to front Z without reflow jitter!)
	_cards_row = Control.new()
	_cards_row.name = "DraftCardsStage"
	_cards_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cards_row)

	# Bottom hexagonal-bevel action footer (Reroll)
	_footer_row = HBoxContainer.new()
	_footer_row.name = "DraftFooter"
	_footer_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_footer_row.add_theme_constant_override("separation", 14)
	add_child(_footer_row)

	# Floating StS2 dark-slate Synergy / Evolution Callout Card (appears neatly beside hovered card!)
	_syn_panel = PanelContainer.new()
	_syn_panel.name = "DraftSynergyCallout"
	_syn_panel.z_index = 40
	_syn_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sbox := StyleBoxFlat.new()
	sbox.bg_color = Color("#1e2832", 0.96)
	sbox.border_color = Color("#6f8da6", 0.88)
	sbox.set_border_width_all(2)
	sbox.set_corner_radius_all(5)
	sbox.shadow_color = Color("#040608", 0.72)
	sbox.shadow_size = 10
	sbox.shadow_offset = Vector2(0, 4)
	sbox.content_margin_left = 12
	sbox.content_margin_right = 12
	sbox.content_margin_top = 8
	sbox.content_margin_bottom = 8
	_syn_panel.add_theme_stylebox_override("panel", sbox)
	_syn_panel.hide()
	add_child(_syn_panel)

	var sv := VBoxContainer.new()
	sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sv.add_theme_constant_override("separation", 3)
	_syn_panel.add_child(sv)
	_syn_title_lbl = Hades.make_label("", 12, Hades.GOLD, true)
	_syn_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(_syn_title_lbl)
	_syn_body_lbl = Hades.make_label("", 11, Color("#e4eef5"))
	_syn_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(_syn_body_lbl)

	resized.connect(_layout_all)


func open_draft(lv: int, choices: Array[Dictionary], rerolls: int, banishes: int) -> void:
	_level = lv
	_choices = choices.duplicate()
	_rerolls_left = rerolls
	_banishes_left = banishes
	_hovered_idx = -1
	_elapsed = 0.0
	_syn_panel.hide()
	_rebuild_cards()
	_rebuild_footer()
	show()
	_layout_all()
	_banner_ctrl.queue_redraw()
	if not _card_nodes.is_empty():
		var focus_idx := 1 if _card_nodes.size() >= 3 else 0
		_card_nodes[focus_idx].grab_focus.call_deferred()


func close_draft() -> void:
	_hovered_idx = -1
	_syn_panel.hide()
	hide()


func get_card_global_rects() -> Array:
	var out: Array = []
	for c: Control in _card_nodes:
		if is_instance_valid(c):
			var xf := c.get_global_transform_with_canvas()
			var tl: Vector2 = xf * Vector2.ZERO
			var br: Vector2 = xf * c.size
			out.append([tl.x, tl.y, br.x - tl.x, br.y - tl.y])
	return out


func _icon_for(ch: Dictionary) -> Texture2D:
	var kind_str := str(ch.get("kind", ""))
	if kind_str == "weapon":
		var w := Catalog.weapon_by_id(str(ch.get("id", "")))
		var tg := int(w.get("trigger_gem", -1))
		if tg >= 0 and tg < _gem_icons.size():
			return _gem_icons[tg]
		return ICON_SWORD
	if kind_str == "passive":
		return ICON_SHIELD
	return ICON_HEART


func _kind_label(ch: Dictionary) -> String:
	var k := str(ch.get("kind", ""))
	if k == "weapon":
		return "神技"
	if k == "passive":
		return "圣物"
	return "赐福"


func _is_synergy_ready(ch: Dictionary) -> bool:
	return str(ch.get("synergy_hint", "")).contains("已拥有")


func _rebuild_cards() -> void:
	for c in _cards_row.get_children():
		c.queue_free()
	_card_nodes.clear()
	_banish_btns.clear()
	_card_base_pos.clear()
	_card_hover_t.clear()
	_card_scale_cur.clear()
	_card_scale_vel.clear()
	_card_sheen_t.clear()
	_card_tilt.clear()
	_card_appear_t.clear()

	for i in range(_choices.size()):
		var idx: int = i
		var ch: Dictionary = _choices[i]
		var card := Control.new()
		card.name = "DraftChoice_%d" % i
		card.focus_mode = Control.FOCUS_ALL
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.set_meta("choice_idx", i)
		card.draw.connect(func() -> void: _draw_single_card(card, idx))
		card.mouse_entered.connect(func() -> void: _set_hovered(idx))
		card.mouse_exited.connect(func() -> void:
			if _hovered_idx == idx:
				_set_hovered(-1))
		card.focus_entered.connect(func() -> void: _set_hovered(idx))
		card.focus_exited.connect(func() -> void:
			if _hovered_idx == idx:
				_set_hovered(-1))
		card.gui_input.connect(func(ev: InputEvent) -> void: _on_card_gui_input(ev, idx))

		_cards_row.add_child(card)
		_card_nodes.append(card)
		_card_base_pos.append(Vector2.ZERO)
		_card_hover_t.append(0.0)
		_card_scale_cur.append(1.0)
		_card_scale_vel.append(0.0)
		_card_sheen_t.append(1.0)
		_card_tilt.append(0.0)
		_card_appear_t.append(1.0 if reduced_motion else (-float(i) * 0.22))

		# Subtle Banish chip sits as sibling in _cards_row so card hover zoom never inflates the chip!
		if _banishes_left > 0 and str(ch.get("kind", "")) != "heal_gold":
			var ban := Button.new()
			ban.name = "DraftBanish_%d" % i
			ban.text = "禁用"
			ban.z_index = 2
			ban.custom_minimum_size = Vector2(48, 22)
			Hades.style_button(ban, Color("#73423b"), false, true)
			ban.add_theme_font_size_override("font_size", 10)
			ban.pressed.connect(func() -> void: choice_banished.emit(str(ch.id)))
			_cards_row.add_child(ban)
			_banish_btns.append(ban)
		else:
			_banish_btns.append(null)


func _rebuild_footer() -> void:
	for c in _footer_row.get_children():
		c.queue_free()
	if _rerolls_left > 0:
		var reroll := Button.new()
		reroll.name = "DraftRerollBtn"
		reroll.text = "重随 (%d)" % _rerolls_left
		reroll.icon = ICON_DICE
		reroll.expand_icon = true
		reroll.add_theme_constant_override("icon_max_width", 14)
		reroll.custom_minimum_size = Vector2(126, 36)
		_style_bevel_pill_btn(reroll, Color("#2b5669"), Color("#7eb5cc"))
		reroll.pressed.connect(func() -> void: reroll_requested.emit())
		_footer_row.add_child(reroll)


func _style_bevel_pill_btn(btn: Button, bg: Color, rim: Color) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", Hades.HEADING_FONT)
	btn.add_theme_font_size_override("font_size", 13)
	for st_i in range(3):
		var col := bg if st_i == 0 else (bg.lightened(0.14) if st_i == 1 else bg.darkened(0.16))
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.border_color = rim if st_i != 1 else rim.lightened(0.22)
		sb.set_border_width_all(2)
		sb.border_width_bottom = 3
		sb.set_corner_radius_all(7)
		sb.shadow_color = Color("#050709", 0.62)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 3)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		btn.add_theme_stylebox_override(["normal", "hover", "pressed"][st_i], sb)
	btn.add_theme_stylebox_override("focus", Hades.focus_box(Hades.GOLD, 7))
	for ckey in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		btn.add_theme_color_override(ckey, Color("#f7f4e8"))
	btn.add_theme_color_override("font_shadow_color", Color("#080c10", 0.85))
	btn.add_theme_constant_override("shadow_offset_y", 1)


func _set_hovered(idx: int) -> void:
	if _hovered_idx == idx:
		return
	_hovered_idx = idx
	if idx >= 0 and idx < _card_sheen_t.size():
		_card_sheen_t[idx] = 0.0
		card_hovered.emit(idx)
		_show_synergy_callout(idx)
	else:
		_syn_panel.hide()
	for i in range(_card_nodes.size()):
		_card_nodes[i].z_index = 20 if i == _hovered_idx else (5 + i)
		_card_nodes[i].queue_redraw()


func _show_synergy_callout(idx: int) -> void:
	if idx < 0 or idx >= _choices.size():
		_syn_panel.hide()
		return
	var ch: Dictionary = _choices[idx]
	var syn := str(ch.get("synergy_hint", ""))
	if syn.is_empty():
		_syn_panel.hide()
		return
	var is_ready := _is_synergy_ready(ch)
	var title_txt := "★ 超武进化就绪" if is_ready else "超武进化羁绊"
	var body_txt := syn
	var kind_str := str(ch.get("kind", ""))
	if kind_str == "weapon":
		var w := Catalog.weapon_by_id(str(ch.get("id", "")))
		if not w.is_empty():
			body_txt = "%s\n满级进化：「%s」" % [syn, str(w.evo_name)]
	elif kind_str == "passive":
		var p := Catalog.passive_by_id(str(ch.get("id", "")))
		if not p.is_empty():
			var pw := Catalog.weapon_by_id(str(p.pairs_with))
			if not pw.is_empty():
				body_txt = "%s\n满级进化：「%s」" % [syn, str(pw.evo_name)]

	var pw_box := minf(size.x - 24.0, 186.0)
	var inner_w := maxf(112.0, pw_box - 22.0)
	_syn_title_lbl.custom_minimum_size = Vector2(inner_w, 0.0)
	_syn_title_lbl.size = Vector2(inner_w, 0.0)
	_syn_title_lbl.text = title_txt
	_syn_body_lbl.custom_minimum_size = Vector2(inner_w, 0.0)
	_syn_body_lbl.size = Vector2(inner_w, 0.0)
	_syn_body_lbl.text = body_txt
	_syn_panel.custom_minimum_size = Vector2(pw_box, 0.0)
	_syn_panel.size = Vector2(pw_box, 0.0)
	_syn_panel.show()
	_position_synergy_callout.call_deferred(idx, pw_box)


func _position_synergy_callout(idx: int, pw_box: float) -> void:
	if not _syn_panel.visible or idx < 0 or idx >= _card_base_pos.size():
		return
	var min_h := clampf(_syn_panel.get_combined_minimum_size().y, 56.0, 140.0)
	_syn_panel.size = Vector2(pw_box, min_h)
	var c_pos := _card_base_pos[idx]
	# Synergy callout sits cleanly outside the hovered card's outer side so sibling cards stay unobstructed!
	# Left card (idx=0) -> outer-left if room; Right card (idx=n-1) -> outer-right if room; Center -> right side.
	var zoom_pad := _card_base_size.x * 0.14
	var rx := c_pos.x + _card_base_size.x + zoom_pad + 12.0
	var left_rx := c_pos.x - zoom_pad - pw_box - 12.0
	if idx == 0 and left_rx >= 4.0:
		rx = left_rx
	elif rx + pw_box > size.x - 10.0:
		rx = maxf(6.0, left_rx)
	var ry := clampf(c_pos.y - 8.0, 12.0, size.y - min_h - 12.0)
	_syn_panel.position = Vector2(rx, ry)


func _on_card_gui_input(ev: InputEvent, idx: int) -> void:
	if idx < 0 or idx >= _choices.size():
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
		choice_picked.emit(_choices[idx])
		accept_event()
	elif ev.is_action_pressed("ui_accept"):
		choice_picked.emit(_choices[idx])
		accept_event()


func _layout_all() -> void:
	if size.x <= 10.0 or size.y <= 10.0:
		return
	var n := _card_nodes.size()
	var is_wide := size.x >= 580.0

	# StS2-calibrated vertical rhythm (matched to reference screenshot proportions):
	# Banner (~21% H) -> Cards (~32-34% H height, ~22-24% H width) -> tight Banish/Reroll band -> generous bottom air (~12% H)!
	var ban_w := clampf(size.x * 0.44, 276.0, 386.0)
	var ban_h := 50.0
	var ban_y := clampf(size.y * 0.165, 22.0, 136.0)
	_banner_ctrl.position = Vector2((size.x - ban_w) * 0.5, ban_y)
	_banner_ctrl.size = Vector2(ban_w, ban_h)
	_banner_ctrl.queue_redraw()

	_cards_row.position = Vector2.ZERO
	_cards_row.size = size

	var btn_h := 36.0
	var bottom_air := clampf(size.y * 0.115, 36.0, 96.0)
	var has_banish := _banishes_left > 0
	var banish_band := 30.0 if has_banish else 0.0

	if is_wide and n > 0:
		# StS2 card sizing: compact refined Tarot cards (~33% viewport height, 1.42 aspect), leaving rich stage breathing room!
		var gap := clampf(size.y * 0.078, 32.0, 62.0)
		var avail_h_for_card := maxf(160.0, size.y - (ban_y + ban_h + 24.0) - bottom_air - btn_h - banish_band - 34.0)
		var ch := clampf(minf(size.y * 0.335, avail_h_for_card), 184.0, 224.0)
		var cw := clampf(ch / 1.42, 130.0, 158.0)
		var max_cw := (minf(size.x - 72.0, 620.0) - gap * float(n - 1)) / float(n)
		if cw > max_cw:
			cw = clampf(max_cw, 122.0, 158.0)
			ch = clampf(cw * 1.42, 174.0, 224.0)
		_card_base_size = Vector2(cw, ch)
		var total_w := cw * float(n) + gap * float(n - 1)
		var start_x := (size.x - total_w) * 0.5
		var cards_to_btn_gap := clampf(size.y * 0.078, 38.0, 56.0) if not has_banish else clampf(size.y * 0.088, 46.0, 64.0)
		# Center the [Cards + Footer Button] group harmoniously beneath the banner while preserving generous bottom air!
		var group_h := ch + (cards_to_btn_gap + btn_h if _rerolls_left > 0 else banish_band)
		var free_top := ban_y + ban_h + 18.0
		var free_bot := size.y - bottom_air
		var base_y := free_top + maxf(0.0, (free_bot - free_top - group_h) * 0.44)
		for i in range(n):
			var bp := Vector2(start_x + float(i) * (cw + gap), base_y)
			_card_base_pos[i] = bp
			var c := _card_nodes[i]
			c.size = _card_base_size
			c.pivot_offset = _card_base_size * 0.5
			c.position = bp
			if i < _banish_btns.size() and is_instance_valid(_banish_btns[i]):
				var ban: Button = _banish_btns[i]
				ban.size = ban.custom_minimum_size
				ban.position = Vector2(bp.x + (cw - ban.size.x) * 0.5, bp.y + ch + 14.0)
		# Position Reroll button snugly beneath the cards (well above bottom edge!)
		var footer_y := minf(size.y - bottom_air - btn_h, base_y + ch + cards_to_btn_gap)
		_footer_row.position = Vector2(0.0, footer_y)
		_footer_row.size = Vector2(size.x, btn_h)
	elif n > 0:
		# Compact vertical stack for narrow portrait phones
		var footer_h := (btn_h + bottom_air * 0.65) if _rerolls_left > 0 else 28.0
		var stage_top := ban_y + ban_h + 18.0
		var stage_bot := size.y - footer_h - 14.0
		var stage_h := maxf(210.0, stage_bot - stage_top)
		var cw := minf(size.x - 48.0, 310.0)
		var gap_v := 12.0
		var ch := clampf((stage_h - gap_v * float(n - 1)) / float(n), 108.0, 136.0)
		_card_base_size = Vector2(cw, ch)
		var start_y := stage_top + (stage_h - (ch * float(n) + gap_v * float(n - 1))) * 0.5
		for i in range(n):
			var bp := Vector2((size.x - cw) * 0.5, start_y + float(i) * (ch + gap_v))
			_card_base_pos[i] = bp
			var c := _card_nodes[i]
			c.size = _card_base_size
			c.pivot_offset = _card_base_size * 0.5
			c.position = bp
			if i < _banish_btns.size() and is_instance_valid(_banish_btns[i]):
				var ban: Button = _banish_btns[i]
				ban.size = ban.custom_minimum_size
				ban.position = Vector2(bp.x + cw - ban.size.x - 8.0, bp.y + ch - ban.size.y - 6.0)
		_footer_row.position = Vector2(0.0, size.y - footer_h)
		_footer_row.size = Vector2(size.x, btn_h)


func _process(delta: float) -> void:
	if not visible:
		return
	var dt := minf(delta, 0.06)
	_elapsed += dt
	var any_anim := false
	for i in range(_card_nodes.size()):
		var c := _card_nodes[i]
		if not is_instance_valid(c):
			continue
		# Keep pivot strictly centered so zoom-in scales cleanly outward from the card center!
		c.pivot_offset = _card_base_size * 0.5

		# 1. Staggered card deal-in animation
		if _card_appear_t[i] < 1.0:
			_card_appear_t[i] = minf(1.0, _card_appear_t[i] + dt * 4.4)
			any_anim = true
		var app := clampf(_card_appear_t[i], 0.0, 1.0)
		var app_ease := 1.0 - pow(1.0 - app, 3.0)

		# 2. Smooth hover state (0 -> 1)
		var target_h := 1.0 if i == _hovered_idx else 0.0
		if reduced_motion:
			_card_hover_t[i] = target_h
		else:
			var speed := 16.0 if target_h > _card_hover_t[i] else 12.0
			_card_hover_t[i] = lerpf(_card_hover_t[i], target_h, clampf(dt * speed, 0.0, 1.0))
			if absf(_card_hover_t[i] - target_h) > 0.004:
				any_anim = true
			else:
				_card_hover_t[i] = target_h

		# 3. Unmistakable StS2-style Hover Scale Zoom (1.24x with tactile spring overshoot;
		#    siblings gently recede to 0.94x and part slightly to frame the zoomed card!)
		var other_hovered := (_hovered_idx >= 0 and _hovered_idx != i)
		var target_sc: float = (1.16 if i == _hovered_idx else 1.0) if reduced_motion else (
			1.24 if i == _hovered_idx else (0.94 if other_hovered else 1.0)
		)
		if reduced_motion:
			_card_scale_cur[i] = target_sc
			_card_scale_vel[i] = 0.0
		else:
			# Snappy underdamped spring (omega ~ 18, zeta ~ 0.72 -> crisp ~4% pop overshoot & settle!)
			var acc := 320.0 * (target_sc - _card_scale_cur[i]) - 25.0 * _card_scale_vel[i]
			_card_scale_vel[i] += acc * dt
			_card_scale_cur[i] += _card_scale_vel[i] * dt
			if absf(_card_scale_cur[i] - target_sc) < 0.0015 and absf(_card_scale_vel[i]) < 0.015:
				_card_scale_cur[i] = target_sc
				_card_scale_vel[i] = 0.0
			else:
				any_anim = true

		# 4. Diagonal gloss sheen sweep on hover entry
		if _card_sheen_t[i] < 1.0:
			_card_sheen_t[i] = minf(1.0, _card_sheen_t[i] + dt * 2.3)
			any_anim = true

		# 5. Fan-out card rotation on hover (imagine holding a hand fan!):
		#    Left cards rotate counter-clockwise (negative rad -> lean left),
		#    Right cards rotate clockwise (positive rad -> lean right), Center stays upright!
		var n_cards := _card_nodes.size()
		var target_rot := 0.0
		if not reduced_motion and size.x >= 580.0 and _hovered_idx >= 0 and n_cards > 1:
			var center_idx := float(n_cards - 1) * 0.5
			if i == _hovered_idx:
				# Hovered outer card fans gently outward along its hand side (left -> -, right -> +, center -> 0)
				target_rot = signf(float(i) - center_idx) * 0.042
			else:
				# Sibling cards fan outward AWAY from the hovered card (cards to its left lean left, cards to its right lean right!)
				var dir_from_hover := -1.0 if i < _hovered_idx else 1.0
				target_rot = dir_from_hover * 0.055 * _card_hover_t[_hovered_idx]
		if reduced_motion:
			_card_tilt[i] = 0.0
		else:
			_card_tilt[i] = lerpf(_card_tilt[i], target_rot, clampf(dt * 14.0, 0.0, 1.0))
			if absf(_card_tilt[i] - target_rot) > 0.001:
				any_anim = true
			else:
				_card_tilt[i] = target_rot

		var ht := _card_hover_t[i]
		var sc := _card_scale_cur[i] * lerpf(0.86, 1.0, app_ease)
		var lift_y := (0.0 if reduced_motion else (-12.0 * ht)) + (1.0 - app_ease) * 24.0
		var push_x := 0.0
		if not reduced_motion and other_hovered and size.x >= 580.0:
			push_x = (-10.0 if i < _hovered_idx else 10.0) * _card_hover_t[_hovered_idx]
		c.scale = Vector2(sc, sc)
		c.rotation = 0.0 if reduced_motion else _card_tilt[i]
		c.position = _card_base_pos[i] + Vector2(push_x, lift_y)
		c.modulate.a = clampf(app_ease, 0.0, 1.0)
		if ht > 0.01 or _is_synergy_ready(_choices[i]) or _card_sheen_t[i] < 1.0 or absf(_card_scale_cur[i] - 1.0) > 0.005 or absf(_card_tilt[i]) > 0.002:
			c.queue_redraw()
	if any_anim:
		_banner_ctrl.queue_redraw()


func _draw_scroll_banner() -> void:
	## Hand-painted curved aged-parchment scroll ribbon across the top (StS2 reward header mood!)
	var w := _banner_ctrl.size.x
	var h := _banner_ctrl.size.y
	if w < 60.0:
		return
	var cx := w * 0.5

	# Left & Right notched swallowtail ribbon tails (built strictly from convex draw_primitive triangles!)
	var tail_c := Color("#8f7854", 0.96)
	var tail_cols := PackedColorArray([tail_c, tail_c, tail_c])
	var tail_rim := Color("#2a1d12", 0.92)
	for side: float in [-1.0, 1.0]:
		var x_in: float = cx + side * (w * 0.34)
		var x_out: float = cx + side * (w * 0.49)
		var x_notch: float = cx + side * (w * 0.455)
		var p_tl := Vector2(x_in, 16.0)
		var p_tr := Vector2(x_out, 19.0)
		var p_mid := Vector2(x_notch, 33.0)
		var p_br := Vector2(x_out, 47.0)
		var p_bl := Vector2(x_in, 44.0)
		_banner_ctrl.draw_primitive(PackedVector2Array([p_tl, p_tr, p_mid]), tail_cols, PackedVector2Array())
		_banner_ctrl.draw_primitive(PackedVector2Array([p_tl, p_mid, p_bl]), tail_cols, PackedVector2Array())
		_banner_ctrl.draw_primitive(PackedVector2Array([p_bl, p_mid, p_br]), tail_cols, PackedVector2Array())
		_banner_ctrl.draw_polyline(PackedVector2Array([p_tl, p_tr, p_mid, p_br, p_bl]), tail_rim, 1.8, true)

	# Main gently arched vellum scroll body (12 convex quad slices -> smooth gentle arch!)
	var segs := 12
	var half_w := w * 0.38
	var top_pts := PackedVector2Array()
	var bot_pts := PackedVector2Array()
	for s in range(segs + 1):
		var u := float(s) / float(segs)
		var nx := (u - 0.5) * 2.0
		var arch := (1.0 - nx * nx) * 7.5
		var px := cx + nx * half_w
		top_pts.append(Vector2(px, 11.0 - arch))
		bot_pts.append(Vector2(px, 46.0 - arch))

	# Drop shadow beneath ribbon
	var sh_c := Color("#050403", 0.56)
	var sh_cols := PackedColorArray([sh_c, sh_c, sh_c])
	for s in range(segs):
		var o := Vector2(0.0, 4.0)
		_banner_ctrl.draw_primitive(PackedVector2Array([top_pts[s] + o, top_pts[s + 1] + o, bot_pts[s + 1] + o]), sh_cols, PackedVector2Array())
		_banner_ctrl.draw_primitive(PackedVector2Array([top_pts[s] + o, bot_pts[s + 1] + o, bot_pts[s] + o]), sh_cols, PackedVector2Array())

	# Warm parchment gradient body
	var col_top := Color("#c9b086", 0.98)
	var col_bot := Color("#a88d62", 0.98)
	for s in range(segs):
		_banner_ctrl.draw_primitive(PackedVector2Array([top_pts[s], top_pts[s + 1], bot_pts[s + 1]]), PackedColorArray([col_top, col_top, col_bot]), PackedVector2Array())
		_banner_ctrl.draw_primitive(PackedVector2Array([top_pts[s], bot_pts[s + 1], bot_pts[s]]), PackedColorArray([col_top, col_bot, col_bot]), PackedVector2Array())

	# Crisp ink outline & inner brass hairline
	_banner_ctrl.draw_polyline(top_pts, tail_rim, 2.0, true)
	_banner_ctrl.draw_polyline(bot_pts, tail_rim, 2.0, true)
	_banner_ctrl.draw_line(top_pts[0], bot_pts[0], tail_rim, 2.0, true)
	_banner_ctrl.draw_line(top_pts[segs], bot_pts[segs], tail_rim, 2.0, true)

	# Centered literary heading text
	var title := "升至 Lv%d · 抉择神赐" % _level
	_banner_ctrl.draw_string(Hades.DISPLAY_FONT, Vector2(0.0, 29.5), title, HORIZONTAL_ALIGNMENT_CENTER, w, 17, Color("#291a0d", 0.72))
	_banner_ctrl.draw_string(Hades.DISPLAY_FONT, Vector2(0.0, 28.0), title, HORIZONTAL_ALIGNMENT_CENTER, w, 17, Color("#fff5df"))


func _draw_single_card(card: Control, idx: int) -> void:
	if idx < 0 or idx >= _choices.size():
		return
	var ch: Dictionary = _choices[idx]
	var w := card.size.x
	var h := card.size.y
	if w < 40.0 or h < 40.0:
		return
	var ht := _card_hover_t[idx]
	var accent := Color(ch.color)
	var is_syn := _is_synergy_ready(ch)
	var is_weapon := str(ch.get("kind", "")) == "weapon"
	var compact_row := h < 165.0

	# 1. Radiant Synergy Gold Aura OR Hover Glow behind card!
	if is_syn or ht > 0.02:
		var g_pulse := 0.65 if reduced_motion else (0.55 + 0.35 * sin(_elapsed * 4.2 + float(idx)))
		var aura_col := Hades.GOLD if is_syn else accent.lightened(0.25)
		var aura_a := maxf((0.42 + 0.22 * g_pulse) if is_syn else 0.0, ht * 0.65)
		var expand := 22.0 + ht * 14.0
		card.draw_texture_rect(VFX_GLOW, Rect2(Vector2(-expand, -expand), Vector2(w + expand * 2.0, h + expand * 2.0)), false, Color(aura_col.r, aura_col.g, aura_col.b, aura_a))
		if is_syn:
			card.draw_texture_rect(VFX_BURST, Rect2(Vector2(-18.0, -18.0), Vector2(w + 36.0, h + 36.0)), false, Color(Hades.GOLD.r, Hades.GOLD.g, Hades.GOLD.b, 0.22 + 0.12 * g_pulse))

	# 2. Grounded elevation drop shadow (expands smoothly as card lifts on hover!)
	var sh_sb := StyleBoxFlat.new()
	sh_sb.bg_color = Color("#040302", 0.58 + ht * 0.16)
	sh_sb.set_corner_radius_all(12)
	card.draw_style_box(sh_sb, Rect2(Vector2(2.0, 6.0 + ht * 10.0), Vector2(w, h)))

	# 3. Outer sculpted Card Frame (rich forged bronze/terracotta/amethyst/viridian frame — Sanctum palette!)
	var frame_base := accent.darkened(0.32).lerp(Color("#6b3c2c"), 0.28)
	var frame_rim := Hades.GOLD.lightened(0.18) if (ht > 0.3 or is_syn) else accent.lerp(Hades.BORDER_BRONZE, 0.55)
	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = frame_base.lightened(ht * 0.14)
	frame_sb.border_color = frame_rim
	frame_sb.set_border_width_all(3 if (ht > 0.35 or is_syn) else 2)
	frame_sb.set_corner_radius_all(11)
	card.draw_style_box(frame_sb, Rect2(Vector2.ZERO, Vector2(w, h)))

	# Inner dark slate body panel
	var inset := 6.0
	var inner_r := Rect2(inset, inset, w - inset * 2.0, h - inset * 2.0)
	var body_sb := StyleBoxFlat.new()
	body_sb.bg_color = Color("#241e1a", 0.98)
	body_sb.border_color = Color("#0f0b09", 0.90)
	body_sb.set_border_width_all(2)
	body_sb.set_corner_radius_all(6)
	card.draw_style_box(body_sb, inner_r)

	if compact_row:
		# Compact horizontal card rendering for narrow portrait mobile
		var ico_sz := 44.0
		var art_r := Rect2(inner_r.position + Vector2(8.0, (inner_r.size.y - ico_sz) * 0.5), Vector2(ico_sz, ico_sz))
		card.draw_texture_rect(VFX_GLOW, art_r.grow(10.0), false, Color(accent.r, accent.g, accent.b, 0.45))
		card.draw_texture_rect(_icon_for(ch), art_r, false)
		var tx := art_r.end.x + 12.0
		var tw := inner_r.end.x - tx - 10.0
		var badge := "新" if bool(ch.is_new) else ("Lv%d" % int(ch.next_level))
		card.draw_string(Hades.DISPLAY_FONT, Vector2(tx, inner_r.position.y + 24.0), "%s  ·  %s" % [str(ch.name), badge], HORIZONTAL_ALIGNMENT_LEFT, tw, 15, accent.lightened(0.28))
		card.draw_multiline_string(Hades.BODY_FONT, Vector2(tx, inner_r.position.y + 44.0), str(ch.desc), HORIZONTAL_ALIGNMENT_LEFT, tw, 11, 3, Hades.INK_IVORY)
		return

	# 4. Upper Emblem Art Bay (proportional to refined ~150x212 StS2 card!)
	var art_top := inner_r.position.y + 21.0
	var art_h := clampf(h * 0.34, 62.0, 82.0)
	var art_r := Rect2(inner_r.position.x + 4.0, art_top, inner_r.size.x - 8.0, art_h)
	var art_bg := accent.darkened(0.70).lerp(Color("#120d0a"), 0.45)
	card.draw_rect(art_r, art_bg, true)
	var art_ctr := art_r.get_center()
	var glow_r := minf(art_r.size.x, art_r.size.y) * (0.62 + ht * 0.14)
	card.draw_texture_rect(VFX_GLOW, Rect2(art_ctr - Vector2.ONE * glow_r, Vector2.ONE * (glow_r * 2.0)), false, Color(accent.r, accent.g, accent.b, 0.56 + ht * 0.28))
	card.draw_texture_rect(VFX_STAR, Rect2(art_ctr - Vector2.ONE * (glow_r * 0.65), Vector2.ONE * (glow_r * 1.30)), false, Color(1.0, 0.96, 0.85, 0.30 + ht * 0.32))

	var ico_sz := minf(art_r.size.y * 0.72, 54.0) * (1.0 + ht * 0.09)
	card.draw_texture_rect(_icon_for(ch), Rect2(art_ctr - Vector2.ONE * (ico_sz * 0.5), Vector2.ONE * ico_sz), false)
	card.draw_rect(art_r, frame_rim.darkened(0.18), false, 1.6)

	# 5. Sculpted V-Chevron Divider + Category Type Plate ("神技" / "圣物" / "赐福")
	var div_y := art_r.end.y
	var chev_depth := 10.0
	var p_l := Vector2(art_r.position.x, div_y)
	var p_r := Vector2(art_r.end.x, div_y)
	var p_tip := Vector2(w * 0.5, div_y + chev_depth)
	var chev_c := Color("#241e1a", 0.98)
	card.draw_primitive(PackedVector2Array([p_l, p_tip, Vector2(art_r.position.x, div_y + chev_depth)]), PackedColorArray([chev_c, chev_c, chev_c]), PackedVector2Array())
	card.draw_primitive(PackedVector2Array([p_r, Vector2(art_r.end.x, div_y + chev_depth), p_tip]), PackedColorArray([chev_c, chev_c, chev_c]), PackedVector2Array())
	card.draw_line(p_l, p_tip, frame_rim, 2.0, true)
	card.draw_line(p_tip, p_r, frame_rim, 2.0, true)

	var tag_w := 42.0
	var tag_h := 16.5
	var tag_r := Rect2((w - tag_w) * 0.5, div_y + chev_depth - tag_h * 0.5 - 1.0, tag_w, tag_h)
	var tag_sb := StyleBoxFlat.new()
	tag_sb.bg_color = Color("#4a3e33") if not is_syn else Color("#6e5320")
	tag_sb.border_color = frame_rim
	tag_sb.set_border_width_all(1)
	tag_sb.set_corner_radius_all(3)
	card.draw_style_box(tag_sb, tag_r)
	card.draw_string(Hades.HEADING_FONT, Vector2(tag_r.position.x, tag_r.position.y + 12.0), _kind_label(ch), HORIZONTAL_ALIGNMENT_CENTER, tag_w, 10, Color("#f7eedb"))

	# 6. Arched Top Title Banner overlapping the top of the art bay!
	var title_r := Rect2(3.0, 5.5, w - 6.0, 23.0)
	var t_sb := StyleBoxFlat.new()
	t_sb.bg_color = Color("#4c433a", 0.98) if not is_syn else Color("#695226", 0.98)
	t_sb.border_color = frame_rim
	t_sb.set_border_width_all(1.8)
	t_sb.set_corner_radius_all(5)
	t_sb.shadow_color = Color("#060403", 0.55)
	t_sb.shadow_size = 3
	t_sb.shadow_offset = Vector2(0, 2)
	card.draw_style_box(t_sb, title_r)
	card.draw_string(Hades.DISPLAY_FONT, Vector2(title_r.position.x + 1.0, title_r.position.y + 17.0), str(ch.name), HORIZONTAL_ALIGNMENT_CENTER, title_r.size.x, 13, Color("#120c08", 0.85))
	card.draw_string(Hades.DISPLAY_FONT, Vector2(title_r.position.x, title_r.position.y + 16.0), str(ch.name), HORIZONTAL_ALIGNMENT_CENTER, title_r.size.x, 13, Color("#fff7e2"))

	# 7. Corner Level / Rank Medallion Seal (top-left, like StS2's cost emblem — shows "新" or "Lv2"!)
	var seal_ctr := Vector2(10.0, 10.0)
	var seal_r := 13.0
	var seal_col := Color("#b83529") if is_weapon else Color("#2f6f99")
	if is_syn:
		seal_col = Color("#b87c1e")
	card.draw_circle(seal_ctr + Vector2(0, 1.8), seal_r + 0.8, Color("#050403", 0.65))
	card.draw_circle(seal_ctr, seal_r, seal_col)
	card.draw_arc(seal_ctr, seal_r, 0.0, TAU, 24, Hades.GOLD if (ht > 0.3 or is_syn) else Color("#e6c78a"), 1.8, true)
	var badge_txt := "新" if bool(ch.is_new) else ("Lv%d" % int(ch.next_level))
	var badge_fs := 11 if bool(ch.is_new) else 9
	card.draw_string(Hades.DISPLAY_FONT, seal_ctr + Vector2(-16.0, 4.0), badge_txt, HORIZONTAL_ALIGNMENT_CENTER, 32.0, badge_fs, Color("#120a07", 0.90))
	card.draw_string(Hades.DISPLAY_FONT, seal_ctr + Vector2(-16.0, 3.3), badge_txt, HORIZONTAL_ALIGNMENT_CENTER, 32.0, badge_fs, Color("#fff8e6"))

	# 8. Centered Body Description (lower half of card) + crisp Synergy footer (zero clipping!)
	var desc_top := tag_r.end.y + 7.0
	var desc_x := inner_r.position.x + 8.0
	var desc_w := inner_r.size.x - 16.0
	card.draw_multiline_string(Hades.BODY_FONT, Vector2(desc_x, desc_top + 9.5), str(ch.desc), HORIZONTAL_ALIGNMENT_CENTER, desc_w, 10, 4, Color("#f2e7d0"), TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND)

	# Subtle golden synergy cue at card bottom
	var syn_txt := str(ch.get("synergy_hint", ""))
	if not syn_txt.is_empty():
		var syn_y := inner_r.end.y - 18.0
		card.draw_line(Vector2(desc_x + 10.0, syn_y - 8.0), Vector2(desc_x + desc_w - 10.0, syn_y - 8.0), Color("#6b5537", 0.48), 1.0)
		var syn_col := Hades.GOLD if is_syn else Color("#b8a68a")
		card.draw_multiline_string(Hades.BODY_FONT, Vector2(desc_x, syn_y + 1.0), syn_txt, HORIZONTAL_ALIGNMENT_CENTER, desc_w, 9, 2, syn_col, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND)

	# 9. Diagonal metallic sheen sweep across the card on hover entry!
	var sh_t := _card_sheen_t[idx]
	if not reduced_motion and sh_t < 0.98 and ht > 0.15:
		var sx := lerpf(-w * 0.4, w * 1.4, sh_t)
		var band := 26.0
		var s_col := Color(1.0, 0.96, 0.84, 0.22 * (1.0 - sh_t) * ht)
		var p1 := Vector2(clampf(sx, 6.0, w - 6.0), 6.0)
		var p2 := Vector2(clampf(sx + band, 6.0, w - 6.0), 6.0)
		var p3 := Vector2(clampf(sx - 44.0 + band, 6.0, w - 6.0), h - 6.0)
		var p4 := Vector2(clampf(sx - 44.0, 6.0, w - 6.0), h - 6.0)
		var sc3 := PackedColorArray([s_col, s_col, s_col])
		card.draw_primitive(PackedVector2Array([p1, p2, p3]), sc3, PackedVector2Array())
		card.draw_primitive(PackedVector2Array([p1, p3, p4]), sc3, PackedVector2Array())
