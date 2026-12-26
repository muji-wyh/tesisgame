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
const DraftOverlay = preload("res://scripts/sanctum/ui/sanctum_draft_overlay.gd")
const Trial3DStage = preload("res://scripts/sanctum/ui/trial_3d_stage.gd")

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
var _draft_overlay: DraftOverlay
var _fade_rect: ColorRect
var _fade_tween: Tween
var _tooltip_panel: PanelContainer
var _tooltip_title_lbl: Label
var _tooltip_body_lbl: Label
var _toast_panel: PanelContainer
var _toast_icon_rect: TextureRect
var _toast_lbl: Label
var _toast_tween: Tween
var _toast_text: String = ""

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
var _hub_trial_btn: Button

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

# Combat widgets (Full-Screen Dungeon Scene + Trial 3D Stage + Floating StS2 Top Bar + Arena + Board + Build Drawer!)
var _combat_bg_art: TextureRect
var _trial_3d_stage: Trial3DStage
var _combat_top_lbl: Label
var _combat_gold_lbl: Label
var _combat_build_btn: Button
var _arena_view: ArenaView
var _gem_icon_cache: Array[Texture2D] = []
var _skill_icon_cache: Dictionary = {}
var _board_view: BoardView

var _active_draft_choices: Array[Dictionary] = []
var _active_shop_stock: Array[Dictionary] = []
var _active_event: Dictionary = {}
var _pending_after_modal: String = "" # "" | "combat_victory" | "map"
var _pending_swap_report: Dictionary = {}
var _combat_finishing_lock: bool = false
var _pending_map_reveal_node_id: String = ""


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
	for g: Dictionary in Catalog.GEMS:
		_gem_icon_cache.append(load(str(g.texture)))
	for sk: Dictionary in Catalog.RUNE_SKILLS:
		_skill_icon_cache[str(sk.id)] = load(str(sk.icon))

	_build_hub_ui()
	_build_map_ui()
	_build_combat_ui()
	_build_drawer_ui()
	_build_modal_ui()
	_build_draft_overlay_ui()
	_build_tooltip_ui()
	_build_toast_ui()
	_build_fade_overlay()
	_board_view.reduced_motion = reduced_motion
	_arena_view.reduced_motion = reduced_motion
	_draft_overlay.reduced_motion = reduced_motion
	if _trial_3d_stage != null:
		_trial_3d_stage.reduced_motion = reduced_motion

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
	_host = JavaScriptBridge.get_interface("sanctumHost")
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
			_map_view.reduced_motion = reduced_motion
		if _draft_overlay != null:
			_draft_overlay.reduced_motion = reduced_motion
		if _trial_3d_stage != null:
			_trial_3d_stage.reduced_motion = reduced_motion)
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
			var leave_btn := _modal_vbox.find_child("ShopLeaveBtn", true, false) as Button
			if leave_btn != null:
				leave_btn.pressed.emit()
				get_viewport().set_input_as_handled()
				return
			var cont_btn := _modal_vbox.find_child("VictoryMapBtn", true, false) as Button
			if cont_btn != null:
				cont_btn.pressed.emit()
				get_viewport().set_input_as_handled()
				return
			var chest_btn := _modal_vbox.find_child("ChestContinueBtn", true, false) as Button
			if chest_btn != null:
				chest_btn.pressed.emit()
				get_viewport().set_input_as_handled()
				return
			var treas_btn := _modal_vbox.find_child("TreasureContinueBtn", true, false) as Button
			if treas_btn != null:
				treas_btn.pressed.emit()
				get_viewport().set_input_as_handled()
				return
			var cancel_btn := _modal_vbox.find_child("RetreatCancelBtn", true, false) as Button
			if cancel_btn != null:
				cancel_btn.pressed.emit()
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
		if _draft_overlay != null and _draft_overlay.visible:
			if kev.keycode == KEY_1 or kev.keycode == KEY_KP_1:
				if _active_draft_choices.size() >= 1:
					_on_draft_choice_picked(_active_draft_choices[0])
					get_viewport().set_input_as_handled()
			elif kev.keycode == KEY_2 or kev.keycode == KEY_KP_2:
				if _active_draft_choices.size() >= 2:
					_on_draft_choice_picked(_active_draft_choices[1])
					get_viewport().set_input_as_handled()
			elif kev.keycode == KEY_3 or kev.keycode == KEY_KP_3:
				if _active_draft_choices.size() >= 3:
					_on_draft_choice_picked(_active_draft_choices[2])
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
	for s_i in range(run.active_skills.size()):
		var sk: Dictionary = run.active_skills[s_i]
		skills_payload.append({
			"id": str(sk.id),
			"charge": int(sk.charge),
			"max_charge": int(sk.max_charge),
			"ready": run.can_cast_skill(s_i)
		})
	var enemy_rects_global: Array = []
	if current_screen == "combat" and _arena_view != null:
		var agpos := _arena_view.get_global_rect().position
		for er_local: Rect2 in _arena_view._enemy_rects:
			enemy_rects_global.append(_rect_arr(Rect2(agpos + er_local.position, er_local.size)))
	var payload := {
		"screen": current_screen,
		"drawer_open": _active_drawer,
		"modal_open": _modal_root.visible or (_draft_overlay != null and _draft_overlay.visible),
		"draft_open": _draft_overlay != null and _draft_overlay.visible,
		"toast_visible": _toast_panel.visible if _toast_panel != null else false,
		"toast_text": _toast_text if (_toast_panel != null and _toast_panel.visible) else "",
		"draft_card_rects": _draft_overlay.get_card_global_rects() if (_draft_overlay != null and _draft_overlay.visible) else [],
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
		"is_trial": run.is_trial_mode,
		"trial_total_damage": run.trial_total_damage,
		"trial_last_damage": run.trial_last_attack_damage,
		"skills": skills_payload,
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
		"trial_rect": _rect_arr(_hub_trial_btn.get_global_rect()) if is_instance_valid(_hub_trial_btn) else [],
		"hero_btn_rect": _rect_arr(_hub_hero_btn.get_global_rect()) if is_instance_valid(_hub_hero_btn) else [],
		"sanctum_btn_rect": _rect_arr(_hub_sanctum_btn.get_global_rect()) if is_instance_valid(_hub_sanctum_btn) else [],
		"combat_build_btn_rect": _rect_arr(_combat_build_btn.get_global_rect()) if is_instance_valid(_combat_build_btn) else [],
		"drawer_close_rect": _rect_arr((_drawer_card.find_child("DrawerCloseBtn", true, false) as Control).get_global_rect()) if (_drawer_root.visible and _drawer_card.find_child("DrawerCloseBtn", true, false) != null) else [],
		"available_nodes": run.map_state.get("available_ids", []) if not run.map_state.is_empty() else [],
		"node_rects": node_rects,
		"map_zoom": _map_view.get_zoom() if (_map_view != null and current_screen == "map") else 1.0,
		"map_pan": [_map_view.get_pan().x, _map_view.get_pan().y] if (_map_view != null and current_screen == "map") else [0.0, 0.0],
		"map_revealing": _map_view.is_revealing() if (_map_view != null and current_screen == "map") else false,
		"map_reveal_phase": _map_view.get_reveal_phase() if (_map_view != null and current_screen == "map") else "idle",
		"board_grid_rect": board_grid_rect,
		"board_rows": run.board.ROWS,
		"board_cols": run.board.COLS,
		"hint_cells": hint_cells,
		"trial_3d_active": _trial_3d_stage != null and _trial_3d_stage.is_stage_active()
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
	if _trial_3d_stage != null:
		_trial_3d_stage.set_active(screen_name == "combat" and run.is_trial_mode)
	_sync_overlay_input_trap()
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
	_tooltip_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tooltip_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_tooltip_panel.add_theme_stylebox_override("panel", Hades.parchment_panel(12.0, 8.0))
	_tooltip_panel.hide()
	add_child(_tooltip_panel)

	var tv := VBoxContainer.new()
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	tv.add_theme_constant_override("separation", 3)
	_tooltip_panel.add_child(tv)

	_tooltip_title_lbl = Hades.make_label("", 12, Color("#4a1812"), true)
	_tooltip_title_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	_tooltip_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(_tooltip_title_lbl)

	_tooltip_body_lbl = Hades.make_label("", 11, Hades.INK_SEPIA)
	_tooltip_body_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	_tooltip_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(_tooltip_body_lbl)


func _show_tooltip(title: String, body: String, anchor_global: Vector2) -> void:
	if _tooltip_panel == null or title.is_empty():
		return
	# Fix Godot 4 Label autowrap height blowup: explicitly set Label widths BEFORE computing minimum size
	# so TextServer never wraps 1-char-per-line at width=0!
	var tw := minf(size.x - 24.0, 224.0)
	var inner_w := maxf(120.0, tw - 24.0)
	_tooltip_title_lbl.custom_minimum_size = Vector2(inner_w, 0.0)
	_tooltip_title_lbl.size = Vector2(inner_w, 0.0)
	_tooltip_title_lbl.text = title
	_tooltip_body_lbl.custom_minimum_size = Vector2(inner_w, 0.0)
	_tooltip_body_lbl.size = Vector2(inner_w, 0.0)
	_tooltip_body_lbl.text = body

	_tooltip_panel.custom_minimum_size = Vector2(tw, 0.0)
	_tooltip_panel.size = Vector2(tw, 0.0)
	_tooltip_panel.show()
	_position_tooltip(tw, anchor_global)
	_position_tooltip.call_deferred(tw, anchor_global)
	_publish_state()


func _position_tooltip(tw: float, anchor_global: Vector2) -> void:
	if _tooltip_panel == null or not _tooltip_panel.visible:
		return
	var min_sz := _tooltip_panel.get_combined_minimum_size()
	var est_h := clampf(min_sz.y, 56.0, minf(size.y - 24.0, 220.0))
	_tooltip_panel.size = Vector2(tw, est_h)
	var px := clampf(anchor_global.x - tw * 0.5, 10.0, maxf(10.0, size.x - tw - 10.0))
	var py := anchor_global.y + 16.0
	if py + est_h > size.y - 10.0:
		py = maxf(10.0, anchor_global.y - est_h - 14.0)
	_tooltip_panel.position = Vector2(px, py)


func _hide_tooltip() -> void:
	if _tooltip_panel != null and _tooltip_panel.visible:
		_tooltip_panel.hide()
		_publish_state()


func _build_toast_ui() -> void:
	## Non-blocking antique-brass feedback banner for instant-resolved actions (Shrine, Event, Treasure, Auto-Loot).
	## Eliminates forced "继续 / 返回地图" confirmation clicks while keeping every reward crystal clear!
	_toast_panel = PanelContainer.new()
	_toast_panel.name = "SanctumToast"
	_toast_panel.z_index = 85
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_toast_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1e1813", 0.96)
	sb.border_color = Color("#d8a852", 0.92)
	sb.set_border_width_all(2)
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color("#050403", 0.70)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 14
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_toast_panel.add_theme_stylebox_override("panel", sb)
	_toast_panel.hide()
	add_child(_toast_panel)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	_toast_panel.add_child(row)

	_toast_icon_rect = TextureRect.new()
	_toast_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_toast_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_toast_icon_rect.custom_minimum_size = Vector2(18, 18)
	_toast_icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_toast_icon_rect)

	_toast_lbl = Hades.make_label("", 13, Hades.INK_IVORY, false)
	_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(_toast_lbl)


func _show_toast(message: String, icon_tex: Texture2D = ICON_STAR, accent: Color = Hades.GOLD, duration: float = 2.8) -> void:
	if _toast_panel == null or message.is_empty():
		return
	_toast_text = message
	var sb := _toast_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = Color(accent.r, accent.g, accent.b, 0.92)
	if _toast_icon_rect != null:
		_toast_icon_rect.texture = icon_tex
		_toast_icon_rect.visible = icon_tex != null
	var max_w := clampf(size.x - 36.0, 220.0, 520.0)
	var text_w := maxf(140.0, max_w - (58.0 if icon_tex != null else 32.0))
	_toast_lbl.custom_minimum_size = Vector2(0.0, 0.0)
	_toast_lbl.add_theme_color_override("font_color", Hades.INK_IVORY)
	_toast_lbl.text = message
	var natural_w := Hades.BODY_FONT.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var lbl_w := minf(text_w, ceilf(natural_w) + 8.0)
	_toast_lbl.custom_minimum_size = Vector2(lbl_w, 0.0)
	_toast_lbl.size = Vector2(lbl_w, 0.0)
	var box_w := minf(max_w, lbl_w + (58.0 if icon_tex != null else 34.0))
	_toast_panel.custom_minimum_size = Vector2(box_w, 0.0)
	_toast_panel.size = Vector2(box_w, 0.0)
	_toast_panel.show()
	var target_y := _toast_target_y()
	_position_toast(box_w, true)
	_position_toast.call_deferred(box_w, false)
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	if not is_inside_tree():
		_toast_panel.position.y = target_y
		_toast_panel.modulate.a = 1.0
		_publish_state()
		return
	if reduced_motion:
		_toast_panel.position.y = target_y
		_toast_panel.modulate.a = 1.0
		_toast_tween = create_tween()
		_toast_tween.tween_interval(duration)
		_toast_tween.tween_callback(_hide_toast)
	else:
		_toast_panel.position.y = target_y - 10.0
		_toast_panel.modulate.a = 0.0
		_toast_tween = create_tween()
		_toast_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_toast_tween.parallel().tween_property(_toast_panel, "position:y", target_y, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_toast_tween.tween_interval(duration)
		_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_toast_tween.tween_callback(_hide_toast)
	_publish_state()


func _toast_target_y() -> float:
	return 56.0 if current_screen != "hub" else 62.0


func _position_toast(box_w: float, reset_y: bool = true) -> void:
	if _toast_panel == null or not _toast_panel.visible:
		return
	var min_h := clampf(_toast_panel.get_combined_minimum_size().y, 34.0, 120.0)
	_toast_panel.size = Vector2(box_w, min_h)
	var py := _toast_target_y() if reset_y else _toast_panel.position.y
	_toast_panel.position = Vector2(maxf(12.0, (size.x - box_w) * 0.5), py)


func _hide_toast() -> void:
	_toast_text = ""
	if _toast_panel != null and _toast_panel.visible:
		_toast_panel.hide()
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
	for b in [_hub_sound_btn, _map_sound_btn]:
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
	for edge in ["left", "right", "top"]:
		margin.add_theme_constant_override("margin_" + edge, 14)
	margin.add_theme_constant_override("margin_bottom", 24)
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
	dock.custom_minimum_size = Vector2(460, 0)
	dock_center.add_child(dock)

	# Primary Launch Row: [开始征程 (Main CTA)] + [试炼 (Endless Damage Sandbox!)]
	var launch_row := HBoxContainer.new()
	launch_row.add_theme_constant_override("separation", 8)
	dock.add_child(launch_row)

	_hub_start_btn = Button.new()
	_hub_start_btn.name = "StartRunButton"
	_hub_start_btn.text = "开始征程"
	_hub_start_btn.icon = ICON_SWORD
	_hub_start_btn.expand_icon = true
	_hub_start_btn.add_theme_constant_override("icon_max_width", 22)
	_hub_start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hub_start_btn.size_flags_stretch_ratio = 2.0
	_hub_start_btn.custom_minimum_size = Vector2(0, 52)
	Hades.style_button(_hub_start_btn, Hades.CRIMSON, true)
	_hub_start_btn.add_theme_font_size_override("font_size", 18)
	_hub_start_btn.pressed.connect(func() -> void:
		audio.play_level_up()
		_pending_map_reveal_node_id = ""
		run.start_run(meta, meta.selected_hero, meta.selected_ascension)
		if _board_view != null:
			_board_view.reset_run_hint_state()
		_show_screen("map"))
	launch_row.add_child(_hub_start_btn)

	_hub_trial_btn = Button.new()
	_hub_trial_btn.name = "StartTrialButton"
	_hub_trial_btn.text = "试炼"
	_hub_trial_btn.icon = ICON_FLAME
	_hub_trial_btn.expand_icon = true
	_hub_trial_btn.add_theme_constant_override("icon_max_width", 20)
	_hub_trial_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hub_trial_btn.size_flags_stretch_ratio = 1.0
	_hub_trial_btn.custom_minimum_size = Vector2(128, 52)
	Hades.style_button(_hub_trial_btn, Hades.GOLD, true)
	_hub_trial_btn.add_theme_font_size_override("font_size", 17)
	_hub_trial_btn.pressed.connect(func() -> void:
		audio.play_level_up()
		_start_trial_combat())
	launch_row.add_child(_hub_trial_btn)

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
		audio.play_parchment()
		if run.floors_cleared == 0:
			# Zero progress to lose on floor 0 — return immediately with zero confirmation dialog!
			_show_screen("hub")
		else:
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
	_map_view.reduced_motion = reduced_motion
	_map_view.node_selected.connect(_on_map_node_selected)
	_map_view.layout_settled.connect(_publish_state)
	_map_view.reveal_step_cue.connect(func(cue: String, step_idx: int) -> void:
		audio.play_map_reveal_cue(cue, step_idx))
	_map_view.reveal_finished.connect(_publish_state)
	map_holder.add_child(_map_view)


func _refresh_map() -> void:
	_refresh_sound_buttons()
	var act_def: Dictionary = Catalog.ACTS[clampi(run.act_index - 1, 0, Catalog.ACTS.size() - 1)]
	var asc_sfx := (" · 进阶 %d" % run.ascension) if run.ascension > 0 else ""
	_map_header_lbl.text = str(act_def.name) + asc_sfx
	_map_stats_lbl.text = "生命 %d/%d · %d 金 · Lv%d" % [run.hp, run.max_hp, run.gold, run.level]
	_map_build_btn.text = "构筑 (%d)" % (run.active_skills.size() + run.weapons.size() + run.passives.size() + run.relics.size())
	var reveal_id := _pending_map_reveal_node_id
	_pending_map_reveal_node_id = ""
	_map_view.set_map(run.map_state, run.act_index, reveal_id)
	_publish_state.call_deferred()


func _start_trial_combat() -> void:
	_pending_map_reveal_node_id = ""
	run.start_trial(meta, meta.selected_hero)
	_pending_swap_report.clear()
	_combat_finishing_lock = false
	_board_view.input_enabled = true
	_board_view.reset_run_hint_state()
	run.defer_board_refill = true
	_board_view.run_ref = run
	_board_view.bind(run.board)
	_arena_view.bind(run)
	_show_screen("combat")


func _on_map_node_selected(node_id: String) -> void:
	if _map_view != null and _map_view.is_revealing():
		return
	audio.play_parchment()
	var res := run.enter_map_node(node_id)
	if not bool(res.get("ok", false)):
		return
	_pending_map_reveal_node_id = node_id
	match str(res.screen):
		"combat":
			_pending_swap_report.clear()
			_combat_finishing_lock = false
			_board_view.input_enabled = true
			run.defer_board_refill = true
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
			_present_treasure_rewards(res)


# ==============================================================================
# 3. COMBAT ARENA (Pure Play Surface — Build tucked into on-demand Drawer!)
# ==============================================================================

func _build_combat_ui() -> void:
	_combat_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_combat_root)

	# Full-screen painted dark-fantasy dungeon scene spanning behind Top Bar, Combatants, AND the Match-3 Board!
	# Mirrors Slay the Spire 2: one continuous atmospheric room from top to bottom (zero split black/brick cutoff!).
	_combat_bg_art = TextureRect.new()
	_combat_bg_art.name = "CombatSceneBackdrop"
	_combat_bg_art.texture = load(str(Catalog.ACTS[0].backdrop))
	_combat_bg_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_combat_bg_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_combat_bg_art.modulate = Color(0.98, 0.96, 0.92, 1.0)
	_combat_bg_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combat_bg_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_combat_root.add_child(_combat_bg_art)

	# Real-time 3D Trial Sanctum Arena (activated strictly in Trial Mode "试炼", replacing the 2D painted backdrop!)
	_trial_3d_stage = Trial3DStage.new()
	_combat_root.add_child(_trial_3d_stage)

	# Subtle top/bottom atmospheric depth gradient so the HUD & floating 8x8 rune board sit naturally in the dungeon!
	var scene_grad := TextureRect.new()
	scene_grad.name = "CombatSceneVignette"
	var gtex := GradientTexture2D.new()
	gtex.width = 16
	gtex.height = 128
	gtex.fill = GradientTexture2D.FILL_LINEAR
	gtex.fill_from = Vector2(0.5, 0.0)
	gtex.fill_to = Vector2(0.5, 1.0)
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.12, 0.45, 0.78, 1.0])
	gr.colors = PackedColorArray([
		Color("#0c0907", 0.44),
		Color("#0c0907", 0.02),
		Color("#0c0907", 0.08),
		Color("#0a0806", 0.28),
		Color("#080604", 0.48)
	])
	gtex.gradient = gr
	scene_grad.texture = gtex
	scene_grad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene_grad.stretch_mode = TextureRect.STRETCH_SCALE
	scene_grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene_grad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_combat_root.add_child(scene_grad)

	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 0)
	_combat_root.add_child(v)

	# Translucent floating StS2 Top Combat Bar letting the dungeon architecture breathe behind it
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", Hades.quiet_bar(Color("#15110e", 0.76), Color("#7d633d", 0.65)))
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
		if run.is_trial_mode or (run.floors_cleared <= 1 and run.total_matches_in_battle == 0):
			# Trial mode or untouched first fight has zero progress at risk — return immediately!
			_show_screen("hub")
		else:
			_open_retreat_confirm_modal())
	trow.add_child(retreat_btn)

	_combat_top_lbl = Hades.make_label("", 13, Hades.INK_IVORY)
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

	# LAYERED FULL-SCREEN COMBAT STAGE:
	# ArenaView fills the full play area below the top bar so Hero & Enemies stand solidly on the
	# dungeon ground line (~50% screen Y, flanking the 8x8 board's left & right shoulders!);
	# Match3BoardView sits layered in the foreground (only capturing input inside its stone tablet!)
	# so the board naturally overlaps a slight bottom-corner sliver of the combatants just like hand cards in StS2!
	var play_stage := Control.new()
	play_stage.name = "CombatPlayStage"
	play_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	play_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(play_stage)

	_arena_view = ArenaView.new()
	_arena_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_arena_view.enemy_targeted.connect(func(_idx: int) -> void: audio.play_select())
	_arena_view.impact_landed.connect(func(tier: String, is_enemy: bool, blocked_only: bool, hit_idx: int) -> void:
		audio.play_impact(tier, is_enemy, blocked_only, hit_idx)
		if _trial_3d_stage != null and _trial_3d_stage.is_stage_active():
			_trial_3d_stage.trigger_impact_reaction(tier))
	_arena_view.combat_fx_settled.connect(_on_arena_combat_fx_settled)
	_arena_view.tooltip_requested.connect(_show_tooltip)
	_arena_view.tooltip_cleared.connect(_hide_tooltip)
	play_stage.add_child(_arena_view)

	_board_view = BoardView.new()
	_board_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board_view.layout_changed.connect(func(gr: Rect2) -> void:
		if _arena_view != null:
			_arena_view.set_board_rect(gr)
		_sync_trial_3d_grounding())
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
	_board_view.resized.connect(func() -> void:
		_board_view._compute_layout()
		if _arena_view != null:
			_arena_view.set_board_rect(_board_view._grid_rect)
		_sync_trial_3d_grounding()
		_publish_state())
	play_stage.add_child(_board_view)


func _process(_delta: float) -> void:
	if _trial_3d_stage != null and _trial_3d_stage.is_stage_active():
		_sync_trial_3d_grounding()


func _sync_trial_3d_grounding() -> void:
	if _trial_3d_stage == null or not _trial_3d_stage.is_stage_active() or _arena_view == null:
		return
	var anchors: Dictionary = _arena_view.get_fighter_ground_anchors_global()
	_trial_3d_stage.sync_fighter_anchors(anchors.hero_feet, anchors.enemy_feet, float(anchors.ground_y))


func _on_resized() -> void:
	var is_landscape := size.x > size.y * 1.15
	if _hub_hero_portrait != null:
		# HD 640p viewport (Desktop 1024x640, Mobile 640x1385) -> tall dramatic StS2 hero showcase!
		var ps := 196.0 if size.y >= 760.0 else (178.0 if size.x >= 800.0 else 148.0)
		_hub_hero_portrait.custom_minimum_size = Vector2(ps, ps)
	if _arena_view != null and _board_view != null:
		_board_view._compute_layout()
		_arena_view.set_board_rect(_board_view._grid_rect)
		_sync_trial_3d_grounding()
	if _drawer_root != null and _drawer_root.visible:
		_size_drawer_card()
	if _modal_root != null and _modal_root.visible:
		_size_modal_card(660.0 if is_landscape else 520.0)
	if _toast_panel != null and _toast_panel.visible:
		_position_toast(_toast_panel.size.x, true)


func _refresh_combat_ui() -> void:
	_refresh_sound_buttons()
	var use_3d_trial := current_screen == "combat" and run.is_trial_mode and _trial_3d_stage != null
	if _trial_3d_stage != null:
		_trial_3d_stage.set_active(use_3d_trial)
	var act_def: Dictionary = Catalog.ACTS[clampi(run.act_index - 1, 0, Catalog.ACTS.size() - 1)]
	if _combat_bg_art != null:
		_combat_bg_art.visible = not use_3d_trial
		var bg_path := str(act_def.backdrop)
		if _combat_bg_art.texture == null or _combat_bg_art.texture.resource_path != bg_path:
			_combat_bg_art.texture = load(bg_path)
	var narrow := size.x < 680.0
	var status_parts: Array[String] = []
	if run.is_trial_mode:
		status_parts.append("试炼场")
	if run.battle_wave_total > 1:
		status_parts.append("%d/%d波" % [run.battle_wave_index, run.battle_wave_total])
	if run.heat_level > 0:
		status_parts.append(("热×%d" if narrow else "热度×%d") % run.heat_level)
	if run.is_last_stand():
		status_parts.append("绝境！" if not narrow else "绝境!")
	_combat_top_lbl.text = " · ".join(status_parts)
	_combat_top_lbl.add_theme_color_override("font_color", Hades.CRIMSON if run.is_last_stand() else (Hades.INK_IVORY if run.heat_level < 3 else Color("#f2a649")))
	if _combat_gold_lbl != null:
		_combat_gold_lbl.text = str(run.gold)
	_combat_build_btn.text = "构筑 (%d)" % (run.active_skills.size() + run.weapons.size() + run.passives.size() + run.relics.size())

	_board_view._compute_layout()
	_arena_view.set_board_rect(_board_view._grid_rect)
	_sync_trial_3d_grounding()
	_sync_trial_3d_grounding.call_deferred()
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
		if not rep.get("extra_board_cleared", []).is_empty():
			_board_view.play_extra_clear_vfx(rep.extra_board_cleared)
		if not rep.get("extra_board_transmuted", []).is_empty():
			_board_view.play_transmute_vfx(rep.extra_board_transmuted)
		if not rep.get("extra_board_special_forged", []).is_empty():
			_board_view.play_special_forge_vfx(rep.extra_board_special_forged)
		_board_view.trigger_external_board_refill()
		if not rep.get("extra_board_transmuted", []).is_empty() and not bool(rep.get("combat_won", false)) and not bool(rep.get("run_defeated", false)):
			_board_view.check_external_auto_matches()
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
	if _trial_3d_stage != null and _trial_3d_stage.is_stage_active():
		_trial_3d_stage.trigger_match_reaction(dominant_color, cleared_count, wave_index)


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

	var live_busy: Dictionary = _board_view._collect_busy_cells(false) if _board_view != null else {}
	var report := run.resolve_match_payload(wave_payload, is_player_swap, live_busy)
	if not bool(report.get("valid", false)):
		return
	var swap_res: Dictionary = report.swap
	# Charge-break audio now fires causally on impact contact via `_arena_view.impact_landed("charge_break")`!
	if not report.get("doom_exploded_positions", []).is_empty():
		_board_view.play_doom_detonation_fx(report.doom_exploded_positions)
	if not report.get("extra_board_cleared", []).is_empty() and _board_view != null:
		_board_view.play_extra_clear_vfx(report.extra_board_cleared)
	if not report.get("extra_board_transmuted", []).is_empty() and _board_view != null:
		_board_view.play_transmute_vfx(report.extra_board_transmuted)
	if not report.get("extra_board_special_forged", []).is_empty() and _board_view != null:
		_board_view.play_special_forge_vfx(report.extra_board_special_forged)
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
	## Celebratory Stage-Clear Settlement Panel (inspired by Montezuma's LEVEL COMPLETED scroll,
	## rendered in Sanctum of Runes' antique parchment & brass craft!):
	## - Auto-collects guaranteed Gold, Shards, Elite/Boss Relics, and Chest rewards (zero chore clicking!).
	## - If a Mythic Super-Weapon awakened, shows the Evolution spotlight first, then presents the unified Settlement Panel.
	## - Every cleared combat room ALWAYS pops a crisp, gratifying Stage-Clear Settlement Panel summarizing
	##   battle performance (Damage, Gems Cleared, Best Combo, Act Progress) + received rewards + optional Skill offer
	##   + a single primary "继续" CTA (also dismissible via Enter / Esc / outside click!).
	var extra_relics: Array[Dictionary] = []
	var chest_gold_sum := 0
	while run.pending_chest_evolutions > 0:
		var chest := run.open_victory_chest()
		var evo_dict: Dictionary = chest.get("evolution", {})
		var relic_dict: Dictionary = chest.get("relic", {})
		if not evo_dict.is_empty():
			audio.play_evolution()
			_open_chest_modal(chest)
			return
		audio.play_chest()
		if not relic_dict.is_empty():
			extra_relics.append(relic_dict)
		chest_gold_sum += int(chest.get("gold", 0))
	if run.run_victorious:
		audio.play_victory()
		_open_run_end_modal(true)
		return
	var loot: Dictionary = run.last_victory_loot
	loot["claimed_gold"] = true
	loot["chest_gold_bonus"] = chest_gold_sum
	var claimed_relics: Array[Dictionary] = []
	for er: Dictionary in extra_relics:
		claimed_relics.append(er)
	var loot_relic: Dictionary = loot.get("relic", {})
	if not loot_relic.is_empty() and not bool(loot.get("claimed_relic", false)):
		run.add_relic(str(loot_relic.id))
		loot["claimed_relic"] = true
		claimed_relics.append(loot_relic)
	elif not loot_relic.is_empty():
		claimed_relics.append(loot_relic)
	audio.play_milestone()
	_open_victory_banner_modal(claimed_relics, chest_gold_sum)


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
	_sync_overlay_input_trap()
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
	_sync_overlay_input_trap()
	if _board_view != null and not _modal_root.visible and (_draft_overlay == null or not _draft_overlay.visible) and not _combat_finishing_lock:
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
		_drawer_vbox.remove_child(c)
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
				_refresh_hub()
				_close_drawer())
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
					_refresh_hub()
					_close_drawer()
					_show_toast("已解锁并出战「%s」" % str(h.name), ICON_CROWN, Hades.GOLD, 2.4))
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
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			# Clicking outside dismissible modals closes immediately without hunting for a button!
			var cancel_b := _modal_vbox.find_child("RetreatCancelBtn", true, false) as Button
			if cancel_b != null:
				cancel_b.pressed.emit()
				shade.accept_event()
				return
			var shop_leave := _modal_vbox.find_child("ShopLeaveBtn", true, false) as Button
			if shop_leave != null:
				shop_leave.pressed.emit()
				shade.accept_event()
				return
			var vic_btn := _modal_vbox.find_child("VictoryMapBtn", true, false) as Button
			if vic_btn != null:
				vic_btn.pressed.emit()
				shade.accept_event()
				return
			var chest_btn := _modal_vbox.find_child("ChestContinueBtn", true, false) as Button
			if chest_btn != null:
				chest_btn.pressed.emit()
				shade.accept_event()
				return
			var treas_btn := _modal_vbox.find_child("TreasureContinueBtn", true, false) as Button
			if treas_btn != null:
				treas_btn.pressed.emit()
				shade.accept_event()
				return)
	_modal_root.add_child(shade)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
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


func _build_draft_overlay_ui() -> void:
	_draft_overlay = DraftOverlay.new()
	_draft_overlay.name = "SanctumDraftOverlay"
	_draft_overlay.z_index = 55
	_draft_overlay.hide()
	_draft_overlay.card_hovered.connect(func(_idx: int) -> void: audio.play_select())
	_draft_overlay.choice_picked.connect(_on_draft_choice_picked)
	_draft_overlay.choice_banished.connect(func(cid: String) -> void:
		audio.play_click()
		if run.banish_draft_choice(cid):
			_open_draft_modal())
	_draft_overlay.reroll_requested.connect(func() -> void:
		audio.play_click()
		var rolled := run.try_reroll_draft()
		if not rolled.is_empty():
			_active_draft_choices = rolled
			_render_draft_modal())
	add_child(_draft_overlay)


func _on_draft_choice_picked(ch: Dictionary) -> void:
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
		elif _pending_after_modal == "shop":
			_pending_after_modal = ""
			_open_shop_modal()
		elif _pending_after_modal == "map":
			_pending_after_modal = ""
			_show_screen("map")


func _set_screen_interactive(root_ctrl: Control, enabled: bool) -> void:
	if root_ctrl == null:
		return
	root_ctrl.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if enabled else Control.FOCUS_BEHAVIOR_DISABLED
	root_ctrl.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED if enabled else Control.MOUSE_BEHAVIOR_DISABLED


func _sync_overlay_input_trap() -> void:
	## Game UI/UX focus-trap guardrail: when any Drawer, Modal, or Draft overlay is open,
	## prevent keyboard/gamepad focus & mouse events from leaking into the active screen behind it!
	var covered := (_drawer_root != null and _drawer_root.visible) or (_modal_root != null and _modal_root.visible) or (_draft_overlay != null and _draft_overlay.visible)
	_set_screen_interactive(_hub_root, current_screen == "hub" and not covered)
	_set_screen_interactive(_map_root, current_screen == "map" and not covered)
	_set_screen_interactive(_combat_root, current_screen == "combat" and not covered)


func _open_modal_shell(max_w: float = 540.0) -> void:
	_hide_tooltip()
	_close_drawer(false)
	if _draft_overlay != null:
		_draft_overlay.close_draft()
	for c in _modal_vbox.get_children():
		_modal_vbox.remove_child(c)
		c.queue_free()
	_size_modal_card(max_w)
	_board_view.input_enabled = false
	_modal_root.show()
	_sync_overlay_input_trap()
	if not reduced_motion and is_inside_tree():
		_modal_card.modulate.a = 0.0
		var mt := create_tween()
		mt.tween_property(_modal_card, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		_modal_card.modulate.a = 1.0
	_publish_state()


func _close_modal() -> void:
	_modal_root.hide()
	if _draft_overlay != null:
		_draft_overlay.close_draft()
	_board_view.input_enabled = true
	_sync_overlay_input_trap()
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


func _render_draft_modal() -> void:
	_hide_tooltip()
	_close_drawer(false)
	_modal_root.hide()
	_board_view.input_enabled = false
	_draft_overlay.open_draft(run.level, _active_draft_choices, run.rerolls_left, run.banishes_left)
	_sync_overlay_input_trap()
	_publish_state()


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
	cont.grab_focus.call_deferred()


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
	## Error-prevention guardrail (Nielsen H5): only shown when abandoning real mid-run progress!
	_open_modal_shell(440.0)
	var is_combat := current_screen == "combat"
	_modal_vbox.add_child(_make_modal_header("返回圣殿？" if not is_combat else "暂离当前战斗？", ICON_SANCTUM, Hades.GOLD))
	var note := Hades.make_label("返回圣殿将中止本次尖塔征途，已获得的星辰碎片会永久保留。", 13, Hades.INK_IVORY)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_vbox.add_child(note)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_modal_vbox.add_child(row)

	var stay := Button.new()
	stay.name = "RetreatCancelBtn"
	stay.text = "继续战斗" if is_combat else "留在尖塔"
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


func _finish_victory_return(toast_msg: String = "") -> void:
	_close_modal()
	var adv := run.advance_after_victory()
	if str(adv.screen) == "victory":
		audio.play_victory()
		_open_run_end_modal(true)
	else:
		_show_screen("map")
		var final_toast := toast_msg
		if int(adv.get("new_act", 0)) > 0:
			var act_msg := "进入第 %d 章 · 生命恢复 30%%" % int(adv.new_act)
			final_toast = (final_toast + " · " + act_msg) if not final_toast.is_empty() else act_msg
		if not final_toast.is_empty():
			_show_toast(final_toast, ICON_CROWN, Hades.GOLD, 2.8)


func _make_settlement_stat_row(label_text: String, value_text: String, icon_tex: Texture2D, value_col: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	var lbl := Hades.make_label(label_text, 13, Color("#5a4126"), false)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	lbl.custom_minimum_size = Vector2(78, 0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(lbl)
	var val := Hades.make_label(value_text, 16, value_col, true)
	val.add_theme_color_override("font_shadow_color", Color("#f2e4c4", 0.55))
	val.custom_minimum_size = Vector2(82, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(val)
	if icon_tex != null:
		var ico := TextureRect.new()
		ico.texture = icon_tex
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.custom_minimum_size = Vector2(18, 18)
		ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ico)
	return row


func _open_victory_banner_modal(claimed_relics: Array[Dictionary] = [], chest_gold_bonus: int = 0) -> void:
	## Stage-Clear Settlement Panel (Montezuma "LEVEL COMPLETED" parchment scroll rhythm + Sanctum dark-fantasy craft):
	## Shows clear completion stamp, battle stats (Damage / Gems / Best Combo), auto-collected rewards (Gold / Shards / Relics),
	## Spire Act progress bar, optional 1-click Skill card offer, and a single crisp "继续" CTA!
	_open_modal_shell(460.0)
	var loot: Dictionary = run.last_victory_loot
	var room_gold := int(loot.get("gold", 0)) + chest_gold_bonus
	var room_shards := int(loot.get("shards", 0))
	var dmg_dealt := int(loot.get("damage_dealt", run.battle_damage_dealt))
	var gems_cleared := int(loot.get("gems_cleared", run.battle_gems_cleared))
	var best_combo := maxi(1, int(loot.get("best_combo", run.battle_best_combo)))
	var slain := maxi(1, int(loot.get("enemies_slain", run.battle_enemies_slain)))
	var is_boss := bool(loot.get("is_boss", false))
	var is_elite := int(loot.get("node_type", run.current_node_type)) == SpireMap.NodeType.ELITE

	# 1. Celebratory Title Banner
	var heading := "章首讨伐 · 过关结算" if is_boss else ("精英肃清 · 过关结算" if is_elite else "关卡完成 · 过关结算")
	_modal_vbox.add_child(_make_modal_header(heading, ICON_CROWN, Hades.GOLD))

	# 2. Antique Vellum Settlement Scroll (inspired by Montezuma LEVEL COMPLETED parchment card!)
	var scroll_card := PanelContainer.new()
	scroll_card.name = "VictorySettlementCard"
	scroll_card.add_theme_stylebox_override("panel", Hades.parchment_panel(18.0, 14.0))
	_modal_vbox.add_child(scroll_card)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	scroll_card.add_child(sv)

	# Completion stamp row (check icon + enemies cleared / act floor)
	var stamp_row := HBoxContainer.new()
	stamp_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stamp_row.add_theme_constant_override("separation", 6)
	sv.add_child(stamp_row)
	var chk := TextureRect.new()
	chk.texture = ICON_CHECK
	chk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chk.custom_minimum_size = Vector2(20, 20)
	chk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stamp_row.add_child(chk)
	var floor_in_act := clampi(((run.floors_cleared - 1) % 11) + 1, 1, 11)
	var stamp_lbl := Hades.make_label("第 %d 章 · %d/11 层  ·  击败 %d 敌" % [run.act_index, floor_in_act, slain], 13, Color("#245946"), true)
	stamp_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	stamp_row.add_child(stamp_lbl)

	# Subtle etched sepia divider
	var sep1 := ColorRect.new()
	sep1.color = Color("#7a5c36", 0.42)
	sep1.custom_minimum_size = Vector2(0, 1.5)
	sep1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv.add_child(sep1)

	# Battle performance rows (Damage, Gems Cleared, Best Combo)
	sv.add_child(_make_settlement_stat_row("本战总伤", str(dmg_dealt), ICON_SWORD, Color("#8f1e1a")))
	sv.add_child(_make_settlement_stat_row("消除符石", "%d 颗" % gems_cleared, _gem_icon_cache[0] if not _gem_icon_cache.is_empty() else ICON_STAR, Color("#3a2614")))
	sv.add_child(_make_settlement_stat_row("最高连消", "%d 连" % best_combo, ICON_FLAME, Color("#9a5812")))

	# Auto-collected rewards strip (sunken warm-stone tray inside parchment, like Montezuma's key/chest bar!)
	var reward_tray := PanelContainer.new()
	var rt_sb := StyleBoxFlat.new()
	rt_sb.bg_color = Color("#4a3822", 0.18)
	rt_sb.border_color = Color("#7d5e38", 0.45)
	rt_sb.set_border_width_all(1)
	rt_sb.set_corner_radius_all(6)
	rt_sb.content_margin_left = 12
	rt_sb.content_margin_right = 12
	rt_sb.content_margin_top = 8
	rt_sb.content_margin_bottom = 8
	reward_tray.add_theme_stylebox_override("panel", rt_sb)
	sv.add_child(reward_tray)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	reward_tray.add_child(rv)

	var loot_row := HBoxContainer.new()
	loot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	loot_row.add_theme_constant_override("separation", 18)
	rv.add_child(loot_row)

	# Gold earned (auto-claimed)
	var g_box := HBoxContainer.new()
	g_box.add_theme_constant_override("separation", 5)
	var g_ico := TextureRect.new()
	g_ico.texture = ICON_GOLD
	g_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	g_ico.custom_minimum_size = Vector2(18, 18)
	g_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g_box.add_child(g_ico)
	var g_lbl := Hades.make_label("+%d 金币" % room_gold, 14, Color("#6e4408"), true)
	g_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	g_box.add_child(g_lbl)
	loot_row.add_child(g_box)

	# Shards earned (auto-claimed)
	var s_box := HBoxContainer.new()
	s_box.add_theme_constant_override("separation", 5)
	var s_ico := TextureRect.new()
	s_ico.texture = ICON_SHARD
	s_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	s_ico.custom_minimum_size = Vector2(18, 18)
	s_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s_box.add_child(s_ico)
	var s_lbl := Hades.make_label("+%d 碎片" % room_shards, 14, Color("#245946"), true)
	s_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	s_box.add_child(s_lbl)
	loot_row.add_child(s_box)

	# Remaining HP snapshot
	var hp_box := HBoxContainer.new()
	hp_box.add_theme_constant_override("separation", 5)
	var hp_ico := TextureRect.new()
	hp_ico.texture = ICON_HEART
	hp_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hp_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hp_ico.custom_minimum_size = Vector2(17, 17)
	hp_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_box.add_child(hp_ico)
	var hp_lbl := Hades.make_label("%d/%d" % [run.hp, run.max_hp], 13, Color("#7a1f1c"), true)
	hp_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	hp_box.add_child(hp_lbl)
	loot_row.add_child(hp_box)

	# Auto-equipped Elite / Boss Relics inside the reward tray
	for rel: Dictionary in claimed_relics:
		var rel_lbl := Hades.make_label("★ 已获遗物「%s」— %s" % [str(rel.name), str(rel.desc)], 11, Color("#4b2569"), false)
		rel_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		rel_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rel_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rv.add_child(rel_lbl)

	# 3. Optional Active Rune Skill Card Offer (1-click inscribe returns straight to Map!)
	var loot_skill: Dictionary = loot.get("skill_offer", {})
	var has_skill_offer := not loot_skill.is_empty() and not bool(loot.get("claimed_skill", false))
	if has_skill_offer:
		_modal_vbox.add_child(_make_modal_action_card(
			_skill_icon_cache.get(str(loot_skill.id), ICON_BOLT),
			"额外战利品 · 圣痕「%s」" % str(loot_skill.name),
			str(loot_skill.desc),
			"LootSkillBtn",
			"铭刻并继续",
			Color(loot_skill.get("color", Hades.CRIMSON)), true, false,
			func() -> void:
				audio.play_skill_cast()
				run.add_rune_skill(str(loot_skill.id))
				loot["claimed_skill"] = true
				_finish_victory_return("已铭刻圣痕「%s」" % str(loot_skill.name))
		))

	# 4. Crisp Primary Continue Button (single click -> Spire Map, zero extra chore!)
	var next_btn := Button.new()
	next_btn.name = "VictoryMapBtn"
	next_btn.text = "跳过圣痕 · 继续" if has_skill_offer else "继续"
	next_btn.icon = ICON_SWORD
	next_btn.expand_icon = true
	next_btn.add_theme_constant_override("icon_max_width", 18)
	next_btn.custom_minimum_size = Vector2(0, 44)
	Hades.style_button(next_btn, Hades.GOLD if not has_skill_offer else Hades.BORDER_BRONZE, not has_skill_offer, false)
	next_btn.pressed.connect(func() -> void:
		audio.play_parchment()
		_finish_victory_return())
	_modal_vbox.add_child(next_btn)
	next_btn.grab_focus.call_deferred()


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
	var first_enabled_btn: Button = null
	for ch: Dictionary in _active_event.choices:
		var choice_ref: Dictionary = ch
		var raw_lbl := str(ch.label)
		var parts := raw_lbl.split(" — ", true, 1)
		var c_title := parts[0]
		var c_desc := parts[1] if parts.size() > 1 else ""
		var needs_gold := str(ch.get("action", "")) in ["gold_for_upgrade", "gold_for_relic_shards", "gold_for_skill", "fountain_bless"]
		var gold_cost := int(ch.get("cost", 0))
		var cant_afford := needs_gold and run.gold < gold_cost
		var card := _make_modal_action_card(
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
					if not outcome.is_empty():
						_show_toast(outcome, ICON_ORACLE, Hades.GOLD, 2.6)
				else:
					_close_modal()
					_show_screen("map")
					_show_toast(outcome, ICON_ORACLE, Hades.GOLD, 3.0)
		)
		_modal_vbox.add_child(card)
		if first_enabled_btn == null and not cant_afford:
			first_enabled_btn = card.find_child("EventChoice_%d" % c_idx, true, false) as Button
		c_idx += 1
	if first_enabled_btn != null:
		first_enabled_btn.grab_focus.call_deferred()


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
	var first_btn: Button = null
	for opt in opts:
		var opt_id := str(opt[0])
		var opt_col: Color = opt[2]
		var opt_ico: Texture2D = opt[3]
		var b := Button.new()
		b.name = "ShrineOpt_" + opt_id
		b.text = str(opt[1])
		b.icon = opt_ico
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 18)
		b.custom_minimum_size = Vector2(0, 46)
		Hades.style_button(b, opt_col, evo_ready and opt_id == "evolve", false)
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(func() -> void:
			audio.play_level_up()
			var outcome := run.resolve_shrine(opt_id)
			if run.pending_level_ups > 0:
				_pending_after_modal = "map"
				_open_draft_modal()
			else:
				_close_modal()
				_show_screen("map")
				_show_toast(outcome, opt_ico, opt_col, 2.8))
		_modal_vbox.add_child(b)
		if first_btn == null:
			first_btn = b
	if first_btn != null:
		first_btn.grab_focus.call_deferred()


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
				var res_msg := run.buy_shop_item(it_ref)
				if run.pending_level_ups > 0:
					# Return to Shop if player can still afford another item, otherwise return straight to Map!
					var can_buy_more := false
					for other_it: Dictionary in _active_shop_stock:
						if not bool(other_it.get("bought", false)) and run.gold >= int(other_it.price):
							can_buy_more = true
							break
					_pending_after_modal = "shop" if can_buy_more else "map"
					_open_draft_modal()
				else:
					_open_shop_modal()
					if not res_msg.is_empty():
						_show_toast(res_msg, ico, accent, 2.2)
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
	leave.grab_focus.call_deferred()


func _present_treasure_rewards(res: Dictionary) -> void:
	## Treasure rewards are already auto-granted on entry — skip the passive "返回地图" modal
	## unless a Mythic Super-Weapon Evolution awakened!
	var evo_dict: Dictionary = res.get("evolution", {})
	if not evo_dict.is_empty():
		audio.play_evolution()
		_open_treasure_modal(res)
		return
	var parts: Array[String] = ["圣殿秘宝库"]
	var relic_dict: Dictionary = res.get("relic", {})
	if not relic_dict.is_empty():
		parts.append("获得遗物「%s」" % str(relic_dict.name))
	if int(res.get("shards", 0)) > 0:
		parts.append("+%d 碎片" % int(res.shards))
	_show_screen("map")
	_show_toast(" · ".join(parts), ICON_SANCTUM, Hades.GOLD, 3.2)


func _open_treasure_modal(res: Dictionary) -> void:
	_open_modal_shell(460.0)
	_modal_vbox.add_child(_make_modal_header("圣殿秘宝库 · 超武觉醒", ICON_STAR, Hades.GOLD))
	if not res.evolution.is_empty():
		var w: Dictionary = res.evolution
		_modal_vbox.add_child(Hades.make_label("超武进化：「%s」" % str(w.evo_name), 16, Hades.GOLD, true))
		var ed := Hades.make_label(str(w.evo_desc), 13, Hades.INK_IVORY)
		ed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_modal_vbox.add_child(ed)
	if not res.relic.is_empty():
		var r: Dictionary = res.relic
		var rl := Hades.make_label("%s — %s" % [str(r.name), str(r.desc)], 13, Hades.VIOLET)
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_modal_vbox.add_child(rl)
	_modal_vbox.add_child(Hades.make_label("+%d 星辰碎片" % int(res.shards), 13, Hades.JADE))
	var ok := Button.new()
	ok.name = "TreasureContinueBtn"
	ok.text = "返回地图"
	ok.custom_minimum_size = Vector2(0, 44)
	Hades.style_button(ok, Hades.GOLD, true)
	ok.pressed.connect(func() -> void:
		audio.play_click()
		_close_modal()
		_show_screen("map"))
	_modal_vbox.add_child(ok)
	ok.grab_focus.call_deferred()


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
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	_modal_vbox.add_child(btn_row)

	var retry_btn := Button.new()
	retry_btn.name = "RunAgainBtn"
	retry_btn.text = "再来一局"
	retry_btn.icon = ICON_SWORD
	retry_btn.expand_icon = true
	retry_btn.add_theme_constant_override("icon_max_width", 18)
	retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry_btn.custom_minimum_size = Vector2(0, 46)
	Hades.style_button(retry_btn, Hades.CRIMSON, true)
	retry_btn.pressed.connect(func() -> void:
		audio.play_level_up()
		_close_modal()
		_pending_map_reveal_node_id = ""
		run.start_run(meta, meta.selected_hero, meta.selected_ascension)
		if _board_view != null:
			_board_view.reset_run_hint_state()
		_show_screen("map"))
	btn_row.add_child(retry_btn)

	var hub_btn := Button.new()
	hub_btn.name = "ReturnToSanctumBtn"
	hub_btn.text = "返回圣殿"
	hub_btn.icon = ICON_SANCTUM
	hub_btn.expand_icon = true
	hub_btn.add_theme_constant_override("icon_max_width", 18)
	hub_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hub_btn.custom_minimum_size = Vector2(0, 46)
	Hades.style_button(hub_btn, Hades.BORDER_BRONZE, false)
	hub_btn.pressed.connect(func() -> void:
		audio.play_click()
		_close_modal()
		_show_screen("hub"))
	btn_row.add_child(hub_btn)
	retry_btn.grab_focus.call_deferred()
