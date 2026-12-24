extends Control
## Main Coordinator for Sanctum of Runes (Hades II Dark-Mythic Match-3 Roguelite).
## Distilled, progressive-disclosure layout across every screen:
## 1. SANCTUM HUB: Hero focus stage + collapsible Hero Picker / Sanctum Upgrades / Codex drawers.
## 2. SPIRE MAP: Clean top HUD + full-height branching map + on-demand Build Drawer.
## 3. COMBAT ARENA: Slim top bar + full-width StS2 Stage + minimal XP/Frenzy/Totem strip + maximized 8x8 Board;
##    Build & Relics tucked cleanly into an on-demand slide-over drawer (no permanent sidebar!).
## 4. MODALS: Crisp scannable cards with flattened containers and zero redundant copy.

const Catalog = preload("res://scripts/sanctum/core/sanctum_catalog.gd")
const MetaStore = preload("res://scripts/sanctum/core/meta_store.gd")
const RunState = preload("res://scripts/sanctum/core/run_state.gd")
const SpireMap = preload("res://scripts/sanctum/core/spire_map.gd")
const Hades = preload("res://scripts/sanctum/ui/hades_theme.gd")
const SanctumAudio = preload("res://scripts/sanctum/ui/sanctum_audio.gd")
const BoardView = preload("res://scripts/sanctum/ui/match3_board_view.gd")
const ArenaView = preload("res://scripts/sanctum/ui/battle_arena_view.gd")
const MapView = preload("res://scripts/sanctum/ui/spire_map_view.gd")

const ICON_SWORD := preload("res://assets/sanctum/art/icons/icon_sword.webp")
const ICON_SANCTUM := preload("res://assets/sanctum/art/icons/icon_sanctum.webp")
const ICON_CROWN := preload("res://assets/sanctum/art/icons/icon_crown.webp")
const ICON_SHARD := preload("res://assets/sanctum/art/icons/icon_shard.webp")
const ICON_GOLD := preload("res://assets/sanctum/art/icons/icon_gold.webp")
const ICON_HEART := preload("res://assets/sanctum/art/icons/icon_heart.webp")
const ICON_SHIELD := preload("res://assets/sanctum/art/icons/icon_shield.webp")
const ICON_SKULL := preload("res://assets/sanctum/art/icons/icon_skull.webp")
const ICON_FLAME := preload("res://assets/sanctum/art/icons/icon_flame.webp")
const ICON_ORACLE := preload("res://assets/sanctum/art/icons/icon_oracle.webp")
const ICON_STAR := preload("res://assets/sanctum/art/icons/icon_star.webp")
const ICON_CHECK := preload("res://assets/sanctum/art/icons/icon_check.webp")
const ICON_DICE := preload("res://assets/sanctum/art/icons/icon_dice.webp")
const ICON_BOLT := preload("res://assets/sanctum/art/icons/icon_bolt.webp")

var meta := MetaStore.new()
var run := RunState.new()
var audio: SanctumAudio
var _host: JavaScriptObject
var _ready_cb: JavaScriptObject
var _hidden_cb: JavaScriptObject
var _visible_cb: JavaScriptObject
var _motion_cb: JavaScriptObject
var reduced_motion: bool = false
var current_screen: String = "hub" # hub | map | combat

# Root containers
var _bg: ColorRect
var _hub_root: Control
var _map_root: Control
var _combat_root: Control
var _drawer_root: Control
var _drawer_card: PanelContainer
var _drawer_title_lbl: Label
var _drawer_vbox: VBoxContainer
var _modal_root: Control
var _modal_card: PanelContainer
var _modal_vbox: VBoxContainer
var _fade_rect: ColorRect
var _fade_tween: Tween
var _tooltip_panel: PanelContainer
var _tooltip_title_lbl: Label
var _tooltip_body_lbl: Label

# Hub widgets (Distilled hero spotlight + on-demand drawers!)
var _hub_shards_lbl: Label
var _hub_sound_btn: Button
var _hub_hero_portrait: TextureRect
var _hub_hero_name_lbl: Label
var _hub_hero_meta_lbl: Label
var _hub_asc_row: HBoxContainer
var _hub_asc_lbl: Label
var _hub_hero_btn: Button
var _hub_sanctum_btn: Button
var _hub_codex_btn: Button
var _hub_start_btn: Button

# Collapsible section state inside drawers
var _active_drawer: String = "" # "" | "heroes" | "sanctum" | "codex" | "build"
var _sanctum_sec_open: Dictionary = {"sanctum": true, "totem": false}
var _codex_sec_open: Dictionary = {"milestones": true, "recipes": false}
var _build_sec_open: Dictionary = {"skills": true, "weapons": true, "passives": true, "relics": false}

# Map widgets (Maximized branching map + Build drawer button)
var _map_header_lbl: Label
var _map_stats_lbl: Label
var _map_build_btn: Button
var _map_sound_btn: Button
var _map_view: MapView

# Combat widgets (Full-width Arena + Compact Divider + Maximized 8x8 Board + Build Drawer!)
var _combat_top_lbl: Label
var _combat_gold_lbl: Label
var _combat_build_btn: Button
var _combat_sound_btn: Button
var _arena_view: ArenaView
var _xp_bar: ProgressBar
var _xp_lbl: Label
var _frenzy_bar: ProgressBar
var _frenzy_lbl: Label
var _totem_lamps_box: HBoxContainer
var _totem_lamps: Array[PanelContainer] = []
var _totem_lamp_icons: Array[TextureRect] = []
var _gem_icon_cache: Array[Texture2D] = []
var _skill_icon_cache: Dictionary = {}
var _skill_bar_row: HBoxContainer
var _skill_btns: Array[Button] = []
var _skill_bars: Array[ProgressBar] = []
var _skill_charge_lbls: Array[Label] = []
var _board_view: BoardView

var _active_draft_choices: Array[Dictionary] = []
var _active_shop_stock: Array[Dictionary] = []
var _active_event: Dictionary = {}
var _pending_after_modal: String = "" # "" | "combat_victory" | "map"
var _pending_swap_report: Dictionary = {}
var _combat_finishing_lock: bool = false


func _ready() -> void:
	get_window().title = Catalog.GAME_TITLE
	RenderingServer.set_default_clear_color(Hades.BG_OBSIDIAN)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_connect_browser()
	meta.configure("user://sanctum-meta-v1.cfg", _host)

	audio = SanctumAudio.new()
	add_child(audio)
	audio.set_muted(meta.is_muted())

	_bg = ColorRect.new()
	_bg.color = Hades.BG_OBSIDIAN
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)

	_hub_root = Control.new()
	_map_root = Control.new()
	_combat_root = Control.new()
	_drawer_root = Control.new()
	_drawer_card = PanelContainer.new()
	_drawer_vbox = VBoxContainer.new()
	_modal_root = Control.new()
	_modal_card = PanelContainer.new()
	_modal_vbox = VBoxContainer.new()
	_xp_bar = ProgressBar.new()
	_frenzy_bar = ProgressBar.new()
	_totem_lamps_box = HBoxContainer.new()
	for g: Dictionary in Catalog.GEMS:
		_gem_icon_cache.append(load(str(g.texture)))
	for sk: Dictionary in Catalog.RUNE_SKILLS:
		_skill_icon_cache[str(sk.id)] = load(str(sk.icon))

	_build_hub_ui()
	_build_map_ui()
	_build_combat_ui()
	_build_drawer_ui()
	_build_modal_ui()
	_build_tooltip_ui()
	_build_fade_overlay()
	_board_view.reduced_motion = reduced_motion
	_arena_view.reduced_motion = reduced_motion

	resized.connect(_on_resized)
	_show_screen("hub")
	_on_resized()

	if _host != null:
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().paused = true
		_ready_cb = JavaScriptBridge.create_callback(_on_web_enter)
		_host.ready(_ready_cb)
	_publish_state()


func _connect_browser() -> void:
	if not OS.has_feature("web"):
		return
	_host = JavaScriptBridge.get_interface("wordBuddiesHost")
	if _host == null:
		return
	_hidden_cb = JavaScriptBridge.create_callback(func(_a: Array) -> void:
		if audio != null and audio._bgm != null:
			audio._bgm.stop())
	_visible_cb = JavaScriptBridge.create_callback(func(_a: Array) -> void:
		if audio != null and not audio.muted:
			audio.start_bgm())
	_motion_cb = JavaScriptBridge.create_callback(func(args: Array) -> void:
		reduced_motion = bool(args[0]) if not args.is_empty() else false
		if _board_view != null:
			_board_view.reduced_motion = reduced_motion
		if _arena_view != null:
			_arena_view.reduced_motion = reduced_motion
		if _map_view != null:
			_map_view.reduced_motion = reduced_motion)
	_host.observeSanctum(_hidden_cb, _motion_cb, _visible_cb)


func _on_web_enter(_args: Array) -> void:
	get_tree().paused = false
	if audio != null and not audio.muted:
		audio.start_bgm()
	_publish_state()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _drawer_root != null and _drawer_root.visible:
			audio.play_click()
			_close_drawer()
			get_viewport().set_input_as_handled()
			return
		if _modal_root != null and _modal_root.visible:
			var cancel_btn := _modal_vbox.find_child("RetreatCancelBtn", true, false) as Button
			if cancel_btn != null:
				cancel_btn.pressed.emit()
				get_viewport().set_input_as_handled()
				return
			var leave_btn := _modal_vbox.find_child("ShopLeaveBtn", true, false) as Button
			if leave_btn != null:
				leave_btn.pressed.emit()
				get_viewport().set_input_as_handled()
				return
		if _tooltip_panel != null and _tooltip_panel.visible:
			_hide_tooltip()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_M:
			_toggle_sound()
			get_viewport().set_input_as_handled()
			return
		if _modal_root != null and _modal_root.visible:
			return
		if _drawer_root != null and _drawer_root.visible:
			return
		if current_screen == "combat" and run.in_combat:
			if kev.keycode == KEY_1 or kev.keycode == KEY_KP_1:
				_on_skill_card_pressed(0)
				get_viewport().set_input_as_handled()
			elif kev.keycode == KEY_2 or kev.keycode == KEY_KP_2:
				_on_skill_card_pressed(1)
				get_viewport().set_input_as_handled()
			elif kev.keycode == KEY_3 or kev.keycode == KEY_KP_3:
				_on_skill_card_pressed(2)
				get_viewport().set_input_as_handled()
			elif kev.keycode == KEY_B:
				audio.play_parchment()
				_open_drawer("build")
				get_viewport().set_input_as_handled()
			elif kev.keycode == KEY_TAB:
				var alive := run.living_enemies()
				if alive.size() > 1:
					for step in range(1, run.enemies.size() + 1):
						var cand := (run.target_enemy_idx + step) % run.enemies.size()
						if int(run.enemies[cand].hp) > 0:
							run.target_enemy_idx = cand
							audio.play_select()
							_arena_view.queue_redraw()
							break
				get_viewport().set_input_as_handled()
		elif current_screen == "map":
			if kev.keycode == KEY_B:
				audio.play_parchment()
				_open_drawer("build")
				get_viewport().set_input_as_handled()
			elif kev.keycode == KEY_EQUAL or kev.keycode == KEY_PLUS or kev.keycode == KEY_KP_ADD:
				_map_view.zoom_by(1.18)
				get_viewport().set_input_as_handled()
			elif kev.keycode == KEY_MINUS or kev.keycode == KEY_KP_SUBTRACT:
				_map_view.zoom_by(1.0 / 1.18)
				get_viewport().set_input_as_handled()
			elif kev.keycode == KEY_0 or kev.keycode == KEY_KP_0:
				_map_view.reset_view()
				get_viewport().set_input_as_handled()


func _rect_arr(r: Rect2) -> Array[float]:
	return [r.position.x, r.position.y, r.size.x, r.size.y]


func _publish_state() -> void:
	if _host == null:
		return
	var node_rects: Dictionary = {}
	if current_screen == "map" and _map_view != null:
		for nid: String in run.map_state.get("available_ids", []):
			var nr := _map_view.get_node_global_rect(nid)
			if nr.size.x > 1.0 and nr.size.y > 1.0:
				node_rects[nid] = _rect_arr(nr)
	var hint_cells: Array = []
	var board_grid_rect: Array[float] = []
	if current_screen == "combat" and _board_view != null and run.in_combat:
		_board_view._compute_layout()
		var gpos: Vector2 = _board_view.get_global_rect().position + _board_view._grid_rect.position
		board_grid_rect = [gpos.x, gpos.y, _board_view._grid_rect.size.x, _board_view._grid_rect.size.y]
		var hm: Array[Vector2i] = run.board.find_hint_move(_board_view._collect_busy_cells(false))
		if hm.size() == 2:
			hint_cells = [[hm[0].x, hm[0].y], [hm[1].x, hm[1].y]]
	var skills_payload: Array = []
	var skill_rects: Array = []
	for s_i in range(run.active_skills.size()):
		var sk: Dictionary = run.active_skills[s_i]
		skills_payload.append({
			"id": str(sk.id),
			"charge": int(sk.charge),
			"max_charge": int(sk.max_charge),
			"ready": run.can_cast_skill(s_i)
		})
		if s_i < _skill_btns.size() and is_instance_valid(_skill_btns[s_i]) and _skill_btns[s_i].is_visible_in_tree():
			skill_rects.append(_rect_arr(_skill_btns[s_i].get_global_rect()))
		else:
			skill_rects.append([])
	var enemy_rects_global: Array = []
	if current_screen == "combat" and _arena_view != null:
		var agpos := _arena_view.get_global_rect().position
		for er_local: Rect2 in _arena_view._enemy_rects:
			enemy_rects_global.append(_rect_arr(Rect2(agpos + er_local.position, er_local.size)))
	var payload := {
		"screen": current_screen,
		"drawer_open": _active_drawer,
		"modal_open": _modal_root.visible,
		"tooltip_visible": _tooltip_panel.visible if _tooltip_panel != null else false,
		"animating": _board_view.is_animating() if _board_view != null else false,
		"anim_phase": _board_view._phase if _board_view != null else 0,
		"shards": meta.star_shards,
		"hero": run.hero_id if run.run_active else meta.selected_hero,
		"act": run.act_index,
		"hp": run.hp,
		"max_hp": run.max_hp,
		"ward": run.ward,
		"gold": run.gold,
		"level": run.level,
		"frenzy_turns": run.frenzy_turns_left,
		"heat_level": run.heat_level,
		"last_stand": run.is_last_stand(),
		"total_matches": run.total_matches_in_battle,
		"skills": skills_payload,
		"skill_rects": skill_rects,
		"enemy_rects": enemy_rects_global,
		"weapons": run.weapons,
		"passives": run.passives,
		"relics": run.relics,
		"enemies": run.living_enemies().size(),
		"in_combat": run.in_combat,
		"combat_won": run.combat_won,
		"run_defeated": run.run_defeated,
		"run_victorious": run.run_victorious,
		"start_rect": _rect_arr(_hub_start_btn.get_global_rect()) if is_instance_valid(_hub_start_btn) else [],
		"hero_btn_rect": _rect_arr(_hub_hero_btn.get_global_rect()) if is_instance_valid(_hub_hero_btn) else [],
		"sanctum_btn_rect": _rect_arr(_hub_sanctum_btn.get_global_rect()) if is_instance_valid(_hub_sanctum_btn) else [],
		"combat_build_btn_rect": _rect_arr(_combat_build_btn.get_global_rect()) if is_instance_valid(_combat_build_btn) else [],
		"drawer_close_rect": _rect_arr((_drawer_card.find_child("DrawerCloseBtn", true, false) as Control).get_global_rect()) if (_drawer_root.visible and _drawer_card.find_child("DrawerCloseBtn", true, false) != null) else [],
		"available_nodes": run.map_state.get("available_ids", []) if not run.map_state.is_empty() else [],
		"node_rects": node_rects,
		"map_zoom": _map_view.get_zoom() if (_map_view != null and current_screen == "map") else 1.0,
		"map_pan": [_map_view.get_pan().x, _map_view.get_pan().y] if (_map_view != null and current_screen == "map") else [0.0, 0.0],
		"board_grid_rect": board_grid_rect,
		"board_rows": run.board.ROWS,
		"board_cols": run.board.COLS,
		"hint_cells": hint_cells
	}
	_host.sanctumStatus(JSON.stringify(payload))


func _show_screen(screen_name: String) -> void:
	var changed := current_screen != screen_name
	_hide_tooltip()
	_close_drawer(false)
	if screen_name != "combat":
		_pending_swap_report.clear()
		_combat_finishing_lock = false
		if _board_view != null and _board_view.is_animating():
			_board_view.snap_animations_to_rest()
	current_screen = screen_name
	_hub_root.visible = screen_name == "hub"
	_map_root.visible = screen_name == "map"
	_combat_root.visible = screen_name == "combat"
	if audio != null:
		if screen_name == "combat":
			audio.set_bgm_mode("boss" if run.current_node_type == SpireMap.NodeType.BOSS else "combat")
		else:
			audio.set_bgm_mode("sanctum")
	if changed:
		_play_screen_fade()
	if screen_name == "hub":
		_refresh_hub()
		if is_instance_valid(_hub_start_btn):
			_hub_start_btn.grab_focus.call_deferred()
	elif screen_name == "map":
		_refresh_map()
	elif screen_name == "combat":
		_refresh_combat_ui()
		_publish_state.call_deferred()
		# Publish once more after ArenaView's first _draw() populates _enemy_rects!
		get_tree().process_frame.connect(_publish_state, CONNECT_ONE_SHOT)
	_publish_state()


func _build_fade_overlay() -> void:
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color("#090705", 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.z_index = 90
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.hide()
	add_child(_fade_rect)


func _play_screen_fade() -> void:
	if reduced_motion or _fade_rect == null or not is_inside_tree():
		return
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_rect.color = Color("#090705", 0.82)
	_fade_rect.show()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "color:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_fade_tween.tween_callback(_fade_rect.hide)


func _build_tooltip_ui() -> void:
	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.name = "SanctumTooltip"
	_tooltip_panel.z_index = 80
	_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_panel.add_theme_stylebox_override("panel", Hades.parchment_panel(14.0, 10.0))
	_tooltip_panel.hide()
	add_child(_tooltip_panel)

	var tv := VBoxContainer.new()
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_theme_constant_override("separation", 3)
	_tooltip_panel.add_child(tv)

	_tooltip_title_lbl = Hades.make_label("", 13, Color("#4a1812"), true)
	_tooltip_title_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	tv.add_child(_tooltip_title_lbl)

	_tooltip_body_lbl = Hades.make_label("", 11, Hades.INK_SEPIA)
	_tooltip_body_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	_tooltip_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(_tooltip_body_lbl)


func _show_tooltip(title: String, body: String, anchor_global: Vector2) -> void:
	if _tooltip_panel == null or title.is_empty():
		return
	var tw := minf(size.x - 24.0, 268.0)
	_tooltip_panel.custom_minimum_size = Vector2(tw, 0)
	_tooltip_title_lbl.text = title
	_tooltip_body_lbl.text = body
	_tooltip_panel.show()
	_tooltip_panel.reset_size()
	var est_h := maxf(76.0, _tooltip_panel.get_combined_minimum_size().y)
	var px := clampf(anchor_global.x - tw * 0.5, 10.0, maxf(10.0, size.x - tw - 10.0))
	var py := anchor_global.y + 18.0
	if py + est_h > size.y - 10.0:
		py = maxf(10.0, anchor_global.y - est_h - 14.0)
	_tooltip_panel.position = Vector2(px, py)
	_publish_state()


func _hide_tooltip() -> void:
	if _tooltip_panel != null and _tooltip_panel.visible:
		_tooltip_panel.hide()
		_publish_state()


func _toggle_sound() -> void:
	var next_muted := not audio.muted
	audio.set_muted(next_muted)
	meta.set_muted(next_muted)
	if not next_muted:
		audio.play_click()
	_refresh_sound_buttons()


func _refresh_sound_buttons() -> void:
	var txt := "静音" if audio.muted else "音效"
	for b in [_hub_sound_btn, _map_sound_btn, _combat_sound_btn]:
		if b != null:
			b.text = txt


# ==============================================================================
# 1. SANCTUM HUB (Distilled Hero Stage + On-Demand Drawers)
# ==============================================================================

func _build_hub_ui() -> void:
	_hub_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_hub_root)

	var bg_art := TextureRect.new()
	bg_art.texture = load("res://assets/sanctum/art/backdrops/cover_sanctum_keyart.webp")
	bg_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_art.modulate = Color(0.96, 0.92, 0.86, 0.92)
	bg_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hub_root.add_child(bg_art)

	# Warm torchlit vignette scrim (lets the 3D painted Sanctum Altar breathe like StS2's title screen!)
	var scrim := ColorRect.new()
	scrim.color = Color("#120d09", 0.36)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hub_root.add_child(scrim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 14)
	_hub_root.add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	margin.add_child(root_v)

	# Slim Top Header: Title | Shards | Audio
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	root_v.add_child(top_bar)

	var title_lbl := Hades.make_label("符文圣殿", 26, Hades.GOLD, true)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(title_lbl)

	var shard_pill := PanelContainer.new()
	shard_pill.add_theme_stylebox_override("panel", Hades.pill_box(Color("#231c16", 0.94), Hades.BORDER_BRONZE.darkened(0.12), 6))
	shard_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	shard_pill.mouse_entered.connect(func() -> void:
		_show_tooltip("星辰碎片", "用于解锁暗黑英雄与圣殿永久升级的局外货币；击败敌人、完成里程碑与开启秘宝库均可获得。", shard_pill.get_global_rect().get_center()))
	shard_pill.mouse_exited.connect(_hide_tooltip)
	top_bar.add_child(shard_pill)
	var shards_row := HBoxContainer.new()
	shards_row.add_theme_constant_override("separation", 5)
	shard_pill.add_child(shards_row)
	var shard_ico := TextureRect.new()
	shard_ico.texture = ICON_SHARD
	shard_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shard_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shard_ico.custom_minimum_size = Vector2(18, 18)
	shards_row.add_child(shard_ico)
	_hub_shards_lbl = Hades.make_label("35", 15, Hades.GOLD)
	shards_row.add_child(_hub_shards_lbl)

	_hub_sound_btn = Button.new()
	_hub_sound_btn.name = "HubSoundBtn"
	_hub_sound_btn.custom_minimum_size = Vector2(64, 36)
	Hades.style_button(_hub_sound_btn, Hades.BORDER_BRONZE, false, true)
	_hub_sound_btn.pressed.connect(_toggle_sound)
	top_bar.add_child(_hub_sound_btn)

	# Center Hero Spotlight Stage (Ornate Gothic Reliquary Medallion + Brass Divider!)
	var center_stage := CenterContainer.new()
	center_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(center_stage)

	var spotlight := VBoxContainer.new()
	spotlight.alignment = BoxContainer.ALIGNMENT_CENTER
	spotlight.add_theme_constant_override("separation", 8)
	spotlight.custom_minimum_size = Vector2(300, 0)
	center_stage.add_child(spotlight)

	var portrait_frame := PanelContainer.new()
	portrait_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	portrait_frame.add_theme_stylebox_override("panel", Hades.ornate_panel(16.0, 14.0))
	spotlight.add_child(portrait_frame)

	_hub_hero_portrait = TextureRect.new()
	_hub_hero_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hub_hero_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hub_hero_portrait.custom_minimum_size = Vector2(142, 142)
	portrait_frame.add_child(_hub_hero_portrait)

	_hub_hero_name_lbl = Hades.make_label("", 21, Hades.INK_IVORY, true)
	_hub_hero_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spotlight.add_child(_hub_hero_name_lbl)

	spotlight.add_child(Hades.make_divider())

	_hub_hero_meta_lbl = Hades.make_label("", 13, Hades.GOLD)
	_hub_hero_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spotlight.add_child(_hub_hero_meta_lbl)

	# Ascension stepper — hidden completely until Ascension 1+ is unlocked!
	_hub_asc_row = HBoxContainer.new()
	_hub_asc_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_hub_asc_row.add_theme_constant_override("separation", 8)
	spotlight.add_child(_hub_asc_row)

	var asc_minus := Button.new()
	asc_minus.text = "−"
	asc_minus.custom_minimum_size = Vector2(36, 32)
	Hades.style_button(asc_minus, Hades.BORDER_BRONZE, false, true)
	asc_minus.pressed.connect(func() -> void:
		audio.play_click()
		meta.select_ascension(meta.selected_ascension - 1)
		_refresh_hub())
	_hub_asc_row.add_child(asc_minus)

	_hub_asc_lbl = Hades.make_label("进阶 0", 13, Hades.INK_IVORY)
	_hub_asc_row.add_child(_hub_asc_lbl)

	var asc_plus := Button.new()
	asc_plus.text = "+"
	asc_plus.custom_minimum_size = Vector2(36, 32)
	Hades.style_button(asc_plus, Hades.CRIMSON, false, true)
	asc_plus.pressed.connect(func() -> void:
		audio.play_click()
		meta.select_ascension(meta.selected_ascension + 1)
		_refresh_hub())
	_hub_asc_row.add_child(asc_plus)

	# Bottom Action Dock (Centered max-width container so Desktop doesn't sprawl!)
	var dock_center := CenterContainer.new()
	root_v.add_child(dock_center)

	var dock := VBoxContainer.new()
	dock.add_theme_constant_override("separation", 8)
	dock.custom_minimum_size = Vector2(440, 0)
	dock_center.add_child(dock)

	# Primary CTA: One unmistakable launch action
	_hub_start_btn = Button.new()
	_hub_start_btn.name = "StartRunButton"
	_hub_start_btn.text = "开始征程"
	_hub_start_btn.icon = ICON_SWORD
	_hub_start_btn.expand_icon = true
	_hub_start_btn.add_theme_constant_override("icon_max_width", 22)
	_hub_start_btn.custom_minimum_size = Vector2(0, 52)
	Hades.style_button(_hub_start_btn, Hades.CRIMSON, true)
	_hub_start_btn.add_theme_font_size_override("font_size", 18)
	_hub_start_btn.pressed.connect(func() -> void:
		audio.play_level_up()
		run.start_run(meta, meta.selected_hero, meta.selected_ascension)
		_show_screen("map"))
	dock.add_child(_hub_start_btn)

	# Quiet Secondary Row: 3 on-demand drawers (Heroes | Sanctum Upgrades | Codex) with sculpted 9-slice buttons!
	var drawer_row := HBoxContainer.new()
	drawer_row.add_theme_constant_override("separation", 8)
	dock.add_child(drawer_row)

	_hub_hero_btn = Button.new()
	_hub_hero_btn.name = "HubDrawer_heroes"
	_hub_hero_btn.text = "英雄"
	_hub_hero_btn.icon = ICON_SWORD
	_hub_hero_btn.expand_icon = true
	_hub_hero_btn.add_theme_constant_override("icon_max_width", 16)
	_hub_hero_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hub_hero_btn.custom_minimum_size = Vector2(0, 44)
	Hades.style_button(_hub_hero_btn, Hades.BORDER_BRONZE, false, false)
	_hub_hero_btn.add_theme_font_size_override("font_size", 13)
	_hub_hero_btn.pressed.connect(func() -> void:
		audio.play_parchment()
		_open_drawer("heroes"))
	drawer_row.add_child(_hub_hero_btn)

	_hub_sanctum_btn = Button.new()
	_hub_sanctum_btn.name = "HubTab_sanctum"
	_hub_sanctum_btn.text = "圣殿升级"
	_hub_sanctum_btn.icon = ICON_SANCTUM
	_hub_sanctum_btn.expand_icon = true
	_hub_sanctum_btn.add_theme_constant_override("icon_max_width", 16)
	_hub_sanctum_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hub_sanctum_btn.custom_minimum_size = Vector2(0, 44)
	Hades.style_button(_hub_sanctum_btn, Hades.GOLD, false, false)
	_hub_sanctum_btn.add_theme_font_size_override("font_size", 13)
	_hub_sanctum_btn.pressed.connect(func() -> void:
		audio.play_parchment()
		_open_drawer("sanctum"))
	drawer_row.add_child(_hub_sanctum_btn)

	_hub_codex_btn = Button.new()
	_hub_codex_btn.name = "HubTab_codex"
	_hub_codex_btn.text = "图鉴"
	_hub_codex_btn.icon = ICON_CROWN
	_hub_codex_btn.expand_icon = true
	_hub_codex_btn.add_theme_constant_override("icon_max_width", 16)
	_hub_codex_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hub_codex_btn.custom_minimum_size = Vector2(0, 44)
	Hades.style_button(_hub_codex_btn, Hades.VIOLET, false, false)
	_hub_codex_btn.add_theme_font_size_override("font_size", 13)
	_hub_codex_btn.pressed.connect(func() -> void:
		audio.play_parchment()
		_open_drawer("codex"))
	drawer_row.add_child(_hub_codex_btn)


func _count_affordable_upgrades() -> int:
	var n := 0
	for u: Dictionary in Catalog.SANCTUM_UPGRADES:
		var uid := str(u.id)
		var lv := meta.upgrade_level(uid)
		if lv < int(u.max_level) and meta.star_shards >= Catalog.upgrade_cost(uid, lv):
			n += 1
	return n


func _refresh_hub() -> void:
	_hub_shards_lbl.text = str(meta.star_shards)
	_refresh_sound_buttons()

	var h := Catalog.hero_by_id(meta.selected_hero)
	_hub_hero_portrait.texture = load(str(h.portrait))
	_hub_hero_name_lbl.text = str(h.name)
	var total_hp := int(h.hp) + meta.upgrade_level("hall_vitality") * 8
	var start_w := str(Catalog.weapon_by_id(str(h.starting_weapon)).name)
	var start_r := str(Catalog.relic_by_id(str(h.starting_relic)).name)
	_hub_hero_meta_lbl.text = "%d 生命 · %s · %s" % [total_hp, start_w, start_r]

	_hub_asc_row.visible = meta.highest_ascension_unlocked > 0
	_hub_asc_lbl.text = "进阶 %d / %d" % [meta.selected_ascension, meta.highest_ascension_unlocked]

	var affordable := _count_affordable_upgrades()
	_hub_sanctum_btn.text = ("升级 (%d)" % affordable) if affordable > 0 else "圣殿升级"
	_hub_hero_btn.text = "英雄 (%d/%d)" % [meta.unlocked_heroes.size(), Catalog.HEROES.size()]
	_hub_codex_btn.text = "图鉴 (%d/%d)" % [meta.unlocked_relics.size(), Catalog.RELICS.size()]

	if _drawer_root.visible and _active_drawer in ["heroes", "sanctum", "codex"]:
		_render_drawer()


# ==============================================================================
# 2. SPIRE MAP SCREEN (Maximized Map Canvas + On-Demand Build Drawer)
# ==============================================================================

func _build_map_ui() -> void:
	_map_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_map_root)

	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 0)
	_map_root.add_child(v)

	# Single-row slim Map Header
	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", Hades.quiet_bar())
	v.add_child(hdr)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 8)
	hdr.add_child(hrow)

	var back_btn := Button.new()
	back_btn.name = "MapRetreatBtn"
	back_btn.text = "圣殿"
	back_btn.icon = ICON_SANCTUM
	back_btn.expand_icon = true
	back_btn.add_theme_constant_override("icon_max_width", 15)
	back_btn.custom_minimum_size = Vector2(72, 36)
	Hades.style_button(back_btn, Hades.BORDER_BRONZE, false, true)
	back_btn.pressed.connect(func() -> void:
		audio.play_click()
		_open_retreat_confirm_modal())
	hrow.add_child(back_btn)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 0)
	hrow.add_child(title_box)
	_map_header_lbl = Hades.make_label("第一章 · 幽冥裂隙", 15, Hades.GOLD, true)
	title_box.add_child(_map_header_lbl)
	_map_stats_lbl = Hades.make_label("80/80 命 · 35 金 · Lv1", 12, Hades.INK_MUTED)
	title_box.add_child(_map_stats_lbl)

	_map_build_btn = Button.new()
	_map_build_btn.name = "MapBuildBtn"
	_map_build_btn.text = "构筑"
	_map_build_btn.icon = ICON_CROWN
	_map_build_btn.expand_icon = true
	_map_build_btn.add_theme_constant_override("icon_max_width", 15)
	_map_build_btn.custom_minimum_size = Vector2(98, 36)
	Hades.style_button(_map_build_btn, Hades.JADE, false, true)
	_map_build_btn.pressed.connect(func() -> void:
		audio.play_parchment()
		_open_drawer("build"))
	hrow.add_child(_map_build_btn)

	_map_sound_btn = Button.new()
	_map_sound_btn.name = "MapSoundBtn"
	_map_sound_btn.custom_minimum_size = Vector2(62, 36)
	Hades.style_button(_map_sound_btn, Hades.BORDER_BRONZE, false, true)
	_map_sound_btn.pressed.connect(_toggle_sound)
	hrow.add_child(_map_sound_btn)

	# Full-height Map Scroll Canvas (no permanent footer!)
	var map_holder := Control.new()
	map_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(map_holder)
	_map_view = MapView.new()
	_map_view.node_selected.connect(_on_map_node_selected)
	_map_view.layout_settled.connect(_publish_state)
	map_holder.add_child(_map_view)


func _refresh_map() -> void:
	_refresh_sound_buttons()
	var act_def: Dictionary = Catalog.ACTS[clampi(run.act_index - 1, 0, Catalog.ACTS.size() - 1)]
	var asc_sfx := (" · 进阶 %d" % run.ascension) if run.ascension > 0 else ""
	_map_header_lbl.text = str(act_def.name) + asc_sfx
	_map_stats_lbl.text = "生命 %d/%d · %d 金 · Lv%d" % [run.hp, run.max_hp, run.gold, run.level]
	_map_build_btn.text = "构筑 (%d)" % (run.active_skills.size() + run.weapons.size() + run.passives.size() + run.relics.size())
	_map_view.set_map(run.map_state, run.act_index)
	_publish_state.call_deferred()


func _on_map_node_selected(node_id: String) -> void:
	audio.play_parchment()
	var res := run.enter_map_node(node_id)
	if not bool(res.get("ok", false)):
		return
	match str(res.screen):
		"combat":
			_pending_swap_report.clear()
			_combat_finishing_lock = false
			_board_view.input_enabled = true
			_board_view.run_ref = run
			_board_view.bind(run.board)
			_arena_view.bind(run)
			_show_screen("combat")
		"event":
			_active_event = res.event
			_open_event_modal()
		"shrine":
			_open_shrine_modal()
		"shop":
			_active_shop_stock = res.stock
			_open_shop_modal()
		"treasure":
			audio.play_chest()
			_open_treasure_modal(res)


# ==============================================================================
# 3. COMBAT ARENA (Pure Play Surface — Build tucked into on-demand Drawer!)
# ==============================================================================

func _build_combat_ui() -> void:
	_combat_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_combat_root)

	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 2)
	_combat_root.add_child(v)

	# Ultra-slim Top Combat Bar
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", Hades.quiet_bar())
	v.add_child(top)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 6)
	top.add_child(trow)

	var retreat_btn := Button.new()
	retreat_btn.name = "CombatMapBtn"
	retreat_btn.text = "圣殿"
	retreat_btn.icon = ICON_SANCTUM
	retreat_btn.expand_icon = true
	retreat_btn.add_theme_constant_override("icon_max_width", 15)
	retreat_btn.custom_minimum_size = Vector2(72, 34)
	Hades.style_button(retreat_btn, Hades.BORDER_BRONZE, false, true)
	retreat_btn.add_theme_font_size_override("font_size", 12)
	retreat_btn.pressed.connect(func() -> void:
		audio.play_click()
		_open_retreat_confirm_modal())
	trow.add_child(retreat_btn)

	_combat_top_lbl = Hades.make_label("第一章 · 第 1 层", 13, Hades.INK_IVORY)
	_combat_top_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_combat_top_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combat_top_lbl.clip_text = true
	_combat_top_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	trow.add_child(_combat_top_lbl)

	# Icon-anchored Gold Obol telemetry cluster (StS2 top-bar craft!)
	var gold_pill := PanelContainer.new()
	gold_pill.add_theme_stylebox_override("panel", Hades.pill_box(Color("#241c14", 0.92), Color("#7d6138", 0.78), 5))
	trow.add_child(gold_pill)
	var gold_row := HBoxContainer.new()
	gold_row.add_theme_constant_override("separation", 4)
	gold_pill.add_child(gold_row)
	var gold_ico := TextureRect.new()
	gold_ico.texture = ICON_GOLD
	gold_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gold_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gold_ico.custom_minimum_size = Vector2(15, 15)
	gold_row.add_child(gold_ico)
	_combat_gold_lbl = Hades.make_label("35", 13, Hades.GOLD)
	gold_row.add_child(_combat_gold_lbl)

	_combat_build_btn = Button.new()
	_combat_build_btn.name = "CombatBuildBtn"
	_combat_build_btn.text = "构筑"
	_combat_build_btn.icon = ICON_CROWN
	_combat_build_btn.expand_icon = true
	_combat_build_btn.add_theme_constant_override("icon_max_width", 15)
	_combat_build_btn.custom_minimum_size = Vector2(96, 34)
	Hades.style_button(_combat_build_btn, Hades.JADE, false, true)
	_combat_build_btn.add_theme_font_size_override("font_size", 12)
	_combat_build_btn.pressed.connect(func() -> void:
		audio.play_parchment()
		_open_drawer("build"))
	trow.add_child(_combat_build_btn)

	_combat_sound_btn = Button.new()
	_combat_sound_btn.name = "CombatSoundBtn"
	_combat_sound_btn.custom_minimum_size = Vector2(60, 34)
	Hades.style_button(_combat_sound_btn, Hades.BORDER_BRONZE, false, true)
	_combat_sound_btn.add_theme_font_size_override("font_size", 12)
	_combat_sound_btn.pressed.connect(_toggle_sound)
	trow.add_child(_combat_sound_btn)

	# UPPER HALF: Full-width StS2 Tactical Combat Arena (adaptive stretch ratio set in _on_resized!)
	_arena_view = ArenaView.new()
	_arena_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_arena_view.size_flags_stretch_ratio = 0.88
	_arena_view.enemy_targeted.connect(func(_idx: int) -> void: audio.play_select())
	_arena_view.impact_landed.connect(func(tier: String, is_enemy: bool, blocked_only: bool, hit_idx: int) -> void:
		audio.play_impact(tier, is_enemy, blocked_only, hit_idx))
	_arena_view.combat_fx_settled.connect(_on_arena_combat_fx_settled)
	_arena_view.tooltip_requested.connect(_show_tooltip)
	_arena_view.tooltip_cleared.connect(_hide_tooltip)
	v.add_child(_arena_view)

	# SINGLE COMPACT MIDDLE STRIP: [XP Bar] [5 Miniature 3D Gem Totem Sockets] [Frenzy Bar]
	var mid := PanelContainer.new()
	mid.add_theme_stylebox_override("panel", Hades.quiet_bar(Color("#1b1612", 0.98), Color("#7d6138", 0.88)))
	v.add_child(mid)

	var mid_row := HBoxContainer.new()
	mid_row.add_theme_constant_override("separation", 8)
	mid_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_child(mid_row)

	# XP Bar (Left)
	var xp_box := HBoxContainer.new()
	xp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_box.add_theme_constant_override("separation", 4)
	mid_row.add_child(xp_box)
	var xp_ico := TextureRect.new()
	xp_ico.texture = ICON_STAR
	xp_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	xp_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	xp_ico.custom_minimum_size = Vector2(14, 14)
	xp_box.add_child(xp_ico)
	_xp_lbl = Hades.make_label("Lv1", 12, Hades.JADE)
	xp_box.add_child(_xp_lbl)
	_xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_xp_bar.custom_minimum_size = Vector2(48, 11)
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_xp_bar.show_percentage = false
	_xp_bar.add_theme_stylebox_override("background", Hades.pill_box(Color("#121914"), Color("#5a4a38"), 3))
	_xp_bar.add_theme_stylebox_override("fill", Hades.pill_box(Hades.JADE, Color("#8ce5c2", 0.55), 3))
	xp_box.add_child(_xp_bar)

	# 5 Miniature 3D Gem Totem Medallions (with interactive parchment hover tooltips!)
	_totem_lamps_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_totem_lamps_box.add_theme_constant_override("separation", 5)
	mid_row.add_child(_totem_lamps_box)
	for i in range(Catalog.GEMS.size()):
		var g_idx: int = i
		var lamp := PanelContainer.new()
		lamp.custom_minimum_size = Vector2(24, 22)
		lamp.mouse_filter = Control.MOUSE_FILTER_STOP
		lamp.mouse_entered.connect(func() -> void:
			var gdef: Dictionary = Catalog.GEMS[g_idx]
			_show_tooltip(
				"%s · %s" % [str(gdef.name), str(gdef.totem)],
				"%s\n%s" % [str(gdef.short_tip), str(gdef.totem_desc)],
				lamp.get_global_rect().get_center()
			))
		lamp.mouse_exited.connect(_hide_tooltip)
		var g_ico := TextureRect.new()
		g_ico.texture = _gem_icon_cache[i] if i < _gem_icon_cache.size() else null
		g_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		g_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		g_ico.custom_minimum_size = Vector2(16, 16)
		g_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lamp.add_child(g_ico)
		_totem_lamps_box.add_child(lamp)
		_totem_lamps.append(lamp)
		_totem_lamp_icons.append(g_ico)

	# Frenzy Bar (Right)
	var fr_box := HBoxContainer.new()
	fr_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fr_box.add_theme_constant_override("separation", 4)
	mid_row.add_child(fr_box)
	var fr_ico := TextureRect.new()
	fr_ico.texture = ICON_FLAME
	fr_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fr_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fr_ico.custom_minimum_size = Vector2(14, 14)
	fr_box.add_child(fr_ico)
	_frenzy_lbl = Hades.make_label("0%", 12, Hades.GOLD)
	fr_box.add_child(_frenzy_lbl)
	_frenzy_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frenzy_bar.custom_minimum_size = Vector2(48, 11)
	_frenzy_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_frenzy_bar.show_percentage = false
	_frenzy_bar.add_theme_stylebox_override("background", Hades.pill_box(Color("#1e150e"), Color("#5a4a38"), 3))
	_frenzy_bar.add_theme_stylebox_override("fill", Hades.pill_box(Hades.GOLD, Color("#fce29a", 0.65), 3))
	fr_box.add_child(_frenzy_bar)

	# ACTIVE RUNE SKILL HAND (3 Clickable Zero-Step Tactical Skill Cards — StS2 Card-Decision Depth!)
	var skill_dock := PanelContainer.new()
	skill_dock.add_theme_stylebox_override("panel", Hades.quiet_bar(Color("#15110e", 0.96), Color("#5c472d", 0.85)))
	v.add_child(skill_dock)

	var skill_center := CenterContainer.new()
	skill_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_dock.add_child(skill_center)

	_skill_bar_row = HBoxContainer.new()
	_skill_bar_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_skill_bar_row.add_theme_constant_override("separation", 8)
	skill_center.add_child(_skill_bar_row)

	for s_i in range(3):
		var slot_idx: int = s_i
		var card_box := VBoxContainer.new()
		card_box.add_theme_constant_override("separation", 2)
		card_box.custom_minimum_size = Vector2(168, 0)
		_skill_bar_row.add_child(card_box)

		var sbtn := Button.new()
		sbtn.name = "RuneSkillBtn_%d" % s_i
		sbtn.text = "圣痕技能"
		sbtn.icon = ICON_SWORD
		sbtn.expand_icon = true
		sbtn.add_theme_constant_override("icon_max_width", 16)
		sbtn.custom_minimum_size = Vector2(174, 34)
		sbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		Hades.style_button(sbtn, Hades.BORDER_BRONZE, false, true)
		sbtn.add_theme_font_size_override("font_size", 12)
		sbtn.pressed.connect(func() -> void: _on_skill_card_pressed(slot_idx))
		sbtn.mouse_entered.connect(func() -> void:
			if slot_idx < run.active_skills.size():
				var sk: Dictionary = run.active_skills[slot_idx]
				var sdef := Catalog.skill_by_id(str(sk.id))
				if not sdef.is_empty():
					var gname := str(Catalog.GEMS[clampi(int(sdef.cost_gem), 0, Catalog.GEMS.size() - 1)].name)
					var status_tag := "【已充能完毕 — 点击或按 %d 零步释放！】" % (slot_idx + 1) if run.can_cast_skill(slot_idx) else ("充能：%d / %d（消%s或紫晶充能 · 快捷键 %d）" % [int(sk.charge), int(sk.max_charge), gname, slot_idx + 1])
					_show_tooltip(
						"圣痕牌 · %s" % str(sdef.name),
						"%s\n%s" % [status_tag, str(sdef.desc)],
						sbtn.get_global_rect().get_center()
					))
		sbtn.mouse_exited.connect(_hide_tooltip)
		card_box.add_child(sbtn)

		var bar_row := HBoxContainer.new()
		bar_row.add_theme_constant_override("separation", 5)
		card_box.add_child(bar_row)

		var sbar := ProgressBar.new()
		sbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sbar.custom_minimum_size = Vector2(60, 8)
		sbar.show_percentage = false
		sbar.add_theme_stylebox_override("background", Hades.pill_box(Color("#120e0b"), Color("#4d3d2c"), 2))
		sbar.add_theme_stylebox_override("fill", Hades.pill_box(Hades.GOLD, Color("#fce29a", 0.55), 2))
		bar_row.add_child(sbar)

		var clbl := Hades.make_label("0/6", 11, Hades.INK_MUTED)
		bar_row.add_child(clbl)

		_skill_btns.append(sbtn)
		_skill_bars.append(sbar)
		_skill_charge_lbls.append(clbl)

	# LOWER HALF: Full-Width Stone Altar + 8x8 Match-3 Rune Board
	_board_view = BoardView.new()
	_board_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_view.size_flags_stretch_ratio = 1.38
	_board_view.swap_attempted.connect(_on_board_swap)
	_board_view.swap_started.connect(func(_a: Vector2i, _b: Vector2i) -> void: audio.play_swap_slide())
	_board_view.wave_shattered.connect(func(widx: int, cnt: int) -> void: audio.play_shatter_pop(widx, cnt))
	_board_view.match_wave_resolved.connect(_on_board_match_wave_resolved)
	_board_view.invalid_swap_triggered.connect(func(_a: Vector2i, _b: Vector2i) -> void: audio.play_invalid())
	_board_view.cell_selected.connect(func(_c: Vector2i) -> void: audio.play_select())
	_board_view.phase_changed.connect(func(_p: int) -> void: _publish_state())
	_board_view.hint_shown.connect(func() -> void: audio.play_hint())
	_board_view.tiles_landed.connect(func() -> void: audio.play_tile_land())
	_board_view.special_forged.connect(func() -> void: audio.play_special_forge())
	_board_view.special_detonated.connect(func(sp_type: int) -> void: audio.play_special_detonate(sp_type))
	_board_view.wave_popped.connect(_on_board_wave_popped)
	_board_view.cascade_finished.connect(_on_board_cascade_finished)
	_board_view.resized.connect(_publish_state)
	v.add_child(_board_view)


func _on_resized() -> void:
	var is_landscape := size.x > size.y * 1.15
	if _hub_hero_portrait != null:
		# HD 640p viewport (Desktop 1024x640, Mobile 640x1385) -> tall dramatic StS2 hero showcase!
		var ps := 196.0 if size.y >= 760.0 else (178.0 if size.x >= 800.0 else 148.0)
		_hub_hero_portrait.custom_minimum_size = Vector2(ps, ps)
	if _arena_view != null and _board_view != null:
		# Balanced HD Arena + Skill Hand + 8x8 Board proportions
		_arena_view.size_flags_stretch_ratio = 0.84 if is_landscape else 0.72
		_board_view.size_flags_stretch_ratio = 1.44 if is_landscape else 1.56
	if not _skill_btns.is_empty():
		var card_w := clampf((size.x - 44.0) / 3.0, 148.0, 236.0)
		for sbtn: Button in _skill_btns:
			var p := sbtn.get_parent() as Control
			if p != null:
				p.custom_minimum_size = Vector2(card_w, 0)
			sbtn.custom_minimum_size = Vector2(card_w, 34 if is_landscape else 38)
	if _drawer_root != null and _drawer_root.visible:
		_size_drawer_card()
	if _modal_root != null and _modal_root.visible:
		_size_modal_card(660.0 if is_landscape else 520.0)


func _refresh_combat_ui() -> void:
	_refresh_sound_buttons()
	var act_def: Dictionary = Catalog.ACTS[clampi(run.act_index - 1, 0, Catalog.ACTS.size() - 1)]
	var narrow := size.x < 680.0
	var wave_tag := (" %d/%d波" % [run.battle_wave_index, run.battle_wave_total]) if run.battle_wave_total > 1 else ""
	var heat_tag := (" 热×%d" % run.heat_level) if (narrow and run.heat_level > 0) else ((" · 热度×%d" % run.heat_level) if run.heat_level > 0 else "")
	var clutch_tag := " 绝境!" if (narrow and run.is_last_stand()) else (" · 绝境！" if run.is_last_stand() else "")
	if narrow:
		_combat_top_lbl.text = "%d层%s%s%s" % [run.floors_cleared, wave_tag, heat_tag, clutch_tag]
	else:
		_combat_top_lbl.text = "%s · 第 %d 层%s%s%s" % [str(act_def.name).split(" · ")[0], run.floors_cleared, (" ·" + wave_tag if not wave_tag.is_empty() else ""), heat_tag, clutch_tag]
	_combat_top_lbl.add_theme_color_override("font_color", Hades.CRIMSON if run.is_last_stand() else (Hades.INK_IVORY if run.heat_level < 3 else Color("#f2a649")))
	if _combat_gold_lbl != null:
		_combat_gold_lbl.text = str(run.gold)
	_combat_build_btn.text = "构筑 (%d)" % (run.active_skills.size() + run.weapons.size() + run.passives.size() + run.relics.size())
	_xp_lbl.text = "Lv%d" % run.level
	_xp_bar.max_value = float(maxi(1, run.xp_next))
	_xp_bar.value = float(run.xp)

	if run.frenzy_turns_left > 0:
		_frenzy_lbl.text = "狂热 %d" % run.frenzy_turns_left
		_frenzy_bar.max_value = 100.0
		_frenzy_bar.value = 100.0
	else:
		_frenzy_lbl.text = "狂热 %d%%" % int(run.frenzy_gauge)
		_frenzy_bar.max_value = 100.0
		_frenzy_bar.value = run.frenzy_gauge

	var primed := run.board.last_matched_color
	for i in range(_totem_lamps.size()):
		var g: Dictionary = Catalog.GEMS[i]
		var is_primed := (i == primed)
		var bg := Color(g.color).darkened(0.45) if is_primed else Color("#211b16")
		var rim := Hades.GOLD if is_primed else Color("#4a3e31")
		var box := Hades.pill_box(bg, rim, 4)
		box.content_margin_left = 3
		box.content_margin_right = 3
		box.content_margin_top = 1
		box.content_margin_bottom = 1
		_totem_lamps[i].add_theme_stylebox_override("panel", box)
		if i < _totem_lamp_icons.size():
			_totem_lamp_icons[i].modulate = Color(1.18, 1.15, 1.08, 1.0) if is_primed else Color(0.55, 0.50, 0.45, 0.72)

	# Refresh 3 Active Rune Skill Cards (charge progress + golden ready illumination!)
	for s_i in range(_skill_btns.size()):
		var sbtn: Button = _skill_btns[s_i]
		var card_holder := sbtn.get_parent() as Control
		if s_i >= run.active_skills.size():
			if card_holder != null:
				card_holder.hide()
			continue
		if card_holder != null:
			card_holder.show()
		var sk: Dictionary = run.active_skills[s_i]
		var sdef := Catalog.skill_by_id(str(sk.id))
		var chg := int(sk.charge)
		var mchg := maxi(1, int(sk.max_charge))
		var ready := run.can_cast_skill(s_i) and not _combat_finishing_lock and not _modal_root.visible
		var scol: Color = Color(sdef.get("color", Hades.GOLD))
		var key_prefix := "[%d] " % (s_i + 1)
		sbtn.text = (key_prefix + "★ " + str(sdef.name)) if ready else (key_prefix + str(sdef.name))
		sbtn.icon = _skill_icon_cache.get(str(sk.id), ICON_SWORD)
		sbtn.disabled = not ready
		Hades.style_button(sbtn, Hades.GOLD if ready else scol, ready, true)
		sbtn.add_theme_font_size_override("font_size", 12)
		var sbar: ProgressBar = _skill_bars[s_i]
		sbar.max_value = float(mchg)
		sbar.value = float(chg)
		sbar.add_theme_stylebox_override("fill", Hades.pill_box(Hades.GOLD if ready else scol, Color("#fff2c2", 0.72) if ready else scol.lightened(0.25), 2))
		var clbl: Label = _skill_charge_lbls[s_i]
		clbl.text = "就绪" if ready else ("%d/%d" % [chg, mchg])
		clbl.add_theme_color_override("font_color", Hades.GOLD if ready else Hades.INK_MUTED)

	_board_view.frenzy_active = run.frenzy_turns_left > 0
	if _drawer_root.visible and _active_drawer == "build":
		_render_drawer()
	_arena_view.queue_redraw()
	_board_view.queue_redraw()


func _on_skill_card_pressed(slot_idx: int) -> void:
	if _combat_finishing_lock or _modal_root.visible or not run.can_cast_skill(slot_idx):
		return
	_hide_tooltip()
	if _board_view != null and _board_view.is_animating():
		_board_view.snap_animations_to_rest()
	var rep := run.cast_active_skill(slot_idx)
	if not bool(rep.get("valid", false)):
		return
	audio.play_skill_cast()
	if bool(rep.get("entered_frenzy", false)):
		audio.play_frenzy()
	if bool(rep.get("board_changed", false)) and _board_view != null:
		_board_view.queue_redraw()
	var needs_modal := bool(rep.get("run_defeated", false)) or run.pending_level_ups > 0 or bool(rep.get("combat_won", false))
	if needs_modal:
		_combat_finishing_lock = true
		_board_view.input_enabled = false
		_pending_swap_report = rep
	_arena_view.play_combat_report(rep, 0.0)
	_refresh_combat_ui()
	_publish_state()


func _on_board_wave_popped(wave_index: int, dominant_color: int, cleared_count: int, board_global_center: Vector2) -> void:
	audio.play_match(wave_index, run.frenzy_turns_left > 0, dominant_color, cleared_count)
	if _arena_view != null:
		_arena_view.spawn_board_volley(dominant_color, cleared_count, board_global_center.x)


func _on_arena_combat_fx_settled() -> void:
	## Present deferred victory/defeat or level-up modals reliably once arena impacts finish!
	if _pending_swap_report.is_empty():
		return
	var is_terminal := bool(_pending_swap_report.get("combat_won", false)) or bool(_pending_swap_report.get("run_defeated", false))
	if is_terminal:
		if _board_view != null and _board_view.is_animating():
			_board_view.snap_animations_to_rest()
		else:
			_on_board_cascade_finished()
	elif _board_view == null or not _board_view.is_animating():
		_on_board_cascade_finished()


func _on_board_cascade_finished() -> void:
	if _pending_swap_report.is_empty():
		_publish_state()
		return
	# Wait for the killing/counter-attack impact FX to finish before popping the modal!
	if _arena_view != null and _arena_view.is_playing_combat_fx():
		return
	var report: Dictionary = _pending_swap_report
	_pending_swap_report = {}
	_combat_finishing_lock = false
	_present_post_swap_modals(report)
	_publish_state()


func _present_post_swap_modals(report: Dictionary) -> void:
	if bool(report.get("run_defeated", false)):
		audio.play_defeat()
		_open_run_end_modal(false)
	elif run.pending_level_ups > 0:
		audio.play_level_up()
		_pending_after_modal = "combat_victory" if bool(report.get("combat_won", false)) else ""
		_open_draft_modal()
	elif bool(report.get("combat_won", false)):
		_handle_combat_victory_flow()


func _on_board_swap(a: Vector2i, b: Vector2i) -> void:
	if _combat_finishing_lock or not run.in_combat:
		return
	_board_view.try_start_live_swap(a, b)
	_publish_state()


func _on_board_match_wave_resolved(wave_payload: Dictionary, is_player_swap: bool, _board_global_center: Vector2) -> void:
	if not run.in_combat or run.combat_won or run.run_defeated:
		return
	# Pure tactical Heat streak (no real-time timer!): rises on cascades, 4+ clears, or totem triggers!
	var prev_heat: int = run.heat_level
	var totems_arr: Array = wave_payload.get("totems_triggered", [])
	var earned_heat: bool = (not is_player_swap) or int(wave_payload.get("max_group_size", 0)) >= 4 or not totems_arr.is_empty() or int(wave_payload.get("doom_defused", 0)) > 0
	if earned_heat:
		run.heat_level = mini(5, run.heat_level + 1)
	if run.heat_level >= 3 and run.heat_level > prev_heat:
		audio.play_heat_surge(run.heat_level)

	var report := run.resolve_match_payload(wave_payload, is_player_swap)
	if not bool(report.get("valid", false)):
		return
	var swap_res: Dictionary = report.swap
	# Charge-break audio now fires causally on impact contact via `_arena_view.impact_landed("charge_break")`!
	if not report.get("doom_exploded_positions", []).is_empty():
		_board_view.play_doom_detonation_fx(report.doom_exploded_positions)
	if bool(report.get("entered_frenzy", false)):
		audio.play_frenzy()
	if not swap_res.totems_triggered.is_empty():
		audio.play_totem(int(swap_res.totems_triggered[0]))

	var needs_modal := bool(report.run_defeated) or run.pending_level_ups > 0 or bool(report.combat_won)
	if needs_modal:
		_combat_finishing_lock = true
		_board_view.input_enabled = false
		_pending_swap_report = report

	# Sync combat impact landing exactly with curved rune volley arrival (~0.20s)!
	if bool(report.get("board_changed", false)) and _board_view != null:
		_board_view.queue_redraw()
	_arena_view.play_combat_report(report, 0.0 if reduced_motion else ArenaView.VOLLEY_TRAVEL_TIME)
	_refresh_combat_ui()
	_publish_state()


func _handle_combat_victory_flow() -> void:
	if run.pending_chest_evolutions > 0:
		var chest := run.open_victory_chest()
		if not chest.evolution.is_empty():
			audio.play_evolution()
		else:
			audio.play_chest()
		_open_chest_modal(chest)
		return
	if run.run_victorious:
		audio.play_victory()
		_open_run_end_modal(true)
		return
	audio.play_milestone()
	_open_victory_banner_modal()


# ==============================================================================
# 4. ON-DEMAND COLLAPSIBLE DRAWER (Heroes | Sanctum Upgrades | Codex | Build)
# ==============================================================================

func _build_drawer_ui() -> void:
	_drawer_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_drawer_root.z_index = 40
	_drawer_root.hide()
	add_child(_drawer_root)

	# True dark backdrop scrim (ColorRect guarantees dimming regardless of Button.flat!) + clickable close button
	var shade := ColorRect.new()
	shade.color = Color("#0b0806", 0.78)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_drawer_root.add_child(shade)

	var backdrop := Button.new()
	backdrop.name = "DrawerBackdrop"
	backdrop.flat = true
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.pressed.connect(func() -> void:
		audio.play_click()
		_close_drawer())
	_drawer_root.add_child(backdrop)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_drawer_root.add_child(center)

	_drawer_card.add_theme_stylebox_override("panel", Hades.ornate_panel(16.0, 14.0))
	center.add_child(_drawer_card)

	var card_v := VBoxContainer.new()
	card_v.add_theme_constant_override("separation", 8)
	_drawer_card.add_child(card_v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	card_v.add_child(hdr)

	_drawer_title_lbl = Hades.make_label("", 18, Hades.GOLD, true)
	_drawer_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(_drawer_title_lbl)

	var close_btn := Button.new()
	close_btn.name = "DrawerCloseBtn"
	close_btn.text = "收起"
	close_btn.custom_minimum_size = Vector2(64, 34)
	Hades.style_button(close_btn, Hades.BORDER_BRONZE, false, true)
	close_btn.pressed.connect(func() -> void:
		audio.play_click()
		_close_drawer())
	hdr.add_child(close_btn)
	card_v.add_child(Hades.make_divider())

	var scroll := ScrollContainer.new()
	scroll.name = "DrawerScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_v.add_child(scroll)

	_drawer_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawer_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_drawer_vbox)


func _size_drawer_card() -> void:
	var w := minf(size.x - 32.0, 660.0)
	var h := minf(size.y - 40.0, 600.0)
	_drawer_card.custom_minimum_size = Vector2(w, 0)
	var sc := _drawer_card.find_child("DrawerScroll", true, false) as ScrollContainer
	if sc != null:
		sc.custom_minimum_size = Vector2(w - 28.0, minf(h - 92.0, 480.0))


func _open_drawer(kind: String) -> void:
	_hide_tooltip()
	_active_drawer = kind
	_size_drawer_card()
	if _board_view != null:
		_board_view.input_enabled = false
	_render_drawer()
	_drawer_root.show()
	if not reduced_motion and is_inside_tree():
		_drawer_card.modulate.a = 0.0
		var dt := create_tween()
		dt.tween_property(_drawer_card, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		_drawer_card.modulate.a = 1.0
	var close_btn := _drawer_card.find_child("DrawerCloseBtn", true, false) as Button
	if close_btn != null:
		close_btn.grab_focus.call_deferred()
	_publish_state()


func _close_drawer(publish: bool = true) -> void:
	if _drawer_root == null or not _drawer_root.visible:
		_active_drawer = ""
		return
	_active_drawer = ""
	_drawer_root.hide()
	if _board_view != null and not _modal_root.visible and not _combat_finishing_lock:
		_board_view.input_enabled = true
	if publish:
		_publish_state()


func _add_accordion_header(title: String, open_dict: Dictionary, key: String, accent: Color) -> void:
	var is_open := bool(open_dict.get(key, false))
	var btn := Button.new()
	btn.name = "Accordion_" + key
	btn.text = ("%s  %s" % ["−" if is_open else "+", title])
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(0, 38)
	Hades.style_button(btn, accent if is_open else Hades.BORDER_DIM, false, true)
	btn.pressed.connect(func() -> void:
		audio.play_click()
		open_dict[key] = not is_open
		_render_drawer())
	_drawer_vbox.add_child(btn)


func _render_drawer() -> void:
	for c in _drawer_vbox.get_children():
		c.queue_free()
	match _active_drawer:
		"heroes":
			_drawer_title_lbl.text = "冥界英雄 · %d 碎片" % meta.star_shards
			_populate_drawer_heroes()
		"sanctum":
			_drawer_title_lbl.text = "圣殿升级 · %d 碎片" % meta.star_shards
			_populate_drawer_sanctum()
		"codex":
			_drawer_title_lbl.text = "图鉴与里程碑（%d/%d 遗物）" % [meta.unlocked_relics.size(), Catalog.RELICS.size()]
			_populate_drawer_codex()
		"build":
			_drawer_title_lbl.text = "当前构筑 · Lv%d" % run.level
			_populate_drawer_build()


func _populate_drawer_heroes() -> void:
	for h: Dictionary in Catalog.HEROES:
		var hid := str(h.id)
		var owned := meta.unlocked_heroes.has(hid)
		var selected := meta.selected_hero == hid
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Hades.stone_panel(12.0, 8.0, Color(1.16, 1.08, 0.94) if selected else Color.WHITE))
		_drawer_vbox.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var p_box := PanelContainer.new()
		p_box.add_theme_stylebox_override("panel", Hades.panel_box(Color("#18130f"), Hades.GOLD if selected else Hades.BORDER_DIM, 6, 1))
		row.add_child(p_box)
		var portrait := TextureRect.new()
		portrait.texture = load(str(h.portrait))
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.custom_minimum_size = Vector2(52, 52)
		if not owned:
			portrait.modulate = Color(0.42, 0.37, 0.32, 0.80)
		p_box.add_child(portrait)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		row.add_child(col)
		col.add_child(Hades.make_label(str(h.name), 14, Hades.GOLD if selected else Hades.INK_IVORY))
		var hp_val := int(h.hp) + meta.upgrade_level("hall_vitality") * 8
		col.add_child(Hades.make_label("%d 生命 · %s" % [hp_val, str(Catalog.weapon_by_id(str(h.starting_weapon)).name)], 12, Hades.INK_MUTED))

		var act_btn := Button.new()
		act_btn.name = "HeroBtn_" + hid
		act_btn.custom_minimum_size = Vector2(88, 36)
		act_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if selected:
			act_btn.text = "已出战"
			act_btn.disabled = true
			Hades.style_button(act_btn, Hades.JADE, true, true)
		elif owned:
			act_btn.text = "选择"
			Hades.style_button(act_btn, Color(h.accent), false, true)
			act_btn.pressed.connect(func() -> void:
				audio.play_click()
				meta.select_hero(hid)
				_refresh_hub())
		else:
			act_btn.text = "%d" % int(h.unlock_cost)
			act_btn.icon = ICON_SHARD
			act_btn.expand_icon = true
			act_btn.add_theme_constant_override("icon_max_width", 14)
			act_btn.disabled = meta.star_shards < int(h.unlock_cost)
			Hades.style_button(act_btn, Hades.GOLD, meta.star_shards >= int(h.unlock_cost), true)
			act_btn.pressed.connect(func() -> void:
				if meta.unlock_hero(hid):
					audio.play_level_up()
					meta.select_hero(hid)
					_refresh_hub())
		row.add_child(act_btn)


func _populate_drawer_sanctum() -> void:
	for sec in [["sanctum", "圣殿大厅（4 项）", Hades.GOLD], ["totem", "五色元素图腾（5 项）", Hades.JADE]]:
		var key := str(sec[0])
		_add_accordion_header(str(sec[1]), _sanctum_sec_open, key, sec[2])
		if not bool(_sanctum_sec_open.get(key, false)):
			continue
		for u: Dictionary in Catalog.SANCTUM_UPGRADES:
			if str(u.category) != key:
				continue
			var uid := str(u.id)
			var lv := meta.upgrade_level(uid)
			var max_lv := int(u.max_level)
			var cost := Catalog.upgrade_cost(uid, lv)
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", Hades.stone_panel(12.0, 8.0, Color(1.14, 1.06, 0.90) if lv >= max_lv else Color.WHITE))
			_drawer_vbox.add_child(card)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			card.add_child(row)

			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_theme_constant_override("separation", 2)
			row.add_child(info)
			info.add_child(Hades.make_label("%s  Lv%d/%d" % [str(u.name), lv, max_lv], 14, sec[2]))
			var d := Hades.make_label(str(u.desc), 11, Hades.INK_MUTED)
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.add_child(d)

			var buy := Button.new()
			buy.name = "UpgradeBtn_" + uid
			buy.custom_minimum_size = Vector2(86, 36)
			buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			if lv >= max_lv:
				buy.text = "满级"
				buy.disabled = true
				Hades.style_button(buy, Hades.JADE, false, true)
			else:
				buy.text = "%d" % cost
				buy.icon = ICON_SHARD
				buy.expand_icon = true
				buy.add_theme_constant_override("icon_max_width", 14)
				buy.disabled = meta.star_shards < cost
				Hades.style_button(buy, Hades.GOLD, meta.star_shards >= cost, true)
				buy.pressed.connect(func() -> void:
					if meta.buy_upgrade(uid):
						audio.play_coin()
						_refresh_hub())
			row.add_child(buy)


func _populate_drawer_codex() -> void:
	_add_accordion_header("里程碑（%d/%d 已达成 · 通关 %d 次）" % [
		meta.completed_milestones.size(), Catalog.MILESTONES.size(), int(meta.stats.get("victories", 0))
	], _codex_sec_open, "milestones", Hades.GOLD)
	if bool(_codex_sec_open.get("milestones", false)):
		for m: Dictionary in Catalog.MILESTONES:
			var done := meta.completed_milestones.has(str(m.id))
			var row_box := PanelContainer.new()
			row_box.add_theme_stylebox_override("panel", Hades.stone_panel(10.0, 7.0, Color(0.95, 1.08, 1.00) if done else Color.WHITE))
			_drawer_vbox.add_child(row_box)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			row_box.add_child(row)
			var ico := TextureRect.new()
			ico.texture = ICON_CHECK if done else ICON_SHARD
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ico.custom_minimum_size = Vector2(20, 20)
			ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			if not done:
				ico.modulate = Color(0.62, 0.54, 0.44, 0.82)
			row.add_child(ico)
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_theme_constant_override("separation", 1)
			row.add_child(v)
			v.add_child(Hades.make_label("%s · +%d 碎片 · %s" % [str(m.name), int(m.reward_shards), str(m.unlocks)], 13, Hades.JADE if done else Hades.INK_IVORY))
			var dm := Hades.make_label(str(m.desc), 11, Hades.INK_MUTED)
			dm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(dm)

	_add_accordion_header("神话超武进化配方（8 组）", _codex_sec_open, "recipes", Hades.VIOLET)
	if bool(_codex_sec_open.get("recipes", false)):
		for w: Dictionary in Catalog.WEAPONS:
			var p := Catalog.passive_by_id(str(w.evo_passive))
			var lbl := Hades.make_label("• %s + %s = 「%s」" % [str(w.name), str(p.name), str(w.evo_name)], 12, Color(w.color))
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_drawer_vbox.add_child(lbl)


func _populate_drawer_build() -> void:
	_add_accordion_header("圣痕技能牌（%d/3）" % run.active_skills.size(), _build_sec_open, "skills", Hades.CRIMSON)
	if bool(_build_sec_open.get("skills", false)):
		for sk: Dictionary in run.active_skills:
			var sdef := Catalog.skill_by_id(str(sk.id))
			if sdef.is_empty():
				continue
			var row := PanelContainer.new()
			row.add_theme_stylebox_override("panel", Hades.stone_panel(12.0, 7.0))
			_drawer_vbox.add_child(row)
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 8)
			row.add_child(h)
			var s_ico := TextureRect.new()
			s_ico.texture = _skill_icon_cache.get(str(sk.id), ICON_SWORD)
			s_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			s_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			s_ico.custom_minimum_size = Vector2(24, 24)
			s_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(s_ico)
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_theme_constant_override("separation", 2)
			h.add_child(v)
			var gname := str(Catalog.GEMS[clampi(int(sdef.cost_gem), 0, Catalog.GEMS.size() - 1)].name)
			v.add_child(Hades.make_label("%s · 充能 %d/%d（%s）" % [str(sdef.name), int(sk.charge), int(sk.max_charge), gname], 13, Color(sdef.color)))
			var sd := Hades.make_label(str(sdef.desc), 11, Hades.INK_MUTED)
			sd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(sd)

	_add_accordion_header("主动神技（%d/%d）" % [run.weapons.size(), RunState.MAX_WEAPON_SLOTS], _build_sec_open, "weapons", Hades.GOLD)
	if bool(_build_sec_open.get("weapons", false)):
		for wid: String in run.weapons.keys():
			var w := Catalog.weapon_by_id(wid)
			var lv := int(run.weapons[wid])
			var title := ("【超武】" + str(w.evo_name)) if lv >= 6 else ("%s · Lv%d" % [str(w.name), lv])
			var row := PanelContainer.new()
			row.add_theme_stylebox_override("panel", Hades.stone_panel(12.0, 7.0, Color(1.16, 1.06, 0.88) if lv >= 6 else Color.WHITE))
			_drawer_vbox.add_child(row)
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 8)
			row.add_child(h)
			var tgem := int(w.get("trigger_gem", -1))
			var g_ico := TextureRect.new()
			g_ico.texture = _gem_icon_cache[tgem] if (tgem >= 0 and tgem < _gem_icon_cache.size()) else ICON_SWORD
			g_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			g_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			g_ico.custom_minimum_size = Vector2(26, 26)
			g_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(g_ico)
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_theme_constant_override("separation", 2)
			h.add_child(v)
			v.add_child(Hades.make_label(title, 13, Hades.GOLD if lv >= 6 else Color(w.color)))
			var wd := Hades.make_label(str(w.evo_desc if lv >= 6 else w.desc), 11, Hades.INK_MUTED)
			wd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(wd)

	_add_accordion_header("被动圣物（%d/%d）" % [run.passives.size(), RunState.MAX_PASSIVE_SLOTS], _build_sec_open, "passives", Hades.JADE)
	if bool(_build_sec_open.get("passives", false)):
		if run.passives.is_empty():
			_drawer_vbox.add_child(Hades.make_label("暂无，升级时抽取。", 12, Hades.INK_MUTED))
		for pid: String in run.passives.keys():
			var p := Catalog.passive_by_id(pid)
			var row := PanelContainer.new()
			row.add_theme_stylebox_override("panel", Hades.stone_panel(12.0, 7.0))
			_drawer_vbox.add_child(row)
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 2)
			row.add_child(v)
			v.add_child(Hades.make_label("%s · Lv%d" % [str(p.name), int(run.passives[pid])], 13, Color(p.color)))
			var pd := Hades.make_label(str(p.desc), 11, Hades.INK_MUTED)
			pd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(pd)

	_add_accordion_header("规则遗物（%d）" % run.relics.size(), _build_sec_open, "relics", Hades.VIOLET)
	if bool(_build_sec_open.get("relics", false)):
		for rid: String in run.relics:
			var r := Catalog.relic_by_id(rid)
			var row := PanelContainer.new()
			row.add_theme_stylebox_override("panel", Hades.stone_panel(12.0, 7.0))
			_drawer_vbox.add_child(row)
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 2)
			row.add_child(v)
			v.add_child(Hades.make_label(str(r.name), 13, Hades.INK_IVORY))
			var rd := Hades.make_label(str(r.desc), 11, Hades.INK_MUTED)
			rd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(rd)


# ==============================================================================
# 5. MODALS (Flattened Cards, Zero Nested Boxes, Concise Scannable Copy)
# ==============================================================================

func _build_modal_ui() -> void:
	_modal_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_root.z_index = 50
	_modal_root.hide()
	add_child(_modal_root)

	var shade := ColorRect.new()
	shade.color = Color("#0b0806", 0.80)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_root.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_root.add_child(center)

	_modal_card.custom_minimum_size = Vector2(320, 180)
	_modal_card.add_theme_stylebox_override("panel", Hades.ornate_panel(18.0, 14.0))
	center.add_child(_modal_card)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(300, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_modal_card.add_child(scroll)

	_modal_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_modal_vbox)


func _size_modal_card(max_w: float) -> void:
	var w := minf(size.x - 28.0, max_w)
	var h := minf(size.y - 36.0, 560.0)
	_modal_card.custom_minimum_size = Vector2(w, 0)
	var sc: ScrollContainer = _modal_card.get_child(0)
	sc.custom_minimum_size = Vector2(w - 24.0, minf(h - 24.0, 480.0))


func _open_modal_shell(max_w: float = 540.0) -> void:
	_hide_tooltip()
	_close_drawer(false)
	for c in _modal_vbox.get_children():
		c.queue_free()
	_size_modal_card(max_w)
	_board_view.input_enabled = false
	_modal_root.show()
	if not reduced_motion and is_inside_tree():
		_modal_card.modulate.a = 0.0
		var mt := create_tween()
		mt.tween_property(_modal_card, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		_modal_card.modulate.a = 1.0
	_publish_state()


func _close_modal() -> void:
	_modal_root.hide()
	_board_view.input_enabled = true
	_publish_state()


func _open_draft_modal() -> void:
	_active_draft_choices = run.roll_level_up_choices(3)
	_render_draft_modal()


func _make_modal_header(title_text: String, icon_tex: Texture2D, color: Color) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	var ico := TextureRect.new()
	ico.texture = icon_tex
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.custom_minimum_size = Vector2(22, 22)
	row.add_child(ico)
	row.add_child(Hades.make_label(title_text, 19, color, true))
	box.add_child(row)
	box.add_child(Hades.make_divider())
	return box


func _draft_icon_for(ch: Dictionary) -> Texture2D:
	var kind_str := str(ch.get("kind", ""))
	if kind_str == "weapon":
		var w := Catalog.weapon_by_id(str(ch.get("id", "")))
		var tg := int(w.get("trigger_gem", -1))
		if tg >= 0 and tg < _gem_icon_cache.size():
			return _gem_icon_cache[tg]
		return ICON_SWORD
	if kind_str == "passive":
		return ICON_SHIELD
	return ICON_HEART


func _render_draft_modal() -> void:
	var is_wide := size.x >= 720.0
	_open_modal_shell(720.0 if is_wide else 500.0)
	_modal_vbox.add_child(_make_modal_header("升至 Lv%d · 抉择神赐" % run.level, ICON_STAR, Hades.GOLD))

	# Authentic Slay the Spire 2 3-Card Tarot Showcase on Desktop (vertical sculpted plaques on narrow Mobile)!
	var cards_holder: BoxContainer = HBoxContainer.new() if is_wide else VBoxContainer.new()
	cards_holder.add_theme_constant_override("separation", 10 if is_wide else 8)
	_modal_vbox.add_child(cards_holder)

	for idx in range(_active_draft_choices.size()):
		var ch: Dictionary = _active_draft_choices[idx]
		var col := Color(ch.color)
		var badge := "新" if bool(ch.is_new) else ("Lv%d" % int(ch.next_level))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", Hades.stone_panel(10.0, 10.0, Color.WHITE.lerp(col.lightened(0.45), 0.14)))
		cards_holder.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 5)
		card.add_child(cv)

		# Emblem Crest + Rarity/Level Seal
		var top_r := HBoxContainer.new()
		top_r.alignment = BoxContainer.ALIGNMENT_CENTER if is_wide else BoxContainer.ALIGNMENT_BEGIN
		top_r.add_theme_constant_override("separation", 6)
		cv.add_child(top_r)

		var ico := TextureRect.new()
		ico.texture = _draft_icon_for(ch)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.custom_minimum_size = Vector2(36, 36) if is_wide else Vector2(28, 28)
		top_r.add_child(ico)

		var title_col := VBoxContainer.new()
		title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL if not is_wide else Control.SIZE_SHRINK_CENTER
		title_col.add_theme_constant_override("separation", 1)
		top_r.add_child(title_col)
		var nl := Hades.make_label(str(ch.name), 15, col.lightened(0.18), true)
		title_col.add_child(nl)
		var bl := Hades.make_label(badge, 11, Hades.GOLD)
		title_col.add_child(bl)

		if is_wide:
			cv.add_child(Hades.make_divider())

		var desc_l := Hades.make_label(str(ch.desc), 11, Hades.INK_IVORY)
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cv.add_child(desc_l)

		var syn_l := Hades.make_label(str(ch.synergy_hint), 11, Hades.INK_MUTED)
		syn_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(syn_l)

		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 4)
		cv.add_child(btn_row)

		var pick_btn := Button.new()
		pick_btn.name = "DraftChoice_%d" % idx
		pick_btn.text = "契约"
		pick_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick_btn.custom_minimum_size = Vector2(0, 34)
		Hades.style_button(pick_btn, col, true, true)
		pick_btn.pressed.connect(func() -> void:
			audio.play_coin()
			run.apply_draft_choice(ch)
			if run.pending_level_ups > 0:
				_open_draft_modal()
			else:
				_close_modal()
				if _arena_view != null:
					_arena_view._sync_visuals_to_truth()
				_refresh_combat_ui()
				if _pending_after_modal == "combat_victory":
					_pending_after_modal = ""
					_handle_combat_victory_flow()
				elif _pending_after_modal == "map":
					_pending_after_modal = ""
					_show_screen("map"))
		btn_row.add_child(pick_btn)

		if run.banishes_left > 0 and str(ch.kind) != "heal_gold":
			var ban := Button.new()
			ban.text = "禁用"
			ban.custom_minimum_size = Vector2(46, 34)
			Hades.style_button(ban, Hades.CRIMSON, false, true)
			ban.pressed.connect(func() -> void:
				audio.play_click()
				if run.banish_draft_choice(str(ch.id)):
					_open_draft_modal())
			btn_row.add_child(ban)

	if run.rerolls_left > 0:
		var footer := HBoxContainer.new()
		footer.alignment = BoxContainer.ALIGNMENT_CENTER
		_modal_vbox.add_child(footer)
		var reroll := Button.new()
		reroll.name = "DraftRerollBtn"
		reroll.text = "重随（%d）" % run.rerolls_left
		reroll.icon = ICON_DICE
		reroll.expand_icon = true
		reroll.add_theme_constant_override("icon_max_width", 16)
		reroll.custom_minimum_size = Vector2(140, 36)
		Hades.style_button(reroll, Hades.GOLD, false, true)
		reroll.pressed.connect(func() -> void:
			audio.play_click()
			var rolled := run.try_reroll_draft()
			if not rolled.is_empty():
				_active_draft_choices = rolled
				_render_draft_modal())
		footer.add_child(reroll)


func _open_chest_modal(chest: Dictionary) -> void:
	_open_modal_shell(460.0)
	var evo_dict: Dictionary = chest.get("evolution", {})
	var relic_dict: Dictionary = chest.get("relic", {})
	var has_evo: bool = not evo_dict.is_empty()
	_modal_vbox.add_child(_make_modal_header(
		"神话超武觉醒" if has_evo else "秘宝宝箱",
		ICON_STAR if has_evo else ICON_SANCTUM, Hades.GOLD))

	if has_evo:
		var w: Dictionary = evo_dict
		var ename := Hades.make_label("「%s」" % str(w.evo_name), 17, Color(w.color), true)
		ename.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_modal_vbox.add_child(ename)
		var edesc := Hades.make_label(str(w.evo_desc), 13, Hades.INK_IVORY)
		edesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_modal_vbox.add_child(edesc)

	if not relic_dict.is_empty():
		var r: Dictionary = relic_dict
		var rlbl := Hades.make_label("%s — %s" % [str(r.name), str(r.desc)], 13, Hades.VIOLET)
		rlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_modal_vbox.add_child(rlbl)

	_modal_vbox.add_child(Hades.make_label("+%d 金币" % int(chest.gold), 13, Hades.GOLD))

	var cont := Button.new()
	cont.name = "ChestContinueBtn"
	cont.text = "继续"
	cont.custom_minimum_size = Vector2(0, 44)
	Hades.style_button(cont, Hades.GOLD, true)
	cont.pressed.connect(func() -> void:
		audio.play_click()
		_close_modal()
		_handle_combat_victory_flow())
	_modal_vbox.add_child(cont)


func _make_modal_action_card(icon_tex: Texture2D, title: String, desc: String, btn_name: String, btn_text: String, accent: Color, primary: bool, disabled_state: bool, on_press: Callable) -> PanelContainer:
	## Clean StS2 sculpted action plaque: Icon + Wrapping Title/Description on left, compact action button on right.
	## Eliminates single-line wide-button horizontal overflow on every modal (Loot Tray, Shop, Events)!
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tint := Color(0.78, 0.75, 0.72, 0.85) if disabled_state else Color.WHITE.lerp(accent.lightened(0.42), 0.12)
	card.add_theme_stylebox_override("panel", Hades.stone_panel(12.0, 9.0, tint))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	if icon_tex != null:
		var ico := TextureRect.new()
		ico.texture = icon_tex
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.custom_minimum_size = Vector2(26, 26)
		ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ico)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	row.add_child(info)

	var tl := Hades.make_label(title, 14, Hades.INK_MUTED if disabled_state else accent.lightened(0.20), true)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(tl)

	if not desc.is_empty():
		var dl := Hades.make_label(desc, 12, Hades.INK_MUTED if disabled_state else Hades.INK_IVORY)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(dl)

	var act := Button.new()
	act.name = btn_name
	act.text = btn_text
	act.disabled = disabled_state
	act.custom_minimum_size = Vector2(86, 38)
	act.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Hades.style_button(act, accent, primary and not disabled_state, true)
	act.add_theme_font_size_override("font_size", 12)
	act.pressed.connect(on_press)
	row.add_child(act)
	return card


func _open_retreat_confirm_modal() -> void:
	## Error-prevention guardrail (Nielsen H5): prevents accidental mid-battle click on "圣殿" from abandoning run!
	_open_modal_shell(440.0)
	_modal_vbox.add_child(_make_modal_header("暂离当前战斗？", ICON_SANCTUM, Hades.GOLD))
	var note := Hades.make_label("返回圣殿将中止本次尖塔征途的当前战斗，已获得的星辰碎片会永久保留。", 13, Hades.INK_IVORY)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_vbox.add_child(note)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_modal_vbox.add_child(row)

	var stay := Button.new()
	stay.name = "RetreatCancelBtn"
	stay.text = "继续战斗"
	stay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stay.custom_minimum_size = Vector2(0, 44)
	Hades.style_button(stay, Hades.JADE, true)
	stay.pressed.connect(func() -> void:
		audio.play_click()
		_close_modal())
	row.add_child(stay)

	var leave := Button.new()
	leave.name = "RetreatConfirmBtn"
	leave.text = "返回圣殿"
	leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leave.custom_minimum_size = Vector2(0, 44)
	Hades.style_button(leave, Hades.CRIMSON, false)
	leave.pressed.connect(func() -> void:
		audio.play_parchment()
		_close_modal()
		_show_screen("hub"))
	row.add_child(leave)
	stay.grab_focus.call_deferred()


func _open_victory_banner_modal() -> void:
	## Authentic Slay the Spire 2 Interactive Loot Tray (wrapped action cards — zero horizontal overflow at any viewport!)
	_open_modal_shell(540.0)
	_modal_vbox.add_child(_make_modal_header("肃清此室 · 战利品", ICON_CROWN, Hades.GOLD))
	var loot: Dictionary = run.last_victory_loot
	var room_gold := int(loot.get("gold", 0))
	var room_shards := int(loot.get("shards", 0))

	var stats := Hades.make_label("生命 %d/%d · 当前金币 %d · 本室 +%d 碎片" % [run.hp, run.max_hp, run.gold, room_shards], 12, Hades.INK_MUTED)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_vbox.add_child(stats)

	# 1. Interactive Gold Pouch loot card
	if room_gold > 0:
		var g_claimed := bool(loot.get("claimed_gold", false))
		_modal_vbox.add_child(_make_modal_action_card(
			ICON_GOLD,
			"战利品钱袋 · +%d 金币" % room_gold,
			"用于冥河商贩购置遗物、圣痕牌与补给。",
			"LootGoldBtn",
			"已收入" if g_claimed else "拾取",
			Hades.GOLD, true, g_claimed,
			func() -> void:
				audio.play_coin()
				loot["claimed_gold"] = true
				_open_victory_banner_modal()
		))

	# 2. Interactive Relic Medallion card (Elite / Boss!)
	var loot_relic: Dictionary = loot.get("relic", {})
	if not loot_relic.is_empty():
		var r_claimed := bool(loot.get("claimed_relic", false))
		_modal_vbox.add_child(_make_modal_action_card(
			ICON_SANCTUM,
			"圣殿遗物 · %s" % str(loot_relic.name),
			str(loot_relic.desc),
			"LootRelicBtn",
			"已装备" if r_claimed else "装备",
			Hades.VIOLET, true, r_claimed,
			func() -> void:
				audio.play_chest()
				run.add_relic(str(loot_relic.id))
				loot["claimed_relic"] = true
				_open_victory_banner_modal()
		))

	# 3. Optional New Active Rune Skill Card Offer
	var loot_skill: Dictionary = loot.get("skill_offer", {})
	if not loot_skill.is_empty():
		var s_claimed := bool(loot.get("claimed_skill", false))
		_modal_vbox.add_child(_make_modal_action_card(
			_skill_icon_cache.get(str(loot_skill.id), ICON_BOLT),
			"圣痕技能牌 · %s" % str(loot_skill.name),
			str(loot_skill.desc),
			"LootSkillBtn",
			"已铭刻" if s_claimed else "铭刻",
			Color(loot_skill.get("color", Hades.CRIMSON)), true, s_claimed,
			func() -> void:
				audio.play_skill_cast()
				run.add_rune_skill(str(loot_skill.id))
				loot["claimed_skill"] = true
				_open_victory_banner_modal()
		))

	var next_btn := Button.new()
	next_btn.name = "VictoryMapBtn"
	next_btn.text = "返回尖塔地图"
	next_btn.icon = ICON_SWORD
	next_btn.expand_icon = true
	next_btn.add_theme_constant_override("icon_max_width", 18)
	next_btn.custom_minimum_size = Vector2(0, 44)
	Hades.style_button(next_btn, Hades.JADE, true)
	next_btn.pressed.connect(func() -> void:
		audio.play_parchment()
		_close_modal()
		var adv := run.advance_after_victory()
		if str(adv.screen) == "victory":
			_open_run_end_modal(true)
		else:
			_show_screen("map"))
	_modal_vbox.add_child(next_btn)


func _open_event_modal() -> void:
	_open_modal_shell(540.0)
	_modal_vbox.add_child(_make_modal_header(str(_active_event.title), ICON_ORACLE, Hades.GOLD))
	# Authentic StS2 Aged Parchment Tome Narrative Inset!
	var parchment := PanelContainer.new()
	parchment.custom_minimum_size = Vector2(0, 64)
	parchment.add_theme_stylebox_override("panel", Hades.parchment_panel(16.0, 12.0))
	_modal_vbox.add_child(parchment)
	var body := Hades.make_label(str(_active_event.text), 13, Hades.INK_SEPIA)
	body.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parchment.add_child(body)
	var c_idx := 0
	for ch: Dictionary in _active_event.choices:
		var choice_ref: Dictionary = ch
		var raw_lbl := str(ch.label)
		var parts := raw_lbl.split(" — ", true, 1)
		var c_title := parts[0]
		var c_desc := parts[1] if parts.size() > 1 else ""
		var needs_gold := str(ch.get("action", "")) in ["gold_for_upgrade", "gold_for_relic_shards", "gold_for_skill", "fountain_bless"]
		var gold_cost := int(ch.get("cost", 0))
		var cant_afford := needs_gold and run.gold < gold_cost
		_modal_vbox.add_child(_make_modal_action_card(
			ICON_ORACLE,
			c_title,
			("（金币不足，需 %d 金）" % gold_cost) if cant_afford else c_desc,
			"EventChoice_%d" % c_idx,
			"金币不足" if cant_afford else "抉择",
			Hades.GOLD if not cant_afford else Hades.BORDER_DIM,
			false, cant_afford,
			func() -> void:
				audio.play_click()
				var outcome := run.resolve_event_choice(choice_ref)
				if run.pending_level_ups > 0:
					_pending_after_modal = "map"
					_open_draft_modal()
				else:
					_open_simple_result_modal(str(_active_event.title), outcome)
		))
		c_idx += 1


func _open_shrine_modal() -> void:
	_open_modal_shell(480.0)
	_modal_vbox.add_child(_make_modal_header("冥火营火", ICON_FLAME, Hades.GOLD))
	var parchment := PanelContainer.new()
	parchment.custom_minimum_size = Vector2(0, 64)
	parchment.add_theme_stylebox_override("panel", Hades.parchment_panel(16.0, 10.0))
	_modal_vbox.add_child(parchment)
	var note := Hades.make_label("微弱的冥火在残破祭坛间摇曳，择一古仪重整旗鼓。", 12, Hades.INK_SEPIA)
	note.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parchment.add_child(note)
	var evo_ready := not run.available_evolutions().is_empty()
	var opts := [
		["rest", "休整（回复 30% 生命）", Hades.JADE, ICON_HEART],
		["temper", "淬炼（随机神技 +1 级）", Hades.GOLD, ICON_SWORD],
		["evolve", "锻造神话超武进化" if evo_ready else "冥想（升级三选一）", Hades.VIOLET, ICON_STAR]
	]
	for opt in opts:
		var b := Button.new()
		b.text = str(opt[1])
		b.icon = opt[3]
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 18)
		b.custom_minimum_size = Vector2(0, 46)
		Hades.style_button(b, opt[2], evo_ready and str(opt[0]) == "evolve", false)
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(func() -> void:
			audio.play_level_up()
			var outcome := run.resolve_shrine(str(opt[0]))
			if run.pending_level_ups > 0:
				_pending_after_modal = "map"
				_open_draft_modal()
			else:
				_open_simple_result_modal("冥火营火", outcome))
		_modal_vbox.add_child(b)


func _open_shop_modal() -> void:
	_open_modal_shell(540.0)
	_modal_vbox.add_child(_make_modal_header("冥河商贩 · %d 金" % run.gold, ICON_GOLD, Hades.GOLD))
	var s_idx := 0
	for item: Dictionary in _active_shop_stock:
		var it_ref: Dictionary = item
		var bought := bool(item.get("bought", false))
		var price := int(item.price)
		var can_buy := (not bought) and run.gold >= price
		var kind_str := str(item.get("kind", ""))
		var ico: Texture2D = ICON_SANCTUM if kind_str == "relic" else (
			_skill_icon_cache.get(str(item.get("id", "")), ICON_BOLT) if kind_str == "skill" else (
				ICON_STAR if kind_str == "draft" else ICON_HEART
			)
		)
		var accent := Hades.VIOLET if kind_str == "relic" else (Hades.CRIMSON if kind_str == "skill" else Hades.GOLD)
		_modal_vbox.add_child(_make_modal_action_card(
			ico,
			str(item.name),
			str(item.desc),
			"ShopItem_%d" % s_idx,
			"已售罄" if bought else ("%d 金" % price),
			accent, can_buy, bought or not can_buy,
			func() -> void:
				audio.play_coin()
				run.buy_shop_item(it_ref)
				if run.pending_level_ups > 0:
					_pending_after_modal = "map"
					_open_draft_modal()
				else:
					_open_shop_modal()
		))
		s_idx += 1
	var leave := Button.new()
	leave.name = "ShopLeaveBtn"
	leave.text = "离开商贩"
	leave.custom_minimum_size = Vector2(0, 42)
	Hades.style_button(leave, Hades.BORDER_BRONZE, true, true)
	leave.pressed.connect(func() -> void:
		audio.play_parchment()
		_close_modal()
		_show_screen("map"))
	_modal_vbox.add_child(leave)


func _open_treasure_modal(res: Dictionary) -> void:
	_open_modal_shell(460.0)
	_modal_vbox.add_child(_make_modal_header("圣殿秘宝库", ICON_SANCTUM, Hades.GOLD))
	if not res.relic.is_empty():
		var r: Dictionary = res.relic
		var rl := Hades.make_label("%s — %s" % [str(r.name), str(r.desc)], 13, Hades.VIOLET)
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_modal_vbox.add_child(rl)
	if not res.evolution.is_empty():
		var w: Dictionary = res.evolution
		_modal_vbox.add_child(Hades.make_label("超武进化：「%s」" % str(w.evo_name), 15, Hades.GOLD, true))
	_modal_vbox.add_child(Hades.make_label("+%d 星辰碎片" % int(res.shards), 13, Hades.JADE))
	var ok := Button.new()
	ok.text = "返回地图"
	ok.custom_minimum_size = Vector2(0, 44)
	Hades.style_button(ok, Hades.GOLD, true)
	ok.pressed.connect(func() -> void:
		audio.play_click()
		_close_modal()
		_show_screen("map"))
	_modal_vbox.add_child(ok)


func _open_simple_result_modal(heading: String, text: String) -> void:
	_open_modal_shell(420.0)
	_modal_vbox.add_child(Hades.make_label(heading, 17, Hades.GOLD, true))
	var msg := Hades.make_label(text, 13, Hades.INK_IVORY)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_vbox.add_child(msg)
	var ok := Button.new()
	ok.text = "继续"
	ok.custom_minimum_size = Vector2(0, 42)
	Hades.style_button(ok, Hades.JADE, true)
	ok.pressed.connect(func() -> void:
		audio.play_click()
		_close_modal()
		_show_screen("map"))
	_modal_vbox.add_child(ok)


func _open_run_end_modal(victorious: bool) -> void:
	_open_modal_shell(460.0)
	_modal_vbox.add_child(_make_modal_header(
		"圣殿征服成功" if victorious else "陨落于尖塔",
		ICON_CROWN if victorious else ICON_SKULL,
		Hades.GOLD if victorious else Hades.CRIMSON))
	var summary := Hades.make_label("第 %d 章 · %d 层 · Lv%d · 最高 %d 连\n获得 +%d 碎片（总计 %d）" % [
		run.act_index, run.floors_cleared, run.level, run.best_combo_in_run, run.shards_earned_run, meta.star_shards], 13, Hades.INK_IVORY)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_vbox.add_child(summary)
	if not run.newly_unlocked_milestones.is_empty():
		for m: Dictionary in run.newly_unlocked_milestones:
			_modal_vbox.add_child(Hades.make_label("• %s（+%d 碎片 · %s）" % [str(m.name), int(m.reward_shards), str(m.unlocks)], 12, Hades.JADE))
	var hub_btn := Button.new()
	hub_btn.name = "ReturnToSanctumBtn"
	hub_btn.text = "返回圣殿"
	hub_btn.icon = ICON_SANCTUM
	hub_btn.expand_icon = true
	hub_btn.add_theme_constant_override("icon_max_width", 18)
	hub_btn.custom_minimum_size = Vector2(0, 46)
	Hades.style_button(hub_btn, Hades.GOLD, true)
	hub_btn.pressed.connect(func() -> void:
		audio.play_click()
		_close_modal()
		_show_screen("hub"))
	_modal_vbox.add_child(hub_btn)
