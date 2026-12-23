class_name WordJelly
extends "res://scripts/jelly_match.gd"
## Seven-column word construction, with the established jelly input and rewards.

signal collected(event_id: String, word: Dictionary, amount: int, fragments: int, origin: Vector2)
signal word_merged(word: Dictionary)
signal batch_collection_started
signal stage_clear_announced
signal combo_coins_earned(event_id: String, origin: Vector2)

const WordModel = preload("res://scripts/word_jelly_model.gd")
const WordTile = preload("res://scripts/word_jelly_tile.gd")
const Palette = preload("res://scripts/word_jelly_palette.gd")
const WordReveal = preload("res://scripts/word_jelly_word_reveal.gd")
const CollectionEffects = preload("res://scripts/word_jelly_collection_fx.gd")
const StageBanner = preload("res://scripts/word_jelly_stage_banner.gd")
const PracticePanel = preload("res://scripts/word_jelly_practice.gd")
const CollectButton = preload("res://scripts/word_jelly_collect_button.gd")
const FillButton = preload("res://scripts/word_jelly_fill_button.gd")
const PowerupButton = preload("res://scripts/word_jelly_powerup_button.gd")
const PowerupEffects = preload("res://scripts/word_jelly_powerup_effects.gd")
const ReadPanel = preload("res://scripts/jelly_read_panel.gd")
const ComboHUD = preload("res://scripts/word_jelly_combo.gd")
const BossView = preload("res://scripts/word_jelly_boss_view.gd")
const LevelBadge = preload("res://scripts/word_jelly_level_badge.gd")
const AmbientBudget = preload("res://scripts/word_jelly_ambient_budget.gd")
const SettledBodyLayer = preload("res://scripts/jelly_settled_body_layer.gd")
const PublicationCache = preload("res://scripts/word_jelly_publication_cache.gd")
const SkillButton = preload("res://scripts/word_jelly_skill_button.gd")
const BoonDraft = preload("res://scripts/word_jelly_boon_draft.gd")
const RpgCatalog = preload("res://scripts/word_jelly_rpg_catalog.gd")
const COLLECTION_GLOW = preload("res://assets/chests/shared/effects/portal_glow.png")
const POWERUP_SPARKLE = preload("res://assets/chests/shared/effects/sparkle.png")
const POWERUP_RAYS = preload("res://assets/chests/shared/effects/rays.png")
const WELL_CLOUDS = preload("res://assets/images/jelly-match/well/clouds.png")
const WELL_SURFACE = preload("res://scripts/word_jelly_well.gdshader")

var credit_collection: Callable:
	set(value):
		credit_collection = value
		game.credit_collection = value
var purchase_powerup: Callable:
	set(value):
		purchase_powerup = value
		game.purchase_powerup = value
var coin_balance: Callable
var powerup_buttons: Dictionary = {}
var _goal_merge_id: String = ""
var _goal_merge_price: int = 0
var _goal_hover_word: String = ""
var _goal_hover_elapsed: float = 0.0
var _goal_locate_word: String = ""
var _goal_locate_remaining: float = 0.0
var _auto_merge_hovered: bool = false
var _auto_merge_hover_elapsed: float = 0.0
var _auto_collect_hovered: bool = false
var _auto_collect_hover_elapsed: float = 0.0
var _fill_preference: bool = false
var _fill_button := FillButton.new()
var _powerup_effects: PowerupEffects
var _powerup_arrivals: Array[Dictionary] = []
var _powerup_frame_end: float = -1.0
var _powerup_frame_receipt: String = ""
var _powerup_frame_generation: int = -1
var _collection_origins: Dictionary = {}
var _rest_rects: Dictionary = {}
var _reflow: Dictionary = {}
var _keyboard_source: int = -1
var _palette := Palette.new()
var _palette_indices: Dictionary = {}
var _palette_cache: Dictionary = {}
var _arrival_origins: Dictionary = {}
var _preview_generated: int = -1
var _word_reveal: WordReveal
var _combo_hud: ComboHUD
var _collection_effects: CollectionEffects
var _stage_banner: StageBanner
var _practice_panel: PracticePanel
var _presentation_elapsed: float = 0.0
var collect_button: CollectButton
var _action_divider := ColorRect.new()
var _action_panel := Panel.new()
var _action_surface := StyleBoxFlat.new()
var _placement_tile: WordTile
var _placement: Dictionary = {}
var _placement_cache_key: Array = []
var _placement_cache_valid: bool = false
var _completion_source: int = -1
var _completion_elapsed: float = 0.0
var _fusion_drag: Dictionary = {}
var _fusion_tap: Dictionary = {}
var _queued_collections: Dictionary = {}
var _error_notice_reserved: bool = false
var _well_art := TextureRect.new()
var _well_frame := Panel.new()
var _read_panel: ReadPanel
var _read_cell: Dictionary = {}
var _requested_pause: bool = false
var _layout_too_small: bool = false
var _preview_layout_generation: int = -1
var _preview_layout_rows: int = 1
var _size_cover: ColorRect
var _size_message: Label
var _read_hold_id: int = -1
var _read_hold_elapsed: float = 0.0
var _tile_press_started_ms: int = -1
var _view_update_active: bool = false
var _view_cells: Dictionary = {}
var _view_mergeable: Dictionary = {}
var _view_space_known: bool = false
var _view_space_area: int = 0
var _view_space_cells: Dictionary = {}
var _view_space_dragged: int = -1
var _view_space_return_area: int = 0
var _view_drop_known: bool = false
var _view_drop_available: bool = false
var _view_geometry_stable: bool = false
var _drop_cache_key: Array = []
var _drop_cache_available: bool = false
var _view_palette_ready: bool = false
var _boss_view: BossView
var _merged_level_badge := LevelBadge.new()
var _skill_button := SkillButton.new()
var _boon_draft := BoonDraft.new()
var _recovery_hint := Style.label("", 12)
var _preview_drop_available: bool = false
var _processing_generation: int = -1
var _tiles_pending: bool = false
var _publish_pending: bool = false
var _idle_collection_visual: Dictionary = {}
var _ambient_budget := AmbientBudget.new()
var _settled_body_layer := SettledBodyLayer.new()
var _publication_cache := PublicationCache.new()
var _ambient_hover_id: int = -1
var _view_fusing: Dictionary = {}
var _view_settled: Dictionary = {}
var _view_arrivals: Dictionary = {}
var _view_live_ids: Array[int] = []
var _view_board_key: Array = []
var _view_board_revision: int = 0
var _view_raster_key: Array = []
var _view_topology_dirty: bool = true
var _pose_revision: int = 0
var _tile_pose_keys: Dictionary = {}
var _tile_pose_dirty: Dictionary = {}
var _active_tile_ids: Dictionary = {}
var _dynamic_tile_ids: Dictionary = {}
var _interactive_tile_ids: Dictionary = {}
var _ambient_priority_batch_open: bool = false
var _palette_key: Array = []
var _controls_key: Array = []
var _hud_key: Array = []
var _hint_key: Array = []
var _hint_matching_ids: Array[int] = []
var _hint_animated_ids: Array[int] = []
var _hint_live_ids: Dictionary = {}
var _hint_cohort_key: Array = []
var _hint_semantic_key: Array = []
var _hint_pose_key: Array = []
var _marks_key: Array = []
var _contact_tile_ids: Dictionary = {}
var _boss_statuses: Dictionary = {}
var _boss_status_revision: int = 0
var _boss_idle_key: Array = []
var _boss_rects: Dictionary = {}
var _boss_rect_key: Array = []
var _powerup_pose_active: bool = false
var _powerup_fragment_ids: Array[int] = []
var _board_had_loot_flights: bool = false
var _well_impulse_elapsed: float = 1.0
var _well_impulse_strength: float = 0.0
var _well_impulse_tint: Color = Color("#ffde7a")
var _well_impulse_dir: Vector2 = Vector2(0.0, 1.0)
var _well_base_pos: Vector2 = Vector2.ZERO
var _board_recoil_offset: Vector2 = Vector2.ZERO
var _board_ripples: Array[Dictionary] = []
var _ripple_tile_ids: Dictionary = {}
var _tile_flashes: Dictionary = {}
var _tile_aftershocks: Dictionary = {}
var _contact_pop_pulse: Dictionary = {}
var _tile_pickup_pulses: Dictionary = {}
var _tile_column_cushions: Dictionary = {}
var _drag_jiggle_pos: Vector2 = Vector2.ZERO
var _drag_jiggle_vel: Vector2 = Vector2.ZERO
var _drag_jiggle_has_pos: bool = false
var _last_contact_match_pair := Vector2i(-1, -1)
const WELL_IMPULSE_SECONDS: float = 0.14
const BOARD_RIPPLE_SECONDS: float = 0.24
const MERGE_IMPACT_P: float = 0.22
const MERGE_AFTERSHOCK_SECONDS: float = 0.26
const PICKUP_POP_SECONDS: float = 0.20
const COLUMN_CUSHION_SECONDS: float = 0.22
var _presentation_work: Dictionary = {"view_passes": 0, "tiles_classified": 0,
	"tiles_posed": 0, "topology_passes": 0, "palette_passes": 0,
	"mark_passes": 0, "control_passes": 0, "hint_searches": 0, "boss_passes": 0}
const READ_HOLD_SECONDS: float = 0.45
const COLLECTION_CLICK_MAX_MS: int = 500
const STAGE_WARNING_SECONDS: float = 10.0
const ANIMATED_MATCH_HINT_LIMIT: int = 3

func _init() -> void:
	super()
	name = "WordJelly"
	add_child(_settled_body_layer)
	move_child(_settled_body_layer, 0)
	_well_art.name = "CloudPatternWell"
	_well_art.texture = WELL_CLOUDS
	_well_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_well_art.stretch_mode = TextureRect.STRETCH_SCALE
	_well_art.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_well_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var well_material := ShaderMaterial.new()
	well_material.shader = WELL_SURFACE
	_well_art.material = well_material
	add_child(_well_art)
	move_child(_well_art, 0)
	_well_frame.name = "StorybookWellFrame"
	_well_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_well_frame.focus_mode = Control.FOCUS_NONE
	_well_frame.add_theme_stylebox_override("panel", Style.well_frame_box())
	add_child(_well_frame)
	move_child(_well_frame, 1)
	game = WordModel.new()
	game.finish_feedback_ready = _finish_feedback_ready
	_palette.compatibility = game.parts_compatible
	game.word_attempted.connect(func(id: String, ids: Array[String], correct: bool) -> void:
		word_attempted.emit(id, ids, correct))
	game.cue_requested.connect(_cue)
	game.fusion_started.connect(_merge_started)
	game.fusion_completed.connect(_fusion_completed)
	game.collected.connect(_collected)
	game.collection_started.connect(_collection_started)
	game.chest_milestone.connect(_chest_milestone)
	game.finished.connect(_finished)
	game.powerup_feedback.connect(_powerup_feedback)
	game.powerup_insufficient.connect(_powerup_insufficient)
	game.powerup_fragment_arrived.connect(_powerup_fragment_arrived)
	game.drag_blocked.connect(_drag_blocked)
	game.combo_changed.connect(_combo_changed)
	game.boss_changed.connect(_sync_boss)
	game.motion_advanced.connect(_advance_board_presentation)
	game.challenge_time_awarded.connect(func(seconds: float) -> void:
		_stage_banner.present_time_bonus(seconds)
		audio_requested.emit("goal_complete"))
	game.stage_clear_announced.connect(func() -> void:
		_stage_banner.present_stage_clear(WordModel.STAGE_CLEAR_NOTICE_SECONDS)
		_layout()
		stage_clear_announced.emit())
	game.companion_skill_changed.connect(func(_state: Dictionary) -> void:
		_refresh_skill_button())
	game.companion_skill_triggered.connect(func(payload: Dictionary) -> void:
		var stance: Dictionary = RpgCatalog.stance_by_id(str(payload.get("stance", "scholar")))
		_trigger_well_impulse(0.85, stance.accent)
		_refresh_skill_button()
		_sync_tiles()
		_publish())
	game.challenge_boon_draft_requested.connect(func(options: Array) -> void:
		_boon_draft.present(options)
		_publish())
	game.challenge_boon_applied.connect(func(boon: Dictionary) -> void:
		_boon_draft.dismiss()
		_trigger_well_impulse(0.95, boon.get("accent", Color("#ffde7a")))
		_refresh_skill_button()
		_publish())
	game.fusion_started.connect(_powerup_fusion_started)
	for tile: Tile in _preview_tiles:
		remove_child(tile)
		tile.free()
	_preview_tiles.clear()
	_preview_origins.clear()
	for index in range(WordModel.UPCOMING_COUNT):
		var tile := WordTile.new()
		tile.name = "UpcomingWordPart%d" % (index + 1)
		tile.disabled = true
		tile.focus_mode = Control.FOCUS_NONE
		add_child(tile)
		_preview_tiles.append(tile)
		_preview_origins.append(Vector2.ZERO)
		tile.read_requested.connect(_show_read)
	drop_button.set("accessibility_name", "Drop the next roots and pictures")
	_word_reveal = WordReveal.new()
	add_child(_word_reveal)
	_combo_hud = ComboHUD.new()
	_combo_hud.z_index = 60
	add_child(_combo_hud)
	# Large blooms remain behind the compact chest prompt as well as word cards.
	_loot_detail.z_index = _word_reveal.z_index + 1
	_collection_effects = CollectionEffects.new()
	add_child(_collection_effects)
	_stage_banner = StageBanner.new()
	add_child(_stage_banner)
	_practice_panel = PracticePanel.new()
	_practice_panel.stage_timer = _stage_banner
	_practice_panel.word_progressed.connect(func(_id: String, complete: bool) -> void:
		if complete and _can_play():
			audio_requested.emit("goal_complete"))
	_practice_panel.word_hovered.connect(_goal_hovered)
	_practice_panel.word_locate_requested.connect(_locate_goal_word)
	_practice_panel.merge_requested.connect(_activate_goal_merge)
	add_child(_practice_panel)
	_boss_view = BossView.new()
	_boss_view.audio_requested.connect(func(cue: String) -> void:
		audio_requested.emit(cue)
		if cue == "boss-hit":
			_trigger_well_impulse(0.68, Color("#ffd466"), Vector2(1.0, -0.35))
		elif cue == "boss-hit-heavy":
			_trigger_well_impulse(0.82, Color("#ffcf56"), Vector2(1.0, -0.30))
		elif cue == "boss-hit-power":
			_trigger_well_impulse(0.95, Color("#ffe382"), Vector2(1.0, -0.25))
		elif cue == "boss-ward-break":
			_trigger_well_impulse(0.62, Color("#8ce0ff"), Vector2(1.0, -0.25))
		elif cue == "boss-clone-pop":
			_trigger_well_impulse(0.45, Color("#c79cfa"), Vector2(1.0, -0.20))
		elif cue == "boss-win":
			_trigger_well_impulse(1.0, Color("#ffe38a"), Vector2(1.0, -0.25))
		elif cue == "boss-kick":
			_trigger_well_impulse(0.75, Color("#e8a26a"), Vector2(0.0, 1.0)))
	add_child(_boss_view)
	_merged_level_badge.z_index = 36
	add_child(_merged_level_badge)
	_merged_level_badge.hide()
	_skill_button.z_index = 36
	_skill_button.pressed.connect(_trigger_companion_skill)
	add_child(_skill_button)
	_boon_draft.boon_selected.connect(func(boon_id: String) -> void:
		if _can_play():
			game.select_challenge_boon(boon_id))
	add_child(_boon_draft)
	_recovery_hint.name = "WordJellyRecoveryHint"
	_recovery_hint.z_index = 36
	_recovery_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recovery_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_recovery_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_recovery_hint)
	_recovery_hint.hide()
	collect_button = CollectButton.new()
	collect_button.name = "WordJellyCollectAll"
	collect_button.preview_changed.connect(_auto_collect_hover_changed)
	collect_button.pressed.connect(_collect_all)
	collect_button.z_index = 5
	add_child(collect_button)
	_action_panel.name = "JellyActionRail"
	_action_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action_panel.z_index = 4
	_action_panel.add_theme_stylebox_override("panel", _action_surface)
	_action_panel.hide()
	add_child(_action_panel)
	_fill_button.name = "WordJellyFillMode"
	_fill_button.toggle_mode = true
	_fill_button.toggled.connect(_set_fill_mode)
	_fill_button.z_index = 5
	_fill_button.visible = false
	_fill_button.disabled = true
	_fill_button.focus_mode = Control.FOCUS_NONE
	add_child(_fill_button)
	for kind: String in WordModel.POWERUP_PRICES:
		if kind == "family_merge":
			continue
		var button := PowerupButton.new()
		button.configure(kind, game.powerup_price(kind), reduced_motion)
		button.pressed.connect(_activate_powerup.bind(kind))
		if kind == "auto_merge":
			button.preview_changed.connect(_auto_merge_hover_changed)
		button.z_index = 5
		add_child(button)
		powerup_buttons[kind] = button
	_action_divider.name = "PaidToolsDivider"
	_action_divider.color = Style.EDGE
	_action_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action_divider.z_index = 5
	_action_divider.hide()
	add_child(_action_divider)
	_powerup_effects = PowerupEffects.new()
	add_child(_powerup_effects)
	_placement_tile = WordTile.new()
	_placement_tile.name = "WordJellyPlacement"
	_placement_tile.disabled = true
	_placement_tile.focus_mode = Control.FOCUS_NONE
	_placement_tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_placement_tile.hide()
	add_child(_placement_tile)
	_size_cover = ColorRect.new()
	_size_cover.name = "JellyLayoutPause"
	_size_cover.color = Color(Style.PAPER, 0.97)
	_size_cover.z_index = 90
	_size_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_size_cover)
	_size_message = Style.label("Make the window larger or rotate your device.\nYour game is paused.", 18)
	_size_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_size_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_size_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_size_cover.add_child(_size_message)
	_size_cover.hide()
	_read_panel = ReadPanel.new()
	_read_panel.dismissed.connect(_close_read)
	_read_panel.pronunciation_requested.connect(func() -> void:
		var word: Dictionary = _pronunciation_word(_read_cell)
		if not word.is_empty():
			word_requested.emit(word.duplicate(true)))
	add_child(_read_panel)

func configure(words: Array, level: int, theme: Dictionary, chests: Dictionary, reduced: bool, seed_value: int = -1) -> bool:
	if not super.configure(words, level, theme, chests, reduced, seed_value):
		return false
	_fill_button.reset()
	_fill_button.hide()
	_refresh_controls()
	return true


func set_pip_level(level: int) -> void:
	if game.pip_level == maxi(0, level):
		return
	game.set_pip_level(level)
	_refresh_controls()
	_publish()


func _powerup_insufficient(kind: String, missing_coins: int) -> void:
	if kind == "family_merge" and not _goal_merge_id.is_empty():
		_practice_panel.insufficient_coins(_goal_merge_id, missing_coins)
	if powerup_buttons.has(kind):
		powerup_buttons[kind].insufficient_coins(missing_coins)
	_publish()

func stop() -> void:
	_ambient_hover_id = -1
	_ambient_budget.clear()
	_view_fusing.clear()
	_view_settled.clear()
	_view_arrivals.clear()
	_view_live_ids.clear()
	_view_board_key.clear()
	_view_raster_key.clear()
	_view_topology_dirty = true
	_tile_pose_keys.clear()
	_tile_pose_dirty.clear()
	_active_tile_ids.clear()
	_dynamic_tile_ids.clear()
	_interactive_tile_ids.clear()
	_ambient_priority_batch_open = false
	_placement_cache_key.clear()
	_drop_cache_key.clear()
	_palette_key.clear()
	_controls_key.clear()
	_hud_key.clear()
	_hint_key.clear()
	_hint_matching_ids.clear()
	_hint_animated_ids.clear()
	_hint_live_ids.clear()
	_hint_cohort_key.clear()
	_hint_semantic_key.clear()
	_hint_pose_key.clear()
	_marks_key.clear()
	_contact_tile_ids.clear()
	_boss_statuses.clear()
	_boss_idle_key.clear()
	_boss_rects.clear()
	_boss_rect_key.clear()
	_powerup_pose_active = false
	_powerup_fragment_ids.clear()
	_board_had_loot_flights = false
	_clear_impact_ripples()
	_last_contact_match_pair = Vector2i(-1, -1)
	_fill_button.reset()
	_fill_button.hide()
	_queued_collections.clear()
	if _stage_banner != null:
		_stage_banner.reset()
	if _practice_panel != null:
		_practice_panel.set_stage({})
	if _skill_button != null:
		_skill_button.hide()
	if _boon_draft != null:
		_boon_draft.dismiss()
	_presentation_elapsed = 0.0
	if _collection_effects != null:
		_collection_effects.reset()
	_read_cell.clear()
	_requested_pause = false
	_layout_too_small = false
	if _read_panel != null:
		_read_panel.hide()
	if _size_cover != null:
		_size_cover.hide()
	game.finish_powerup()
	_powerup_arrivals.clear()
	if _powerup_effects != null:
		_powerup_effects.reset()
		_powerup_effects.hide()
	for button: PowerupButton in powerup_buttons.values():
		button.reset()
	game.cancel_collection_batch()
	if collect_button != null:
		collect_button.reset()
	if _word_reveal != null:
		_word_reveal.reset()
	super.stop()
	_collection_origins.clear()
	_rest_rects.clear()
	_reflow.clear()
	_keyboard_source = -1
	_palette.clear()
	_palette_indices.clear()
	_palette_cache.clear()
	_arrival_origins.clear()
	_placement.clear()
	_placement_tile.tile_id = -1
	_placement_tile._picture.texture = null
	_placement_tile.hide()

func pause(value: bool = true, preserve_effects: bool = false) -> void:
	if value and _stage_banner != null and not _stage_banner.entry_active():
		_stage_banner.dismiss()
	_requested_pause = value
	if value and not preserve_effects and _collection_effects != null:
		_collection_effects.reset()
	if value and not preserve_effects and _word_reveal != null:
		_word_reveal.reset()
	_apply_pause_reasons()
	if _powerup_effects != null:
		_powerup_effects.visible = not _paused and _can_play()

func _apply_pause_reasons() -> void:
	var finishing_stage: bool = game != null and game.stage_ending()
	super.pause(_requested_pause or ((_layout_too_small or not _read_cell.is_empty() or _stage_banner.ready_pending()) and not finishing_stage))
	_fill_button.pause_feedback(_paused)
	for button: PowerupButton in powerup_buttons.values():
		button.pause_feedback(_paused)
	# The reason can change while the combined pause remains true.
	_refresh_controls()

func _show_read(id: int) -> void:
	if not _can_play() or game.powerup_active() or game.collection_batch_active():
		return
	var target: Dictionary = _cell(id)
	if target.is_empty():
		for item: Dictionary in game.upcoming:
			if int(item.get("id", -1)) == id:
				target = item
				break
	if target.is_empty() or str(target.get("jelly_kind", "")) == "picture":
		return
	_read_cell = target.duplicate(true)
	_apply_pause_reasons()
	_read_panel.present(str(target.get("display_text", target.text)), not str(_pronunciation_word(target).get("audio", "")).is_empty())
	_publish()

func _close_read() -> void:
	var id: int = int(_read_cell.get("id", -1))
	_read_cell.clear()
	_read_panel.hide()
	_apply_pause_reasons()
	if _can_play() and _tiles.has(id):
		_tiles[id].grab_focus()
	elif _can_play():
		for preview: WordTile in _preview_tiles:
			if preview.tile_id == id and preview.visible and not preview.disabled:
				preview.grab_focus()
				break
	_publish()

func _read_action_at(point: Vector2) -> bool:
	for tile: WordTile in _tiles.values() + _preview_tiles:
		if tile._read_button.is_visible_in_tree() and tile._read_button.get_global_rect().has_point(point):
			return true
	return false

func set_reduced_motion(value: bool) -> void:
	_pose_revision += 1
	_hint_key.clear()
	_palette_key.clear()
	_controls_key.clear()
	_hud_key.clear()
	_ambient_budget.set_reduced_motion(value)
	_practice_panel.reduced_motion = value
	for row: Dictionary in _practice_panel._rows:
		row.surface.set_reduced_motion(value)
	_combo_hud.reduced_motion = value
	_stage_banner.reduced_motion = value
	_word_reveal.set_reduced_motion(value)
	_collection_effects.set_reduced_motion(value)
	collect_button.set_reduced_motion(value)
	_fill_button.set_reduced_motion(value)
	for kind: String in powerup_buttons:
		powerup_buttons[kind].set_reduced_motion(value)
	if value:
		_reset_well_impulse()
		_clear_impact_ripples()
	super.set_reduced_motion(value)

func _visibility_changed() -> void:
	if not is_visible_in_tree() and _collection_effects != null:
		_collection_effects.reset()
	if not is_visible_in_tree() and _word_reveal != null:
		_word_reveal.reset()
	super._visibility_changed()

func _finished(result: Dictionary) -> void:
	_queued_collections.clear()
	_combo_hud.reset()
	_word_reveal.reset()
	_collection_effects.reset()
	_powerup_effects.hide()
	_boon_draft.dismiss()
	_reset_well_impulse()
	_clear_impact_ripples()
	super._finished(result)


func _finish_feedback_ready() -> bool:
	return _collection_effects._entries.is_empty() and _word_reveal._entries.is_empty() \
		and _loot_flights.is_empty() and not _loot_meter.is_filling() \
		and not _reward_presentation.is_active() and not _practice_panel.feedback_active() \
		and not _stage_banner.rating_feedback_active()

func cancel_input() -> void:
	_set_ambient_hover(-1)
	_end_view_update()
	_goal_hover_word = ""
	_goal_hover_elapsed = 0.0
	_goal_locate_word = ""
	_goal_locate_remaining = 0.0
	_auto_merge_hovered = false
	_auto_merge_hover_elapsed = 0.0
	_auto_collect_hovered = false
	_auto_collect_hover_elapsed = 0.0
	if collect_button != null:
		collect_button.clear_preview()
	if powerup_buttons.has("auto_merge"):
		powerup_buttons.auto_merge.clear_preview()
	if _practice_panel != null:
		_practice_panel._clear_hover()
	_fusion_tap.clear()
	if not _fusion_drag.is_empty():
		game.hold_merge_for_drag(str(_fusion_drag.event_id), false)
		_fusion_drag.clear()
	_read_hold_id = -1
	_read_hold_elapsed = 0.0
	_tile_press_started_ms = -1
	_keyboard_source = -1
	# Resolve the lifted body before the base view paints its resting position.
	game.set_held_tile()
	super.cancel_input()

func _drag_blocked(_reason: String) -> void:
	_cue("contact")
	_publish()

func set_learning_backdrop(active: bool) -> void:
	super.set_learning_backdrop(active)
	_well_art.visible = not active
	if _well_frame != null:
		_well_frame.visible = not active

func apply_theme(theme: Dictionary, chests: Dictionary) -> void:
	_pose_revision += 1
	_palette_key.clear()
	_controls_key.clear()
	_hud_key.clear()
	if _placement_tile != null:
		_placement_tile.tile_id = -1
	super.apply_theme(theme, chests)
	for fusion: Dictionary in game.fusions:
		var visual: Dictionary = _fusion_visuals.get(str(fusion.attempt_id), {})
		if visual.is_empty():
			continue
		_configure_tile(visual.merged, fusion.result if str(fusion.operation) == "merge" else fusion.a)
		for index in range(visual.get("parts", []).size()):
			_configure_tile(visual.parts[index], fusion.results[index])
	_refresh_fusion()

func _apply_chest_texture(texture: Texture2D) -> void:
	super._apply_chest_texture(texture)
	if _placement_tile != null:
		_placement_tile.set_chest_texture(texture)
	for visual: Dictionary in _fusion_visuals.values():
		visual.merged.set_chest_texture(texture)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _pointer == NO_POINTER:
		var point: Vector2 = get_global_transform().affine_inverse() * event.position
		_set_ambient_hover(_tile_at(point) if _can_play() else -1)
	if _read_panel != null and _read_panel.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_read()
			get_viewport().set_input_as_handled()
		return
	if _finish_is_pulling():
		return
	if game.collection_batch_active() or game.powerup_active() or game.stage_ending():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E \
		and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed and _can_play():
		if game.can_trigger_companion_skill():
			_trigger_companion_skill()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y and _can_play():
		if game.can_trigger_companion_skill():
			_trigger_companion_skill()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R \
		and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed and _can_play():
		var focused: Control = get_viewport().gui_get_focus_owner()
		for tile: WordTile in _tiles.values() + _preview_tiles:
			if tile == focused and tile.is_visible_in_tree():
				_show_read(tile.tile_id)
				get_viewport().set_input_as_handled()
				return
	if event.is_action_pressed("ui_cancel") and _keyboard_source >= 0:
		cancel_input()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.shift_pressed and event.is_action_pressed("ui_accept") and not event.echo:
		if _can_play() and _pointer == NO_POINTER:
			var focused: Control = get_viewport().gui_get_focus_owner()
			for id in _tiles:
				if _tiles[id] == focused and _settled(_cell(int(id))):
					_keyboard_source = -1 if _keyboard_source == int(id) else int(id)
					game.set_held_tile(_keyboard_source)
					_refresh_marks()
					_publish()
					get_viewport().set_input_as_handled()
					return
	super._input(event)


func _set_ambient_hover(id: int) -> void:
	if _ambient_hover_id == id:
		return
	var previous: int = _ambient_hover_id
	_ambient_hover_id = id
	if previous >= 0:
		_ambient_budget.set_priority(previous, _interactive_tile_ids.has(previous) or _hint_live_ids.has(previous))
		_tile_pose_dirty[previous] = true
	if id >= 0:
		_ambient_budget.set_priority(id, true)
		_tile_pose_dirty[id] = true

func _press(pointer: int, global_point: Vector2) -> bool:
	# A completed tap speaks; pressing before a drag never reveals a partial root.
	if _pointer != NO_POINTER or not _can_play() or _finish_is_pulling() or game.collection_batch_active() or game.powerup_active():
		return false
	if _read_action_at(global_point):
		return false
	var point: Vector2 = get_global_transform().affine_inverse() * global_point
	var merging: String = _fusion_at(point)
	if not merging.is_empty() and game.hold_merge_for_drag(merging, true):
		_keyboard_source = -1
		_pointer = pointer
		_gesture_serial += 1
		_press_point = point
		_drag_point = point
		_tile_press_started_ms = Time.get_ticks_msec()
		for fusion: Dictionary in game.fusions:
			if str(fusion.attempt_id) == merging:
				_fusion_drag = {"event_id": merging, "offset": Vector2.ZERO, "moved": false, "result": fusion.result}
		_source = int(_fusion_drag.result.id)
		if game.is_valid_word(_fusion_drag.result):
			# Keep the captured lobe's identity if it moves away during the union.
			_fusion_tap = {"event_id": merging, "result_id": _source,
				"generation": _generation, "model_generation": game._generation}
		_dragging = false
		_target = -1
		_contact_cue_target = -1
		_contact_elapsed = 0.0
		_rejection.clear()
		audio_requested.emit("pick")
		_refresh_marks()
		_publish()
		return true
	if _preview_rect.has_point(point):
		_preview_generated = game.generated_tiles
		var accepted: bool = super._press(pointer, global_point)
		if not accepted:
			# A blocked supply row can still be read without dispatching it.
			_pointer = pointer
			_preview_first_id = _preview_identity()
			_preview_canceled = true
			_press_point = point
			accepted = true
		if accepted:
			for tile: WordTile in _preview_tiles:
				if tile.visible and tile.requires_read and tile.get_rect().has_point(point):
					_read_hold_id = tile.tile_id
					_read_hold_elapsed = 0.0
					break
		return accepted
	var id: int = _tile_at(point)
	if id < 0:
		return false
	_rejection.clear()
	_keyboard_source = -1
	_pointer = pointer
	_tile_press_started_ms = Time.get_ticks_msec()
	_gesture_serial += 1
	_source = id
	game.set_held_tile(id)
	_target = -1
	_contact_cue_target = -1
	_contact_elapsed = 0.0
	_press_point = point
	_drag_point = point
	_drag_offset = point - _tiles[id].position
	_drag_jiggle_pos = point
	_drag_jiggle_vel = Vector2.ZERO
	_drag_jiggle_has_pos = true
	if not reduced_motion:
		_tile_pickup_pulses[id] = 0.0
	_dragging = false
	_read_hold_id = id if _tiles[id].requires_read else -1
	_read_hold_elapsed = 0.0
	audio_requested.emit("pick")
	_refresh_marks()
	_publish()
	return true

func _move(global_point: Vector2) -> void:
	if (get_global_transform().affine_inverse() * global_point).distance_to(_press_point) * Style.ui_scale(self) > 7.0:
		_fusion_tap.clear()
		# A deliberate drag supersedes a previously queued tap on this body.
		_queued_collections.erase(_source)
	if not _fusion_drag.is_empty():
		_drag_point = get_global_transform().affine_inverse() * global_point
		if _drag_point.distance_to(_press_point) * Style.ui_scale(self) > 7.0:
			_fusion_drag.moved = true
		if bool(_fusion_drag.moved):
			_fusion_drag.offset = _drag_point - _press_point
			_dragging = true
		if _defer_motion_visuals:
			return
		_sync_positions()
		_sound_contact()
		_publish()
		return
	if (get_global_transform().affine_inverse() * global_point).distance_to(_press_point) * Style.ui_scale(self) > 7.0:
		_read_hold_id = -1
	if _preview_first_id < 0 and not _dragging and _source >= 0:
		var point: Vector2 = get_global_transform().affine_inverse() * global_point
		if point.distance_to(_press_point) * Style.ui_scale(self) > 7.0:
			var source: int = _source
			var generation: int = _generation
			var serial: int = _gesture_serial
			# A press still supports its stack; an actual drag lifts that support.
			if not game.begin_drag(source):
				cancel_input()
				return
			if generation != _generation or serial != _gesture_serial or source != _source or not _can_play():
				return
	super._move(global_point)

func _release(global_point: Vector2) -> void:
	# Measure on release arrival, before motion rendering can turn a tap into a hold.
	var collection_click: bool = _tile_press_started_ms >= 0 \
		and Time.get_ticks_msec() - _tile_press_started_ms < COLLECTION_CLICK_MAX_MS
	_consume_drag_motion()
	if not _fusion_drag.is_empty() or not _fusion_tap.is_empty():
		_move(global_point)
	if not _fusion_tap.is_empty() and not _dragging and _pointer != NO_POINTER \
		and collection_click \
		and _can_play() and not _finish_is_pulling() and not game.collection_batch_active() and not game.powerup_active():
		# Finish the original animation, then collect its exact result once.
		_queued_collections[int(_fusion_tap.result_id)] = _fusion_tap.duplicate()
		cancel_input()
		_drain_queued_collections()
		return
	if not _fusion_drag.is_empty():
		if not bool(_fusion_drag.moved):
			cancel_input()
			return
		# A release commits the already accepted pair before the ordinary drop
		# resolves its new position or partner. Natural completion uses the same handoff.
		game.complete_merge_drag(str(_fusion_drag.event_id))
		if not _fusion_drag.is_empty() or _source < 0:
			cancel_input()
			return
	if _dragging and _tiles.has(_source):
		_drag_point = get_global_transform().affine_inverse() * global_point
		_tiles[_source].position = _drag_point - _drag_offset
		_sync_positions()
	if _dragging and _target >= 0 and not game.merging_result(_target).is_empty():
		var source: int = _source
		var target: int = _target
		var body: WordTile = _feedback_body()
		var from: Vector2 = body.position
		var held: Dictionary = {"origin_a": body.get_rect().get_center(),
			"origin_b": _tile_rect(game.merging_result(target)).get_center()}
		cancel_input()
		_merge(source, target, from, held, true)
		return
	_read_hold_id = -1
	_read_hold_elapsed = 0.0
	_tile_press_started_ms = -1
	_fusion_tap.clear()
	if _preview_first_id >= 0:
		# A partial timed dispatch can leave the first slot unchanged while the
		# pressed packet has already departed through its other open columns.
		_preview_canceled = _preview_canceled or _preview_generated != game.generated_tiles
		super._release(global_point)
		return
	var source: int = _source
	var was_dragging: bool = _dragging
	var point: Vector2 = get_global_transform().affine_inverse() * global_point
	var valid_tap: bool = _can_play() and source >= 0 and not was_dragging \
		and point.distance_to(_press_point) * Style.ui_scale(self) <= 7.0 and _tile_at(point) == source \
		and (not game.is_valid_word(_cell(source)) or collection_click)
	super._release(global_point)
	if valid_tap:
		_tap_tile(source)
	game.set_held_tile(_keyboard_source)
	_sync_positions()

func _release_empty_space(source: int, from: Vector2) -> void:
	var destination: Dictionary = _placement_at(source, from, _drag_point, true)
	var generation: int = _generation
	if bool(destination.get("valid", false)) and game.reposition(source, int(destination.column), int(destination.row)):
		if generation != _generation or not _can_play():
			return
		_snapbacks.erase(source)
		var placed: Dictionary = game.cell(source)
		# Gravity reserves the supported destination immediately. Start its visual
		# fall at pointer-up, even when it lands back in the original board slot.
		_rest_rects[source] = _tile_rect(placed)
		if reduced_motion:
			_reflow.erase(source)
		else:
			_reflow[source] = {"from": from, "started": float(placed.age), "falling": bool(placed.get("falling", false))}
		_sync_positions()
		_refresh_hud()
		queue_redraw()
		audio_requested.emit("release")
	else:
		super._release_empty_space(source, from)

func _placement_at(id: int, from: Vector2, pointer: Vector2, fresh: bool = false) -> Dictionary:
	if _pitch <= 0.0 or not _board.has_point(pointer) or not _tiles.has(id):
		return {}
	# Snap the held body's origin, preserving where the finger grabbed it.
	var grid: Vector2 = (from - _board.position - Vector2.ONE * _gap * 0.5) / _pitch
	var column: int = roundi(grid.x)
	var row: int = roundi(grid.y)
	var cell: Dictionary = _cell(id).duplicate()
	if cell.is_empty():
		return {}
	# Geometry revisions include settlement and fusion reservations. Pointer
	# motion within one rounded slot does not require another occupancy scan.
	# Pointer-up always obtains a fresh model decision before committing.
	var key: Array = [_view_board_revision, id, column, row, game.phase, game.paused,
		game._stage_ending, game._combo_pending, game.powerup_active(), game.collection_batch_active(),
		game._held_tile_id, game._dragged_tile_id, game.boss.frozen(id)]
	var valid: bool
	if not fresh and _view_update_active and key == _placement_cache_key:
		valid = _placement_cache_valid
	else:
		valid = game.can_reposition(id, column, row)
		if _view_update_active and not fresh:
			_placement_cache_key = key
			_placement_cache_valid = valid
	cell.column = column
	cell.row = row
	return {"tile_id": id, "column": column, "row": row, "valid": valid,
		"rect": _tile_rect(cell)}

func _refresh_placement() -> void:
	_placement.clear()
	if _placement_tile == null:
		return
	_placement_tile.hide()
	if not _can_play() or not _dragging or _source < 0 or _target >= 0 or not _tiles.has(_source):
		return
	_placement = _placement_at(_source, _tiles[_source].position, _drag_point)
	if _placement.is_empty():
		return
	if _placement_tile.tile_id != _source:
		_configure_tile(_placement_tile, _cell(_source))
	_apply_palette(_placement_tile, _source)
	_placement_tile.position = _placement.rect.position
	_placement_tile.size = _placement.rect.size
	_placement_tile.set_projection(true)
	_placement_tile.set_support(0.0, 0.0, false)
	_placement_tile.modulate = Color(1.0, 1.0, 1.0, 0.42 if _placement.valid else 0.24)
	_placement_tile._gel.set_shader_parameter("rim_color", Color("#398b72") if _placement.valid else Color("#ce655b"))
	_placement_tile._gel.set_shader_parameter("rim_strength", 1.0)
	_placement_tile._gel.set_shader_parameter("rim_width", 1.5)
	_placement_tile.show()

func _activate(id: int) -> void:
	if not game.boss_interactable(id):
		return
	if not _can_play() or _pointer != NO_POINTER or _finish_is_pulling() or not _settled(_cell(id)) or game.collection_batch_active() or game.powerup_active():
		return
	_rejection.clear()
	if _keyboard_source >= 0 and _keyboard_source != id and _tiles.has(_keyboard_source):
		var source: int = _keyboard_source
		_keyboard_source = -1
		_merge(source, id, _tiles[source].position)
		game.set_held_tile()
	elif game.is_valid_word(_cell(id)):
		_collect(id)
	else:
		_keyboard_source = -1 if _keyboard_source == id else id
		game.set_held_tile(_keyboard_source)
		_refresh_marks()
		_publish()
		_speak_tile(id)

func _tap_tile(id: int) -> void:
	if game.is_valid_word(_cell(id)):
		_collect(id)
	else:
		_speak_tile(id)

func _pronunciation_word(tile: Dictionary) -> Dictionary:
	if str(tile.get("jelly_kind", "")) == "picture":
		return tile.get("image_word", {})
	if game.is_valid_word(tile):
		return tile.get("word", {})
	# Only a complete spelling has a candidate; a bound root stays silent.
	return tile.get("word_candidate", {})

func _speak_tile(id: int) -> void:
	if not _can_play() or _finish_is_pulling() or game.collection_batch_active() or game.powerup_active():
		return
	var tile: Dictionary = _cell(id)
	if tile.is_empty() or not _settled(tile):
		return
	var word: Dictionary = _pronunciation_word(tile)
	if not str(word.get("audio", "")).is_empty():
		word_requested.emit(word.duplicate(true))

func _collect(id: int) -> void:
	if not _can_play() or _finish_is_pulling() or game.collection_batch_active() or not game.is_valid_word(_cell(id)):
		return
	var generation: int = _generation
	if not game.collect(id) or generation != _generation or not _can_play():
		return
	if _keyboard_source == id:
		_keyboard_source = -1
		game.set_held_tile(_source)
	_refresh_controls()
	_refresh_fusion()
	_publish()

func _drain_queued_collections() -> void:
	for id: int in _queued_collections.keys():
		if not _can_play() or _finish_is_pulling() or game.collection_batch_active() or game.powerup_active():
			return
		var request: Dictionary = _queued_collections[id]
		if int(request.generation) != _generation or int(request.model_generation) != game._generation:
			_queued_collections.erase(id)
			continue
		var tile: Dictionary = game.cell(id)
		if tile.is_empty():
			if game._fusion_index(str(request.event_id)) < 0:
				_queued_collections.erase(id)
			continue
		if game.is_fusing(id) or not game.is_valid_word(tile):
			# Another collection or merge already owns this exact body.
			_queued_collections.erase(id)
			continue
		if not game.is_settled(tile) or game.is_lifted(id) or _pointer != NO_POINTER or _keyboard_source >= 0:
			continue
		# Consume before callbacks; a failed save keeps the ordinary explicit retry.
		_queued_collections.erase(id)
		_collect(id)
		if int(request.generation) != _generation or int(request.model_generation) != game._generation:
			return

func _collect_all() -> void:
	if not game.auto_collect_unlocked() or not _can_play() or _pointer != NO_POINTER or _finish_is_pulling() or game.collection_batch_active():
		return
	cancel_input()
	if game.start_collection_batch():
		batch_collection_started.emit()
	_refresh_controls()
	_refresh_fusion()
	_publish()

func _collection_started(fusion: Dictionary) -> void:
	if not _can_play():
		return
	var id: int = int(fusion.a_id)
	var origin: Vector2 = _tiles[id].get_global_rect().get_center() if _tiles.has(id) else get_global_transform() * _tile_rect(fusion.a).get_center()
	_collection_origins[str(fusion.attempt_id)] = origin
	var word: Dictionary = fusion.word
	var merge_level: int = clampi(int(fusion.get("merge_level", fusion.a.get("merge_level", 1))), 1, WordModel.MAX_MERGE_LEVEL)
	var batch: bool = bool(fusion.get("batch", false))
	# Play a crisp inhale/charge swell at click time for manual collections; the
	# heavy board recoil, ripple wave, and splatter now lock strictly to pop_at!
	if not batch:
		audio_requested.emit("collect-charge:%d" % merge_level)
	_word_reveal.set_reduced_motion(reduced_motion)
	var reveal_delay: float = float(fusion.pop_at)
	_word_reveal.present(word, _picture(word), _theme.get("accent", Style.GOOD), batch, 0.0, merge_level, reveal_delay)
	_collection_effects.set_reduced_motion(reduced_motion)
	_collection_effects.present(get_global_transform().affine_inverse() * origin,
		merge_level,
		_theme.get("accent", Style.GOOD), batch, 0.0, float(fusion.pop_at), str(fusion.attempt_id))
	# Batch pickups keep their pop rhythm without additional pronunciation.
	if not batch:
		word_requested.emit(word)
	_refresh_controls()
	_refresh_fusion()
	_publish()

func _collected(event_id: String, word: Dictionary, coins: int, fragments: int) -> void:
	if game.full_elapsed < 0.0:
		_cue("danger_end")
	collect_button.beat()
	var origin: Vector2 = _collection_origins.get(event_id, get_global_rect().get_center())
	_collection_origins.erase(event_id)
	if fragments > 0 and not reduced_motion:
		_loot_flights.append({"from": get_global_transform().affine_inverse() * origin, "elapsed": 0.0, "amount": fragments})
	collected.emit(event_id, word, coins, fragments, origin)
	_refresh_hud()

func _merge(first: int, second: int, from: Vector2, held: Dictionary = {}, held_source: bool = false) -> void:
	var generation: int = _generation
	var result: String = game.try_merge(first, second, held_source)
	if generation != _generation or not _can_play():
		return
	if result == "merged":
		for fusion: Dictionary in game.fusions:
			if int(fusion.a_id) == first and int(fusion.b_id) == second:
				var visual: Dictionary = _ensure_fusion_visual(fusion)
				visual.start = from + _tile_rect(fusion.a).size * 0.5
				visual.origin_a = visual.start
				for key: String in ["origin_a", "origin_b", "stretch_a", "stretch_b"]:
					if held.has(key):
						visual[key] = held[key]
				break
		_snapbacks.erase(first)
		_snapbacks.erase(second)
		for id: int in [first, second]:
			_reflow.erase(id)
			_arrival_origins.erase(id)
		_rejection.clear()
	else:
		if result == "wrong":
			var direction: Vector2 = held.get("direction", Vector2.ZERO)
			if direction.length_squared() < 0.1:
				direction = (_tile_rect(_cell(second)).get_center() - _tile_rect(_cell(first)).get_center()).normalized()
			_rejection = {"a": first, "b": second, "elapsed": 0.0, "direction": direction}
			# Rim flash only on wrong bump; the two tiles already visibly recoil apart.
			_trigger_well_impulse(0.24, Color("#e46464"), Vector2(0.0, 1.0))
			audio_requested.emit("wrong-bounce")
		_snap_back(first, from)
	_sync_tiles()
	_refresh_fusion()
	_refresh_hud()
	_publish()

func _configure_tile(tile: Tile, cell: Dictionary, combined: bool = false) -> void:
	if cell.is_empty() or _surfaces.is_empty():
		return
	# Recolor one acquired painted skin, so matching hues also share shading.
	var presented: Dictionary = cell.duplicate()
	presented["merged_level_limit"] = game.merged_level_limit
	tile.configure(presented, _surfaces[0], _picture(cell.get("image_word", cell.get("word", {}))), _chest_texture, _theme.get("accent", Style.GOOD), combined)
	tile.set_merged_presentation(_presentation_elapsed, reduced_motion)
	_apply_palette(tile, int(cell.id))
	_tile_pose_dirty[int(cell.id)] = true
	if _tiles.get(int(cell.id)) == tile:
		_ambient_budget.register(tile)
		# Classification precedes registration for a newly arriving body. Apply
		# its already established priority before this pass selects its cohort.
		var id: int = int(cell.id)
		_ambient_budget.set_priority(id, _interactive_tile_ids.has(id)
			or _hint_live_ids.has(id) or id == _ambient_hover_id)

func _apply_palette(tile: WordTile, id: int) -> void:
	var index: int = int(_palette_indices.get(id, _palette_cache.get(id, 0)))
	if tile.palette_index != index:
		tile.set_palette(index, Palette.hue(index))

func _begin_view_update() -> void:
	# Model references live only across this presentation pass. The two preview
	# decisions below can survive a step only at verified geometry boundaries.
	_view_update_active = true
	if not _ambient_priority_batch_open:
		_ambient_budget.begin_priority_update()
		_ambient_priority_batch_open = true
	var raster_key: Array = [(get_viewport_transform() * get_global_transform()).get_scale(),
		get_viewport_rect().size] if is_inside_tree() else [Vector2.ONE, size]
	if raster_key != _view_raster_key:
		_view_raster_key = raster_key
		_pose_revision += 1
	_view_cells.clear()
	_view_fusing.clear()
	_view_settled.clear()
	_view_arrivals.clear()
	for fusion: Dictionary in game.fusions:
		_view_fusing[int(fusion.a_id)] = true
		_view_fusing[int(fusion.b_id)] = true
	var ids: Array[int] = []
	var board_key: Array = [game._generation, game.generated_tiles, game.merged_level_limit,
		game.auto_merge_level, game.allow_cross_age, game._powerup_vocabulary_revision,
		game._campaign_level_rules, game.fall_speed_scale, game.boss.broken_remaining > WordModel.EPSILON]
	var active: Dictionary = {}
	var dynamic: Dictionary = {}
	var interactive_ids: Dictionary = {}
	_view_geometry_stable = game.fusions.is_empty() and game._drag_gravity_delays.is_empty()
	for fusion: Dictionary in game.fusions:
		var result: Dictionary = fusion.get("result", {})
		board_key.append([fusion.operation, fusion.a_id, fusion.b_id,
			result.get("id", -1), result.get("column", -1), result.get("row", -1),
			result.get("width", 1), result.get("height", 1)])
	var powerup_ids: Dictionary = {}
	for drag: Dictionary in game._powerup.get("drags", []):
		powerup_ids[int(drag.get("source_id", -1))] = true
	for arrival: Dictionary in _powerup_arrivals:
		powerup_ids[int(arrival.tile_id)] = true
	for cell: Dictionary in game.cells:
		var id: int = int(cell.id)
		ids.append(id)
		_view_cells[id] = cell
		if not _tiles.has(id):
			_view_topology_dirty = true
		var settled: bool = game.is_settled(cell)
		_view_geometry_stable = _view_geometry_stable and settled
		_view_settled[id] = settled
		if bool(cell.get("arrival", false)) and not settled:
			_view_arrivals[id] = cell
		var arriving: bool = bool(cell.get("arrival", false)) and float(cell.age) >= _arrival_delay(cell)
		var pose_key: Array = [cell.column, cell.row, cell.width, cell.height, settled,
			bool(cell.get("lifted", false)), _view_fusing.has(id), _pose_revision,
			id == _source, id == _target, _dragging, arriving]
		if _tile_pose_keys.get(id, []) != pose_key:
			_tile_pose_dirty[id] = true
			_tile_pose_keys[id] = pose_key
		board_key.append([id, cell.column, cell.row, cell.width, cell.height, settled, arriving,
			cell.get("jelly_kind", "root"), cell.get("merge_level", 1), cell.get("text", ""),
			cell.get("fragments", 0), hash(cell.get("composition", {})),
			cell.get("word", {}).get("id", ""), cell.get("image_word", {}).get("id", ""),
			bool(cell.get("lifted", false)), _view_fusing.has(id)])
		var interactive: bool = id == _source or id == _target or id == _keyboard_source \
			or _queued_collections.has(id) or powerup_ids.has(id) or _snapbacks.has(id) \
			or id == int(_rejection.get("a", -1)) or id == int(_rejection.get("b", -1))
		var moving: bool = not settled or _snapbacks.has(id) or _reflow.has(id)
		var hinting: bool = id in _hint_matching_ids and (id in _hint_animated_ids \
			or id == _ambient_hover_id or (_tiles.has(id) and _tiles[id].has_focus()))
		if moving or interactive:
			dynamic[id] = true
		if interactive:
			interactive_ids[id] = true
		if moving or interactive or hinting:
			active[id] = true
		# Falling bodies keep their physical poses live without promoting every
		# picture sheet and merged accent into unbounded decorative animation.
		_ambient_budget.set_priority(id, interactive or hinting or id == _ambient_hover_id)
	for id: int in _active_tile_ids:
		if not active.has(id):
			_tile_pose_dirty[id] = true
	_active_tile_ids = active
	_dynamic_tile_ids = dynamic
	_interactive_tile_ids = interactive_ids
	if ids != _view_live_ids or _tiles.size() != ids.size():
		_view_topology_dirty = true
		_view_live_ids = ids
	if board_key != _view_board_key:
		_view_board_key = board_key
		_view_board_revision += 1
	_ambient_budget.set_playing(_can_play() and is_visible_in_tree())
	_ambient_budget.set_reduced_motion(reduced_motion)
	_presentation_work.view_passes += 1
	_presentation_work.tiles_classified += game.cells.size()
	_view_mergeable.clear()
	_view_space_known = false
	_view_drop_known = false
	_view_palette_ready = false

func _end_view_update() -> void:
	_flush_ambient_priorities()
	_view_update_active = false
	_view_cells.clear()
	_view_mergeable.clear()
	_view_space_cells.clear()
	_view_space_known = false

func _flush_ambient_priorities() -> void:
	if _ambient_priority_batch_open:
		_ambient_priority_batch_open = false
		_ambient_budget.end_priority_update()

func _cell(id: int) -> Dictionary:
	return _view_cells.get(id, {}) if _view_update_active else super._cell(id)

func _can_drop_preview() -> bool:
	if not _view_update_active:
		return game.can_drop_now()
	if not _view_drop_known:
		var first: Dictionary = game._first_preview_tile()
		var key: Array = [_view_board_revision, game._generation, game.phase, game.paused,
			game.full_elapsed >= 0.0, game._stage_ending, game._combo_pending,
			game.powerup_active(), game.collection_batch_active(), first.get("id", -1),
			game._held_tile_id, game._dragged_tile_id, game._gravity_pending, game._growth_pending]
		if _view_geometry_stable and key == _drop_cache_key:
			_view_drop_available = _drop_cache_available
		else:
			_view_drop_available = game.can_drop_now()
			if _view_geometry_stable:
				_drop_cache_key = key
				_drop_cache_available = _view_drop_available
			else:
				_drop_cache_key.clear()
		_view_drop_known = true
	return _view_drop_available

func _can_merge_for_feedback(source: Dictionary, target: Dictionary) -> bool:
	if not _view_update_active:
		return game.can_merge(source, target)
	var pair := Vector2i(int(source.get("id", -1)), int(target.get("id", -1)))
	if not _view_mergeable.has(pair):
		if _feedback_space_guaranteed(pair.x, pair.y):
			_view_mergeable[pair] = game.parts_compatible(source, target) \
				and not game.boss.frozen(pair.x) and not game.boss.frozen(pair.y)
		else:
			_view_mergeable[pair] = game.can_merge(source, target)
	return bool(_view_mergeable[pair])

func _feedback_space_guaranteed(source_id: int, target_id: int) -> bool:
	if not _view_space_known:
		_view_space_known = true
		_view_space_area = 0
		_view_space_cells.clear()
		_view_space_dragged = game._dragged_tile_id
		_view_space_return_area = 0
		for cell: Dictionary in game.cells:
			if not bool(cell.get("lifted", false)):
				var area: int = maxi(0, int(cell.width)) * maxi(0, int(cell.height))
				_view_space_area += area
				var id: int = int(cell.id)
				_view_space_cells[id] = int(_view_space_cells.get(id, 0)) + area
		for fusion: Dictionary in game.fusions:
			if str(fusion.operation) == "merge":
				_view_space_area += maxi(0, int(fusion.result.width)) * maxi(0, int(fusion.result.height))
		var anchor: Dictionary = _view_cells.get(_view_space_dragged, {})
		if not anchor.is_empty():
			_view_space_return_area = maxi(0, int(anchor.width)) * maxi(0, int(anchor.height)) \
				if anchor.has("composition") else 1
	# can_merge only asks whether any 1x1 destination exists. Counting every
	# footprint, including overlaps and a possible return reservation, bounds
	# occupied cells from above without approximating falling or fusion geometry.
	var area: int = _view_space_area - int(_view_space_cells.get(source_id, 0))
	if target_id != source_id:
		area -= int(_view_space_cells.get(target_id, 0))
	if _view_space_dragged >= 0 and _view_space_dragged != source_id and _view_space_dragged != target_id:
		area += _view_space_return_area
	return area < WordModel.COLUMNS * WordModel.ROWS

func _refresh_palette() -> void:
	if not _configured:
		return
	if _view_update_active and _view_palette_ready:
		return
	_view_palette_ready = true
	var key: Array = [_view_board_revision, _source, _keyboard_source, game.generated_tiles]
	for item: Dictionary in game.upcoming:
		key.append([item.get("id", -1), item.get("text", "")])
	for fusion: Dictionary in game.fusions:
		key.append([fusion.attempt_id, fusion.a_id, fusion.b_id,
			fusion.get("result", {}).get("id", -1)])
	if key == _palette_key:
		return
	_palette_key = key
	_presentation_work.palette_passes += 1
	var items: Array[Dictionary] = []
	var reserved: Array[int] = []
	for cell: Dictionary in game.cells:
		if not game.is_fusing(int(cell.id)):
			items.append(cell)
	for active: Dictionary in game.fusions:
		for id: int in [int(active.a_id), int(active.b_id)]:
			var color: int = int(_palette_cache.get(id, -1))
			if color >= 0 and not color in reserved:
				reserved.append(color)
		if str(active.operation) == "merge":
			items.append(active.result)
	for item: Dictionary in game.upcoming:
		if item.has("id"):
			items.append(item)
	_palette.update(items, game._word_lookup, reserved)
	var selected: int = _source if _source >= 0 else _keyboard_source
	_palette_indices = _palette.selected(items, game._word_lookup, selected)
	for id: int in _palette_indices:
		_palette_cache[id] = _palette_indices[id]
	for id: int in _tiles:
		_apply_palette(_tiles[id], id)
	for preview: WordTile in _preview_tiles:
		if preview.tile_id >= 0:
			_apply_palette(preview, preview.tile_id)

func _sync_tiles() -> void:
	if not _configured:
		return
	if _processing_generation == _generation and not _view_update_active:
		_tiles_pending = true
		return
	_tiles_pending = false
	var owns_update: bool = not _view_update_active
	if owns_update:
		_begin_view_update()
	if not _view_topology_dirty:
		_refresh_marks()
		_sync_positions()
		_refresh_controls()
		_sync_boss()
		if owns_update:
			_end_view_update()
		return
	_view_topology_dirty = false
	_presentation_work.topology_passes += 1
	if _preview_first_id >= 0 and _preview_generated != game.generated_tiles:
		_preview_canceled = true
		_set_preview_pressed(false)
	# The old preview still owns the departing IDs until this sync completes.
	# Keep the slot rather than screen pixels so a paused resize stays coherent.
	for cell: Dictionary in game.cells:
		if bool(cell.get("arrival", false)) and not _tiles.has(int(cell.id)):
			for index in range(_preview_tiles.size()):
				var preview: WordTile = _preview_tiles[index]
				if preview.tile_id == int(cell.id):
					_arrival_origins[int(cell.id)] = {"slot": index,
						"width": int(cell.get("width", 1)), "height": int(cell.get("height", 1)),
						"pressure": float(preview._gel.get_shader_parameter("preview_pressure")),
						"sway": float(preview._gel.get_shader_parameter("preview_sway")),
						"pull": float(preview._gel.get_shader_parameter("preview_pull"))}
					break
	_refresh_palette()
	var live: Dictionary = {}
	for cell: Dictionary in game.cells:
		var id: int = int(cell.id)
		live[id] = true
		if not _tiles.has(id):
			var tile := WordTile.new()
			tile.name = "WordJelly_%d" % id
			tile.pressed.connect(_activate.bind(id))
			tile.read_requested.connect(_show_read)
			add_child(tile)
			_tiles[id] = tile
			_configure_tile(tile, cell)
			_ambient_budget.register(tile)
			_settled_body_layer.watch(tile)
	for id in _tiles.keys():
		if not live.has(id):
			_ambient_budget.unregister(int(id))
			_tiles[id].hide()
			_tiles[id].queue_free()
			_tiles.erase(id)
			_snapbacks.erase(id)
			_rest_rects.erase(id)
			_reflow.erase(id)
			_arrival_origins.erase(id)
			_tile_pose_keys.erase(id)
			_tile_pose_dirty.erase(id)
			_active_tile_ids.erase(id)
			_boss_statuses.erase(id)
	_refresh_marks()
	_sync_positions()
	_refresh_controls()
	_sync_boss()
	if owns_update:
		_end_view_update()

func _sync_boss() -> void:
	if not _configured:
		return
	if _boss_view == null:
		if game.boss.active():
			game.error = "Boss presentation could not load. Restore the approved artwork and retry this stage."
			_requested_pause = true
			_apply_pause_reasons()
			push_error(game.error)
		return
	var idle_key: Array = [game.boss.active(), _generation, reduced_motion, _can_play(), _pose_revision]
	if not game.boss.active() and idle_key == _boss_idle_key:
		return
	_boss_idle_key = idle_key
	_presentation_work.boss_passes += 1
	var rect_key: Array = [_view_board_revision, _pose_revision]
	if game.boss.active() and rect_key != _boss_rect_key:
		_boss_rect_key = rect_key
		_boss_rects.clear()
		for tile: Dictionary in game.cells:
			_boss_rects[int(tile.id)] = _tile_rect(tile)
	var status_ids: Dictionary = {}
	for id: int in game.boss._statuses:
		status_ids[id] = true
	status_ids.merge(_boss_statuses, false)
	for id: int in status_ids:
		if not _tiles.has(id):
			continue
		var status: Dictionary = game.boss.status(id)
		var previous: Dictionary = _boss_statuses.get(id, {})
		if previous != status or _tiles[id]._boss_overlay.size != _tiles[id].size:
			var newly_hit: bool = (float(previous.get("freeze", 0.0)) <= 0.0 and float(status.get("freeze", 0.0)) > 0.0) \
				or (float(previous.get("ink", 0.0)) <= 0.0 and float(status.get("ink", 0.0)) > 0.0) \
				or int(status.get("locks", 0)) > int(previous.get("locks", 0))
			var newly_unlocked: bool = int(previous.get("locks", 0)) > int(status.get("locks", 0))
			_boss_statuses[id] = status.duplicate(true)
			_tiles[id].set_boss_status(status, reduced_motion)
			if newly_hit and not reduced_motion:
				var hit_cell: Dictionary = _cell(id)
				_tile_flashes[id] = 0.14
				if not hit_cell.is_empty():
					_spawn_board_ripple(Vector2(float(hit_cell.column), float(hit_cell.row)), 0.42, -1)
				var tint := Color("#6cdffb") if float(status.get("freeze", 0.0)) > 0.0 else Color("#c39afa") if float(status.get("ink", 0.0)) > 0.0 else Color("#ffc75d")
				_trigger_well_impulse(0.24, tint, Vector2(0.0, 1.0))
			elif newly_unlocked and not reduced_motion:
				_tile_flashes[id] = 0.14
				_trigger_well_impulse(0.22, Color("#ffe38a"), Vector2(0.0, -1.0))
			if (float(previous.get("freeze", 0.0)) > 0.0) != (float(status.get("freeze", 0.0)) > 0.0) \
				or (float(previous.get("ink", 0.0)) > 0.0) != (float(status.get("ink", 0.0)) > 0.0) \
				or int(previous.get("locks", 0)) != int(status.get("locks", 0)):
				_tile_pose_dirty[id] = true
				_hint_key.clear()
				_boss_status_revision += 1
	_boss_view.reduced_motion = reduced_motion
	if not _boss_view.sync(game.boss.snapshot(), _boss_rects, _generation, _can_play(), _tiles):
		game.error = _boss_view._actor.last_error
		_requested_pause = true
		_apply_pause_reasons()

func _tile_rect(cell: Dictionary) -> Rect2:
	return Rect2(_board.position + Vector2(int(cell.get("column", 0)), int(cell.get("row", 0))) * _pitch + Vector2.ONE * _gap * 0.5,
		Vector2(int(cell.get("width", 1)), int(cell.get("height", 1))) * _pitch - Vector2.ONE * _gap)

func _arrival_rect(cell: Dictionary) -> Rect2:
	var origin: Dictionary = _arrival_origins.get(int(cell.id), {})
	if not origin.is_empty():
		var slot: int = int(origin.slot)
		var extent := Vector2(int(origin.get("width", 1)), int(origin.get("height", 1))) * _pitch - Vector2.ONE * _gap
		return Rect2(Vector2(_preview_rect.position.x + slot * _pitch + _gap * 0.5,
			_preview_rect.get_center().y - extent.y * 0.5), extent)
	var rect: Rect2 = _tile_rect(cell)
	rect.position.y = _board.position.y - _pitch + _gap * 0.5
	return rect

func _arrival_delay(cell: Dictionary) -> float:
	return WordModel.arrival_delay(cell)

func _sync_positions() -> void:
	var owns_update: bool = not _view_update_active
	if owns_update:
		_begin_view_update()
	_refresh_completion_hints()
	_flush_ambient_priorities()
	# Native focus and pause transitions can change membership outside the clock.
	for id: int in _ambient_budget.advance(0.0):
		_tile_pose_dirty[id] = true
	var preview_owners: Dictionary = {}
	if not reduced_motion:
		for cell: Dictionary in _view_arrivals.values():
			var id: int = int(cell.id)
			if not bool(cell.get("arrival", false)) or not _arrival_origins.has(id):
				continue
			var departure: float = _arrival_delay(cell) - float(cell.age)
			if departure + WordModel.arrival_slot_clearance(cell) <= 0.0:
				continue
			var slot: int = int(_arrival_origins[id].slot)
			if not preview_owners.has(slot) or departure < float(preview_owners[slot].departure):
				preview_owners[slot] = {"id": id, "departure": departure}
	var pose_ids: Dictionary = _tile_pose_dirty.duplicate()
	pose_ids.merge(_active_tile_ids, true)
	var ambient_ids: Array[int] = _ambient_budget.animated_ids()
	for id: int in ambient_ids:
		if _tiles.has(id) and _tiles[id].valid_word:
			pose_ids[id] = true
	_tile_pose_dirty.clear()
	_ambient_budget.begin_priority_update()
	for id: int in pose_ids:
		var cell: Dictionary = _cell(id)
		if not _tiles.has(id):
			continue
		var tile: WordTile = _tiles[id]
		if not _board_recoil_offset.is_zero_approx():
			tile.set_board_recoil(Vector2.ZERO if (id == _source and _dragging) else _board_recoil_offset, reduced_motion)
		if cell.is_empty():
			continue
		_presentation_work.tiles_posed += 1
		if _view_fusing.has(id):
			# The union owns both captured bodies, including an interrupted fall.
			tile.set_idle_cached(false)
			tile.hide()
			continue
		var live: bool = _active_tile_ids.has(id) or (tile.valid_word and id in ambient_ids)
		var rect: Rect2 = _tile_rect(cell)
		if _rest_rects.has(id) and _rest_rects[id] != rect and not reduced_motion:
			_reflow[id] = {"from": tile.position, "started": 0.0 if bool(cell.get("falling", false)) else float(cell.age), "falling": bool(cell.get("falling", false))}
			_active_tile_ids[id] = true
			_dynamic_tile_ids[id] = true
			live = true
			if bool(cell.get("falling", false)):
				# One motion owns the new destination. Continuing a snapback first
				# would rewind the body when the slower fall takes over afterward.
				_snapbacks.erase(id)
		_rest_rects[id] = rect
		var dragging: bool = id == _source and _dragging
		var pose_size: Vector2 = rect.size
		var pose_position: Vector2 = _drag_point - _drag_offset if dragging else rect.position
		var pose_visible: bool = true
		var pose_layer: int = 40 if dragging else 4 if tile.completion_hint else 1
		var stretch: Vector2 = Vector2.ONE
		var compression: float = 0.0
		var bend_amount: float = 0.0
		var bend_beat: float = 0.0
		var arrival: bool = bool(cell.get("arrival", false)) and not game.is_settled(cell)
		var shadow_visible: bool = true
		var pressure: float = 0.0
		var sway: float = 0.0
		var pull: float = 0.0
		if not dragging:
			if arrival and not reduced_motion:
				# A rapid release may reserve another body in the same tray slot.
				# Let its predecessor leave before showing the waiting replacement.
				var slot: int = int(_arrival_origins.get(id, {}).get("slot", -1))
				if float(cell.age) < _arrival_delay(cell) and preview_owners.has(slot):
					pose_visible = int(preview_owners[slot].id) == id
				var source: Rect2 = _arrival_rect(cell)
				var age: float = maxf(0.0, float(cell.age) - _arrival_delay(cell))
				var contact: float = WordModel.arrival_contact_at(cell) - _arrival_delay(cell)
				var fall: float = clampf(age / contact, 0.0, 1.0)
				# Establish the lane near the rim; the body then accelerates vertically.
				var align: float = smoothstep(0.0, minf(0.28, contact * 0.45), age)
				pose_size = source.size.lerp(rect.size, align)
				pose_position = Vector2(lerpf(source.get_center().x, rect.get_center().x, align) - pose_size.x * 0.5,
					lerpf(source.position.y, rect.position.y, fall * fall))
				var moving: Dictionary = cell.duplicate()
				moving.age = age
				var pose: Dictionary = Motion.sample(moving, WordModel.arrival_speed_scale(cell))
				stretch = pose.stretch
				compression = float(pose.compression)
				bend_amount = float(pose.bend)
				bend_beat = float(pose.beat)
				var source_pose: Dictionary = _arrival_origins.get(id, {})
				var release: float = 1.0 - smoothstep(0.0, 0.12, age)
				var source_pull: float = float(source_pose.get("pull", 0.0))
				pressure = float(source_pose.get("pressure", 0.0)) * release
				sway = float(source_pose.get("sway", 0.0)) * release
				pull = source_pull * release
				# Start the fall at the loaded belly, not the undeformed rectangle.
				# Releasing tension must never pull the visible foot back uphill.
				var loaded_foot: float = source.size.y * Motion.FOOT_Y * source_pull
				var remaining_pull: float = pose_size.y * Motion.FOOT_Y * source_pull * release * stretch.y
				pose_position.y += loaded_foot * (1.0 - fall * fall) - remaining_pull
				shadow_visible = align >= 1.0
				pose_layer = 3
			elif _snapbacks.has(id) and not reduced_motion:
				var p: float = clampf(float(_snapbacks[id].elapsed) / 0.24, 0.0, 1.0)
				pose_position = Vector2(_snapbacks[id].from).lerp(rect.position, 1.0 - pow(1.0 - p, 3.0))
				# Soft pudding wobble as a released jelly snaps home.
				var sb_w: float = sin(p * PI * 2.0) * (1.0 - p) * 0.075
				stretch = Vector2(1.0 + sb_w, 1.0 / (1.0 + sb_w))
			elif _reflow.has(id) and not reduced_motion:
				var p: float = clampf((float(cell.age) - float(_reflow[id].started)) / WordModel.SETTLE_SECONDS, 0.0, 1.0)
				var falling: bool = bool(_reflow[id].falling)
				var travel: float = pow(minf(1.0, p / WordModel.FALL_CONTACT_RATIO), 2.0) if falling else smoothstep(0.0, 1.0, p)
				pose_position = Vector2(_reflow[id].from).lerp(rect.position, travel)
				if falling and p >= WordModel.FALL_CONTACT_RATIO:
					var landing: float = (p - WordModel.FALL_CONTACT_RATIO) / (1.0 - WordModel.FALL_CONTACT_RATIO)
					# Volume-preserving damped spring landing squash + internal pudding wave.
					var squash: float = sin(landing * TAU * 1.15) * (1.0 - landing) * exp(-landing * 1.6) * 0.17
					var sx: float = clampf(1.0 + squash, 0.84, 1.20)
					stretch = Vector2(sx, 1.0 / sx)
					bend_amount = absf(squash) * 0.14
					bend_beat = landing * 22.0
				if p >= 1.0:
					_reflow.erase(id)
			elif bool(cell.get("settling", false)) and not reduced_motion:
				var p: float = clampf(float(cell.age) / WordModel.SETTLE_SECONDS, 0.0, 1.0)
				var bounce: float = sin(p * PI * 1.5) * (1.0 - p) * exp(-p * 1.5) * 0.15
				var sx: float = clampf(1.0 + bounce, 0.86, 1.18)
				stretch = Vector2(sx, 1.0 / sx)
				bend_amount = absf(bounce) * 0.12
				bend_beat = p * 20.0
		# Commit the final pose once: intermediate destination and shadow resets
		# otherwise trigger extra layout, transform and cache notifications.
		tile.size = pose_size
		tile.position = pose_position
		tile.z_index = pose_layer
		tile.visible = pose_visible
		tile.modulate.a = 1.0
		tile._surface.show()
		tile.set_merged_presentation(_presentation_elapsed, reduced_motion)
		tile.set_preview_pressure(pressure, sway, pull, false)
		var final_stretch: Vector2 = DRAG_STRETCH if dragging and not reduced_motion else stretch
		if dragging and not reduced_motion:
			var speed_norm: float = clampf(_drag_jiggle_vel.length() / maxf(1.0, _pitch * 12.0), 0.0, 1.0)
			var extra_x: float = 1.0 - speed_norm * 0.06
			var extra_y: float = 1.0 / extra_x
			final_stretch = DRAG_STRETCH * Vector2(extra_x, extra_y)
		tile.deform(0.0 if reduced_motion else bend_amount, 0.0 if reduced_motion else bend_beat, final_stretch)
		if dragging and not reduced_motion:
			var vx: float = clampf(_drag_jiggle_vel.x / maxf(1.0, _pitch * 14.0), -1.0, 1.0)
			var vy: float = clampf(_drag_jiggle_vel.y / maxf(1.0, _pitch * 14.0), -1.0, 1.0)
			# Crown leans smoothly into velocity while base trails behind like a soft gummy toy.
			tile.set_wobble_shear(Vector2(-vx * 0.055, vy * 0.065), vx * 0.65, false)
			tile._surface.rotation = clampf(vx * 0.11, -0.14, 0.14)
		elif not _ripple_tile_ids.has(id):
			tile.set_wobble_shear(Vector2.ZERO, 0.0, reduced_motion)
			if tile._contact_kind == "none" and not is_zero_approx(tile._surface.rotation):
				tile._surface.rotation = 0.0
		var support_lift: float = maxf(0.0, rect.position.y - pose_position.y) if arrival or bool(cell.get("falling", false)) else 0.0
		tile.set_support(6.0 / Style.ui_scale(self) if dragging else support_lift, compression, shadow_visible)
		var cache_motion: bool = _dynamic_tile_ids.has(id) and not _interactive_tile_ids.has(id) \
			and not _hint_live_ids.has(id) and id != _ambient_hover_id \
			and not tile.has_focus() and not tile.is_hovered() \
			and pose_size.is_equal_approx(rect.size) \
			and not (tile.valid_word and id in ambient_ids)
		# Moving bodies keep their physical poses live while reusing suitable paint.
		if live:
			tile.set_motion_cached(cache_motion)
		else:
			tile.set_idle_cached(bool(_view_settled.get(id, false)))
		_settled_body_layer.refresh(tile, not live and id != _ambient_hover_id)
	_ambient_budget.end_priority_update()
	# Pose the pending body before testing contact, including on frames without
	# pointer motion while its two lobes continue to join.
	if not _fusion_drag.is_empty():
		_refresh_fusion()
	if _dragging:
		var target: int = _drag_target()
		if target != _target:
			_target = target
			_contact_elapsed = 0.0
			_refresh_marks()
	_refresh_contact()
	_refresh_placement()
	_pose_powerup()
	if owns_update:
		_end_view_update()

func _activate_powerup(kind: String) -> void:
	if not _can_play() or _pointer != NO_POINTER or _finish_is_pulling():
		return
	if not powerup_buttons.has(kind):
		return
	if _keyboard_source >= 0:
		return
	if game.activate_powerup(kind):
		_pose_powerup()
	_refresh_controls()
	_publish()

func _activate_goal_merge(goal_id: String, word_id: String) -> void:
	var button: Button = _practice_panel.button_for_goal(goal_id)
	if button == null or button.disabled or not _goal_merge_id.is_empty() or not _can_play() \
		or _pointer != NO_POINTER or _keyboard_source >= 0 or _finish_is_pulling():
		return
	var goal: Dictionary = button.get("_goal")
	if word_id != str(goal.get("word_id", goal.id)):
		return
	var generation: int = _generation
	var model_generation: int = game._generation
	_goal_merge_id = goal_id
	_goal_merge_price = game.powerup_price("family_merge", word_id)
	cancel_input()
	if generation != _generation or model_generation != game._generation or not _can_play():
		_goal_merge_id = ""
		return
	game.activate_family_merge(word_id)
	_goal_merge_id = ""
	if generation != _generation or model_generation != game._generation:
		return
	_refresh_controls()
	_publish()


func goal_merge_button() -> Button:
	return _practice_panel.button_for_goal(_goal_merge_id)


func _locate_goal_word(_goal_id: String, word_id: String) -> void:
	if not _can_play() or _pointer != NO_POINTER or _keyboard_source >= 0 or _finish_is_pulling() \
		or game.powerup_active() or game.collection_batch_active() or word_id.is_empty():
		return
	_goal_locate_word = word_id
	_goal_locate_remaining = 2.0
	_goal_hover_elapsed = 0.0
	_hint_key.clear()
	_refresh_marks()
	var word: Dictionary = game._words_by_id.get(word_id, {})
	if not str(word.get("audio", "")).is_empty():
		word_requested.emit(word.duplicate(true))
	_publish()


func _goal_hovered(word_id: String) -> void:
	var next: String = word_id if _can_play() and _pointer == NO_POINTER and _keyboard_source < 0 \
		and not game.powerup_active() and not game.collection_batch_active() else ""
	if next == _goal_hover_word:
		return
	_goal_hover_word = next
	_goal_hover_elapsed = 0.0
	_hint_key.clear()
	_controls_key.clear()
	_refresh_goal_buttons()
	_refresh_marks()
	_publish()


func _auto_merge_hover_changed(active: bool) -> void:
	if active == _auto_merge_hovered:
		return
	_auto_merge_hovered = active
	_auto_merge_hover_elapsed = 0.0
	_hint_key.clear()
	_refresh_marks()
	_publish()


func _auto_merge_hover_preview() -> Dictionary:
	if not _auto_merge_hovered or not _can_play() or _source >= 0 or _keyboard_source >= 0 \
		or _pointer != NO_POINTER or _finish_is_pulling() or _hover_preview_kind() != "auto_merge" \
		or not game._powerup_inputs_ready() or game._settling_remaining(true) > WordModel.EPSILON:
		return {"capacity": game.auto_merge_capacity(), "result_count": 0, "input_ids": []}
	return game.auto_merge_preview()


func _goal_merge_hover_quotes() -> Dictionary:
	if _goal_hover_word.is_empty() or _hover_preview_kind() != "goal" or not _can_play() \
		or _source >= 0 or _keyboard_source >= 0 or _pointer != NO_POINTER \
		or _finish_is_pulling() or not game._powerup_inputs_ready() \
		or game._settling_remaining(true) > WordModel.EPSILON:
		return {}
	# Coalesce exact planning at settlement instead of replaying each airborne age.
	var families: Array[String] = [_goal_hover_word]
	return game.family_merge_quotes(families)


func _hover_preview_kind() -> String:
	# Pointing at a tool takes precedence over focus retained on another tool.
	if _auto_collect_hovered and collect_button != null and collect_button.is_hovered():
		return "auto_collect"
	if _auto_merge_hovered and powerup_buttons.has("auto_merge") and powerup_buttons.auto_merge.is_hovered():
		return "auto_merge"
	if not _goal_hover_word.is_empty():
		return "goal"
	return "auto_collect" if _auto_collect_hovered else "auto_merge" if _auto_merge_hovered else ""


func _auto_collect_hover_changed(active: bool) -> void:
	if active == _auto_collect_hovered:
		return
	_auto_collect_hovered = active
	_auto_collect_hover_elapsed = 0.0
	_hint_key.clear()
	_refresh_marks()
	_publish()


func _auto_collect_hover_preview() -> Dictionary:
	var ids: Array[int] = []
	if _auto_collect_hovered and _can_play() and not game.paused and game.auto_collect_unlocked() \
		and collect_button != null and not collect_button.disabled and collect_button.is_visible_in_tree() \
		and _source < 0 and _keyboard_source < 0 and _pointer == NO_POINTER \
		and game._held_tile_id < 0 and game._combo_pending.is_empty() \
		and not _finish_is_pulling() and _hover_preview_kind() == "auto_collect" \
		and not game.powerup_active() and not game.collection_batch_active() and not game.stage_ending():
		# This is the exact capture set used by the batch, including completed
		# bodies still landing. Downstream collection blasts are separate effects.
		ids = game.collectable_ids()
	return {"active": not ids.is_empty(), "input_ids": ids, "result_count": ids.size()}


func _set_fill_mode(enabled: bool) -> void:
	if not _can_play() or game.collection_batch_active() or game.powerup_active() or game.stage_ending() or game.fill_mode_locked():
		_fill_button.set_pressed_no_signal(game.fill_mode)
		return
	cancel_input()
	game.set_fill_mode(enabled)
	_fill_preference = game.fill_mode
	_refresh_controls()
	_publish()


func _powerup_feedback(kind: String, success: bool) -> void:
	if kind == "family_merge" and not _goal_merge_id.is_empty():
		_practice_panel.feedback(_goal_merge_id, success, _goal_merge_price if success else 0)
	if powerup_buttons.has(kind):
		powerup_buttons[kind].feedback(success)
	_rejection.clear()
	_refresh_controls()
	_publish()

func _powerup_fragment_arrived(event: Dictionary) -> void:
	var id: int = int(event.tile_id)
	if _tiles.has(id):
		_configure_tile(_tiles[id], _cell(id))
	var age: float = 0.0
	if _powerup_frame_end >= 0.0 and _powerup_frame_generation == _generation and str(event.timeline_id) == _powerup_frame_receipt:
		age = maxf(0.0, _powerup_frame_end - float(event.at))
	if age < 0.48:
		_powerup_arrivals.append({"tile_id": id, "elapsed": age, "index": int(event.index)})

func _powerup_fusion_started(fusion: Dictionary) -> void:
	if not game.powerup_active() or str(fusion.operation) != "merge":
		return
	# The ordinary liquid union starts where the automatic drag has arrived.
	var visual: Dictionary = _ensure_fusion_visual(fusion)
	var destination: Vector2 = _tile_rect(fusion.b).get_center()
	visual["powerup_anchor"] = true
	visual.origin_a = destination
	visual.origin_b = destination
	visual.start = destination

func _powerup_stamp(stamps: Array[Dictionary], texture: Texture2D, center: Vector2, extent: Vector2, color: Color = Color.WHITE, angle: float = 0.0) -> void:
	stamps.append({"texture": texture, "center": center, "size": extent, "color": color, "rotation": angle})

func _pose_powerup() -> void:
	if _powerup_effects == null:
		return
	var active: bool = game.powerup_active() or not game._collection_hit_stop.is_empty() or not _powerup_arrivals.is_empty()
	if not active and not _powerup_pose_active:
		return
	_powerup_pose_active = active
	for id: int in _powerup_fragment_ids:
		if _tiles.has(id):
			_tiles[id].set_fragment_arrival(-1.0, reduced_motion)
	_powerup_fragment_ids.clear()
	_powerup_effects.visible = _can_play()
	var state: Dictionary = game.powerup_snapshot()
	var stamps: Array[Dictionary] = []
	var unit: float = maxf(8.0, _pitch)
	var impact: Dictionary = game.hit_stop_snapshot()
	if impact.get("source", "") == "auto_collect":
		var origin: Vector2 = _tile_rect(impact.origin).get_center()
		var tint := Color.from_hsv(float(CollectionEffects.profile(int(impact.level)).hue), 0.62, 1.0)
		_powerup_stamp(stamps, COLLECTION_GLOW, origin, Vector2.ONE * unit * 1.20, Color(tint, 0.65))
		_powerup_stamp(stamps, POWERUP_RAYS, origin, Vector2.ONE * unit * 0.80, Color(tint.lightened(0.35), 0.72))
	if bool(state.get("active", false)) and state.get("kind") == "auto_merge" \
		and float(state.clock) < WordModel.POWERUP_DRAG_SECONDS:
		var age: float = float(state.clock)
		var strength: float = 1.0 - smoothstep(WordModel.BLAST_FREEZE_SECONDS, WordModel.POWERUP_DRAG_SECONDS, age)
		var center: Vector2 = _board.get_center()
		var tint := Color("#8e68b5")
		_powerup_stamp(stamps, COLLECTION_GLOW, center, Vector2.ONE * unit * (1.8 if reduced_motion else 2.8 + age * 2.0),
			Color(tint, strength * (0.24 if reduced_motion else 0.72)))
		if not reduced_motion:
			_powerup_stamp(stamps, POWERUP_RAYS, center, Vector2.ONE * unit * (1.8 + age * 5.0),
				Color(tint.lightened(0.2), strength * 0.95))
			for index in range(4):
				var angle: float = float(index) * TAU / 4.0 + PI * 0.25
				var point: Vector2 = center + Vector2.from_angle(angle) * unit * (0.65 + age * 2.0)
				_powerup_stamp(stamps, POWERUP_SPARKLE, point, Vector2.ONE * unit * 0.22,
					Color(tint.lightened(0.25), strength * 0.9), angle)
	if bool(state.get("active", false)) and str(state.get("kind", "")) == "blast":
		_pose_blast_marks(state, stamps, unit)
	if bool(state.get("active", false)) and str(state.get("kind", "")) in ["auto_merge", "family_merge", "blast"]:
		for drag: Dictionary in state.get("drags", []):
			var source: Dictionary = drag.get("source", {})
			var target: Dictionary = drag.get("target", {})
			var id: int = int(drag.get("source_id", -1))
			if source.is_empty() or target.is_empty() or not _tiles.has(id):
				continue
			var from: Rect2 = _tile_rect(source)
			var to: Vector2 = _tile_rect(target).get_center()
			var t: float = clampf(float(drag.elapsed) / maxf(0.01, float(drag.duration)), 0.0, 1.0)
			var p: float = t if reduced_motion else smoothstep(0.0, 1.0, t)
			var lift: float = 0.0 if reduced_motion else sin(p * PI) * minf(unit * 0.65, from.get_center().distance_to(to) * 0.18)
			var tile: WordTile = _tiles[id]
			tile.set_idle_cached(false)
			tile.position = from.get_center().lerp(to, p) - from.size * 0.5 - Vector2(0.0, lift)
			tile.z_index = 42
			tile.deform(0.0, 0.0, Vector2.ONE if reduced_motion else Vector2(1.0 + sin(p * PI) * 0.09, 1.0 - sin(p * PI) * 0.05))
			tile.set_support(lift, 0.0)
			_powerup_stamp(stamps, COLLECTION_GLOW, to, Vector2.ONE * unit * 1.65, Color(1.0, 0.91, 0.6, 0.30))
			if not reduced_motion:
				for index in range(4):
					var trail: float = maxf(0.0, p - 0.055 * float(index + 1))
					var point: Vector2 = from.get_center().lerp(to, trail) - Vector2(0.0, sin(trail * PI) * minf(unit * 0.65, from.get_center().distance_to(to) * 0.18))
					_powerup_stamp(stamps, POWERUP_SPARKLE, point, Vector2.ONE * unit * (0.20 - index * 0.03), Color(1.0, 0.92, 0.63, 0.7 - index * 0.14), trail * TAU)
	for arrival: Dictionary in _powerup_arrivals:
		var id: int = int(arrival.tile_id)
		if not _tiles.has(id):
			continue
		_tiles[id].set_fragment_arrival(float(arrival.elapsed), reduced_motion)
		_powerup_fragment_ids.append(id)
		var t: float = clampf(float(arrival.elapsed) / 0.48, 0.0, 1.0)
		var center: Vector2 = _tiles[id].get_rect().get_center()
		var envelope: float = 1.0 - t
		_powerup_stamp(stamps, COLLECTION_GLOW, center, Vector2.ONE * unit * (1.7 if reduced_motion else 1.2 + t), Color(1.0, 0.88, 0.45, envelope * 0.6))
		for index in range(4):
			var angle: float = float(index) * TAU / 4.0 + 0.35
			var radius: float = unit * (0.48 if reduced_motion else 0.30 + t * 0.4)
			_powerup_stamp(stamps, POWERUP_SPARKLE, center + Vector2.from_angle(angle) * radius,
				Vector2.ONE * unit * (0.18 if reduced_motion else 0.28 * envelope), Color(1.0, 0.94, 0.65, envelope), angle)
	_powerup_effects.present(stamps)


func _pose_blast_marks(state: Dictionary, stamps: Array[Dictionary], unit: float) -> void:
	var blast: Dictionary = state.get("blast", {})
	var ids: Array = blast.get("target_ids", [])
	var group_size: int = maxi(1, int(blast.get("group_size", 1)))
	var windup: float = float(blast.get("windup", WordModel.BLAST_MARK_WINDUP_SECONDS))
	var flight: float = float(blast.get("flight", WordModel.BLAST_MARK_FLIGHT_SECONDS))
	var clock: float = float(state.clock)
	var last_launch: float = windup \
		+ floorf(float(maxi(0, ids.size() - 1)) / group_size) * WordModel.BLAST_MARK_BEAT_SECONDS
	var sources: Dictionary = {}
	for index in range(ids.size()):
		var id: int = int(ids[index])
		if not _tiles.has(id) or not blast.origins.has(id):
			continue
		var origin: Dictionary = blast.origins[id]
		var level: int = int(origin.level)
		var tint := Color.from_hsv(float(CollectionEffects.profile(level).hue), 0.62, 1.0)
		var center: Vector2 = _tiles[id].get_rect().get_center()
		var start: Vector2 = _tile_rect(origin).get_center()
		var source_key := Vector2i(int(origin.column), int(origin.row))
		if not sources.has(source_key) and clock < last_launch + 0.20:
			sources[source_key] = true
			var charge: float = 1.0 if reduced_motion else smoothstep(0.0, windup, clock)
			var source_fade: float = 1.0 - smoothstep(last_launch, last_launch + 0.20, clock)
			_powerup_stamp(stamps, COLLECTION_GLOW, start, Vector2.ONE * unit * (1.0 + charge * 1.10),
				Color(tint, source_fade * 0.82))
			_powerup_stamp(stamps, POWERUP_RAYS, start, Vector2.ONE * unit * (0.48 + charge * 0.72),
				Color(tint.lightened(0.35), source_fade * 0.72))
		var launch_at: float = windup \
			+ floorf(float(index) / group_size) * WordModel.BLAST_MARK_BEAT_SECONDS
		var age: float = clock - launch_at
		if age < 0.0:
			continue
		var impact_age: float = age - flight
		if impact_age < 0.0:
			if not reduced_motion:
				var direction: Vector2 = center - start
				var travel: float = pow(clampf(age / flight, 0.0, 1.0), 2.2)
				var point: Vector2 = start.lerp(center, travel)
				for tail in range(5, 0, -1):
					var prior: float = maxf(0.0, age - tail * 0.018)
					var behind: Vector2 = start.lerp(center, pow(prior / flight, 2.2))
					var strength: float = 1.0 - tail / 6.0
					_powerup_stamp(stamps, POWERUP_SPARKLE, behind,
						Vector2(unit * (0.22 + strength * 0.22), unit * 0.12),
						Color(tint, strength * 0.78), direction.angle())
				_powerup_stamp(stamps, COLLECTION_GLOW, point, Vector2.ONE * unit * 0.72, Color(tint, 0.86))
				_powerup_stamp(stamps, POWERUP_SPARKLE, point, Vector2(unit * 0.42, unit * 0.30),
					Color(tint.lightened(0.50), 1.0), direction.angle())
			continue
		if index >= int(blast.marked):
			continue
		var pulse: float = 0.50 if reduced_motion else 1.0 - smoothstep(0.04, 0.26, impact_age)
		_powerup_stamp(stamps, COLLECTION_GLOW, center, Vector2.ONE * unit * 1.55, Color(tint, 0.18 + pulse * 0.56))
		if not reduced_motion and impact_age < 0.22:
			_powerup_stamp(stamps, POWERUP_RAYS, center, Vector2.ONE * unit * (0.78 + impact_age * 2.2),
				Color(tint.lightened(0.35), pulse * 0.78))
		for spark in range(4):
			var angle: float = spark * TAU / 4.0
			var point: Vector2 = center + Vector2.from_angle(angle) * unit * (0.43 + pulse * 0.08)
			_powerup_stamp(stamps, POWERUP_SPARKLE, point, Vector2.ONE * unit * (0.14 + pulse * 0.14),
				Color(tint.lightened(0.45), 0.48 + pulse * 0.48), angle)
		if not reduced_motion and impact_age < 0.30:
			var load: float = smoothstep(0.0, 0.035, impact_age) * (1.0 - smoothstep(0.055, 0.13, impact_age)) * 0.22
			var rebound: float = sin(clampf((impact_age - 0.10) / 0.18, 0.0, 1.0) * PI) * 0.06
			var squeeze: float = load - rebound
			# The foot and shadow stay planted; only the acquired gel skin takes the load.
			_tiles[id].deform(squeeze * 0.12, impact_age * 20.0, Vector2(1.0 + squeeze * 0.68, 1.0 - squeeze))
			_tiles[id].set_support(0.0, maxf(0.0, squeeze) / 0.22)


func _sync_preview() -> void:
	drop_button.queue_redraw()
	_preview_drop_available = _can_drop_preview()
	var refills: Array[float] = []
	refills.resize(_preview_tiles.size())
	refills.fill(1.0)
	if not reduced_motion:
		for cell: Dictionary in game.cells:
			if bool(cell.get("arrival", false)) and _arrival_origins.has(int(cell.id)):
				var slot: int = int(_arrival_origins[int(cell.id)].slot)
				# Each departing body frees its own preview slot. Later roots can
				# keep waiting while the cleared slots quietly refill behind them.
				var streaming: bool = bool(cell.get("fill_stream", false))
				var refill_at: float = WordModel.arrival_slot_clearance(cell) if streaming else 0.18
				var refill_seconds: float = 0.08 / clampf(float(cell.get("motion_speed_scale", 1.0)), 1.0, 2.2) if streaming else 0.18
				var refill: float = (float(cell.age) - _arrival_delay(cell) - refill_at) / refill_seconds
				for lane in range(slot, mini(WordModel.COLUMNS, slot + int(cell.get("width", 1)))):
					refills[lane] = minf(refills[lane], refill)
	for index in range(_preview_tiles.size()):
		var preview: Tile = _preview_tiles[index]
		var refill: float = refills[index]
		var available: bool = _configured and index < game.upcoming.size() and game.upcoming[index].has("id")
		preview.visible = available and refill > 0.0
		if not available:
			preview.tile_id = -1
			continue
		var item: Dictionary = game.upcoming[index]
		for lane in range(index, mini(WordModel.COLUMNS, index + int(item.get("width", 1)))):
			refill = minf(refill, refills[lane])
		preview.visible = refill > 0.0
		# A rapid tap can release a refilling slot before it becomes visible.
		# Keep its identity current so that departure still owns the right origin.
		if preview.tile_id != int(item.id):
			_configure_tile(preview, item)
		_apply_palette(preview, int(item.id))
		preview.set_merged_presentation(_presentation_elapsed, reduced_motion)
		var pose: Dictionary = _preview_pose(index)
		preview.size = Vector2(int(item.get("width", 1)), int(item.get("height", 1))) * _pitch - Vector2.ONE * _gap
		_preview_origins[index] = Vector2(_preview_rect.position.x + index * _pitch + _gap * 0.5,
			_preview_rect.get_center().y - preview.size.y * 0.5)
		preview.position = _preview_origins[index]
		preview.modulate.a = clampf(refill, 0.0, 1.0)
		preview.deform(0.0, 0.0)
		preview.set_preview_pressure(float(pose.pressure), float(pose.sway), float(pose.pull))
	_refresh_preview_read_controls()

func _refresh_preview_read_controls() -> void:
	for preview: WordTile in _preview_tiles:
		var available: bool = preview.visible and preview.requires_read and _can_play() and not _finish_is_pulling() \
			and not game.collection_batch_active() and not game.powerup_active()
		preview.disabled = not available
		preview.focus_mode = Control.FOCUS_ALL if available else Control.FOCUS_NONE

func _preview_pose(index: int) -> Dictionary:
	return Motion.preview(game.spawn_elapsed, game.spawn_interval, index, reduced_motion or game.phase != "playing" or not _preview_drop_available)

func _advance_board_presentation(delta: float) -> void:
	if not _configured or not _can_play() or not is_visible_in_tree():
		return
	_presentation_elapsed += delta
	for id: int in _ambient_budget.advance(delta):
		_tile_pose_dirty[id] = true
	_collection_effects.advance(delta)
	_word_reveal.advance(delta)
	if _completion_source >= 0:
		_completion_elapsed += delta
	if not _goal_hover_word.is_empty():
		_goal_hover_elapsed += delta
	if _goal_locate_remaining > 0.0:
		_goal_locate_remaining = maxf(0.0, _goal_locate_remaining - delta)
		_goal_hover_elapsed += delta
		if _goal_locate_remaining <= 0.0:
			_goal_locate_word = ""
			_hint_key.clear()
			_refresh_marks()
	if _auto_merge_hovered:
		_auto_merge_hover_elapsed += delta
	if _auto_collect_hovered:
		_auto_collect_hover_elapsed += delta
	_advance_well_impulse(delta)
	_advance_impact_ripples(delta)


func _process(delta: float) -> void:
	if _stage_banner.ready_pending():
		if not _configured or _requested_pause or _layout_too_small or not is_visible_in_tree() \
			or not is_finite(delta) or delta <= 0.0 or delta > 0.5:
			return
		var ready_delta: float = minf(delta, StageBanner.READY_SECONDS - _stage_banner._elapsed)
		_stage_banner.advance(ready_delta)
		delta -= ready_delta
		if not _stage_banner.ready_pending():
			_apply_pause_reasons()
			audio_requested.emit("goal_complete")
		_publish()
		if delta <= 0.000001:
			return
	_consume_drag_motion()
	if _read_hold_id >= 0 and _pointer != NO_POINTER and not _dragging and _can_play() and delta <= 0.5:
		_read_hold_elapsed += delta
		if _read_hold_elapsed >= READ_HOLD_SECONDS:
			var id: int = _read_hold_id
			_read_hold_id = -1
			_show_read(id)
	if _finish_is_pulling():
		if _layout_too_small and can_finish_round() and delta <= 0.5:
			# The header owns this pull; the board remains paused underneath it.
			_publish()
		else:
			super._process(delta)
			if game.stage_ending() and game._stage_clear_announced and game._stage_clear_feedback <= WordModel.EPSILON:
				_stage_banner.dismiss()
		return
	_powerup_frame_end = -1.0
	if _can_play() and delta <= 0.5:
		_combo_hud.advance(delta)
		_stage_banner.advance(delta)
		_practice_panel.advance(delta)
		_practice_panel.queue_redraw()
		if game.powerup_active() and str(game._powerup.get("kind", "")) == "fragments":
			var powerup: Dictionary = game.powerup_snapshot()
			_powerup_frame_end = float(powerup.elapsed) + delta
			_powerup_frame_receipt = str(powerup.receipt_id)
			_powerup_frame_generation = _generation
		collect_button.advance(delta)
		_skill_button.advance(delta)
		for button: PowerupButton in powerup_buttons.values():
			button.advance(delta)
		for arrival: Dictionary in _powerup_arrivals:
			arrival.elapsed += delta
		_powerup_arrivals = _powerup_arrivals.filter(func(item: Dictionary) -> bool: return float(item.elapsed) < 0.48)
	var generation: int = _generation
	var previous_rows: Dictionary = {}
	var previous_ages: Dictionary = {}
	for cell: Dictionary in game.cells:
		var cid: int = int(cell.id)
		previous_rows[cid] = int(cell.row)
		previous_ages[cid] = float(cell.age)
	# Track smooth velocity for Nintendo drag-jiggle inertia & whip-back when stopping.
	if _dragging and _source >= 0 and not reduced_motion and delta > 0.0001 and delta <= 0.5:
		if _drag_jiggle_has_pos:
			var inst_vel: Vector2 = (_drag_point - _drag_jiggle_pos) / maxf(delta, 0.008)
			_drag_jiggle_vel = _drag_jiggle_vel.lerp(inst_vel, clampf(delta * 18.0, 0.0, 1.0))
		_drag_jiggle_pos = _drag_point
		_drag_jiggle_has_pos = true
	else:
		_drag_jiggle_vel = _drag_jiggle_vel.lerp(Vector2.ZERO, clampf(delta * 20.0, 0.0, 1.0))
		if not _dragging:
			_drag_jiggle_has_pos = false
	_processing_generation = _generation
	super._process(delta)
	_processing_generation = -1
	if _tiles_pending and generation == _generation:
		_sync_tiles()
	if _publish_pending:
		_publish_pending = false
		_publish()
	_powerup_frame_end = -1.0
	# Dispatch outside the model step, including on a full board or landing frame.
	if generation == _generation and delta <= 0.5:
		_drain_queued_collections()
	if generation == _generation and _can_play() and not reduced_motion and delta <= 0.5:
		# Column cushion: when an arriving/falling jelly impacts, squish the settled
		# jellies directly underneath it so the column behaves like a stacked pudding tower!
		var cushioned_cols: Dictionary = {}
		for cell: Dictionary in game.cells:
			var cid: int = int(cell.id)
			if not previous_ages.has(cid):
				continue
			var contact: float = _landing_contact_at(cell)
			if float(previous_ages[cid]) < contact and float(cell.age) >= contact:
				var col: int = int(cell.column)
				var landed_row: int = int(cell.row)
				if not cushioned_cols.has(col):
					cushioned_cols[col] = landed_row
					_trigger_column_cushion(col, landed_row, clampf(float(cell.get("falling_rows", 1)) / 5.0, 0.45, 1.0))
	if generation != _generation or not _can_play() or game.full_elapsed >= 0.0 or _landing_cooldown > 0.0:
		return
	# A long frame can finish collection and pass the new fall's contact time.
	# The inherited age-crossing check still sees the previous settled age.
	for cell: Dictionary in game.cells:
		if bool(cell.get("falling", false)) and int(cell.row) > int(previous_rows.get(int(cell.id), cell.row)) \
			and float(cell.age) >= _landing_contact_at(cell):
			_landing_cooldown = 0.12
			audio_requested.emit("land")
			break

func _refresh_marks() -> void:
	var feedback_enabled: bool = _can_play()
	var completing: bool = _contact_state().kind == "match"
	var key: Array = [_view_board_revision, _source, _target, _keyboard_source,
		completing, feedback_enabled, reduced_motion, _queued_collections.keys()]
	if key == _marks_key:
		_refresh_palette()
		_refresh_completion_hints()
		return
	_marks_key = key
	_presentation_work.mark_passes += 1
	for id: int in _tiles:
		var tile: WordTile = _tiles[id]
		var highlighted: bool = id == _target and completing
		var selected: bool = id == _source or id == _keyboard_source or _queued_collections.has(id)
		var enabled: bool = feedback_enabled and (id == _keyboard_source or not game.is_fusing(id))
		var changed: bool = tile.highlighted != highlighted or tile.selected != selected \
			or tile._feedback_enabled != enabled or tile._reduced_motion != reduced_motion
		tile.set_marked(highlighted, selected, enabled, reduced_motion)
		if changed:
			_tile_pose_dirty[id] = true
	_refresh_contact()
	_refresh_palette()
	_refresh_completion_hints()

func _refresh_completion_hints() -> void:
	var playing: bool = _can_play()
	var source: int = (_source if _source >= 0 else _keyboard_source) if playing and not game.collection_batch_active() else -1
	var hover_kind: String = _hover_preview_kind()
	var merge_hover_ready: bool = hover_kind in ["goal", "auto_merge"] and game._powerup_inputs_ready()
	var merge_preview_settled: bool = merge_hover_ready and game._settling_remaining(true) <= WordModel.EPSILON
	var active_goal_word: String = _goal_hover_word if not _goal_hover_word.is_empty() else _goal_locate_word
	var key: Array = [_view_board_revision, _boss_status_revision, source, active_goal_word,
		_auto_merge_hovered, _auto_collect_hovered, playing, game.powerup_active(), game.collection_batch_active(),
		_pointer, _finish_is_pulling(), str(_fusion_drag.get("event_id", "")), reduced_motion,
		game.paused, game._held_tile_id, not game._combo_pending.is_empty(), game.stage_ending(),
		collect_button.disabled if collect_button != null else true, hover_kind, merge_hover_ready, merge_preview_settled]
	var elapsed: float = _completion_elapsed
	if (hover_kind == "goal" and merge_hover_ready or not _goal_locate_word.is_empty()) and playing and _source < 0 and _keyboard_source < 0 \
		and not game.powerup_active() and not game.collection_batch_active():
		elapsed = _goal_hover_elapsed
	elif hover_kind == "auto_collect":
		elapsed = _auto_collect_hover_elapsed
	elif hover_kind == "auto_merge":
		elapsed = _auto_merge_hover_elapsed
	if key == _hint_key:
		_apply_completion_hint_poses(elapsed)
		return
	_hint_key = key
	_presentation_work.hint_searches += 1
	var matching_ids: Array[int] = []
	var hover: bool = false
	if (hover_kind == "goal" and merge_hover_ready or not _goal_locate_word.is_empty()) and playing and _source < 0 and _keyboard_source < 0 \
		and not game.powerup_active() and not game.collection_batch_active():
		hover = true
		for id: int in _tiles:
			if game.family_word_id(id) == active_goal_word and not game.is_fusing(id) and game.boss_interactable(id, false):
				matching_ids.append(id)
	else:
		var collecting: Dictionary = _auto_collect_hover_preview()
		if bool(collecting.active):
			hover = true
			matching_ids.assign(collecting.input_ids)
		else:
			var automatic: Dictionary = _auto_merge_hover_preview()
			if int(automatic.result_count) > 0:
				hover = true
				matching_ids.assign(automatic.input_ids)
	if not hover:
		if source != _completion_source:
			_completion_source = source
			_completion_elapsed = 0.0
			elapsed = 0.0
		var prefix: Dictionary = _feedback_source() if source == _source else _cell(source)
		if not prefix.is_empty():
			for id: int in _tiles:
				var target: Dictionary = _cell(id)
				if (not _fusion_drag.is_empty() or _settled(prefix)) and game.is_contactable(target) \
					and _can_merge_for_feedback(prefix, target):
					matching_ids.append(id)
	_set_completion_ids(matching_ids, -1 if hover else source, elapsed)


func _set_completion_ids(ids: Array[int], source: int, elapsed: float) -> void:
	var cohort_key: Array = [source, _goal_hover_word, _auto_merge_hovered, _auto_collect_hovered, _hover_preview_kind(), ids]
	if cohort_key != _hint_cohort_key:
		_hint_cohort_key = cohort_key.duplicate(true)
		_select_hint_cohort(ids, source)
	var semantic_key: Array = [ids, source, reduced_motion]
	if semantic_key == _hint_semantic_key:
		_apply_completion_hint_poses(elapsed)
		return
	_hint_semantic_key = semantic_key.duplicate(true)
	_hint_pose_key.clear()
	_hint_matching_ids.assign(ids)
	_ambient_budget.begin_priority_update()
	for id: int in _tiles:
		var active: bool = id in ids
		var tile: WordTile = _tiles[id]
		var animated: bool = active and _hint_should_animate(id)
		if active or tile.completion_hint:
			tile.set_completion_hint(active, elapsed, reduced_motion, animated)
			_tile_pose_dirty[id] = true
		tile.set_match_dimmed(not ids.is_empty() and id != source and not active)
		_settled_body_layer.refresh(tile, not _active_tile_ids.has(id) and id != _ambient_hover_id)
		if animated:
			_active_tile_ids[id] = true
		elif not _dynamic_tile_ids.has(id):
			_active_tile_ids.erase(id)
		_ambient_budget.set_priority(id, _interactive_tile_ids.has(id) or animated or id == _ambient_hover_id)
	_ambient_budget.end_priority_update()
	_apply_completion_hint_poses(elapsed)

func _select_hint_cohort(ids: Array[int], source: int) -> void:
	# Keep the decorative cohort fixed during a gesture. Nearest targets are
	# chosen once; moving the pointer never rotates dozens of bodies into motion.
	var anchor: Vector2 = _board.get_center()
	var cell: Dictionary = _cell(source)
	if not cell.is_empty():
		anchor = _tile_rect(cell).get_center()
	var distances: Dictionary = {}
	var ordered: Array[int] = []
	for id: int in ids:
		if _tiles.has(id):
			distances[id] = _tile_rect(_cell(id)).get_center().distance_squared_to(anchor)
			ordered.append(id)
	ordered.sort_custom(func(a: int, b: int) -> bool:
		return a < b if is_equal_approx(float(distances[a]), float(distances[b])) else float(distances[a]) < float(distances[b]))
	_hint_animated_ids.assign(ordered.slice(0, mini(ANIMATED_MATCH_HINT_LIMIT, ordered.size())))

func _hint_should_animate(id: int) -> bool:
	return id in _hint_animated_ids or _interactive_tile_ids.has(id) or id == _source \
		or id == _target or id == _keyboard_source or id == _ambient_hover_id \
		or (_tiles.has(id) and _tiles[id].has_focus())

func _apply_completion_hint_poses(elapsed: float) -> void:
	var live: Dictionary = {}
	for id: int in _hint_animated_ids:
		if id in _hint_matching_ids and _tiles.has(id):
			live[id] = true
	for id: int in _interactive_tile_ids:
		if id in _hint_matching_ids and _tiles.has(id):
			live[id] = true
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	for id: int in [_target, _ambient_hover_id, focused.tile_id if focused is WordTile else -1]:
		if id in _hint_matching_ids and _tiles.has(id):
			live[id] = true
	for id: int in live:
		_active_tile_ids[id] = true
	var key: Array = [elapsed, reduced_motion, live.keys()]
	if key == _hint_pose_key:
		return
	_hint_pose_key = key
	_ambient_budget.begin_priority_update()
	for id: int in _hint_live_ids:
		if not live.has(id) and _tiles.has(id):
			_tiles[id].set_completion_hint(id in _hint_matching_ids, elapsed, reduced_motion, false)
			_tile_pose_dirty[id] = true
			if not _dynamic_tile_ids.has(id):
				_active_tile_ids.erase(id)
			_ambient_budget.set_priority(id, _interactive_tile_ids.has(id) or id == _ambient_hover_id)
	for id: int in live:
		_tiles[id].set_completion_hint(true, elapsed, reduced_motion, true)
		_active_tile_ids[id] = true
		if not _hint_live_ids.has(id):
			_tile_pose_dirty[id] = true
			_ambient_budget.set_priority(id, true)
	_hint_live_ids = live
	_ambient_budget.end_priority_update()


func _set_hover_matching(ids: Array[int], elapsed: float) -> void:
	_set_completion_ids(ids, -1, elapsed)


func _drag_target() -> int:
	# A nearby valid match must remain reachable through crowded neighbors.
	var source: WordTile = _feedback_body()
	if source == null:
		return -1
	var outlines: Array[PackedVector2Array] = _feedback_outlines(source)
	# Forgive a slight painted-edge gap without advertising a remote merge.
	var reach: float = minf(minf(source.size.x, source.size.y) * 0.06, 4.0 / Style.ui_scale(self))
	var pending: Dictionary = _feedback_source()
	var bounds: Rect2 = _outline_bounds(outlines[0])
	for outline: PackedVector2Array in outlines:
		bounds = bounds.merge(_outline_bounds(outline))
	bounds = bounds.grow(reach)
	var expanded: Array[PackedVector2Array] = []
	var nearest: int = -1
	var nearest_distance: float = INF
	for cell: Dictionary in game.cells:
		var id: int = int(cell.id)
		if id == _source or not game.is_contactable(cell) or not _tiles.has(id) or not _tiles[id].visible:
			continue
		var target: WordTile = _tiles[id]
		if not bounds.intersects(target.get_rect()) or not _can_merge_for_feedback(pending, cell):
			continue
		var distance: float = source.get_rect().get_center().distance_squared_to(target.get_rect().get_center())
		if distance > nearest_distance or (is_equal_approx(distance, nearest_distance) and id != _target):
			continue
		if expanded.is_empty():
			for outline: PackedVector2Array in outlines:
				expanded.append_array(Geometry2D.offset_polygon(outline, reach, Geometry2D.JOIN_ROUND))
		for area: PackedVector2Array in expanded:
			if not Geometry2D.intersect_polygons(area, target.contact_outline()).is_empty():
				nearest = id
				nearest_distance = distance
				break
	if nearest >= 0:
		return nearest
	var merging: String = _fusion_at(_drag_point)
	if not merging.is_empty():
		for fusion: Dictionary in game.fusions:
			if str(fusion.attempt_id) == merging and game.can_merge_into_result(_source, int(fusion.result.id)):
				return int(fusion.result.id)
	return _touching_target(outlines, source)

func _feedback_source() -> Dictionary:
	# A reserved result can preview its next interaction without entering the
	# model's cell list or completing the accepted merge ahead of its clock.
	return _fusion_drag.result if not _fusion_drag.is_empty() else _cell(_source)

func _feedback_body() -> WordTile:
	if not _fusion_drag.is_empty():
		return _fusion_visuals.get(str(_fusion_drag.event_id), {}).get("merged")
	return _tiles.get(_source)

func _feedback_outlines(source: WordTile) -> Array[PackedVector2Array]:
	var outlines: Array[PackedVector2Array] = []
	if not _fusion_drag.is_empty() and not reduced_motion:
		var visual: Dictionary = _fusion_visuals.get(str(_fusion_drag.event_id), {})
		if not visual.is_empty() and visual.art.visible and float(visual.merged._surface.modulate.a) < 0.5:
			# Sample both painted lobes, excluding pressure deformation so contact
			# cannot move its own hit threshold and flicker on and off.
			for key: String in ["body_a", "body_b"]:
				var body: Vector4 = visual.art._gel.get_shader_parameter(key)
				var outline := PackedVector2Array()
				for point: Vector2 in source._contact_outline:
					outline.append(visual.art.position + Vector2(body.x, body.y) + (point - Vector2.ONE * 0.5) * Vector2(body.z, body.w))
				outlines.append(outline)
	if outlines.is_empty():
		outlines.append(source.contact_outline(Vector2.ONE if reduced_motion else DRAG_STRETCH))
	return outlines

func _touching_target(outlines: Array[PackedVector2Array], source: WordTile) -> int:
	if outlines.is_empty():
		return -1
	var bounds: Rect2 = _outline_bounds(outlines[0])
	for index in range(1, outlines.size()):
		bounds = bounds.merge(_outline_bounds(outlines[index]))
	var nearest: int = -1
	var nearest_distance: float = INF
	for cell: Dictionary in game.cells:
		var id: int = int(cell.id)
		if id == _source or not game.is_contactable(cell) or not _tiles.has(id) or not _tiles[id].visible:
			continue
		var target: WordTile = _tiles[id]
		if not bounds.intersects(target.contact_bounds(), true):
			continue
		var distance: float = source.get_rect().get_center().distance_squared_to(target.get_rect().get_center())
		if distance > nearest_distance or (is_equal_approx(distance, nearest_distance) and id != _target):
			continue
		var target_outline: PackedVector2Array = target.contact_outline()
		for outline: PackedVector2Array in outlines:
			if _outline_bounds(outline).intersects(_outline_bounds(target_outline), true) \
				and not Geometry2D.intersect_polygons(outline, target_outline).is_empty():
				nearest = id
				nearest_distance = distance
				break
	return nearest

func _fusion_at(point: Vector2) -> String:
	for fusion: Dictionary in game.fusions:
		if str(fusion.operation) != "merge" or bool(fusion.get("automatic", false)):
			continue
		var visual: Dictionary = _fusion_visuals.get(str(fusion.attempt_id), {})
		if visual.is_empty():
			continue
		if reduced_motion or float(visual.merged.modulate.a) > 0.2:
			if visual.merged.get_rect().has_point(point):
				return str(fusion.attempt_id)
		if not visual.art.visible:
			continue
		for key: String in ["body_a", "body_b"]:
			var body: Vector4 = visual.art._gel.get_shader_parameter(key)
			var extent := Vector2(body.z, body.w) * 0.86
			var center: Vector2 = visual.art.position + Vector2(body.x, body.y)
			if Rect2(center - extent * 0.5, extent).has_point(point):
				return str(fusion.attempt_id)
	return ""

func navigation_controls() -> Array[Control]:
	if _boon_draft != null and _boon_draft.visible:
		return _boon_draft.navigation_controls()
	if _read_panel != null and _read_panel.visible:
		return _read_panel.navigation_controls()
	if not _can_play():
		return super.navigation_controls()
	var controls: Array[Control] = []
	var ordered: Array = game.cells.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.row) * WordModel.COLUMNS + int(a.column) < int(b.row) * WordModel.COLUMNS + int(b.column))
	for cell: Dictionary in ordered:
		if _settled(cell) and _tiles.has(int(cell.id)) and not game.collection_batch_active() and not game.powerup_active():
			controls.append(_tiles[int(cell.id)])
	for preview: WordTile in _preview_tiles:
		if preview.is_visible_in_tree() and not preview.disabled:
			controls.append(preview)
	if _skill_button.visible and not _skill_button.disabled:
		controls.append(_skill_button)
	if not collect_button.disabled:
		controls.append(collect_button)
	for button: PowerupButton in powerup_buttons.values():
		if button.visible and not button.disabled:
			controls.append(button)
	controls.append_array(_practice_panel.navigation_controls())
	if not drop_button.disabled:
		controls.append(drop_button)
	if not _chest_tap.disabled:
		controls.append(_chest_tap)
	if not finish_button.disabled:
		controls.append(finish_button)
	return controls

func _contact_state() -> Dictionary:
	var state := {"kind": "none", "source": -1, "target": -1, "strength": 0.0, "direction": Vector2.ZERO}
	if not _can_play():
		return state
	if not _rejection.is_empty():
		state.merge({"kind": "mismatch", "source": int(_rejection.a), "target": int(_rejection.b),
			"strength": sin(clampf(float(_rejection.elapsed) / 0.34, 0.0, 1.0) * PI), "direction": _rejection.direction}, true)
		return state
	if _dragging and game.can_merge_into_result(_source, _target):
		var source: WordTile = _feedback_body()
		var result: Dictionary = game.merging_result(_target)
		state.merge({"kind": "match", "source": _source, "target": _target, "strength": 0.45,
			"direction": (_tile_rect(result).get_center() - source.get_rect().get_center()).normalized()}, true)
		return state
	if not _dragging or _source < 0 or _target < 0 or not _tiles.has(_target):
		return state
	var source: Dictionary = _feedback_source()
	var target: Dictionary = _cell(_target)
	var body: WordTile = _feedback_body()
	if body == null or source.is_empty() or (_fusion_drag.is_empty() and not _settled(source)) or not game.is_contactable(target):
		return state
	# All painted bodies respond to pressure. Only a forward word earns the
	# separate completion highlight. A failed drop is rejected only on release.
	var completing: bool = _can_merge_for_feedback(source, target)
	var direction: Vector2 = (_tiles[_target].get_rect().get_center() - body.get_rect().get_center()).normalized()
	if direction.length_squared() < 0.1:
		direction = (_tile_rect(target).get_center() - _tile_rect(source).get_center()).normalized()
	state.merge({"kind": "match" if completing else "touch", "source": _source, "target": _target,
		"strength": lerpf(0.2, 0.65, smoothstep(0.0, 0.14, _contact_elapsed)), "direction": direction}, true)
	return state

func _refresh_contact() -> void:
	var state: Dictionary = _contact_state()
	var involved: Dictionary = {}
	if state.kind != "none":
		for id: int in [int(state.source), int(state.target)]:
			if id >= 0 and _tiles.has(id):
				involved[id] = true
	for id: int in _contact_tile_ids:
		if not involved.has(id) and _tiles.has(id):
			_tiles[id].set_contact("none", Vector2.ZERO, 0.0, reduced_motion)
			_tile_pose_dirty[id] = true
	for id: int in involved:
		var direction: Vector2 = Vector2(state.direction) * (1.0 if id == int(state.source) else -1.0)
		_tiles[id].set_contact(str(state.kind), direction, float(state.strength), reduced_motion)
	var match_pair := Vector2i(int(state.source), int(state.target)) if state.kind == "match" else Vector2i(-1, -1)
	if match_pair.x >= 0 and match_pair != _last_contact_match_pair and _can_play():
		audio_requested.emit("contact_match")
		if not reduced_motion and match_pair.y >= 0 and _tiles.has(match_pair.y):
			_contact_pop_pulse[match_pair.y] = 0.0
	_last_contact_match_pair = match_pair
	_contact_tile_ids = involved
	for event_id: String in _fusion_visuals:
		var visual: Dictionary = _fusion_visuals[event_id]
		var held: bool = event_id == str(_fusion_drag.get("event_id", ""))
		var targeted: bool = _dragging and int(visual.merged.tile_id) == _target and state.kind == "match"
		var kind: String = str(state.kind) if held or targeted else "none"
		var acknowledged: bool = _can_play() and (event_id == str(_fusion_tap.get("event_id", "")) \
			or _queued_collections.has(int(visual.merged.tile_id)))
		if kind == "none" and acknowledged:
			# Reuse the neutral contact rim without deforming the ongoing union.
			visual.merged.set_contact("touch", Vector2.ZERO, 0.0, reduced_motion)
			visual.art.set_contact("touch", Vector2.ZERO, 0.0, reduced_motion)
		else:
			visual.merged.set_contact(kind, state.direction, float(state.strength), reduced_motion)
			visual.art.set_contact(kind, state.direction, float(state.strength), reduced_motion)

func _ensure_fusion_visual(fusion: Dictionary) -> Dictionary:
	var id: String = str(fusion.attempt_id)
	if not _fusion_visuals.has(id):
		_refresh_palette()
		var recycled: Dictionary = _idle_collection_visual if str(fusion.operation) == "collect" else {}
		if not recycled.is_empty():
			_idle_collection_visual = {}
		var art: Control = recycled.art if not recycled.is_empty() else FusionArt.new()
		if recycled.is_empty():
			art.z_index = 25
			add_child(art)
			art.configure(SURFACES, 0, 0, _surfaces[0])
		var color_a: int = int(_palette_cache.get(int(fusion.a_id), 0))
		var color_b: int = int(_palette_cache.get(int(fusion.b_id), 0))
		art._gel.set_shader_parameter("palette_hue_a", Palette.hue(color_a))
		art._gel.set_shader_parameter("palette_hue_b", Palette.hue(color_b))
		var merged: WordTile = recycled.merged if not recycled.is_empty() else WordTile.new()
		if recycled.is_empty():
			merged.focus_mode = Control.FOCUS_NONE
			merged.disabled = true
			merged.z_index = 30
			add_child(merged)
		_configure_tile(merged, fusion.result if str(fusion.operation) == "merge" else fusion.a)
		merged.set_contact("none", Vector2.ZERO, 0.0, reduced_motion)
		merged.set_completion_hint(false, 0.0, reduced_motion)
		merged.set_match_dimmed(false)
		merged.deform(0.0, 0.0)
		merged.scale = Vector2.ONE
		merged.rotation = 0.0
		merged.modulate = Color.WHITE
		merged._surface.modulate = Color.WHITE
		_fusion_visuals[id] = {"art": art, "merged": merged,
			"start": _tile_rect(fusion.a).get_center(), "direction": Vector2.RIGHT,
			"origin_a": _tile_rect(fusion.a).get_center(), "origin_b": _tile_rect(fusion.b).get_center(),
			"stretch_a": Vector2.ONE, "stretch_b": Vector2.ONE,
			"palette_a": color_a, "palette_b": color_b}
		for key: String in ["collect_glow", "charge_sparks"]:
			if recycled.has(key):
				_fusion_visuals[id][key] = recycled[key]
	return _fusion_visuals[id]

func _remove_fusion_visual(id: String) -> void:
	var visual: Dictionary = _fusion_visuals[id]
	# Completed word visuals already own the right artwork and material setup.
	# Keep one hidden shell for the next serial pickup instead of allocating it
	# on every 120 ms beat. Round cleanup still releases all texture references.
	if _idle_collection_visual.is_empty() and visual.merged.valid_word and game.phase == "playing":
		visual.art.hide()
		visual.merged.hide()
		var glow: TextureRect = visual.get("collect_glow")
		if glow != null:
			glow.hide()
		for spark: TextureRect in visual.get("charge_sparks", []):
			spark.hide()
		_idle_collection_visual = visual
	else:
		_dispose_fusion_visual(visual)
	_fusion_visuals.erase(id)

func _dispose_fusion_visual(visual: Dictionary) -> void:
	var glow: TextureRect = visual.get("collect_glow")
	if glow != null:
		glow.hide()
		glow.queue_free()
	for spark: TextureRect in visual.get("charge_sparks", []):
		spark.hide()
		spark.queue_free()
	visual.merged._picture.texture = null
	for node: Control in [visual.art, visual.merged]:
		node.hide()
		node.queue_free()

func _clear_fusion_visuals() -> void:
	super._clear_fusion_visuals()
	if not _idle_collection_visual.is_empty():
		_dispose_fusion_visual(_idle_collection_visual)
		_idle_collection_visual = {}

func _refresh_fusion() -> void:
	if not _configured or game.phase != "playing":
		_clear_fusion_visuals()
		return
	var live: Dictionary = {}
	for fusion: Dictionary in game.fusions:
		live[str(fusion.attempt_id)] = true
	# Retire the prior beat before the next one acquires its prepared shell.
	for id: String in _fusion_visuals.keys():
		if not live.has(id):
			_remove_fusion_visual(id)
	for fusion: Dictionary in game.fusions:
		_pose_fusion(fusion, _ensure_fusion_visual(fusion))

func _collection_glow(visual: Dictionary) -> TextureRect:
	if not visual.has("collect_glow"):
		var glow: TextureRect = _image(self)
		glow.texture = COLLECTION_GLOW
		glow.z_index = 29
		visual["collect_glow"] = glow
	return visual.collect_glow

func _pose_collection_charge(fusion: Dictionary, visual: Dictionary, rect: Rect2) -> void:
	var elapsed: float = float(fusion.elapsed)
	var pop_at: float = float(fusion.pop_at)
	var merge_level: int = clampi(int(fusion.get("merge_level", 4)), 4, WordModel.MAX_MERGE_LEVEL)
	var contraction: float = smoothstep(0.0, 0.22, elapsed)
	var charge: float = smoothstep(0.18, pop_at, elapsed)
	# Keep contraction intact during early charge (tested at t=0.22), then surge
	# into a pressurized Nintendo swell + tremor in the final 130ms before pop_at,
	# followed by a 2-3 frame hit-stop flash and crisp snap-vanish!
	var swell_window: float = minf(0.13, pop_at * 0.22)
	var late_swell: float = smoothstep(pop_at - swell_window, pop_at, elapsed)
	var hit_stop_sec: float = clampf(0.042 + float(merge_level - 4) * 0.006, 0.042, 0.072)
	var post_pop: float = maxf(0.0, elapsed - pop_at)
	var in_hit_stop: bool = elapsed >= pop_at and post_pop < hit_stop_sec
	var vanish_t: float = clampf((post_pop - hit_stop_sec) / 0.048, 0.0, 1.0)
	var compressed: float = lerpf(1.0, 0.58, contraction)
	var tremor_amp: float = (0.025 + late_swell * 0.045) * contraction
	compressed += sin(elapsed * 58.0) * tremor_amp * (1.0 - vanish_t)
	var pre_pop_scale: float = lerpf(compressed, 1.24, late_swell * late_swell)
	var merged: WordTile = visual.merged
	var u: float = 1.0 / maxf(0.1, Style.ui_scale(self))
	if reduced_motion:
		merged.scale = Vector2.ONE
		merged.modulate.a = 1.0 - smoothstep(pop_at, pop_at + 0.14, elapsed)
		merged.set_impact_flash(0.0, true)
		merged.set_pressure_glow(0.0, true)
	elif elapsed < pop_at:
		merged.position = rect.position + _board_recoil_offset
		merged.scale = Vector2(pre_pop_scale * (1.0 + late_swell * 0.08), pre_pop_scale * (1.0 - late_swell * 0.06))
		merged.rotation = sin(elapsed * 44.0) * 0.028 * late_swell
		merged.modulate.a = 1.0
		merged.set_pressure_glow(clampf(charge * 0.45 + late_swell * 0.70, 0.0, 1.0), false)
		merged.set_impact_flash(late_swell * 0.68, false, Color("#fff3a8"))
	elif in_hit_stop:
		# Clean frozen Nintendo hit-stop silhouette without dizzying 2D jitter.
		merged.position = rect.position + _board_recoil_offset
		merged.scale = Vector2(1.36, 1.26)
		merged.rotation = 0.04 if int(fusion.a_id) % 2 == 0 else -0.04
		merged.modulate.a = 1.0
		merged.set_pressure_glow(1.0, false)
		merged.set_impact_flash(1.0, false, Color("#fff9cc"))
	else:
		merged.position = rect.position + _board_recoil_offset
		merged.scale = Vector2(1.36, 1.26).lerp(Vector2(1.52, 0.28), vanish_t)
		merged.modulate.a = 1.0 - vanish_t
		merged.set_pressure_glow(1.0 - vanish_t, false)
		merged.set_impact_flash(1.0 - vanish_t, false, Color("#fff9cc"))
	var release_fade: float = smoothstep(pop_at, pop_at + 0.14, elapsed)
	var edge: float = maxf(rect.size.y, _pitch)
	var center: Vector2 = rect.get_center() + (Vector2.ZERO if reduced_motion else _board_recoil_offset)
	var glow: TextureRect = _collection_glow(visual)
	glow.size = Vector2.ONE * edge * (0.88 if reduced_motion else lerpf(1.55, 0.78, charge) + late_swell * 0.65)
	glow.position = center - glow.size * 0.5
	glow.modulate = Color("#ffe3a1", (0.24 + charge * 0.62 + late_swell * 0.14) * (1.0 - release_fade))
	glow.show()
	if not reduced_motion and not visual.has("charge_sparks"):
		var sparks: Array[TextureRect] = []
		for index in range(8):
			var spark: TextureRect = _image(self)
			spark.texture = POWERUP_SPARKLE
			spark.z_index = 31
			sparks.append(spark)
		visual["charge_sparks"] = sparks
	for index in range(visual.get("charge_sparks", []).size()):
		var spark: TextureRect = visual.charge_sparks[index]
		var angle: float = TAU * float(index) / 8.0 + charge * 0.42
		var inward: float = smoothstep(0.08 + float(index % 3) * 0.04, 0.96, charge)
		var point: Vector2 = center + Vector2.from_angle(angle) * edge * lerpf(0.86, 0.12, inward)
		spark.size = Vector2.ONE * edge * lerpf(0.20, 0.09, inward)
		spark.position = point - spark.size * 0.5
		spark.modulate = Color("#ffc957", smoothstep(0.0, 0.16, charge) * (1.0 - release_fade))
		spark.visible = not reduced_motion and elapsed < pop_at + 0.14

func _pose_fusion(fusion: Dictionary, visual: Dictionary) -> void:
	var merged: WordTile = visual.merged
	merged.set_merged_presentation(_presentation_elapsed, reduced_motion)
	_apply_palette(merged, int(fusion.result.id) if str(fusion.operation) == "merge" else int(fusion.a_id))
	var art: Control = visual.art
	var p: float = clampf(float(fusion.elapsed) / float(fusion.duration), 0.0, 1.0)
	var collecting: bool = str(fusion.operation) == "collect"
	for id in [int(fusion.a_id), int(fusion.b_id)]:
		if _tiles.has(id):
			_tiles[id].hide()
	if collecting:
		art.hide()
		var rect: Rect2 = _tile_rect(fusion.a)
		var merge_level: int = clampi(int(fusion.get("merge_level", fusion.a.get("merge_level", 1))), 1, WordModel.MAX_MERGE_LEVEL)
		var batch: bool = bool(fusion.get("batch", false))
		var elapsed: float = float(fusion.elapsed)
		var pop_at: float = float(fusion.pop_at)
		merged.size = rect.size
		merged.position = rect.position + (Vector2.ZERO if reduced_motion else _board_recoil_offset)
		merged.pivot_offset = rect.size * 0.5
		merged.rotation = 0.0
		merged._surface.show()
		# Fire Nintendo pop-moment recoil, board ripple, splatter droplets & punch audio strictly at pop_at!
		if elapsed + 0.0005 >= pop_at and not bool(visual.get("collect_popped", false)):
			visual["collect_popped"] = true
			if _can_play():
				var batch_step: int = int(fusion.get("batch_index", 0))
				audio_requested.emit("collect-punch:%d:%d:%d" % [merge_level, game.combo_count, batch_step])
			if not reduced_motion and _can_play():
				var gel_col: Color = _palette_color_for_id(int(fusion.a_id))
				var pop_tint: Color = WordTile.MERGED_COLORS[merge_level] if merge_level >= 2 else gel_col
				# Keep batch auto-collects and small pops rim-only (0px board shift) to avoid
				# repetitive camera motion; reserve the subtle single-dip thud for Lv4+ manual pops.
				var recoil_str: float = 0.22 if batch else (
					clampf(0.58 + float(merge_level - 4) * 0.08, 0.58, 1.0) if merge_level >= 4 else 0.24
				)
				_trigger_well_impulse(recoil_str, pop_tint, Vector2(0.0, 1.0))
				_spawn_board_ripple(Vector2(float(fusion.a.column), float(fusion.a.row)),
					clampf(0.55 + float(merge_level) * 0.08, 0.55, 1.05) * (0.60 if batch else 1.0),
					int(fusion.a_id))
				if _collection_effects != null:
					var badge_txt: String = ""
					if not batch and merge_level >= 7:
						badge_txt = "WONDER!"
					elif not batch and merge_level >= 4:
						badge_txt = "SWEET!" if merge_level >= 5 else "POP!"
					elif not batch and merge_level >= 2:
						badge_txt = "POP!"
					elif not batch and game.combo_count >= 3:
						badge_txt = "x%d!" % game.combo_count
					_collection_effects.present_jelly_splatter(rect.get_center(), gel_col, merge_level,
						merge_level >= 3 and not batch, true, (6 + merge_level) if batch else -1, badge_txt)
		var pop_progress: float = float(fusion.pop_at) / float(fusion.duration)
		var charge: float = smoothstep(0.0, pop_progress, p)
		var release: float = smoothstep(pop_progress, 1.0, p)
		var u: float = 1.0 / maxf(0.1, Style.ui_scale(self))
		if reduced_motion:
			merged.scale = Vector2.ONE
			merged.set_impact_flash(0.0, true)
			merged.set_pressure_glow(0.0, true)
			merged.modulate.a = 1.0 - release
		else:
			# Lv1-3 Nintendo pop curve: brief squash anticipation (0..38%) -> pressurized balloon
			# swell + internal glaze bloom (38..100% of pop_at) -> 2-frame white hit-stop -> snap-pop!
			var post_pop: float = maxf(0.0, elapsed - pop_at)
			var hit_stop_sec: float = 0.018 if batch else (0.032 + float(merge_level - 1) * 0.008)
			if elapsed < pop_at:
				var pre_t: float = clampf(elapsed / maxf(0.01, pop_at), 0.0, 1.0)
				var dip: float = sin(clampf(pre_t / 0.42, 0.0, 1.0) * PI) * 0.13
				var swell: float = pow(clampf((pre_t - 0.30) / 0.70, 0.0, 1.0), 1.55)
				var sx: float = 1.0 + dip * 1.15 + swell * 0.26
				var sy: float = 1.0 - dip * 1.05 + swell * 0.22
				merged.scale = Vector2(sx, sy)
				merged.position = rect.position + _board_recoil_offset
				merged.rotation = sin(elapsed * 48.0) * 0.028 * swell
				merged.modulate.a = 1.0
				merged.set_pressure_glow(swell * 0.92, false)
				merged.set_impact_flash(swell * 0.62, false, Color("#fffef2"))
			elif post_pop < hit_stop_sec:
				merged.position = rect.position + _board_recoil_offset
				merged.scale = Vector2(1.38, 1.26)
				merged.rotation = 0.04 if int(fusion.a_id) % 2 == 0 else -0.04
				merged.modulate.a = 1.0
				merged.set_pressure_glow(1.0, false)
				merged.set_impact_flash(1.0, false, Color("#fff9cc") if merge_level >= 2 else Color.WHITE)
			else:
				var snap_out: float = clampf((post_pop - hit_stop_sec) / (0.035 if batch else 0.046), 0.0, 1.0)
				merged.scale = Vector2(1.38, 1.26).lerp(Vector2(1.56, 0.20), snap_out)
				merged.modulate.a = 1.0 - snap_out
				merged.set_pressure_glow(1.0 - snap_out, false)
				merged.set_impact_flash(1.0 - snap_out, false, Color("#fff9cc") if merge_level >= 2 else Color.WHITE)
		if not batch and merge_level >= 4:
			_pose_collection_charge(fusion, visual, rect)
		elif batch and not reduced_motion:
			var direction: float = -1.0 if int(fusion.batch_index) % 2 == 0 else 1.0
			var lift: float = sin(release * PI * 0.5)
			merged.position += Vector2(direction * _pitch * 0.28 * release, -_pitch * 0.72 * lift)
			merged.rotation = direction * 0.14 * release
			var glow: TextureRect = _collection_glow(visual)
			glow.size = Vector2.ONE * maxf(rect.size.y, _pitch) * (1.28 + release * 0.55)
			glow.position = merged.position + rect.size * 0.5 - glow.size * 0.5
			glow.modulate = Color("#fff0b0", sin(p * PI) * 0.68)
			glow.show()
		elif visual.has("collect_glow"):
			visual.collect_glow.hide()
		merged.show()
		return
	var target_size: Vector2 = _tile_rect(fusion.result).size
	var destination: Vector2 = _tile_rect(fusion.result).get_center()
	if bool(visual.get("powerup_anchor", false)):
		# Resolve the automatic contact point against the current responsive board.
		var contact: Vector2 = _tile_rect(fusion.b).get_center()
		visual.origin_a = contact
		visual.origin_b = contact
		visual.start = contact
	var is_upgrade: bool = str(fusion.get("merge_kind", "")) == "upgrade"
	var result_level: int = int(fusion.get("merge_level", fusion.result.get("merge_level", 0)))
	var auto_merge: bool = bool(fusion.get("automatic", false))
	var duration_sec: float = maxf(0.05, float(fusion.duration))
	# Nintendo 4-beat merge timeline inside FUSION_SECONDS:
	# 1) 0.00..0.09: crisp anticipation pull-back
	# 2) 0.09..0.22: explosive snap-in collision (165ms from release instead of 334ms!)
	# 3) 0.22..hit_stop_end: 30-65ms presentation hit-stop with micro-tremor + pure white hit-frame
	# 4) hit_stop_end..1.00: volume-preserving extreme squash->tall rebound->damped spring + tilt
	var hit_stop_sec: float = 0.0 if (reduced_motion or auto_merge) else (
		clampf(0.048 + float(mini(result_level, 6)) * 0.004 + (0.008 if game.combo_count >= 3 else 0.0), 0.048, 0.068)
		if is_upgrade else (0.040 if result_level >= 1 else 0.030)
	)
	var hit_stop_end_p: float = minf(0.36, MERGE_IMPACT_P + hit_stop_sec / duration_sec)
	var snap_t: float = clampf((p - 0.08) / (MERGE_IMPACT_P - 0.08), 0.0, 1.0)
	var joining: float = pow(snap_t, 2.8) if p >= 0.08 else 0.0
	var pull_back: float = -sin(clampf(p / 0.10, 0.0, 1.0) * PI) * 0.11 if (not reduced_motion and not auto_merge) else 0.0
	var hue_t: float = smoothstep(0.0, 0.42, p)
	# Let the flowing paint reach the new pair's hue before the skin handover.
	var from_hue: float = Palette.hue(int(visual.palette_b))
	var to_hue: float = Palette.hue(merged.palette_index)
	art._gel.set_shader_parameter("palette_hue_b", fposmod(from_hue + (fposmod(to_hue - from_hue + 0.5, 1.0) - 0.5) * hue_t, 1.0))
	var origin_a: Vector2 = Vector2(visual.origin_a)
	var origin_b: Vector2 = Vector2(visual.origin_b)
	var push_dir: Vector2 = (destination - origin_a).normalized()
	if push_dir.length_squared() < 0.05:
		push_dir = Vector2(0.0, 1.0)
	var in_hit_stop: bool = not reduced_motion and not auto_merge and p >= MERGE_IMPACT_P and p < hit_stop_end_p
	var visual_dest: Vector2 = destination + (Vector2.ZERO if reduced_motion else _board_recoil_offset)
	var a: Vector2 = origin_a.lerp(visual_dest, clampf(joining + pull_back, -0.14, 1.0))
	var b: Vector2 = origin_b.lerp(visual_dest, clampf(joining + pull_back * 0.45, -0.07, 1.0))
	var extent_a: Vector2 = _tile_rect(fusion.a).size.lerp(target_size, joining)
	var extent_b: Vector2 = _tile_rect(fusion.b).size.lerp(target_size, joining)
	# Volume-preserving squash & stretch (sx * sy ~= 1.0) + playful Nintendo tilt.
	var amp: float = (0.36 + minf(0.08, float(maxi(0, result_level - 1)) * 0.016)) if is_upgrade else (0.30 if result_level >= 1 else 0.24)
	var stretch := Vector2.ONE
	var merge_rot: float = 0.0
	if not reduced_motion:
		if p < MERGE_IMPACT_P:
			# Elongate slightly along travel velocity during snap-in.
			var rush: float = pow(snap_t, 2.0) * 0.14
			var along := Vector2(absf(push_dir.x), absf(push_dir.y))
			stretch = Vector2(1.0 + (along.x * 2.0 - 1.0) * rush, 1.0 + (along.y * 2.0 - 1.0) * rush)
		elif in_hit_stop:
			# Frozen at maximum cartoon pancake impact pose!
			var sx: float = 1.0 + amp
			var sy: float = maxf(0.62, 1.0 / sx)
			stretch = Vector2(sx, sy)
			merge_rot = (-1.0 if push_dir.x >= 0.0 else 1.0) * (0.11 if is_upgrade else 0.075)
		else:
			var spring_t: float = clampf((p - hit_stop_end_p) / maxf(0.01, 1.0 - hit_stop_end_p), 0.0, 1.0)
			# Start at pancake squash (+amp), explode into tall rebound (-amp*0.62), then ring cleanly.
			var wave: float = exp(-spring_t * 4.6) * cos(spring_t * TAU * 2.15) * amp
			var sx: float = clampf(1.0 + wave, 0.72, 1.46)
			var sy: float = clampf(1.0 / sx, 0.66, 1.36)
			stretch = Vector2(sx, sy)
			merge_rot = (-1.0 if push_dir.x >= 0.0 else 1.0) * exp(-spring_t * 5.2) * cos(spring_t * TAU * 1.75) * (0.11 if is_upgrade else 0.075)
	var charge_val: float = smoothstep(0.0, MERGE_IMPACT_P, p) * (1.0 - smoothstep(hit_stop_end_p, 0.56, p)) * (1.0 if is_upgrade else 0.75)
	var flash_val: float = 0.0
	var flash_tint: Color = Color("#fff3a8") if is_upgrade else Color("#fffef5")
	if not reduced_motion:
		if in_hit_stop:
			flash_val = 1.0
		elif p >= hit_stop_end_p:
			var post_hs: float = (p - hit_stop_end_p) * duration_sec
			flash_val = exp(-post_hs * 16.0) * (1.0 if is_upgrade else 0.88)
			if flash_val < 0.02:
				flash_val = 0.0
		elif p >= MERGE_IMPACT_P - 0.03:
			flash_val = smoothstep(MERGE_IMPACT_P - 0.03, MERGE_IMPACT_P, p) * 0.7
	var bead_release: float = clampf((p - hit_stop_end_p) / 0.44, 0.0, 1.0) if (p >= hit_stop_end_p and not reduced_motion and not auto_merge) else 0.0
	if p >= MERGE_IMPACT_P and not bool(visual.get("impact_triggered", false)):
		visual["impact_triggered"] = true
		if _can_play():
			var impact_kind: String = "upgrade" if is_upgrade else ("word" if result_level >= 1 else "root")
			audio_requested.emit("merge-impact:%s:%d:%d" % [impact_kind, result_level, game.combo_count])
		if not reduced_motion and _can_play():
			var gel_color: Color = _palette_color_for_index(merged.palette_index)
			var src_color: Color = _palette_color_for_index(int(visual.palette_a))
			var pop_tint: Color = WordTile.MERGED_COLORS[clampi(result_level, 1, WordModel.MAX_MERGE_LEVEL)] if result_level > 0 else gel_color
			var badge_txt: String = ("MAX!" if result_level >= WordModel.MAX_MERGE_LEVEL else "Lv%d!" % result_level) if is_upgrade and result_level >= 2 else ("NICE!" if (result_level == 1 and not auto_merge and game.combo_count >= 2) else "")
			if _collection_effects != null:
				_collection_effects.set_reduced_motion(false)
				_collection_effects.present_merge_pop(destination, result_level, is_upgrade, pop_tint, badge_txt, gel_color, src_color)
			var well_str: float = clampf(0.56 + float(result_level) * 0.08, 0.56, 1.0) if is_upgrade else (0.24 if result_level >= 1 else 0.16)
			if auto_merge:
				well_str = minf(well_str, 0.24)
			_trigger_well_impulse(well_str, pop_tint, Vector2(0.0, 1.0))
			_spawn_board_ripple(Vector2(float(fusion.result.column), float(fusion.result.row)),
				clampf(0.68 + float(result_level) * 0.08, 0.68, 1.08) if is_upgrade else (0.56 if result_level >= 1 else 0.42),
				int(fusion.result.id))
	var handover: float = smoothstep(0.68, 0.88, p)
	# Playful Nintendo happy-hop arc for completed word upgrades right out of hit-stop!
	var hop_lift: float = 0.0
	var merge_shear := Vector2.ZERO
	if not reduced_motion and p >= hit_stop_end_p and p < 0.96:
		var spring_t: float = clampf((p - hit_stop_end_p) / maxf(0.01, 1.0 - hit_stop_end_p), 0.0, 1.0)
		if is_upgrade and spring_t < 0.58:
			var hop_p: float = spring_t / 0.58
			var hop_px: float = clampf(5.5 + float(mini(result_level, 7)) * 1.1, 5.5, 13.0) / maxf(0.1, Style.ui_scale(self))
			hop_lift = sin(hop_p * PI) * hop_px
		merge_shear = Vector2(
			(-1.0 if push_dir.x >= 0.0 else 1.0) * exp(-spring_t * 4.5) * sin(spring_t * TAU * 2.0) * (0.055 if is_upgrade else 0.042),
			exp(-spring_t * 5.0) * cos(spring_t * TAU * 2.15) * (0.09 if is_upgrade else 0.06)
		)
	var hop_vec := Vector2(0.0, -hop_lift)
	var swirl_val: float = 0.0 if reduced_motion else smoothstep(0.06, 0.24, p) * (1.0 - smoothstep(0.45, 0.72, p))
	if reduced_motion:
		art.hide()
		art.set_impact_flash(0.0)
		art.set_swirl_and_tier(0.0, float(result_level))
	else:
		art.set_impact_flash(flash_val, flash_tint)
		art.pose(a + hop_vec, b + hop_vec, visual_dest + hop_vec, extent_a * stretch, extent_b * stretch, _pitch, minf(0.62, p * 0.92), charge_val, bead_release, 1.0 - handover)
		art.set_swirl_and_tier(swirl_val, float(result_level), Palette.hue(int(visual.palette_a)), to_hue)
	merged.size = target_size
	# Preserve exact convergence to _tile_rect(fusion.result) at the handover end of the fusion.
	var merge_offset: Vector2 = Vector2.ZERO if (reduced_motion or p >= 0.96) else (_board_recoil_offset + hop_vec)
	merged.position = destination - target_size * 0.5 + merge_offset
	merged.pivot_offset = target_size * 0.5
	merged.rotation = 0.0 if (reduced_motion or p >= 0.96) else merge_rot
	merged._surface.visible = reduced_motion or handover > 0.0
	merged._surface.modulate.a = 1.0 if reduced_motion else handover
	merged.modulate.a = 1.0 if reduced_motion else smoothstep(0.18, 0.44, p)
	merged.set_impact_flash(flash_val, reduced_motion, flash_tint)
	merged.set_wobble_shear(merge_shear, merge_shear.x * 7.0, reduced_motion or p >= 0.96)
	if is_upgrade and not reduced_motion and p >= hit_stop_end_p and p < 0.95:
		var bp: float = clampf((p - hit_stop_end_p) / 0.34, 0.0, 1.0)
		var b_pop: float = lerpf(0.35, 1.52, clampf(bp / 0.22, 0.0, 1.0)) if bp < 0.22 else (1.0 + exp(-(bp - 0.22) * 5.2) * cos((bp - 0.22) * TAU * 1.6) * 0.52)
		merged.set_badge_pop(b_pop, false)
	else:
		merged.set_badge_pop(1.0, reduced_motion)
	merged.deform(0.0, 0.0, Vector2.ONE if reduced_motion else stretch)
	if str(_fusion_drag.get("event_id", "")) == str(fusion.attempt_id):
		art.position += Vector2(_fusion_drag.offset)
		merged.position += Vector2(_fusion_drag.offset)
		var state: Dictionary = _contact_state()
		merged.set_contact(str(state.kind), state.direction, float(state.strength), reduced_motion)
	merged.show()

func _merge_started(fusion: Dictionary) -> void:
	if str(fusion.get("operation", "")) == "merge" and _can_play():
		var merge_level: int = int(fusion.get("merge_level", fusion.get("result", {}).get("merge_level", 0)))
		var is_upgrade: bool = str(fusion.get("merge_kind", "")) == "upgrade"
		if is_upgrade and merge_level >= 2:
			# Keep immediate lightweight cue for compatibility while deferring the
			# heavy percussive punch & musical chord to MERGE_IMPACT_P (0ms A/V sync!).
			audio_requested.emit("merge-upgrade:%d:%d" % [merge_level, game.combo_count])
		elif not bool(fusion.get("automatic", false)) and game.combo_count >= 2:
			audio_requested.emit("merge-chain:%d" % game.combo_count)
	if str(fusion.get("operation", "")) == "merge" and _can_play() \
		and not bool(fusion.get("automatic", false)) and not game.collection_batch_active() \
		and game.is_valid_word(fusion.get("result", {})):
		# The accepted drop already reserves a valid word. Speak with the union
		# instead of adding the full animation to the pronunciation response time.
		word_merged.emit(fusion.word)

func _fusion_completed(fusion: Dictionary, _awarded: int) -> void:
	if str(_fusion_drag.get("event_id", "")) == str(fusion.attempt_id):
		var moved: bool = bool(_fusion_drag.moved)
		var from: Vector2 = _tile_rect(fusion.result).position + Vector2(_fusion_drag.offset)
		_fusion_drag.clear()
		if _can_play() and _pointer != NO_POINTER:
			_end_view_update()
			_source = int(fusion.result.id)
			_dragging = moved
			_drag_offset = _drag_point - from
			if moved:
				game.begin_drag(_source)
			_sync_tiles()
			if _tiles.has(_source):
				_tiles[_source].position = from
			_snapbacks.erase(_source)
			_reflow.erase(_source)
			_refresh_marks()
			return
	if game.full_elapsed < 0.0:
		_cue("danger_end")
	if str(fusion.get("operation", "")) == "merge" and not reduced_motion:
		var visual: Dictionary = _fusion_visuals.get(str(fusion.attempt_id), {})
		if not visual.is_empty():
			var dest_rect: Rect2 = _tile_rect(fusion.result)
			var from_pos: Vector2 = visual.merged.position
			if from_pos.distance_squared_to(dest_rect.position) > 0.25:
				_snapbacks[int(fusion.result.id)] = {"from": from_pos, "elapsed": 0.0}
			var is_upg: bool = str(fusion.get("merge_kind", "")) == "upgrade"
			var res_lv: int = int(fusion.get("merge_level", fusion.result.get("merge_level", 0)))
			_tile_aftershocks[int(fusion.result.id)] = {
				"elapsed": 0.0,
				"amp": 0.14 if is_upg else (0.105 if res_lv >= 1 else 0.08),
				"sign": 1.0 if int(fusion.result.id) % 2 == 0 else -1.0,
				"upgrade": is_upg
			}
			if is_upg:
				_tile_flashes[int(fusion.result.id)] = 0.14
	_refresh_hud()

func _landing_contact_at(cell: Dictionary) -> float:
	if game.is_fusing(int(cell.id)):
		return INF
	if bool(cell.get("arrival", false)):
		return WordModel.arrival_contact_at(cell)
	return WordModel.SETTLE_SECONDS * (WordModel.FALL_CONTACT_RATIO if bool(cell.get("falling", false)) else 1.0)

func _refresh_hud() -> void:
	_hud_key = _frame_hud_content_key()
	super._refresh_hud()
	if _combo_hud != null:
		# Learning callbacks can refresh the HUD before combo_changed. Consume
		# increments only through that ordered signal so each keeps its flourish.
		if game.phase != "playing" or game.combo_count == 0:
			_combo_hud.set_state({})
		else:
			var combo: Dictionary = game.combo_snapshot()
			_combo_hud.set_timer(float(combo.remaining), float(combo.seconds))
	_loot_detail.visible = _loot_detail.visible and _compact_hud and not has_header_chest()
	var has_error: bool = not game.error.is_empty()
	_notice.hide()
	if has_error:
		_notice.text = game.error
		_notice.show()
	if _error_notice_reserved != has_error:
		_error_notice_reserved = has_error
		_layout.call_deferred()
	_refresh_collect_button()
	_refresh_skill_button()


func _frame_hud_content_key() -> Array:
	return [_generation, _view_board_revision, _pose_revision, _configured, game.phase,
		game.fragment_count, game.chest_tier, _displayed_chest_tier, _loot_flights.size(),
		_compact_hud, has_header_chest(), _chest_tap.is_active(), ceili(game.full_elapsed), game.error,
		game._collection_batch_active, game._collection_batch_cursor,
		game._collection_batch_event_id, game._collection_batch_ids.size(),
		game.pip_level, game.campaign_auto_collect_unlocked, _can_play(), _pointer, game.powerup_active(), _finish_is_pulling()]


func _refresh_frame_hud() -> void:
	# Static labels, reward accessibility and collectability only change at model
	# boundaries. Their clocks and the seven supply slots retain frame cadence.
	if _hud_key != _frame_hud_content_key():
		_refresh_hud()
		return
	_refresh_danger()
	_sync_preview()
	if _combo_hud != null and game.phase == "playing" and game.combo_count > 0:
		var combo: Dictionary = game.combo_snapshot()
		_combo_hud.set_timer(float(combo.remaining), float(combo.seconds))


func _redraw_board_frame() -> void:
	var flying: bool = not _loot_flights.is_empty()
	if flying or _board_had_loot_flights:
		queue_redraw()
	_board_had_loot_flights = flying

func _can_play() -> bool:
	return super._can_play() and game._combo_pending.is_empty()


func _publish() -> void:
	if _processing_generation == _generation:
		_publish_pending = true
		return
	if _publish_lean():
		return
	_publish_elapsed = 0.0
	var state: Dictionary = snapshot()
	var encoded: Dictionary = _publication_cache.encode_base(state)
	var serialized: String = encoded.serialized
	if serialized == _last_published:
		return
	_last_published = serialized
	var host_serialized: String = serialized
	if publication_overrides.is_valid():
		var overrides: Dictionary = publication_overrides.call(state)
		host_serialized = _publication_cache.encode_host(state, encoded, overrides)
	serialized_changed.emit(host_serialized)
	changed.emit(state)

func _combo_changed(state: Dictionary) -> void:
	if _combo_hud == null:
		return
	var increased: bool = int(state.count) > int(_combo_hud.snapshot().count)
	var new_event: bool = not str(state.get("event_id", "")).is_empty() \
		and str(state.event_id) != str(_combo_hud.snapshot().event_id)
	_combo_hud.set_state(state, _can_play())
	if increased and _can_play():
		audio_requested.emit("jelly-combo-%d" % int(state.count))
	if new_event and int(state.get("bonus", 0)) > 0:
		combo_coins_earned.emit(str(state.event_id), _combo_hud.coin_origin())
	_publish()

func set_stage_progress(state: Dictionary, celebrate: bool = false) -> void:
	if _stage_banner._state == state and not celebrate:
		return
	var previous_content: Dictionary = _stage_banner._state.duplicate()
	var next_content: Dictionary = state.duplicate()
	for key: String in ["seconds_remaining", "time_elapsed"]:
		previous_content.erase(key)
		next_content.erase(key)
	var content_changed: bool = previous_content != next_content
	var was_visible: bool = _stage_banner.visible
	var previous_rows: int = _practice_panel._rows.size()
	_stage_banner.reduced_motion = reduced_motion
	_stage_banner.set_stage(state, celebrate)
	_practice_panel.set_stage(state)
	if content_changed or celebrate:
		_refresh_goal_buttons()
	if celebrate:
		_apply_pause_reasons()
		_layout()
	elif was_visible != _stage_banner.visible or previous_rows != _practice_panel._rows.size():
		_layout()
	if content_changed or celebrate or _paused or game.phase != "playing":
		_sync_boss()
		_publish()

func _finish_hint_allowed() -> bool:
	return super._finish_hint_allowed() and not game.collection_batch_active() and not game.powerup_active() and _keyboard_source < 0

func _finish_pull_changed() -> void:
	if _finish_is_pulling():
		_keyboard_source = -1
		game.set_held_tile()
		_refresh_marks()
	super._finish_pull_changed()

func _can_tap_chest() -> bool:
	return not game.collection_batch_active() and not game.powerup_active() and super._can_tap_chest()

func can_finish_round() -> bool:
	# A size-only pause stops the board while retaining the header's exit action.
	return _can_play() or _paused_finish_allowed() or ((_layout_too_small or _stage_banner.ready_pending()) \
		and not _requested_pause and _read_cell.is_empty()
		and _configured and game.phase == "playing" and is_visible_in_tree()
		and (not interaction_allowed.is_valid() or bool(interaction_allowed.call())))

func _request_finish() -> void:
	if can_finish_round() and _pointer == NO_POINTER and not _finish_is_pulling():
		finish_requested.emit()

func _request_pause() -> void:
	if can_finish_round() and _pointer == NO_POINTER and not _finish_is_pulling():
		pause_requested.emit()

func _finish_round() -> void:
	if not can_finish_round() or _pointer != NO_POINTER or _finish_is_pulling():
		return
	cancel_input()
	if _stage_banner.entry_active():
		_stage_banner.dismiss()
		_apply_pause_reasons()
	game.finish_round()

func _sync_chest_tap() -> void:
	super._sync_chest_tap()
	if has_header_chest() and can_finish_round():
		_header_chest_host.show()

func _recovery_reading_bounds() -> Array[Rect2]:
	if not _configured or game.stage_run == null or game.full_elapsed < 0.0 \
		or game.phase != "playing" or game.stage_ending():
		return []
	var bounds: Array[Rect2] = [_board, _preview_rect, _recovery_hint.get_rect()]
	if _stage_banner.visible:
		bounds.append(_stage_banner._badge)
	return bounds


func _refresh_controls() -> void:
	var balance: int = int(coin_balance.call()) if coin_balance.is_valid() else -1
	var key: Array = [_view_board_revision, _boss_status_revision, _pose_revision,
		_configured, game.phase, _paused, _requested_pause, _can_play(), can_finish_round(), _pointer, _preview_first_id,
		_keyboard_source, _layout_too_small, _finish_is_pulling(), finish_button.paused_state,
		game.collection_batch_active(), game.powerup_active(), game.stage_ending(),
		game.full_elapsed >= 0.0, game.fill_mode, game.fill_mode_locked(), game.pip_level, game.campaign_auto_collect_unlocked,
		game._held_tile_id, game._dragged_tile_id, game._growth_pending, game._gravity_pending,
		hash(game._drag_gravity_delays), game.fall_speed_scale, game.boss.broken_remaining > WordModel.EPSILON,
		balance, game.auto_merge_level, hash(game._powerup_uses), _stage_banner.visible, _stage_banner.ready_pending()]
	if key == _controls_key:
		return
	_controls_key = key
	_presentation_work.control_passes += 1
	var show_recovery: bool = _configured and game.full_board_danger_enabled() and game.stage_run != null and game.full_elapsed >= 0.0 \
		and game.phase == "playing" and not game.stage_ending()
	if _word_reveal != null:
		_word_reveal.set_reading_exclusions(_recovery_reading_bounds())
	_recovery_hint.visible = show_recovery
	if show_recovery:
		_recovery_hint.text = "Free 1 space"
		_recovery_hint.set("accessibility_name", "Clear one space to stop the full-board countdown.")
	_merged_level_badge.visible = _configured and game.stage_run != null and not show_recovery
	_merged_level_badge.set_level(game.merged_level_limit)
	var board_locked: bool = game.collection_batch_active() or game.powerup_active() or game.stage_ending()
	var size_paused_finish: bool = _layout_too_small and can_finish_round()
	if size_paused_finish or board_locked:
		# Do not enable every body in the base pass just to disable it again:
		# those native button/hover transitions are expensive on crowded boards.
		# Do not briefly hide hosted Finish through the base gameplay guard:
		# hiding it cancels the very header pull that remains available here.
		_sync_chest_tap()
		_refresh_danger()
		for tile: Tile in _tiles.values():
			tile.disabled = true
		finish_button.visible = _configured and game.phase == "playing" if finish_button.get_parent() == self \
			else _can_play() or finish_button.paused_state or size_paused_finish
		finish_button.disabled = (not _can_play() and not finish_button.paused_state and not size_paused_finish) or _pointer != NO_POINTER
		drop_button.visible = _configured and game.phase == "playing"
		drop_button.disabled = true
		_set_preview_pressed(false)
	else:
		super._refresh_controls()
	if can_finish_round():
		finish_button.show()
		finish_button.disabled = _pointer != NO_POINTER
	_refresh_preview_read_controls()
	if collect_button == null:
		return
	_refresh_collect_button()
	# Unknown legal-path availability keeps the static-price tools actionable.
	# Exact planning belongs to hover previews and the purchase-time check.
	var merge_available: bool = game._powerup_inputs_ready()
	_refresh_powerup_buttons(merge_available)
	_refresh_goal_buttons(merge_available)
	_fill_button.visible = false
	_fill_button.disabled = true
	_fill_button.set_state(game.fill_mode, true, reduced_motion)
	_fill_button.pause_feedback(true)
	_refresh_skill_button()

func _refresh_powerup_buttons(available: bool) -> void:
	var balance: int = int(coin_balance.call()) if coin_balance.is_valid() else -1
	for kind: String in powerup_buttons:
		var button: PowerupButton = powerup_buttons[kind]
		var price: int = game.powerup_price(kind)
		button.set_price(price)
		if kind == "auto_merge":
			button.set_auto_merge_level(game.auto_merge_level)
		button.visible = _configured and game.phase == "playing"
		button.set_availability(_can_play() and not _finish_is_pulling() and _pointer == NO_POINTER and _keyboard_source < 0 and available,
			balance >= price, game.powerup_active() and not available, balance >= 0)

func _refresh_goal_buttons(available: Variant = null) -> void:
	if _practice_panel == null:
		return
	var balance: int = int(coin_balance.call()) if coin_balance.is_valid() else -1
	_practice_panel.set_purchase_state(game.powerup_price("family_merge"), balance,
		_can_play() and not _finish_is_pulling() and _pointer == NO_POINTER and _keyboard_source < 0,
		game.powerup_active() or game.collection_batch_active() or game.stage_ending(), _paused,
		game._powerup_inputs_ready() if available == null else bool(available), _goal_merge_hover_quotes())

func _refresh_collect_button() -> void:
	if collect_button == null:
		return
	var batch: Dictionary = game.collection_batch_snapshot()
	var count: int = game.collectable_ids().size() if _configured else 0
	collect_button.visible = _configured and game.phase == "playing"
	_action_divider.visible = collect_button.visible
	_action_panel.visible = collect_button.visible
	collect_button.disabled = not game.auto_collect_unlocked() or not _can_play() or _finish_is_pulling() or _pointer != NO_POINTER or bool(batch.active) or game.powerup_active() or count == 0
	collect_button.set_pip_level(game.pip_level, game.campaign_auto_collect_unlocked)
	collect_button.set_reduced_motion(reduced_motion)
	collect_button.set_state(count, _configured and bool(batch.active), int(batch.remaining) if _configured else 0, int(batch.total) if _configured else 0)

func _reward_pickup_ready() -> bool:
	# Let the collection rhythm reach its final word before a queued chest
	# takes the screen's focal position. Fragment credit remains immediate.
	return not game.collection_batch_active() and super._reward_pickup_ready()

func danger_feedback() -> Dictionary:
	var full_allowed: bool = game.full_board_danger_enabled()
	var elapsed: float = float(game.full_elapsed) if full_allowed else -1.0
	var source: String = "full" if elapsed >= 0.0 else ""
	var duration: float = game.full_warning_seconds()
	var remaining: float = duration - elapsed if elapsed >= 0.0 else INF
	if _configured and game.stage_run != null \
		and game.stage_run.outcome.is_empty() and game.stage_run.remaining <= STAGE_WARNING_SECONDS:
		var deadline_elapsed: float = STAGE_WARNING_SECONDS - game.stage_run.remaining
		if game.stage_run.remaining < remaining:
			elapsed = deadline_elapsed
			source = "stage"
			duration = STAGE_WARNING_SECONDS
			remaining = game.stage_run.remaining
	var active: bool = _can_play() and not game.powerup_active() and not game.stage_ending() and elapsed >= 0.0
	return {"active": active, "source": source, "elapsed": elapsed, "duration": duration,
		"remaining": remaining if not source.is_empty() else -1.0,
		"strength": DangerFrame.primary_pulse(elapsed, reduced_motion) if active else 0.0}


func _refresh_danger() -> void:
	if _danger_frame != null:
		var warning: Dictionary = danger_feedback()
		_danger_frame.set_warning(bool(warning.active), float(warning.elapsed), float(warning.duration), reduced_motion)

func _layout() -> void:
	if _loot_icon == null or size.x <= 0.0 or size.y <= 0.0:
		return
	_pose_revision += 1
	_controls_key.clear()
	_hud_key.clear()
	var s: float = Style.ui_scale(self)
	var authored: bool = game.uses_authored_morphology()
	var edge: float = (4.0 if authored else 6.0) / s
	var bottom_padding: float = 12.0 / s
	var padding: float = 4.0 / s
	var feed_gap: float = 4.0 / s
	var hud_width: float = clampf((size.x - edge * 2.0) * 0.25, 88.0 / s, 144.0 / s)
	if game.boss.active():
		hud_width = maxf(hud_width, minf(144.0 / s, (size.x - edge * 2.0) * 0.36))
	var hud_gap: float = (8.0 if authored else 12.0) / s
	var local_finish: bool = finish_button.get_parent() == self
	var local_chest: bool = not has_header_chest()
	var top_hud_height: float = (44.0 if authored else 52.0) / s if local_finish or local_chest else 0.0
	var boss_layout: bool = game.boss.active()
	var notice_y: float = top_hud_height
	var stage_y: float = top_hud_height
	var stage_in_rail: bool = size.x > size.y * 1.4 and size.y * s <= 400.0
	var timed_stage: bool = _stage_banner != null and _stage_banner._state.get("kind") in ["main", "challenge"]
	if _stage_banner != null and _stage_banner.visible and not stage_in_rail:
		top_hud_height += (50.0 if timed_stage else 34.0) / s
		notice_y = top_hud_height
	if not game.error.is_empty():
		top_hud_height += 42.0 / s
	var content_top: float = top_hud_height + (2.0 if authored else 12.0) / s
	var available := Vector2(size.x - edge * 2.0, size.y - bottom_padding - content_top)
	var goal_width: float = 0.0
	if _practice_panel.visible:
		var minimum_goal: float = clampf(available.x - hud_gap - 32.0 * WordModel.COLUMNS / s, 88.0 / s, 112.0 / s)
		goal_width = clampf(available.x * 0.20, minimum_goal, 232.0 / s)
	var goal_extent: float = goal_width + hud_gap if goal_width > 0.0 else 0.0
	var play_available := available - Vector2(goal_extent, 0.0)
	var side_budget: float = (play_available.x - hud_gap - 32.0 * WordModel.COLUMNS / s) * s
	var footer_boss: bool = boss_layout and side_budget < 88.0 and not is_equal_approx(side_budget, 88.0)
	var footer_boss_width: float = minf(128.0 / s, maxf(88.0 / s, available.x * 0.36)) if footer_boss else 0.0
	var action_height: float = (44.0 if boss_layout else 56.0) / s
	var tool_kinds: Array[String] = ["auto_merge"]
	var tool_count: int = tool_kinds.size()
	var tool_gap: float = 8.0 / s
	var side_columns: int = 2 if tool_count == 2 and size.x * s >= 680.0 else 1
	if size.x * s >= 680.0:
		hud_width = maxf(hud_width, 184.0 / s)
	var side_rows: int = ceili(float(tool_count) / side_columns)
	var footer_width: float = minf(size.x - edge * 2.0, 388.0 / s)
	if footer_boss:
		footer_width = maxf(88.0 / s, available.x - footer_boss_width - hud_gap)
	var footer_columns: int = clampi(floori((footer_width + tool_gap) / (88.0 / s + tool_gap)), 1, tool_count)
	if tool_count == 3 and footer_columns == 2:
		footer_columns = 1
	var footer_rows: int = ceili(float(tool_count) / footer_columns)
	var collect_height: float = action_height
	var divider_gap: float = 14.0 / s
	var side_fill_space: float = 0.0
	var footer_fill_space: float = 0.0
	var rail_heading_height: float = 54.0 / s if stage_in_rail and _stage_banner != null and _stage_banner.visible else 0.0
	if stage_in_rail and _configured and game.stage_run != null:
		rail_heading_height = 88.0 / s
	var side_available_height: float = available.y - rail_heading_height
	var fitting_rows: int = maxi(1, floori((side_available_height - side_fill_space - 44.0 / s - divider_gap + tool_gap)
		/ (44.0 / s + tool_gap)))
	var fitting_columns: int = maxi(side_columns, ceili(float(tool_count) / fitting_rows))
	if tool_count == 3 and fitting_columns == 2:
		fitting_columns = 3
	var fitting_width: float = (88.0 * fitting_columns + 8.0 * (fitting_columns - 1)) / s
	if fitting_width + 32.0 * WordModel.COLUMNS / s + hud_gap <= play_available.x:
		side_columns = fitting_columns
		side_rows = ceili(float(tool_count) / side_columns)
		hud_width = maxf(hud_width, fitting_width)
	if boss_layout:
		hud_width = minf(hud_width, maxf(88.0 / s,
			play_available.x - hud_gap - 32.0 * WordModel.COLUMNS / s))
	if side_available_height < action_height * (1 + side_rows) + (side_rows - 1) * tool_gap + side_fill_space + divider_gap:
		action_height = 44.0 / s
		collect_height = action_height
	var footer_height: float = action_height * (1 + footer_rows) + (footer_rows - 1) * tool_gap + footer_fill_space + divider_gap + edge
	if goal_width > 0.0:
		footer_height += 52.0 / s
	if footer_boss:
		# Supply retains its 44px hit area even when the cells fit at 32px.
		var readable_well: float = maxf((WordModel.ROWS + _preview_row_count()) * 32.0 + 9.0,
			WordModel.ROWS * 32.0 + 48.0) / s
		var readable_footer_space: float = available.y - readable_well
		footer_height = maxf(footer_height, minf(180.0 / s, readable_footer_space))
	var bottom_pitch: float = _fit_layout_pitch(play_available - Vector2(0.0, footer_height), s)
	var side_pitch: float = _fit_layout_pitch(play_available - Vector2(hud_width + hud_gap, 0.0), s)
	# Reserve the left goals before fitting the well and optional right action rail.
	var side_minimum_height: float = 44.0 / s * (1 + side_rows) + (side_rows - 1) * tool_gap + side_fill_space + divider_gap
	var side_hud: bool = not footer_boss and (boss_layout or (side_pitch > bottom_pitch + 0.5 / s and available.y >= 184.0 / s \
		and side_available_height >= side_minimum_height))
	var fill_space: float = side_fill_space if side_hud else footer_fill_space
	_compact_hud = side_hud
	footer_height = 0.0 if side_hud else footer_height
	if side_hud:
		collect_height = clampf(side_available_height - action_height * side_rows - (side_rows - 1) * tool_gap \
			- fill_space - divider_gap - tool_gap, 44.0 / s, action_height)
	_pitch = side_pitch if side_hud else bottom_pitch
	# Vector2 rounding must not turn an exact 32px Web cell into a size pause.
	var pitch_pixels: float = _pitch * s
	var too_small: bool = authored and pitch_pixels < 32.0 and not is_equal_approx(pitch_pixels, 32.0)
	if too_small != _layout_too_small:
		_layout_too_small = too_small
		_apply_pause_reasons()
	_gap = maxf(3.0 / s, _pitch * 0.09)
	var preview_size: float = _pitch - _gap
	var preview_height: float = maxf(44.0 / s, _pitch * _preview_row_count() - _gap + padding * 2.0)
	var feed_height: float = preview_height + feed_gap
	var group_top: float = maxf(content_top, size.y - bottom_padding - footer_height - _pitch * WordModel.ROWS - feed_height)
	var rail_extent: float = hud_width + hud_gap if side_hud else 0.0
	var next_board := Rect2(Vector2((size.x - goal_extent - _pitch * WordModel.COLUMNS - rail_extent) * 0.5 + goal_extent,
		group_top + feed_height), Vector2(WordModel.COLUMNS, WordModel.ROWS) * _pitch)
	if next_board != _board:
		# Reflow belongs to gameplay. A resize must place every hit target inside
		# the new well immediately, even while the game clock is paused.
		if _dragging:
			cancel_input()
		_rest_rects.clear()
		_reflow.clear()
		_snapbacks.clear()
	_board = next_board
	var well_bounds: Rect2 = _board.grow(-2.0 / s)
	_well_base_pos = well_bounds.position
	_well_art.position = _well_base_pos + _well_impulse_offset()
	_well_art.size = well_bounds.size
	if _well_frame != null:
		var frame_pad: float = 5.0 / s
		_well_frame.position = _well_art.position - Vector2.ONE * frame_pad
		_well_frame.size = well_bounds.size + Vector2.ONE * (frame_pad * 2.0)
		_well_frame.visible = _well_art.visible
	_well_art.material.set_shader_parameter("region_size", well_bounds.size * s)
	_well_art.material.set_shader_parameter("corner_radius", ceilf(16.0 / s) * s)
	_danger_frame.layout_frame(_board.grow(2.0), s, 18.0)
	_falling_layer.position = _board.position
	_falling_layer.size = _board.size
	var columns: int = side_columns if side_hud else footer_columns
	var rows: int = side_rows if side_hud else footer_rows
	var item_width: float = ((hud_width if side_hud else footer_width) - (columns - 1) * tool_gap) / columns
	var hud_x: float = _board.end.x + hud_gap if side_hud else (size.x - footer_width) * 0.5
	if footer_boss:
		hud_x = (size.x - footer_width - footer_boss_width - hud_gap) * 0.5
	if _stage_banner != null:
		_stage_banner.size = size
		var badge := Rect2(Vector2(_board.position.x, stage_y), Vector2(_board.size.x, (44.0 if timed_stage else 28.0) / s))
		if stage_in_rail and side_hud:
			badge = Rect2(Vector2(hud_x, content_top), Vector2(hud_width, 46.0 / s))
		_stage_banner.configure_layout(badge, _board, s)
		_stage_banner._label.visible = true
		var practice_area := Rect2(Vector2(_board.position.x - goal_extent, content_top),
			Vector2(maxf(1.0, goal_width), maxf(1.0, _board.end.y - content_top)))
		if boss_layout and side_hud and stage_in_rail:
			practice_area.size.y = maxf(64.0 / s, practice_area.size.y - 52.0 / s)
		_practice_panel.configure_layout(practice_area, s, false)
		_stage_banner.configure_time_bonus(badge, false)
	if not layout_header_chest():
		_loot_meter.position = Vector2(edge, 4.0 / s)
		_loot_meter.size = Vector2.ONE * 44.0 / s
		_loot_icon.size = _loot_meter.size * 0.67
		_loot_icon.position = _loot_meter.position + (_loot_meter.size - _loot_icon.size) * 0.5
		_chest_tap.position = _loot_meter.position
		_chest_tap.size = _loot_meter.size
	_loot_detail.position = chest_meter_rect().position + Vector2(50.0, 14.0) / s
	_loot_detail.size = Vector2(maxf(0.0, size.x - 152.0 / s), 16.0 / s)
	_loot_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_loot_detail.add_theme_font_size_override("font_size", ceili(11.0 / s))
	_preview_rect = Rect2(Vector2(_board.position.x, group_top), Vector2(_board.size.x, preview_height))
	drop_button.position = _preview_rect.position
	drop_button.size = _preview_rect.size
	_style_drop_button()
	for index in range(_preview_tiles.size()):
		_preview_tiles[index].size = Vector2.ONE * preview_size
		_preview_origins[index] = _preview_rect.position + Vector2((float(index) + 0.5) * _pitch - preview_size * 0.5, (preview_height - preview_size) * 0.5)
	_sync_preview()
	_style_finish_button()
	# The app hosts Finish in its header, away from dragging and collection.
	if local_finish:
		finish_button.size = Vector2(84.0, 44.0) / s
		finish_button.position = Vector2(size.x - edge - finish_button.size.x, 4.0 / s)
	for index in range(tool_count):
		var button: PowerupButton = powerup_buttons[tool_kinds[index]]
		button.set_ui_scale(s, action_height * s < 55.0)
		button.size = Vector2(item_width, action_height)
		var column: int = index % columns
		var row: int = index / columns
		var start_y: float = _board.end.y - rows * action_height - (rows - 1) * tool_gap if side_hud else \
			_board.end.y + edge + fill_space + collect_height + divider_gap
		button.position = Vector2(hud_x + column * (item_width + tool_gap), start_y + row * (action_height + tool_gap))
	var auto_merge: Rect2 = powerup_buttons.auto_merge.get_rect()
	collect_button.set_ui_scale(s)
	collect_button.size = Vector2(hud_width if side_hud else footer_width, collect_height)
	collect_button.position = Vector2(auto_merge.position.x, auto_merge.position.y - divider_gap - collect_button.size.y)
	_fill_button.set_ui_scale(s)
	_fill_button.position = collect_button.position
	_fill_button.size = Vector2.ZERO
	var action_area: Rect2 = collect_button.get_rect()
	for kind: String in tool_kinds:
		action_area = action_area.merge(powerup_buttons[kind].get_rect())
	_action_panel.position = action_area.position - Vector2.ONE * 6.0 / s
	_action_panel.size = action_area.size + Vector2.ONE * 12.0 / s
	_action_surface.bg_color = Color("#fffdf7", 0.72)
	_action_surface.border_color = Color("#cfdcd3", 0.85)
	var tray_bw: int = maxi(1, roundi(1.4 / s))
	_action_surface.set_border_width_all(tray_bw)
	_action_surface.border_width_bottom = maxi(tray_bw + 1, ceili(2.5 / s))
	_action_surface.set_corner_radius_all(maxi(2, roundi(19.0 / s)))
	_action_surface.corner_detail = 12
	_action_surface.shadow_color = Color("#243b35", 0.08)
	_action_surface.shadow_size = ceili(6.0 / s)
	_action_surface.shadow_offset = Vector2(0.0, 2.5 / s)
	# Use existing header/footer/rail space, preserving the board's cell size.
	var combo_bounds := Rect2(Vector2.ZERO, Vector2(196.0, 72.0) / s)
	if local_finish or local_chest:
		combo_bounds.size.y = 44.0 / s
		var left: float = chest_meter_rect().end.x + 8.0 / s if local_chest else edge
		var right: float = finish_button.position.x - 8.0 / s if local_finish else size.x - edge
		combo_bounds.size.x = minf(combo_bounds.size.x, maxf(0.0, right - left))
		combo_bounds.position = Vector2((left + right - combo_bounds.size.x) * 0.5, 2.0 / s)
	elif not side_hud:
		combo_bounds.size.y = minf(combo_bounds.size.y, collect_height)
		var left: float = collect_button.get_rect().end.x + 12.0 / s
		var right: float = hud_x + footer_width
		combo_bounds.size.x = minf(combo_bounds.size.x, maxf(0.0, right - left))
		combo_bounds.position = Vector2(right - combo_bounds.size.x,
			collect_button.position.y + (collect_height - combo_bounds.size.y) * 0.5)
	else:
		var rail_top: float = content_top + (54.0 / s if stage_in_rail and _stage_banner.visible else 0.0)
		var rail_space: float = collect_button.position.y - rail_top - 8.0 / s
		combo_bounds.size.y = minf(combo_bounds.size.y, maxf(44.0 / s, rail_space))
		if rail_space >= combo_bounds.size.y:
			combo_bounds.size.x = minf(combo_bounds.size.x, hud_width)
			combo_bounds.position = Vector2(hud_x, rail_top)
		else:
			combo_bounds.size.x = minf(combo_bounds.size.x, maxf(0.0, _board.position.x - edge * 2.0))
			# Short landscape leaves its upper gutter to collected-word cards.
			combo_bounds.position = Vector2(edge, maxf(content_top, _board.end.y - combo_bounds.size.y))
	if goal_width > 0.0 and not side_hud:
		combo_bounds = Rect2(Vector2(hud_x, auto_merge.end.y + 8.0 / s),
			Vector2(minf(196.0 / s, footer_width), 44.0 / s))
	if boss_layout and not footer_boss and not local_finish and not local_chest:
		if not stage_in_rail:
			combo_bounds = Rect2(Vector2(hud_x, stage_y), Vector2(hud_width, 44.0 / s))
		else:
			combo_bounds = Rect2(Vector2(_practice_panel.position.x, _board.end.y - 44.0 / s),
				Vector2(minf(196.0 / s, _practice_panel.size.x), 44.0 / s))
	var level_top: float = content_top + 54.0 / s if stage_in_rail else stage_y
	var level_bounds := Rect2(Vector2(hud_x, level_top), Vector2(hud_width, 28.0 / s))
	if not side_hud:
		level_bounds = Rect2(Vector2(collect_button.get_rect().end.x + 6.0 / s,
			collect_button.position.y + (collect_height - 28.0 / s) * 0.5), Vector2(100, 28) / s)
		if goal_width > 0.0:
			level_bounds = Rect2(Vector2(_board.position.x - goal_extent, stage_y + 8.0 / s),
				Vector2(minf(goal_width, 100.0 / s), 28.0 / s))
	var level_visible: bool = _merged_level_badge.visible or _recovery_hint.visible
	if level_visible and combo_bounds.intersects(level_bounds):
		if side_hud:
			combo_bounds.position.y = level_bounds.end.y + 6.0 / s
		else:
			combo_bounds.position.x = level_bounds.end.x + 6.0 / s
			combo_bounds.size.x = maxf(0.0, hud_x + footer_width - combo_bounds.position.x)
	_merged_level_badge.layout_badge(level_bounds, s)
	_recovery_hint.position = level_bounds.position
	_recovery_hint.size = level_bounds.size
	_recovery_hint.add_theme_font_size_override("font_size", maxi(1, roundi(12.0 / s)))
	_skill_button.set_ui_scale(s)
	var skill_height: float = 44.0 / s if not side_hud else 36.0 / s
	if side_hud:
		var skill_y: float = level_bounds.end.y + 4.0 / s
		if combo_bounds.position.x >= hud_x and combo_bounds.position.y < skill_y + skill_height:
			skill_y = combo_bounds.end.y + 4.0 / s
		_skill_button.position = Vector2(hud_x, skill_y)
		_skill_button.size = Vector2(hud_width, skill_height)
	else:
		if goal_width > 0.0:
			var avail_left: float = _board.position.x - goal_extent
			var skill_y: float = level_bounds.end.y + 4.0 / s if level_visible else stage_y
			if _skill_button.visible and _practice_panel.visible and skill_y + skill_height > _practice_panel.position.y:
				var shift: float = skill_y + skill_height + 4.0 / s - _practice_panel.position.y
				var next_area := Rect2(_practice_panel.position + Vector2(0.0, shift),
					Vector2(_practice_panel.size.x, maxf(44.0 / s, _practice_panel.size.y - shift)))
				_practice_panel.configure_layout(next_area, s, false)
			_skill_button.position = Vector2(avail_left, skill_y)
			_skill_button.size = Vector2(maxf(88.0 / s, goal_width), skill_height)
		else:
			var right_x: float = maxf(level_bounds.end.x + 6.0 / s, hud_x + footer_width - 116.0 / s)
			_skill_button.position = Vector2(right_x, level_bounds.position.y - (skill_height - level_bounds.size.y) * 0.5)
			_skill_button.size = Vector2(maxf(88.0 / s, hud_x + footer_width - right_x), skill_height)
	_boon_draft.size = size
	_combo_hud.configure(combo_bounds, s, reduced_motion)
	_boss_view.size = size
	var boss_top: float = content_top + (54.0 / s if stage_in_rail and _stage_banner.visible else 0.0)
	if level_visible and side_hud:
		boss_top = maxf(boss_top, level_bounds.end.y + 6.0 / s)
		if combo_bounds.position.x >= hud_x:
			boss_top = maxf(boss_top, combo_bounds.end.y + 6.0 / s)
	if _skill_button.visible and side_hud:
		boss_top = maxf(boss_top, _skill_button.position.y + _skill_button.size.y + 6.0 / s)
	var boss_width: float = minf(maxf(1.0, size.x - hud_x - edge), maxf(hud_width, minf(240.0 / s, _board.size.y * 0.45)))
	var boss_dock := Rect2(Vector2(hud_x, boss_top),
		Vector2(boss_width, maxf(1.0, collect_button.position.y - boss_top - 8.0 / s)))
	if footer_boss:
		boss_dock = Rect2(Vector2(hud_x + footer_width + hud_gap, _board.end.y + edge),
			Vector2(footer_boss_width, maxf(1.0, footer_height - edge)))
	_boss_view.layout_battle(boss_dock, _board, s, _preview_rect)
	_action_divider.color = Color("#d1c2a7", 0.72)
	_action_divider.size = Vector2((hud_width if side_hud else footer_width) - 12.0 / s, maxf(1.5 / s, 1.0 / s))
	_action_divider.position = Vector2(hud_x + 6.0 / s, collect_button.get_rect().end.y + (divider_gap - _action_divider.size.y) * 0.5)
	if _powerup_effects != null:
		_powerup_effects.size = size
	if _read_panel != null:
		_read_panel.size = size
	if _size_cover != null:
		_size_cover.size = size
		_size_cover.visible = _configured and _layout_too_small
		_size_message.position = Vector2.ONE * 16.0 / s
		_size_message.size = size - Vector2.ONE * 32.0 / s
		_size_message.add_theme_font_size_override("font_size", ceili(18.0 / s))
	_notice.position = Vector2(edge, notice_y)
	_notice.size = Vector2(size.x - edge * 2.0, 42.0 / s)
	_notice.add_theme_font_size_override("font_size", ceili(12.0 / s))
	_reward_presentation.size = size
	_reward_presentation.set_chest_anchor(chest_anchor_rect())
	if _collection_effects != null:
		_collection_effects.configure_layout(Rect2(Vector2.ZERO, size), s)
		_collection_effects.set_board_burst(_pitch)
		# A charging Jelly follows responsive board layout until its burst begins.
		# Once released, the particle tail retains its own position and clock.
		for fusion: Dictionary in game.fusions:
			if str(fusion.operation) == "collect":
				_collection_effects.reanchor_pending(str(fusion.attempt_id), _tile_rect(fusion.a).get_center())
	if _word_reveal != null:
		_word_reveal.set_reading_exclusions(_recovery_reading_bounds())
		# Short landscape screens need two compact rows for distinct collection beats.
		var reveal_fraction: float = 0.60 if size.x > size.y * 1.4 and size.y * s < 350.0 else 0.40
		var finish_rect: Rect2 = get_global_transform().affine_inverse() * finish_button.get_global_rect()
		# Falling embers get room below the reading cards without moving or resizing them.
		var firework_area := Rect2(Vector2.ONE * edge,
			Vector2(size.x - edge * 2.0, minf(680.0 / s, size.y * maxf(0.86, reveal_fraction)) - edge))
		var effect_exclusions: Array[Rect2] = [chest_meter_rect().grow(10.0 / s), collect_button.get_rect().grow(8.0 / s), finish_rect.grow(8.0 / s),
			_combo_hud.get_rect().grow(3.0 / s)]
		for button: PowerupButton in powerup_buttons.values():
			if button.visible:
				effect_exclusions.append(button.get_rect().grow(5.0 / s))
		if _practice_panel.visible:
			effect_exclusions.append(_practice_panel.get_rect().grow(6.0 / s))
		_word_reveal.configure_layout(Rect2(Vector2.ONE * edge,
			Vector2(size.x - edge * 2.0, minf(280.0 / s, size.y * reveal_fraction) - edge)), s,
			effect_exclusions, firework_area)
	# Layout can run inside an existing presentation pass, before another
	# classification observes the revision. Move hit targets in this same pass.
	for id: int in _tiles:
		_tile_pose_dirty[id] = true
	_sync_positions()
	_refresh_fusion()
	_refresh_hud()
	queue_redraw()
	_publish()


func _trigger_well_impulse(strength: float, tint: Color = Color("#ffde7a"), direction: Vector2 = Vector2(0.0, 1.0)) -> void:
	if reduced_motion or not is_finite(strength) or strength <= 0.0:
		return
	var next_str: float = clampf(strength, 0.0, 1.0)
	if next_str >= _well_impulse_strength * 0.7 or _well_impulse_elapsed >= WELL_IMPULSE_SECONDS:
		_well_impulse_strength = maxf(_well_impulse_strength * 0.85, next_str)
		_well_impulse_tint = tint
		_well_impulse_dir = direction.normalized() if direction.length_squared() > 0.01 else Vector2(0.0, 1.0)
		_well_impulse_elapsed = 0.0
	_apply_well_impulse()


func _palette_color_for_index(palette_index: int) -> Color:
	return Color.from_hsv(Palette.hue(maxi(0, palette_index)), 0.72, 0.96)


func _palette_color_for_id(tile_id: int) -> Color:
	var idx: int = int(_palette_indices.get(tile_id, _palette_cache.get(tile_id, 0)))
	return _palette_color_for_index(idx)


func _reset_well_impulse() -> void:
	_well_impulse_elapsed = WELL_IMPULSE_SECONDS
	_well_impulse_strength = 0.0
	_well_impulse_dir = Vector2(0.0, 1.0)
	_board_recoil_offset = Vector2.ZERO
	if _well_art != null:
		_well_art.position = _well_base_pos
		if _well_frame != null:
			var frame_pad: float = 5.0 / maxf(0.1, Style.ui_scale(self))
			_well_frame.position = _well_base_pos - Vector2.ONE * frame_pad
		if _well_art.material != null:
			_well_art.material.set_shader_parameter("rim_pulse", 0.0)
	_apply_board_recoil(Vector2.ZERO)


func _well_impulse_offset() -> Vector2:
	if reduced_motion or _well_impulse_strength <= 0.0 or _well_impulse_elapsed >= WELL_IMPULSE_SECONDS:
		return Vector2.ZERO
	# Comfort-first Nintendo tactile thud: light impacts pulse only the rim glow
	# (0px board shift); heavy upgrades, Lv4+ pops & Boss strikes perform one crisp,
	# strictly downward critically-damped micro-dip (<=2.6px) with zero oscillation
	# and zero sideways sway so reading the board never feels dizzying.
	var motion_strength: float = clampf((_well_impulse_strength - 0.32) / 0.68, 0.0, 1.0)
	if motion_strength <= 0.0:
		return Vector2.ZERO
	var p: float = clampf(_well_impulse_elapsed / WELL_IMPULSE_SECONDS, 0.0, 1.0)
	var dip: float = pow(1.0 - p, 2.1) * exp(-p * 2.6) * motion_strength
	var u: float = 1.0 / maxf(0.1, Style.ui_scale(self))
	return Vector2(0.0, dip * 2.6 * u)


func _apply_board_recoil(offset: Vector2) -> void:
	_board_recoil_offset = offset
	if _settled_body_layer != null:
		_settled_body_layer.set_board_recoil(offset)
	if _collection_effects != null:
		_collection_effects.set_board_recoil(offset)
	for id: int in _tiles:
		var tile: WordTile = _tiles[id]
		if id == _source and _dragging:
			tile.set_board_recoil(Vector2.ZERO, reduced_motion)
		else:
			tile.set_board_recoil(offset, reduced_motion)


func _spawn_board_ripple(grid_origin: Vector2, strength: float, excluded_id: int = -1) -> void:
	if reduced_motion or strength <= 0.0:
		return
	_board_ripples.append({
		"origin": grid_origin, "strength": clampf(strength, 0.15, 1.45),
		"elapsed": 0.0, "excluded": excluded_id
	})
	while _board_ripples.size() > 6:
		_board_ripples.pop_front()


func _trigger_column_cushion(column: int, landed_row: int, strength: float) -> void:
	if reduced_motion or strength <= 0.0:
		return
	for cell: Dictionary in game.cells:
		if int(cell.column) != column:
			continue
		var row_diff: int = int(cell.row) - landed_row
		if row_diff < 1 or row_diff > 2:
			continue
		var cid: int = int(cell.id)
		if not _tiles.has(cid) or cid == _source or game.is_fusing(cid):
			continue
		var falloff: float = 1.0 if row_diff == 1 else 0.52
		var amp: float = clampf(0.11 * strength * falloff, 0.04, 0.14)
		_tile_column_cushions[cid] = {
			"elapsed": 0.0,
			"delay": float(row_diff - 1) * 0.028,
			"amp": amp,
			"sign": 1.0 if (cid + column) % 2 == 0 else -1.0
		}


func _clear_impact_ripples() -> void:
	_board_ripples.clear()
	_tile_aftershocks.clear()
	_contact_pop_pulse.clear()
	_tile_pickup_pulses.clear()
	_tile_column_cushions.clear()
	_drag_jiggle_vel = Vector2.ZERO
	_drag_jiggle_has_pos = false
	for id: int in _ripple_tile_ids.keys():
		if _tiles.has(id):
			_tiles[id].set_board_ripple(Vector2.ZERO, Vector2.ONE, true, 0.0, Vector2.ZERO)
			_tiles[id].set_badge_pop(1.0, true)
	_ripple_tile_ids.clear()
	for id: int in _tile_flashes.keys():
		if _tiles.has(id):
			_tiles[id].set_impact_flash(0.0, true)
	_tile_flashes.clear()


func _advance_impact_ripples(delta: float) -> void:
	if reduced_motion:
		if not _board_ripples.is_empty() or not _ripple_tile_ids.is_empty() or not _tile_flashes.is_empty() or not _tile_aftershocks.is_empty() or not _contact_pop_pulse.is_empty() or not _tile_pickup_pulses.is_empty() or not _tile_column_cushions.is_empty():
			_clear_impact_ripples()
		return
	var step_dt: float = minf(delta, 0.05)
	for id: int in _tile_flashes.keys():
		var left: float = float(_tile_flashes[id]) - delta
		if left <= 0.0 or not _tiles.has(id):
			if _tiles.has(id):
				_tiles[id].set_impact_flash(0.0, false)
			_tile_flashes.erase(id)
		else:
			_tile_flashes[id] = left
			_tiles[id].set_impact_flash(clampf(left / 0.14, 0.0, 1.0) * 0.88, false)
	for id: int in _tile_aftershocks.keys():
		var info: Dictionary = _tile_aftershocks[id]
		info.elapsed = float(info.elapsed) + step_dt
		if float(info.elapsed) >= MERGE_AFTERSHOCK_SECONDS or not _tiles.has(id):
			if _tiles.has(id):
				_tiles[id].set_badge_pop(1.0, false)
			_tile_aftershocks.erase(id)
	for id: int in _contact_pop_pulse.keys():
		var age: float = float(_contact_pop_pulse[id]) + step_dt
		if age >= 0.16 or not _tiles.has(id):
			_contact_pop_pulse.erase(id)
		else:
			_contact_pop_pulse[id] = age
	for id: int in _tile_pickup_pulses.keys():
		var age: float = float(_tile_pickup_pulses[id]) + step_dt
		if age >= PICKUP_POP_SECONDS or not _tiles.has(id):
			_tile_pickup_pulses.erase(id)
		else:
			_tile_pickup_pulses[id] = age
	for id: int in _tile_column_cushions.keys():
		var cinfo: Dictionary = _tile_column_cushions[id]
		cinfo.elapsed = float(cinfo.elapsed) + step_dt
		if float(cinfo.elapsed) >= COLUMN_CUSHION_SECONDS + float(cinfo.delay) or not _tiles.has(id):
			_tile_column_cushions.erase(id)
	var has_active: bool = not _board_ripples.is_empty() or not _tile_aftershocks.is_empty() or not _contact_pop_pulse.is_empty() or not _tile_pickup_pulses.is_empty() or not _tile_column_cushions.is_empty()
	if not has_active:
		if not _ripple_tile_ids.is_empty():
			for id: int in _ripple_tile_ids.keys():
				if _tiles.has(id):
					_tiles[id].set_board_ripple(Vector2.ZERO, Vector2.ONE, false, 0.0, Vector2.ZERO)
					_tiles[id].set_badge_pop(1.0, false)
			_ripple_tile_ids.clear()
		return
	for idx in range(_board_ripples.size() - 1, -1, -1):
		_board_ripples[idx].elapsed = float(_board_ripples[idx].elapsed) + step_dt
		if float(_board_ripples[idx].elapsed) >= BOARD_RIPPLE_SECONDS + 0.14:
			_board_ripples.remove_at(idx)
	var next_active: Dictionary = {}
	var u: float = 1.0 / maxf(0.1, Style.ui_scale(self))
	for cell: Dictionary in game.cells:
		var id: int = int(cell.id)
		if not _tiles.has(id) or game.is_fusing(id) or (id == _source and _dragging) or bool(cell.get("lifted", false)):
			continue
		var pos := Vector2(float(cell.column), float(cell.row))
		var offset := Vector2.ZERO
		var squeeze: float = 0.0
		var tilt: float = 0.0
		var shear := Vector2.ZERO
		for ripple: Dictionary in _board_ripples:
			if id == int(ripple.excluded):
				continue
			var diff: Vector2 = pos - Vector2(ripple.origin)
			var dist: float = absf(diff.x) + absf(diff.y)
			var max_dist: float = 2.25 if float(ripple.strength) >= 0.8 else 1.65
			if dist < 0.5 or dist > max_dist:
				continue
			var local_t: float = float(ripple.elapsed) - (dist - 1.0) * 0.028
			if local_t <= 0.0 or local_t >= BOARD_RIPPLE_SECONDS:
				continue
			var p: float = local_t / BOARD_RIPPLE_SECONDS
			# Pudding wave: initial outward push followed by a gentle elastic crown whip-back.
			var pulse: float = sin(p * PI) * (1.0 - p) * exp(-p * 1.3) / dist * float(ripple.strength)
			var whip: float = sin(p * TAU * 1.25) * (1.0 - p) * exp(-p * 2.2) / dist * float(ripple.strength)
			var dir: Vector2 = diff.normalized()
			offset += dir * pulse * 3.6 * u + Vector2(0.0, -pulse * 1.7 * u)
			squeeze += pulse * 0.15
			shear.x += dir.x * whip * 0.048
			shear.y += pulse * 0.08
		if _tile_aftershocks.has(id):
			var info: Dictionary = _tile_aftershocks[id]
			var ap: float = clampf(float(info.elapsed) / MERGE_AFTERSHOCK_SECONDS, 0.0, 1.0)
			var aw: float = exp(-ap * 4.4) * cos(ap * TAU * 1.75) * float(info.amp)
			squeeze += aw
			tilt += float(info.sign) * aw * 0.44
			shear.x += float(info.sign) * exp(-ap * 4.2) * sin(ap * TAU * 1.75) * float(info.amp) * 0.34
			if bool(info.get("upgrade", false)):
				var bp: float = clampf(float(info.elapsed) / 0.24, 0.0, 1.0)
				var b_scale: float = 1.0 + exp(-bp * 5.2) * cos(bp * TAU * 1.5) * 0.42
				_tiles[id].set_badge_pop(b_scale, false)
		if _contact_pop_pulse.has(id):
			var cp: float = clampf(float(_contact_pop_pulse[id]) / 0.16, 0.0, 1.0)
			var cw: float = sin(cp * PI) * (1.0 - cp * 0.4) * 0.13
			squeeze += cw
			shear.y += cw * 0.45
		if _tile_pickup_pulses.has(id):
			# Nintendo suction-cup pick-up: brief 45ms squish-load, then bouncy stretch lift!
			var pp: float = clampf(float(_tile_pickup_pulses[id]) / PICKUP_POP_SECONDS, 0.0, 1.0)
			var pw: float = sin(pp * PI * 2.0) * (1.0 - pp) * exp(-pp * 1.6) * 0.13
			squeeze += pw
			shear.y += pw * 0.40
		if _tile_column_cushions.has(id):
			var cinfo: Dictionary = _tile_column_cushions[id]
			var ct: float = float(cinfo.elapsed) - float(cinfo.delay)
			if ct > 0.0 and ct < COLUMN_CUSHION_SECONDS:
				var cp: float = ct / COLUMN_CUSHION_SECONDS
				var cw: float = sin(cp * PI * 1.35) * (1.0 - cp) * exp(-cp * 1.5) * float(cinfo.amp)
				squeeze += cw
				shear.x += float(cinfo.sign) * sin(cp * TAU * 1.1) * (1.0 - cp) * float(cinfo.amp) * 0.28
				shear.y += cw * 0.55
		if offset.length_squared() > 0.01 or absf(squeeze) > 0.002 or absf(tilt) > 0.001 or shear.length_squared() > 0.00001:
			var sx: float = clampf(1.0 + squeeze, 0.78, 1.28)
			var sy: float = clampf(1.0 / sx, 0.78, 1.26)
			_tiles[id].set_board_ripple(offset, Vector2(sx, sy), false, clampf(tilt, -0.14, 0.14), shear)
			next_active[id] = true
	for id: int in _ripple_tile_ids.keys():
		if not next_active.has(id) and _tiles.has(id):
			_tiles[id].set_board_ripple(Vector2.ZERO, Vector2.ONE, false, 0.0, Vector2.ZERO)
			_tiles[id].set_badge_pop(1.0, false)
	_ripple_tile_ids = next_active


func _apply_well_impulse() -> void:
	if _well_art == null:
		return
	var offset: Vector2 = _well_impulse_offset()
	_well_art.position = _well_base_pos + offset
	if _well_frame != null:
		var frame_pad: float = 5.0 / maxf(0.1, Style.ui_scale(self))
		_well_frame.position = _well_art.position - Vector2.ONE * frame_pad
	if _well_art.material != null:
		var pulse: float = 0.0
		if not reduced_motion and _well_impulse_strength > 0.0 and _well_impulse_elapsed < WELL_IMPULSE_SECONDS:
			var p: float = clampf(_well_impulse_elapsed / WELL_IMPULSE_SECONDS, 0.0, 1.0)
			pulse = (1.0 - p) * (1.0 - p) * _well_impulse_strength
		_well_art.material.set_shader_parameter("rim_pulse", pulse)
		_well_art.material.set_shader_parameter("rim_color", _well_impulse_tint)
	_apply_board_recoil(offset)


func _advance_well_impulse(delta: float) -> void:
	if _well_impulse_strength <= 0.0:
		return
	if reduced_motion:
		_reset_well_impulse()
		return
	_well_impulse_elapsed = minf(WELL_IMPULSE_SECONDS, _well_impulse_elapsed + minf(delta, 0.05))
	if _well_impulse_elapsed >= WELL_IMPULSE_SECONDS:
		_reset_well_impulse()
		return
	_apply_well_impulse()


func apply_atmosphere(atmosphere: Dictionary) -> void:
	if _well_art != null and _well_art.material != null:
		var tint: Color = atmosphere.get("well_tint", Color(0.90, 0.94, 0.94, 1.0))
		var warmth: float = float(atmosphere.get("warmth", 0.16))
		_well_art.material.set_shader_parameter("chapter_tint", tint)
		_well_art.material.set_shader_parameter("warmth", warmth)
	if _boss_view != null and _boss_view._actor != null:
		_boss_view._actor.set_atmosphere(
			atmosphere.get("key_light", Color("#fff0d1")),
			atmosphere.get("ambient_light", Color("#e0edff")))


func _trigger_companion_skill() -> void:
	if not _can_play() or _pointer != NO_POINTER:
		return
	game.trigger_companion_skill()


func _refresh_skill_button() -> void:
	if _skill_button == null:
		return
	var snap: Dictionary = game.companion_skill_snapshot()
	var stance: Dictionary = RpgCatalog.stance_by_id(str(snap.get("stance", "scholar")))
	_skill_button.set_skill_state(snap, stance.accent, reduced_motion)
	var show_skill: bool = _configured and game.phase == "playing" and bool(snap.get("enabled", false)) \
		and not _recovery_hint.visible and game.skill_energy > 0.0
	var visibility_changed_flag: bool = _skill_button.visible != show_skill
	_skill_button.visible = show_skill
	_skill_button.disabled = not game.can_trigger_companion_skill() or not _can_play() or _pointer != NO_POINTER
	if visibility_changed_flag and size.x > 0.0 and size.y > 0.0:
		_layout.call_deferred()


func _preview_row_count() -> int:
	if _preview_layout_generation != game._generation:
		_preview_layout_generation = game._generation
		_preview_layout_rows = 1
		# Reserve the tallest source part the round can supply, without shrinking
		# single-row vocabularies or changing the board when the preview refills.
		for analysis_id: String in game._authored_words.values():
			for state: Dictionary in game._morphology.source_tiles(analysis_id):
				_preview_layout_rows = maxi(_preview_layout_rows, int(game._composition_footprint(state).height))
	return _preview_layout_rows

func _fit_layout_pitch(available: Vector2, s: float) -> float:
	# Fit the well together with a full-sized supply row, its 44px hit area,
	# and the gap below it. Cell size follows the space available on screen.
	var height_pitch: float = maxf((available.y - 12.0 / s) / (WordModel.ROWS + 0.91), (available.y - 9.0 / s) / (WordModel.ROWS + 1.0))
	if game.uses_authored_morphology():
		height_pitch = (available.y - 9.0 / s) / (WordModel.ROWS + _preview_row_count())
	height_pitch = minf(height_pitch, (available.y - 48.0 / s) / WordModel.ROWS)
	return maxf(8.0 / s, minf(available.x / WordModel.COLUMNS, height_pitch))


func presentation_work_snapshot() -> Dictionary:
	var result: Dictionary = _presentation_work.duplicate()
	result["dirty_ids"] = _tile_pose_dirty.keys()
	result["active_ids"] = _active_tile_ids.keys()
	result["animated_ids"] = _ambient_budget.animated_ids()
	result["board_revision"] = _view_board_revision
	result["cached_bodies"] = 0
	result["cached_merged_cores"] = 0
	result["settled_body_layer"] = _settled_body_layer.snapshot()
	for tile: WordTile in _tiles.values():
		if tile._idle_cache_requested and tile._surface.material != tile._gel:
			result.cached_bodies += 1
		if tile._merged_core_proxy.is_visible_in_tree():
			result.cached_merged_cores += 1
	var core_atlas: Node = get_viewport().get_node_or_null("JellyMergedCoreAtlas") if is_inside_tree() else null
	result["merged_core_atlas"] = core_atlas.snapshot() if core_atlas != null else {}
	return result

func snapshot() -> Dictionary:
	# A pause or collection may publish before the next presentation pass.
	# Refresh once so all preview slots describe the current model state.
	_preview_drop_available = _can_drop_preview()
	var state: Dictionary = super.snapshot()
	state["presentation_work"] = presentation_work_snapshot()
	state["stage"] = _stage_banner.snapshot() if _stage_banner != null else {}
	state["boss_view"] = _boss_view.snapshot() if _boss_view != null else {}
	state["practice"] = _practice_panel.snapshot() if _practice_panel != null else {"visible": false, "words": []}
	state["combo_hud"] = _combo_hud.snapshot() if _combo_hud != null else {"visible": false}
	state["companion_skill_button"] = _skill_button.snapshot() if _skill_button != null else {"visible": false}
	state["boon_draft"] = _boon_draft.snapshot() if _boon_draft != null else {"visible": false}
	state["goal_hover"] = {"word_id": _goal_hover_word, "elapsed": _goal_hover_elapsed}
	state["auto_merge_hover"] = _auto_merge_hover_preview()
	state.auto_merge_hover.merge({"active": state.auto_merge_hover.result_count > 0,
		"elapsed": _auto_merge_hover_elapsed}, true)
	state["auto_collect_hover"] = _auto_collect_hover_preview()
	state.auto_collect_hover["elapsed"] = _auto_collect_hover_elapsed
	state["fill_control"] = {"visible": false, "enabled": false,
		"on": game.fill_mode, "locked": true,
		"presentation": _fill_button.snapshot(),
		"rect": _rect(_fill_button.get_global_rect())}
	state["mode"] = "word_jelly"
	state["columns"] = WordModel.COLUMNS
	state["rows"] = WordModel.ROWS
	state["board_ratio"] = float(WordModel.COLUMNS) / WordModel.ROWS
	state["playfield_rect"] = _rect(get_global_rect())
	state["word_reveal"] = _word_reveal.snapshot() if _word_reveal != null else {"visible": false}
	state["collection_effects"] = _collection_effects.snapshot() if _collection_effects != null else {"visible": false}
	state["read_detail"] = _read_panel.snapshot() if _read_panel != null else {"visible": false}
	state["layout_paused"] = _layout_too_small
	state["merged_level_indicator"] = _merged_level_badge.snapshot()
	state["danger_recovery_hint"] = {"visible": _recovery_hint.is_visible_in_tree(),
		"text": _recovery_hint.text, "rect": _rect(_recovery_hint.get_global_rect()),
		"accessibility_name": _recovery_hint.get("accessibility_name")}
	state["cell_pitch_pixels"] = _pitch * Style.ui_scale(self)
	state["collect_button"] = collect_button.snapshot() if collect_button != null else {}
	state["action_divider"] = {"rect": _rect(_action_divider.get_global_rect()), "visible": _action_divider.is_visible_in_tree()}
	state["powerup"] = game.powerup_snapshot()
	state["hit_stop"]["visible"] = is_visible_in_tree() and _can_play() and not reduced_motion \
		and bool(state.hit_stop.active) and _powerup_effects.is_visible_in_tree()
	state["powerup_buttons"] = {}
	for kind: String in powerup_buttons:
		var button: PowerupButton = powerup_buttons[kind]
		state.powerup_buttons[kind] = button.snapshot()
		state.powerup_buttons[kind].merge({"rect": _rect(button.get_global_rect()), "enabled": not button.disabled,
			"visible": button.is_visible_in_tree()}, true)
	state["powerup_effect_count"] = _powerup_effects.stamps.size() if _powerup_effects != null else 0
	state["placement"] = {"visible": _placement_tile != null and _placement_tile.is_visible_in_tree(), "valid": false}
	if not _placement.is_empty():
		state.placement.merge(_placement, true)
		state.placement.rect = _rect(_global_rect(_placement.rect))
	if collect_button != null:
		state.collect_button.merge({"rect": _rect(collect_button.get_global_rect()), "enabled": not collect_button.disabled, "visible": collect_button.is_visible_in_tree()}, true)
	state.preview.enabled = state.preview.enabled and not game.collection_batch_active() and not game.powerup_active()
	state.drag.selected = _keyboard_source
	state.drag["needs_room"] = false
	for item: Dictionary in state.tiles:
		var tile: WordTile = _tiles[int(item.id)]
		item["presentation"] = tile.presentation_snapshot()
		item["completion_hint"] = tile.completion_hint
		item["match_dimmed"] = tile.match_dimmed
		item["completion_scale"] = tile.completion_scale
		item["picture_visible"] = tile._picture.is_visible_in_tree()
		item["label_text"] = tile._label.text
		item["label_visible"] = tile._label.is_visible_in_tree()
		item["accessibility_name"] = tile.get("accessibility_name")
		item["tooltip_text"] = tile.tooltip_text
		item["label_font_pixels"] = tile._label.get_theme_font_size("font_size") * Style.ui_scale(self)
		item["requires_read"] = tile.requires_read
		item["read_available"] = tile.requires_read
		item["read_button_visible"] = tile._read_button.is_visible_in_tree()
		item["label_line_count"] = tile._label.get_line_count()
		item["label_visible_line_count"] = tile._label.get_visible_line_count()
		item["label_line_height"] = tile._label.get_line_height()
		item["label_height"] = tile._label.size.y
		item["fragment_badges"] = tile.visible_fragment_badges()
		item["fragment_badge"] = tile.fragment_badge_snapshot()
		item["coins"] = WordModel.coins_for_tile(item)
		item["coin_drop_chance"] = WordModel.coin_drop_chance_for_tile(item)
		item["palette_index"] = tile.palette_index
		item["palette_hue"] = tile._gel.get_shader_parameter("palette_hue")
	for index in range(state.preview.slots.size()):
		state.preview.slots[index]["palette_index"] = _preview_tiles[index].palette_index
		state.preview.slots[index]["palette_hue"] = _preview_tiles[index]._gel.get_shader_parameter("palette_hue")
	return state
