extends Control
## Main Coordinator for Sanctum of Runes (Hades II Dark-Mythic Match-3 Roguelite).
## Screens:
## 1. SANCTUM HUB (Main Lobby: Hero Select, Ascension Select, Launch Run, Montezuma-4 Totem/Building Upgrades, Codex Unlocks)
## 2. SPIRE MAP (Act I-III Branching Exploration Map + Build Drawer)
## 3. COMBAT ARENA (Top: StS2 Tactical Stage | Middle: XP + Frenzy + Totem Lamps | Bottom: Montezuma-4 8x8 Match-3 Board)
## 4. OVERLAY MODALS (Vampire Survivors 3-Choice Level-Up Draft w/ Reroll+Banish, Evolution Treasure Chest, Event, Shrine, Shop, Victory/Defeat)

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
const ICON_SKULL := preload("res://assets/sanctum/art/icons/icon_skull.webp")
const ICON_FLAME := preload("res://assets/sanctum/art/icons/icon_flame.webp")
const ICON_ORACLE := preload("res://assets/sanctum/art/icons/icon_oracle.webp")
const ICON_STAR := preload("res://assets/sanctum/art/icons/icon_star.webp")
const ICON_CHECK := preload("res://assets/sanctum/art/icons/icon_check.webp")
const ICON_DICE := preload("res://assets/sanctum/art/icons/icon_dice.webp")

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
var _modal_root: Control
var _modal_card: PanelContainer
var _modal_vbox: VBoxContainer

# Hub widgets
var _hub_shards_lbl: Label
var _hub_sound_btn: Button
var _hub_tab: String = "play" # play | sanctum | codex
var _hub_content: VBoxContainer
var _hub_tab_btns: Dictionary = {}
var _hub_start_btn: Button

# Map widgets
var _map_header_lbl: Label
var _map_stats_lbl: Label
var _map_view: MapView
var _map_build_lbl: Label

# Combat widgets
var _combat_top_lbl: Label
var _combat_sound_btn: Button
var _arena_view: ArenaView
var _xp_bar: ProgressBar
var _xp_lbl: Label
var _frenzy_bar: ProgressBar
var _frenzy_lbl: Label
var _totem_lamps_box: HBoxContainer
var _totem_lamps: Array[PanelContainer] = []
var _board_view: BoardView
var _build_summary_lbl: Label
var _combat_side_panel: PanelContainer
var _combat_side_vbox: VBoxContainer
var _combat_body: HBoxContainer
var _combat_center: VBoxContainer

var _active_draft_choices: Array[Dictionary] = []
var _active_shop_stock: Array[Dictionary] = []
var _active_event: Dictionary = {}
var _pending_after_modal: String = "" # "" | "combat_victory" | "map"
var _pending_swap_report: Dictionary = {}
var _combat_finishing_lock: bool = false


func _ready() -> void:
	get_window().title = Catalog.GAME_TITLE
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
	_modal_root = Control.new()
	_modal_card = PanelContainer.new()
	_modal_vbox = VBoxContainer.new()
	_hub_content = VBoxContainer.new()
	_xp_bar = ProgressBar.new()
	_frenzy_bar = ProgressBar.new()
	_totem_lamps_box = HBoxContainer.new()
	_combat_side_panel = PanelContainer.new()
	_combat_side_vbox = VBoxContainer.new()
	_combat_body = HBoxContainer.new()
	_combat_center = VBoxContainer.new()

	_build_hub_ui()
	_build_map_ui()
	_build_combat_ui()
	_build_modal_ui()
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
			_arena_view.reduced_motion = reduced_motion)
	_host.observeSanctum(_hidden_cb, _motion_cb, _visible_cb)


func _on_web_enter(_args: Array) -> void:
	get_tree().paused = false
	if audio != null and not audio.muted:
		audio.start_bgm()
	_publish_state()


func _rect_arr(r: Rect2) -> Array[float]:
	return [r.position.x, r.position.y, r.size.x, r.size.y]


func _publish_state() -> void:
	if _host == null:
		return
	var node_rects: Dictionary = {}
	if current_screen == "map" and _map_view != null:
		for nid: String in run.map_state.get("available_ids", []):
			if _map_view._node_buttons.has(nid):
				var b: Button = _map_view._node_buttons[nid]
				if is_instance_valid(b):
					node_rects[nid] = _rect_arr(b.get_global_rect())
	var hint_cells: Array = []
	var board_grid_rect: Array[float] = []
	if current_screen == "combat" and _board_view != null and run.in_combat:
		_board_view._compute_layout()
		var gpos: Vector2 = _board_view.get_global_rect().position + _board_view._grid_rect.position
		board_grid_rect = [gpos.x, gpos.y, _board_view._grid_rect.size.x, _board_view._grid_rect.size.y]
		var hm: Array[Vector2i] = run.board.find_hint_move()
		if hm.size() == 2:
			hint_cells = [[hm[0].x, hm[0].y], [hm[1].x, hm[1].y]]
	var payload := {
		"screen": current_screen,
		"modal_open": _modal_root.visible,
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
		"total_matches": run.total_matches_in_battle,
		"weapons": run.weapons,
		"passives": run.passives,
		"relics": run.relics,
		"enemies": run.living_enemies().size(),
		"in_combat": run.in_combat,
		"combat_won": run.combat_won,
		"run_defeated": run.run_defeated,
		"run_victorious": run.run_victorious,
		"start_rect": _rect_arr(_hub_start_btn.get_global_rect()) if is_instance_valid(_hub_start_btn) else [],
		"available_nodes": run.map_state.get("available_ids", []) if not run.map_state.is_empty() else [],
		"node_rects": node_rects,
		"board_grid_rect": board_grid_rect,
		"board_rows": run.board.ROWS,
		"board_cols": run.board.COLS,
		"hint_cells": hint_cells
	}
	_host.sanctumStatus(JSON.stringify(payload))


func _show_screen(screen_name: String) -> void:
	if screen_name != "combat":
		_pending_swap_report.clear()
		_combat_finishing_lock = false
		if _board_view != null and _board_view.is_animating():
			_board_view.snap_animations_to_rest()
	current_screen = screen_name
	_hub_root.visible = screen_name == "hub"
	_map_root.visible = screen_name == "map"
	_combat_root.visible = screen_name == "combat"
	if screen_name == "hub":
		_refresh_hub()
	elif screen_name == "map":
		_refresh_map()
	elif screen_name == "combat":
		_refresh_combat_ui()
		_publish_state.call_deferred()
	_publish_state()


func _toggle_sound() -> void:
	var next_muted := not audio.muted
	audio.set_muted(next_muted)
	meta.set_muted(next_muted)
	if not next_muted:
		audio.play_click()
	_refresh_sound_buttons()


func _refresh_sound_buttons() -> void:
	var txt := "已静音" if audio.muted else "音效开"
	if _hub_sound_btn != null:
		_hub_sound_btn.text = txt
	if _combat_sound_btn != null:
		_combat_sound_btn.text = txt


# ==============================================================================
# 1. SANCTUM HUB (Main Lobby: Hero Select + Montezuma-4 Upgrades + StS2 Unlocks)
# ==============================================================================

func _build_hub_ui() -> void:
	_hub_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_hub_root)

	var bg_art := TextureRect.new()
	bg_art.texture = load("res://assets/sanctum/art/backdrops/cover_sanctum_keyart.webp")
	bg_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_art.modulate = Color(0.55, 0.50, 0.68, 0.55)
	bg_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hub_root.add_child(bg_art)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 14)
	_hub_root.add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	margin.add_child(root_v)

	# Top Bar
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	root_v.add_child(top_bar)

	var title_lbl := Hades.make_label("符文圣殿", 26, Hades.GOLD, true)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(title_lbl)

	var shards_row := HBoxContainer.new()
	shards_row.add_theme_constant_override("separation", 6)
	top_bar.add_child(shards_row)
	var shard_ico := TextureRect.new()
	shard_ico.texture = ICON_SHARD
	shard_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shard_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shard_ico.custom_minimum_size = Vector2(22, 22)
	shards_row.add_child(shard_ico)
	_hub_shards_lbl = Hades.make_label("35 星辰碎片", 16, Hades.GOLD)
	shards_row.add_child(_hub_shards_lbl)

	_hub_sound_btn = Button.new()
	_hub_sound_btn.name = "HubSoundBtn"
	_hub_sound_btn.custom_minimum_size = Vector2(82, 42)
	Hades.style_button(_hub_sound_btn, Hades.AZURE, false)
	_hub_sound_btn.pressed.connect(_toggle_sound)
	top_bar.add_child(_hub_sound_btn)

	# Tab Navigation Bar
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	root_v.add_child(tabs)
	for entry in [["play", "深入圣殿", ICON_SWORD], ["sanctum", "圣殿与图腾", ICON_SANCTUM], ["codex", "图鉴与解锁", ICON_CROWN]]:
		var tbtn := Button.new()
		tbtn.name = "HubTab_" + str(entry[0])
		tbtn.text = str(entry[1])
		tbtn.icon = entry[2]
		tbtn.expand_icon = true
		tbtn.add_theme_constant_override("icon_max_width", 20)
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbtn.custom_minimum_size = Vector2(0, 44)
		tbtn.pressed.connect(func() -> void:
			audio.play_click()
			_hub_tab = str(entry[0])
			_refresh_hub())
		tabs.add_child(tbtn)
		_hub_tab_btns[str(entry[0])] = tbtn

	# Scrollable Content Pane
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	_hub_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hub_content.add_theme_constant_override("separation", 12)
	scroll.add_child(_hub_content)

	# Sticky Bottom Primary Play CTA (always 1 tap away on both Desktop & Mobile!)
	_hub_start_btn = Button.new()
	_hub_start_btn.name = "StartRunButton"
	_hub_start_btn.text = "开始征程 — 第一章 · 幽冥裂隙"
	_hub_start_btn.icon = ICON_SWORD
	_hub_start_btn.expand_icon = true
	_hub_start_btn.add_theme_constant_override("icon_max_width", 24)
	_hub_start_btn.custom_minimum_size = Vector2(0, 54)
	Hades.style_button(_hub_start_btn, Hades.CRIMSON, true)
	_hub_start_btn.add_theme_font_size_override("font_size", 17)
	_hub_start_btn.pressed.connect(func() -> void:
		audio.play_level_up()
		run.start_run(meta, meta.selected_hero, meta.selected_ascension)
		_show_screen("map"))
	root_v.add_child(_hub_start_btn)


func _refresh_hub() -> void:
	_hub_shards_lbl.text = "%d 星辰碎片" % meta.star_shards
	_refresh_sound_buttons()
	for tid: String in _hub_tab_btns.keys():
		var b: Button = _hub_tab_btns[tid]
		Hades.style_button(b, Hades.GOLD if tid == _hub_tab else Hades.BORDER_BRONZE, tid == _hub_tab)

	for child in _hub_content.get_children():
		child.queue_free()

	if _hub_tab == "play":
		_populate_hub_play_tab()
	elif _hub_tab == "sanctum":
		_populate_hub_sanctum_tab()
	else:
		_populate_hub_codex_tab()


func _populate_hub_play_tab() -> void:
	var intro := Hades.make_label("选择你的冥界英雄，踏入三章节分支尖塔。下方三消即时驱动上方攻防，收集经验进化神话超武！", 14, Hades.INK_MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hub_content.add_child(intro)

	var grid := GridContainer.new()
	grid.columns = 2 if size.x >= 680.0 else 1
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hub_content.add_child(grid)

	for h: Dictionary in Catalog.HEROES:
		var hid := str(h.id)
		var owned := meta.unlocked_heroes.has(hid)
		var selected := meta.selected_hero == hid
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", Hades.panel_box(Hades.BG_CARD_HI if selected else Hades.BG_CARD,
			Hades.GOLD if selected else (Color(h.accent) if owned else Hades.BORDER_DIM), 12, 2))
		grid.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var portrait := TextureRect.new()
		portrait.texture = load(str(h.portrait))
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.custom_minimum_size = Vector2(76, 76)
		if not owned:
			portrait.modulate = Color(0.35, 0.35, 0.45, 0.8)
		row.add_child(portrait)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 4)
		row.add_child(col)

		var nm := Hades.make_label(str(h.name), 16, Hades.GOLD if selected else Hades.INK_IVORY)
		col.add_child(nm)
		var sub := Hades.make_label("%s · %d 生命 · 初始：%s" % [str(h.title), int(h.hp) + meta.upgrade_level("hall_vitality") * 10, str(Catalog.weapon_by_id(str(h.starting_weapon)).name)], 12, Hades.INK_MUTED)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(sub)

		var act_btn := Button.new()
		act_btn.name = "HeroBtn_" + hid
		act_btn.custom_minimum_size = Vector2(110, 38)
		if selected:
			act_btn.text = "已出战"
			act_btn.disabled = true
			Hades.style_button(act_btn, Hades.JADE, true)
		elif owned:
			act_btn.text = "选择"
			Hades.style_button(act_btn, Color(h.accent), false)
			act_btn.pressed.connect(func() -> void:
				audio.play_click()
				meta.select_hero(hid)
				_refresh_hub())
		else:
			act_btn.text = "解锁 %d" % int(h.unlock_cost)
			act_btn.icon = ICON_SHARD
			act_btn.expand_icon = true
			act_btn.add_theme_constant_override("icon_max_width", 16)
			act_btn.disabled = meta.star_shards < int(h.unlock_cost)
			Hades.style_button(act_btn, Hades.GOLD, false)
			act_btn.pressed.connect(func() -> void:
				if meta.unlock_hero(hid):
					audio.play_level_up()
					meta.select_hero(hid)
					_refresh_hub())
		col.add_child(act_btn)

	# Ascension selector (StS2)
	var asc_row := HBoxContainer.new()
	asc_row.add_theme_constant_override("separation", 10)
	_hub_content.add_child(asc_row)
	var asc_lbl := Hades.make_label("冥狱契约（进阶难度 %d / 已解锁 %d 阶）：" % [meta.selected_ascension, meta.highest_ascension_unlocked], 14, Hades.INK_IVORY)
	asc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	asc_row.add_child(asc_lbl)
	if meta.highest_ascension_unlocked > 0:
		var minus := Button.new()
		minus.text = "−"
		minus.custom_minimum_size = Vector2(44, 40)
		Hades.style_button(minus, Hades.BORDER_BRONZE, false)
		minus.pressed.connect(func() -> void:
			audio.play_click()
			meta.select_ascension(meta.selected_ascension - 1)
			_refresh_hub())
		asc_row.add_child(minus)
		var plus := Button.new()
		plus.text = "+"
		plus.custom_minimum_size = Vector2(44, 40)
		Hades.style_button(plus, Hades.CRIMSON, false)
		plus.pressed.connect(func() -> void:
			audio.play_click()
			meta.select_ascension(meta.selected_ascension + 1)
			_refresh_hub())
		asc_row.add_child(plus)

	# Sticky bottom CTA handles run launch cleanly without scrolling.


func _populate_hub_sanctum_tab() -> void:
	var note := Hades.make_label("圣殿神庙建设：消耗星辰碎片永久升级六色元素图腾与圣殿大厅，大幅提升每次征程的战力上限。", 14, Hades.INK_MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hub_content.add_child(note)

	var grid := GridContainer.new()
	grid.columns = 2 if size.x >= 720.0 else 1
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hub_content.add_child(grid)

	for u: Dictionary in Catalog.SANCTUM_UPGRADES:
		var uid := str(u.id)
		var lv := meta.upgrade_level(uid)
		var max_lv := int(u.max_level)
		var cost := Catalog.upgrade_cost(uid, lv)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", Hades.panel_box(Hades.BG_CARD, Hades.GOLD if lv >= max_lv else Hades.BORDER_BRONZE, 10, 2))
		grid.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(Hades.make_label("%s  [Lv %d/%d]" % [str(u.name), lv, max_lv], 15, Hades.GOLD if str(u.category) == "sanctum" else Hades.JADE))
		var d := Hades.make_label(str(u.desc), 12, Hades.INK_MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(d)

		var buy := Button.new()
		buy.name = "UpgradeBtn_" + uid
		buy.custom_minimum_size = Vector2(106, 44)
		if lv >= max_lv:
			buy.text = "已满级"
			buy.disabled = true
			Hades.style_button(buy, Hades.JADE, false)
		else:
			buy.text = "%d" % cost
			buy.icon = ICON_SHARD
			buy.expand_icon = true
			buy.add_theme_constant_override("icon_max_width", 18)
			buy.disabled = meta.star_shards < cost
			Hades.style_button(buy, Hades.GOLD, meta.star_shards >= cost)
			buy.pressed.connect(func() -> void:
				if meta.buy_upgrade(uid):
					audio.play_coin()
					_refresh_hub())
		row.add_child(buy)


func _populate_hub_codex_tab() -> void:
	_hub_content.add_child(Hades.make_label("里程碑与遗物解锁（已解锁 %d / %d 件遗物 · 已通关 %d 次）" % [
		meta.unlocked_relics.size(), Catalog.RELICS.size(), int(meta.stats.get("victories", 0))], 15, Hades.GOLD))

	for m: Dictionary in Catalog.MILESTONES:
		var done := meta.completed_milestones.has(str(m.id))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Hades.panel_box(Hades.BG_CARD, Hades.JADE if done else Hades.BORDER_DIM, 10, 2))
		_hub_content.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)
		var ico := TextureRect.new()
		ico.texture = ICON_CHECK if done else ICON_SHARD
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.custom_minimum_size = Vector2(24, 24)
		ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if not done:
			ico.modulate = Color(0.55, 0.52, 0.68, 0.85)
		row.add_child(ico)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		v.add_child(Hades.make_label("%s  （+%d 星辰碎片 — %s）" % [str(m.name), int(m.reward_shards), str(m.unlocks)], 14, Hades.JADE if done else Hades.INK_IVORY))
		v.add_child(Hades.make_label(str(m.desc), 12, Hades.INK_MUTED))

	_hub_content.add_child(Hades.make_label("神话超武进化配方（主动神技 Lv5 + 对应被动圣物 + 宝箱/营火进化）：", 15, Hades.VIOLET))
	for w: Dictionary in Catalog.WEAPONS:
		var p := Catalog.passive_by_id(str(w.evo_passive))
		var lbl := Hades.make_label("• %s + %s  =  「%s」" % [str(w.name), str(p.name), str(w.evo_name)], 13, Color(w.color))
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_hub_content.add_child(lbl)


# ==============================================================================
# 2. SPIRE MAP SCREEN (Branching Exploration)
# ==============================================================================

func _build_map_ui() -> void:
	_map_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_map_root)

	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 0)
	_map_root.add_child(v)

	# Top Map Header
	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", Hades.panel_box(Hades.BG_PANEL, Hades.BORDER_BRONZE, 0, 2))
	v.add_child(hdr)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 10)
	hdr.add_child(hrow)

	var back_btn := Button.new()
	back_btn.name = "MapRetreatBtn"
	back_btn.text = "返回圣殿"
	back_btn.custom_minimum_size = Vector2(96, 42)
	Hades.style_button(back_btn, Hades.BORDER_BRONZE, false)
	back_btn.pressed.connect(func() -> void:
		audio.play_click()
		_show_screen("hub"))
	hrow.add_child(back_btn)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hrow.add_child(title_box)
	_map_header_lbl = Hades.make_label("第一章 · 幽冥裂隙", 18, Hades.GOLD, true)
	title_box.add_child(_map_header_lbl)
	_map_stats_lbl = Hades.make_label("生命 80/80 · 金币 35 · Lv1", 13, Hades.INK_IVORY)
	title_box.add_child(_map_stats_lbl)

	# Map Scroll Canvas
	var map_holder := Control.new()
	map_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(map_holder)
	_map_view = MapView.new()
	_map_view.node_selected.connect(_on_map_node_selected)
	_map_view.layout_settled.connect(_publish_state)
	map_holder.add_child(_map_view)

	# Bottom Build Summary Footer
	var ftr := PanelContainer.new()
	ftr.add_theme_stylebox_override("panel", Hades.panel_box(Hades.BG_PANEL, Hades.BORDER_BRONZE, 0, 2))
	v.add_child(ftr)
	_map_build_lbl = Hades.make_label("神技：赤焰飞刃 Lv1 · 遗物：血腥罗盘", 13, Hades.JADE)
	_map_build_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ftr.add_child(_map_build_lbl)


func _refresh_map() -> void:
	var act_def: Dictionary = Catalog.ACTS[clampi(run.act_index - 1, 0, Catalog.ACTS.size() - 1)]
	_map_header_lbl.text = "%s（进阶 %d）" % [str(act_def.name), run.ascension]
	_map_stats_lbl.text = "生命 %d/%d  ·  金币 %d  ·  碎片 %d  ·  Lv%d（%d/%d 经验）" % [
		run.hp, run.max_hp, run.gold, meta.star_shards, run.level, run.xp, run.xp_next]
	_map_build_lbl.text = _format_build_summary()
	_map_view.set_map(run.map_state, run.act_index)
	_publish_state.call_deferred()


func _on_map_node_selected(node_id: String) -> void:
	audio.play_click()
	var res := run.enter_map_node(node_id)
	if not bool(res.get("ok", false)):
		return
	match str(res.screen):
		"combat":
			_pending_swap_report.clear()
			_combat_finishing_lock = false
			_board_view.input_enabled = true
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
			_open_treasure_modal(res)


# ==============================================================================
# 3. COMBAT ARENA (Top: StS2 Battle | Mid: XP + Frenzy + Totems | Bottom: Match-3)
# ==============================================================================

func _build_combat_ui() -> void:
	_combat_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_combat_root)

	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 4)
	_combat_root.add_child(v)

	# Compact Top Combat Bar
	var top := PanelContainer.new()
	var top_box := Hades.panel_box(Hades.BG_PANEL, Hades.BORDER_BRONZE, 0, 1)
	top_box.content_margin_top = 3
	top_box.content_margin_bottom = 3
	top.add_theme_stylebox_override("panel", top_box)
	v.add_child(top)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 8)
	top.add_child(trow)

	var retreat_btn := Button.new()
	retreat_btn.name = "CombatMapBtn"
	retreat_btn.text = "圣殿"
	retreat_btn.custom_minimum_size = Vector2(72, 30)
	Hades.style_button(retreat_btn, Hades.BORDER_DIM, false)
	retreat_btn.add_theme_font_size_override("font_size", 12)
	retreat_btn.pressed.connect(func() -> void:
		audio.play_click()
		_show_screen("hub"))
	trow.add_child(retreat_btn)

	_combat_top_lbl = Hades.make_label("第一章 · 第 1 层 · 金币 35", 13, Hades.GOLD)
	_combat_top_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(_combat_top_lbl)

	_combat_sound_btn = Button.new()
	_combat_sound_btn.name = "CombatSoundBtn"
	_combat_sound_btn.custom_minimum_size = Vector2(72, 30)
	Hades.style_button(_combat_sound_btn, Hades.AZURE, false)
	_combat_sound_btn.add_theme_font_size_override("font_size", 12)
	_combat_sound_btn.pressed.connect(_toggle_sound)
	trow.add_child(_combat_sound_btn)

	# Main Body: Center Battle+Match3 Column + Optional Desktop Right Build Sidebar
	_combat_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_combat_body.add_theme_constant_override("separation", 6)
	v.add_child(_combat_body)

	_combat_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_combat_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_combat_center.add_theme_constant_override("separation", 3)
	_combat_body.add_child(_combat_center)

	# UPPER HALF: StS2 Tactical Combat Arena (~32% height)
	_arena_view = ArenaView.new()
	_arena_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_arena_view.size_flags_stretch_ratio = 0.64
	_arena_view.enemy_targeted.connect(func(_idx: int) -> void: audio.play_select())
	_combat_center.add_child(_arena_view)

	# MIDDLE DIVIDER: XP Gem Bar + Frenzy Bar + 6 Color Totem Primed Lamps
	var mid := PanelContainer.new()
	var mid_box := Hades.panel_box(Hades.BG_PANEL, Hades.BORDER_BRONZE, 6, 1)
	mid_box.content_margin_top = 3
	mid_box.content_margin_bottom = 3
	mid.add_theme_stylebox_override("panel", mid_box)
	_combat_center.add_child(mid)
	var mid_v := VBoxContainer.new()
	mid_v.add_theme_constant_override("separation", 3)
	mid.add_child(mid_v)

	var bars_row := HBoxContainer.new()
	bars_row.add_theme_constant_override("separation", 8)
	mid_v.add_child(bars_row)

	# XP Bar
	var xp_box := HBoxContainer.new()
	xp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_row.add_child(xp_box)
	_xp_lbl = Hades.make_label("Lv1 经验", 12, Hades.JADE)
	xp_box.add_child(_xp_lbl)
	_xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_xp_bar.custom_minimum_size = Vector2(60, 14)
	_xp_bar.show_percentage = false
	_xp_bar.add_theme_stylebox_override("background", Hades.panel_box(Color("#0d1f1f"), Hades.BORDER_DIM, 4, 1))
	_xp_bar.add_theme_stylebox_override("fill", Hades.panel_box(Hades.JADE, Hades.JADE.lightened(0.3), 4, 1))
	xp_box.add_child(_xp_bar)

	# Frenzy Bar
	var fr_box := HBoxContainer.new()
	fr_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_row.add_child(fr_box)
	_frenzy_lbl = Hades.make_label("狂热", 12, Hades.GOLD)
	fr_box.add_child(_frenzy_lbl)
	_frenzy_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frenzy_bar.custom_minimum_size = Vector2(60, 14)
	_frenzy_bar.show_percentage = false
	_frenzy_bar.add_theme_stylebox_override("background", Hades.panel_box(Color("#24140d"), Hades.BORDER_DIM, 4, 1))
	_frenzy_bar.add_theme_stylebox_override("fill", Hades.panel_box(Hades.GOLD, Hades.CRIMSON, 4, 1))
	fr_box.add_child(_frenzy_bar)

	# 6 Totem Lamps (shows which color is primed for Double-Match Totem blast!)
	_totem_lamps_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_totem_lamps_box.add_theme_constant_override("separation", 6)
	mid_v.add_child(_totem_lamps_box)
	for g: Dictionary in Catalog.GEMS:
		var lamp := PanelContainer.new()
		lamp.custom_minimum_size = Vector2(46, 20)
		var ltxt := Hades.make_label(str(g.role).left(6), 10, Color(g.glow))
		ltxt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lamp.add_child(ltxt)
		_totem_lamps_box.add_child(lamp)
		_totem_lamps.append(lamp)

	# LOWER HALF: Montezuma-4 8x8 Match-3 Rune Board (~62% height)
	_board_view = BoardView.new()
	_board_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_view.size_flags_stretch_ratio = 1.54
	_board_view.swap_attempted.connect(_on_board_swap)
	_board_view.cell_selected.connect(func(_c: Vector2i) -> void: audio.play_select())
	_board_view.phase_changed.connect(func(_p: int) -> void: _publish_state())
	_board_view.wave_popped.connect(_on_board_wave_popped)
	_board_view.cascade_finished.connect(_on_board_cascade_finished)
	_board_view.resized.connect(_publish_state)
	_combat_center.add_child(_board_view)

	# Compact Bottom Build Strip (shown on Mobile)
	_build_summary_lbl = Hades.make_label("", 11, Hades.INK_MUTED)
	_build_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_build_summary_lbl.clip_text = true
	_combat_center.add_child(_build_summary_lbl)

	# Desktop Right Build & Relic Sidebar
	_combat_side_panel.custom_minimum_size = Vector2(280, 0)
	_combat_side_panel.add_theme_stylebox_override("panel", Hades.panel_box(Hades.BG_PANEL, Hades.BORDER_BRONZE, 8, 2))
	_combat_body.add_child(_combat_side_panel)
	_combat_side_vbox.add_theme_constant_override("separation", 8)
	_combat_side_panel.add_child(_combat_side_vbox)


func _on_resized() -> void:
	var wide := size.x >= 880.0
	if _combat_side_panel != null:
		_combat_side_panel.visible = wide
	if _build_summary_lbl != null:
		_build_summary_lbl.visible = not wide
	if current_screen == "hub":
		_refresh_hub()


func _refresh_combat_ui() -> void:
	_refresh_sound_buttons()
	var act_def: Dictionary = Catalog.ACTS[clampi(run.act_index - 1, 0, Catalog.ACTS.size() - 1)]
	_combat_top_lbl.text = "%s · 第 %d 层 · 金币 %d · 碎片 %d" % [str(act_def.name), run.floors_cleared, run.gold, meta.star_shards]
	_xp_lbl.text = "Lv%d 经验" % run.level
	_xp_bar.max_value = float(maxi(1, run.xp_next))
	_xp_bar.value = float(run.xp)

	if run.frenzy_turns_left > 0:
		_frenzy_lbl.text = "狂热开启（免步 %d）" % run.frenzy_turns_left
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
		var bg := Color(g.color).darkened(0.2) if is_primed else Color("#161226")
		var rim := Hades.GOLD if is_primed else Color(g.color).darkened(0.55)
		_totem_lamps[i].add_theme_stylebox_override("panel", Hades.panel_box(bg, rim, 6, 2 if is_primed else 1))

	_board_view.frenzy_active = run.frenzy_turns_left > 0
	_build_summary_lbl.text = _format_build_summary()
	_refresh_combat_sidebar()
	_arena_view.queue_redraw()
	_board_view.queue_redraw()


func _refresh_combat_sidebar() -> void:
	for c in _combat_side_vbox.get_children():
		c.queue_free()
	_combat_side_vbox.add_child(Hades.make_label("主动神技（%d/%d）" % [run.weapons.size(), RunState.MAX_WEAPON_SLOTS], 13, Hades.GOLD))
	for wid: String in run.weapons.keys():
		var w := Catalog.weapon_by_id(wid)
		var lv := int(run.weapons[wid])
		var title := ("【超武】" + str(w.evo_name)) if lv >= 6 else ("%s · Lv%d" % [str(w.name), lv])
		var lbl := Hades.make_label(title, 13, Hades.GOLD if lv >= 6 else Color(w.color))
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_combat_side_vbox.add_child(lbl)

	_combat_side_vbox.add_child(Hades.make_label("被动圣物（%d/%d）" % [run.passives.size(), RunState.MAX_PASSIVE_SLOTS], 13, Hades.JADE))
	if run.passives.is_empty():
		_combat_side_vbox.add_child(Hades.make_label("消除曜金宝石或击杀敌人升级抽取！", 12, Hades.INK_MUTED))
	for pid: String in run.passives.keys():
		var p := Catalog.passive_by_id(pid)
		var lbl := Hades.make_label("%s · Lv%d" % [str(p.name), int(run.passives[pid])], 12, Color(p.color))
		_combat_side_vbox.add_child(lbl)

	_combat_side_vbox.add_child(Hades.make_label("规则遗物（%d）" % run.relics.size(), 13, Hades.VIOLET))
	for rid: String in run.relics:
		var r := Catalog.relic_by_id(rid)
		var lbl := Hades.make_label("• %s" % str(r.name), 12, Hades.INK_IVORY)
		_combat_side_vbox.add_child(lbl)

	var tip := Hades.make_label("提示：连续两次消除同一颜色即可唤醒对应元素图腾！点击敌人可切换主目标。", 11, Hades.INK_MUTED)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_combat_side_vbox.add_child(tip)


func _format_build_summary() -> String:
	var parts: Array[String] = []
	for wid: String in run.weapons.keys():
		var w := Catalog.weapon_by_id(wid)
		var lv := int(run.weapons[wid])
		parts.append(("【超武】" + str(w.evo_name)) if lv >= 6 else ("%s Lv%d" % [str(w.name), lv]))
	return " | ".join(parts) + ("  ·  遗物：%d 件" % run.relics.size())


func _on_board_wave_popped(wave_index: int, dominant_color: int, cleared_count: int, board_global_center: Vector2) -> void:
	audio.play_match(wave_index, run.frenzy_turns_left > 0)
	if _arena_view != null:
		_arena_view.spawn_board_volley(dominant_color, cleared_count, board_global_center.x)


func _on_board_cascade_finished() -> void:
	if _pending_swap_report.is_empty():
		_publish_state()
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
	if _combat_finishing_lock:
		return
	var report := run.perform_swap(a, b)
	if not bool(report.get("valid", false)):
		audio.play_invalid()
		_board_view.play_invalid_swap(a, b)
		return
	var swap_res: Dictionary = report.swap
	if not swap_res.totems_triggered.is_empty():
		audio.play_totem()
	if not report.enemy_actions.is_empty():
		audio.play_enemy_hit()

	var needs_modal := bool(report.run_defeated) or run.pending_level_ups > 0 or bool(report.combat_won)
	if needs_modal:
		_combat_finishing_lock = true
		_board_view.input_enabled = false
		_pending_swap_report = report

	_board_view.trigger_swap_fx(swap_res, run.frenzy_turns_left > 0)
	_arena_view.play_combat_report(report, 0.0 if reduced_motion else 0.14)
	_refresh_combat_ui()
	_publish_state()


func _handle_combat_victory_flow() -> void:
	if run.pending_chest_evolutions > 0:
		var chest := run.open_victory_chest()
		if not chest.evolution.is_empty():
			audio.play_evolution()
		else:
			audio.play_level_up()
		_open_chest_modal(chest)
		return
	if run.run_victorious:
		audio.play_evolution()
		_open_run_end_modal(true)
		return
	_open_victory_banner_modal()


# ==============================================================================
# 4. MODALS (Survivor Draft, Evolution Chest, Event, Shrine, Shop, Run End)
# ==============================================================================

func _build_modal_ui() -> void:
	_modal_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_root.z_index = 50
	_modal_root.hide()
	add_child(_modal_root)

	var shade := ColorRect.new()
	shade.color = Color("#05040b", 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_root.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_root.add_child(center)

	_modal_card.custom_minimum_size = Vector2(340, 220)
	_modal_card.add_theme_stylebox_override("panel", Hades.panel_box(Hades.BG_PANEL, Hades.GOLD, 16, 3))
	center.add_child(_modal_card)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(330, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_modal_card.add_child(scroll)

	_modal_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(_modal_vbox)


func _open_modal_shell(max_w: float = 540.0) -> void:
	for c in _modal_vbox.get_children():
		c.queue_free()
	var w := minf(size.x - 24.0, max_w)
	var h := minf(size.y - 32.0, 560.0)
	_modal_card.custom_minimum_size = Vector2(w, 0)
	var sc: ScrollContainer = _modal_card.get_child(0)
	sc.custom_minimum_size = Vector2(w - 24.0, minf(h - 24.0, 480.0))
	_board_view.input_enabled = false
	_modal_root.show()
	_publish_state()


func _close_modal() -> void:
	_modal_root.hide()
	_board_view.input_enabled = true
	_publish_state()


func _open_draft_modal() -> void:
	_active_draft_choices = run.roll_level_up_choices(3)
	_render_draft_modal()


func _make_modal_header(title_text: String, icon_tex: Texture2D, color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	var ico := TextureRect.new()
	ico.texture = icon_tex
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.custom_minimum_size = Vector2(26, 26)
	row.add_child(ico)
	row.add_child(Hades.make_label(title_text, 20, color, true))
	return row


func _render_draft_modal() -> void:
	_open_modal_shell(560.0)
	_modal_vbox.add_child(_make_modal_header("升至 Lv%d — 选择神赐" % run.level, ICON_STAR, Hades.GOLD))

	for idx in range(_active_draft_choices.size()):
		var ch: Dictionary = _active_draft_choices[idx]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Hades.panel_box(Hades.BG_CARD, Color(ch.color), 10, 2))
		_modal_vbox.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var pick_btn := Button.new()
		pick_btn.name = "DraftChoice_%d" % idx
		pick_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var kind_cn := "主动神技" if str(ch.kind) == "weapon" else ("被动圣物" if str(ch.kind) == "passive" else "赐福")
		var badge := "新获得" if bool(ch.is_new) else ("Lv%d" % int(ch.next_level))
		pick_btn.text = "【%s · %s】%s\n%s\n%s" % [kind_cn, badge, str(ch.name), str(ch.desc), str(ch.synergy_hint)]
		Hades.style_button(pick_btn, Color(ch.color), false)
		pick_btn.add_theme_font_size_override("font_size", 13)
		pick_btn.pressed.connect(func() -> void:
			audio.play_coin()
			run.apply_draft_choice(ch)
			if run.pending_level_ups > 0:
				_open_draft_modal()
			else:
				_close_modal()
				_refresh_combat_ui()
				if _pending_after_modal == "combat_victory":
					_pending_after_modal = ""
					_handle_combat_victory_flow()
				elif _pending_after_modal == "map":
					_pending_after_modal = ""
					_show_screen("map"))
		row.add_child(pick_btn)

		if run.banishes_left > 0 and str(ch.kind) != "heal_gold":
			var ban := Button.new()
			ban.text = "禁用"
			ban.custom_minimum_size = Vector2(68, 44)
			Hades.style_button(ban, Hades.CRIMSON, false)
			ban.pressed.connect(func() -> void:
				audio.play_click()
				if run.banish_draft_choice(str(ch.id)):
					_open_draft_modal())
			row.add_child(ban)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 10)
	_modal_vbox.add_child(footer)
	var reroll := Button.new()
	reroll.name = "DraftRerollBtn"
	reroll.text = "重随选项（剩余 %d 次）" % run.rerolls_left
	reroll.icon = ICON_DICE
	reroll.expand_icon = true
	reroll.add_theme_constant_override("icon_max_width", 20)
	reroll.disabled = run.rerolls_left <= 0
	reroll.custom_minimum_size = Vector2(210, 42)
	Hades.style_button(reroll, Hades.GOLD, false)
	reroll.pressed.connect(func() -> void:
		audio.play_click()
		var rolled := run.try_reroll_draft()
		if not rolled.is_empty():
			_active_draft_choices = rolled
			_render_draft_modal())
	footer.add_child(reroll)


func _open_chest_modal(chest: Dictionary) -> void:
	_open_modal_shell(500.0)
	var evo_dict: Dictionary = chest.get("evolution", {})
	var relic_dict: Dictionary = chest.get("relic", {})
	var has_evo: bool = not evo_dict.is_empty()
	_modal_vbox.add_child(_make_modal_header(
		"神话超武进化觉醒！" if has_evo else "精英秘宝宝箱",
		ICON_STAR if has_evo else ICON_SANCTUM, Hades.GOLD))

	if has_evo:
		var w: Dictionary = evo_dict
		var ename := Hades.make_label("「%s」" % str(w.evo_name), 18, Color(w.color), true)
		ename.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_modal_vbox.add_child(ename)
		var edesc := Hades.make_label(str(w.evo_desc), 14, Hades.INK_IVORY)
		edesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_modal_vbox.add_child(edesc)

	if not relic_dict.is_empty():
		var r: Dictionary = relic_dict
		var rlbl := Hades.make_label("获得遗物：%s — %s" % [str(r.name), str(r.desc)], 14, Hades.VIOLET)
		rlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_modal_vbox.add_child(rlbl)

	_modal_vbox.add_child(Hades.make_label("掠夺战利品：+%d 金币！" % int(chest.gold), 14, Hades.GOLD))

	var cont := Button.new()
	cont.name = "ChestContinueBtn"
	cont.text = "继续深入"
	cont.custom_minimum_size = Vector2(0, 48)
	Hades.style_button(cont, Hades.GOLD, true)
	cont.pressed.connect(func() -> void:
		audio.play_click()
		_close_modal()
		_handle_combat_victory_flow())
	_modal_vbox.add_child(cont)


func _open_victory_banner_modal() -> void:
	_open_modal_shell(460.0)
	_modal_vbox.add_child(_make_modal_header("肃清此室", ICON_SWORD, Hades.JADE))
	var stats := Hades.make_label("生命 %d/%d  ·  金币 %d  ·  本局累计星辰碎片：+%d" % [run.hp, run.max_hp, run.gold, run.shards_earned_run], 14, Hades.INK_IVORY)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_vbox.add_child(stats)
	var next_btn := Button.new()
	next_btn.name = "VictoryMapBtn"
	next_btn.text = "返回尖塔地图继续探索"
	next_btn.icon = ICON_SWORD
	next_btn.expand_icon = true
	next_btn.add_theme_constant_override("icon_max_width", 20)
	next_btn.custom_minimum_size = Vector2(0, 48)
	Hades.style_button(next_btn, Hades.JADE, true)
	next_btn.pressed.connect(func() -> void:
		audio.play_click()
		_close_modal()
		var adv := run.advance_after_victory()
		if str(adv.screen) == "victory":
			_open_run_end_modal(true)
		else:
			_show_screen("map"))
	_modal_vbox.add_child(next_btn)


func _open_event_modal() -> void:
	_open_modal_shell(520.0)
	_modal_vbox.add_child(_make_modal_header(str(_active_event.title), ICON_ORACLE, Hades.VIOLET))
	var body := Hades.make_label(str(_active_event.text), 14, Hades.INK_IVORY)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_vbox.add_child(body)
	for ch: Dictionary in _active_event.choices:
		var btn := Button.new()
		btn.text = str(ch.label)
		btn.custom_minimum_size = Vector2(0, 46)
		Hades.style_button(btn, Hades.VIOLET, false)
		btn.pressed.connect(func() -> void:
			audio.play_click()
			var outcome := run.resolve_event_choice(ch)
			if run.pending_level_ups > 0:
				_pending_after_modal = "map"
				_open_draft_modal()
			else:
				_open_simple_result_modal(str(_active_event.title), outcome))
		_modal_vbox.add_child(btn)


func _open_shrine_modal() -> void:
	_open_modal_shell(500.0)
	_modal_vbox.add_child(_make_modal_header("冥火营火", ICON_FLAME, Hades.JADE))
	_modal_vbox.add_child(Hades.make_label("选择一项赐福，准备迎接前方强敌：", 14, Hades.INK_MUTED))
	var evo_ready := not run.available_evolutions().is_empty()
	var opts := [
		["rest", "在火旁休整（回复 40% 最大生命）", Hades.JADE, ICON_HEART],
		["temper", "淬炼主动神技（随机一项神技 +1 级）", Hades.GOLD, ICON_SWORD],
		["evolve", "锻造神话超武进化！" if evo_ready else "冥想感悟（免费升级三选一）", Hades.VIOLET, ICON_STAR]
	]
	for opt in opts:
		var b := Button.new()
		b.text = str(opt[1])
		b.icon = opt[3]
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 20)
		b.custom_minimum_size = Vector2(0, 48)
		Hades.style_button(b, opt[2], evo_ready and str(opt[0]) == "evolve")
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
	_modal_vbox.add_child(_make_modal_header("冥河商贩（持有金币：%d）" % run.gold, ICON_GOLD, Hades.GOLD))
	for item: Dictionary in _active_shop_stock:
		var b := Button.new()
		var bought := bool(item.get("bought", false))
		b.text = "%s — %s  【%s】" % [str(item.name), str(item.desc), "已售罄" if bought else ("%d 金币" % int(item.price))]
		b.disabled = bought or run.gold < int(item.price)
		b.custom_minimum_size = Vector2(0, 48)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		Hades.style_button(b, Hades.GOLD, false)
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(func() -> void:
			audio.play_coin()
			run.buy_shop_item(item)
			if run.pending_level_ups > 0:
				_pending_after_modal = "map"
				_open_draft_modal()
			else:
				_open_shop_modal())
		_modal_vbox.add_child(b)
	var leave := Button.new()
	leave.text = "离开商贩"
	leave.custom_minimum_size = Vector2(0, 44)
	Hades.style_button(leave, Hades.BORDER_BRONZE, true)
	leave.pressed.connect(func() -> void:
		audio.play_click()
		_close_modal()
		_show_screen("map"))
	_modal_vbox.add_child(leave)


func _open_treasure_modal(res: Dictionary) -> void:
	_open_modal_shell(500.0)
	_modal_vbox.add_child(_make_modal_header("圣殿秘宝库", ICON_SANCTUM, Hades.GOLD))
	if not res.relic.is_empty():
		var r: Dictionary = res.relic
		_modal_vbox.add_child(Hades.make_label("发现遗物：%s — %s" % [str(r.name), str(r.desc)], 14, Hades.VIOLET))
	if not res.evolution.is_empty():
		var w: Dictionary = res.evolution
		_modal_vbox.add_child(Hades.make_label("神话超武进化：「%s」！" % str(w.evo_name), 16, Hades.GOLD, true))
	_modal_vbox.add_child(Hades.make_label("获得 +%d 星辰碎片，可用于圣殿永久升级！" % int(res.shards), 14, Hades.JADE))
	var ok := Button.new()
	ok.text = "返回尖塔地图"
	ok.custom_minimum_size = Vector2(0, 46)
	Hades.style_button(ok, Hades.GOLD, true)
	ok.pressed.connect(func() -> void:
		audio.play_click()
		_close_modal()
		_show_screen("map"))
	_modal_vbox.add_child(ok)


func _open_simple_result_modal(heading: String, text: String) -> void:
	_open_modal_shell(460.0)
	_modal_vbox.add_child(Hades.make_label(heading, 18, Hades.GOLD, true))
	var msg := Hades.make_label(text, 14, Hades.INK_IVORY)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_vbox.add_child(msg)
	var ok := Button.new()
	ok.text = "继续"
	ok.custom_minimum_size = Vector2(0, 46)
	Hades.style_button(ok, Hades.JADE, true)
	ok.pressed.connect(func() -> void:
		audio.play_click()
		_close_modal()
		_show_screen("map"))
	_modal_vbox.add_child(ok)


func _open_run_end_modal(victorious: bool) -> void:
	_open_modal_shell(500.0)
	_modal_vbox.add_child(_make_modal_header(
		"圣殿征服成功！" if victorious else "陨落于尖塔深处",
		ICON_CROWN if victorious else ICON_SKULL,
		Hades.GOLD if victorious else Hades.CRIMSON))
	var summary := Hades.make_label("抵达第 %d 章 · 探索层数：%d · 最高等级：Lv%d · 最高连消：%d 连\n本局带回星辰碎片：+%d（当前总计 %d 碎片）" % [
		run.act_index, run.floors_cleared, run.level, run.best_combo_in_run, run.shards_earned_run, meta.star_shards], 14, Hades.INK_IVORY)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_vbox.add_child(summary)
	if not run.newly_unlocked_milestones.is_empty():
		for m: Dictionary in run.newly_unlocked_milestones:
			_modal_vbox.add_child(Hades.make_label("达成里程碑：%s — %s（+%d 碎片）" % [str(m.name), str(m.unlocks), int(m.reward_shards)], 13, Hades.JADE))
	var hub_btn := Button.new()
	hub_btn.name = "ReturnToSanctumBtn"
	hub_btn.text = "返回圣殿 · 升级图腾与建筑"
	hub_btn.icon = ICON_SANCTUM
	hub_btn.expand_icon = true
	hub_btn.add_theme_constant_override("icon_max_width", 20)
	hub_btn.custom_minimum_size = Vector2(0, 50)
	Hades.style_button(hub_btn, Hades.GOLD, true)
	hub_btn.pressed.connect(func() -> void:
		audio.play_click()
		_close_modal()
		_hub_tab = "sanctum"
		_show_screen("hub"))
	_modal_vbox.add_child(hub_btn)
