extends Control

const Model = preload("res://scripts/game_model.gd")
const Data = preload("res://scripts/game_data.gd")
const WordSampler = preload("res://scripts/word_sampler.gd")
const WordArt = preload("res://scripts/word_art.gd")
const VocabularyLoader = preload("res://scripts/vocabulary_loader.gd")
const Style = preload("res://scripts/ui_style.gd")
const Audio = preload("res://scripts/game_audio.gd")
const MedalProgress = preload("res://scripts/medal_progress.gd")
const CoinWallet = preload("res://scripts/coin_wallet.gd")
const CoinCounter = preload("res://scripts/coin_counter.gd")
const CoinFlight = preload("res://scripts/coin_reward_flight.gd")
const Mascot = preload("res://scripts/duck_mascot.gd")
const Icons = preload("res://scripts/icon_button.gd")
const Economy = preload("res://scripts/coin_economy.gd")
const RewardConfetti = preload("res://scripts/reward_confetti.gd")
const RoundEnd = preload("res://scripts/round_end_presentation.gd")
const JellyMatch = preload("res://scripts/jelly_match.gd")
const WordJelly = preload("res://scripts/word_jelly.gd")
const WordJellyStages = preload("res://scripts/word_jelly_stages.gd")
const JellyCampaign = preload("res://scripts/word_jelly_campaign.gd")
const JellyFinishButton = preload("res://scripts/jelly_finish_button.gd")
const FinishConfirmation = preload("res://scripts/finish_confirmation.gd")
const SettlementDialog = preload("res://scripts/settlement_dialog.gd")
const JellyRewardProgress = preload("res://scripts/jelly_reward_progress.gd")
const JellyBackdrop = preload("res://scripts/jelly_backdrop.gd")
const PopRewardRoom = preload("res://scripts/pop_reward_room.gd")
const ReviewScroll = preload("res://scripts/review_scroll.gd")
const GrowthState = preload("res://scripts/growth_state.gd")
const GrowthBadge = preload("res://scripts/growth_badge.gd")
const AgeWordCatalog = preload("res://scripts/age_word_catalog.gd")
const LearningContext = preload("res://scripts/learning_context.gd")
const LearningContent = preload("res://scripts/learning_content_resolver.gd")
const GameLibrary = preload("res://scripts/game_library.gd")
const PresentationPreferences = preload("res://scripts/presentation_preferences.gd")
const UiClick = preload("res://scripts/ui_click.gd")
const ScreenVeil = preload("res://scripts/screen_veil.gd")
const MODES := {"word_jelly": "Jelly Words"}
const GAME_AREA_MAX_SIZE := Vector2(1064, 800)
const GAME_AREA_DESKTOP_WIDTH: float = 720.0

class InputActivityObserver extends Node:
	signal observed(event: InputEvent)

	func _input(event: InputEvent) -> void:
		observed.emit(event)


var model := Model.new()
var data := Data.new()
var vocabulary_loader = VocabularyLoader.new()
var _vocabulary_initialized: bool = false
var _vocabulary_booting: bool = true
var _vocabulary_catalog: Dictionary = {}
var _pending_vocabulary_round: Array = []
var _pending_vocabulary_age: int = 0
var _pending_vocabulary_stage: bool = false
var _vocabulary_prompt: Panel
var _vocabulary_label: Label
var _vocabulary_progress: ProgressBar
var _vocabulary_retry: Button
var _vocabulary_back: Button
var _vocabulary_previous_pause: bool = false
var medal_progress := MedalProgress.new()
var coin_wallet := CoinWallet.new()
var _coin_counter: CoinCounter
var _coin_flight: CoinFlight
var _coin_published: String = ""
var _reward_confetti: RewardConfetti
var _round_end: RoundEnd
var _confetti_reward_keys: Dictionary = {}
var duck: Mascot
var _header_duck_slot: Panel
var _header_duck_art_slot: Control
var _pip_age_description: String = ""
var _header: Control
var _header_spacer: Control
var _toolbar: HBoxContainer
var _main_column: VBoxContainer
var _collection_margins: MarginContainer
var _age_choices: VBoxContainer
var _age_row: HBoxContainer
var _age_scroll: ReviewScroll
var _age_navigation: HBoxContainer
var _age_previous: Icons
var _age_next: Icons
var _age_buttons: Dictionary = {}
var _age_notice: Label
var _age_catalog: AgeWordCatalog
var _collection_title: Label
var _collection_header: HBoxContainer
var _collection_column: VBoxContainer
var audio: Audio
var theme_buttons: Array[Button] = []
var _mode_id: String = "word_jelly"
var _has_entered_game: bool = false
var _collection_from_home: bool = false
var _mode_buttons: Array[Button] = []
var _mode_menu: Control
var _mode_panel: GameLibrary
var _mode_heading_button: Button
var _mode_heading: Label
var _presentation := PresentationPreferences.new()
var _library_published := ""
var _mode_menu_focus_modes: Dictionary = {}
var _mode_menu_pointer: int = -2
var _publish_left: float = 0.0
var _word_jelly: WordJelly
var _word_jelly_stages: WordJellyStages
var _campaign: JellyCampaign
var jelly_campaign_save_path: String = "user://jelly-campaign-v1.cfg"
var _jelly_stage_check_left: float = 0.0
var _finish_confirmation: FinishConfirmation
var _finish_confirmation_mode: String = ""
var _finish_confirmation_round: String = ""
var _finish_confirmation_generation: int = -1
var _finish_confirmation_home: bool = false
var _finish_confirmation_focus_modes: Dictionary = {}
var _jelly_pause_button: JellyFinishButton:
	get:
		return _word_jelly.finish_button if is_instance_valid(_word_jelly) else null
var _jelly_pause_shade: ColorRect
var _jelly_pause_round: String = ""
var _jelly_pause_focus_modes: Dictionary = {}
var _word_jelly_credits: Dictionary = {}
var _jelly_rewards: PopRewardRoom
var _jelly_rewards_shown: bool = false
var _settlement_dialog: SettlementDialog
var _jelly_rewards_parent: Control
var jelly_reward_save_path: String = "user://jelly-rewards-v1.cfg"
var _jelly_settling: bool = false
var _jelly_reward_saved: bool = false
var _jelly_reward_theme: String = ""
var _controller_holding_jelly_chest: bool = false
var _content_margins: MarginContainer
var _journey_save_failed: bool = false
var collection_button: Button
var collection_page: Panel
var collected_rewards: Dictionary = {}
var reduced_motion: bool = false
var _page_hidden: bool = false
var _resume_music_after_background: bool = false
var _background: ColorRect
var _jelly_backdrop: JellyBackdrop
var _message: Label
var _storage_retry_button: Button
var _progress_ready: bool = false
var _save_error: bool = false
var _collection_back: Icons
var _collection_focus_modes: Dictionary = {}
var _focus_before_collection: Control
var _duck_trick_index: int = 0
var _rebuilding: bool = false
var _controller_mode: bool = false
var _pointer_focus_active: bool = false
var _navigation_focus_active: bool = false
var _proactive_touches: Dictionary = {}
var _collection_multi_touch: bool = false
var _controller_stick: Vector2 = Vector2.ZERO
var _controller_dpad: Vector2 = Vector2.ZERO
var _controller_last_direction: Vector2 = Vector2.ZERO
var _controller_repeat_elapsed: float = 0.0
var _controller_holding_upgrade: bool = false
var _controller_accept_needs_release: bool = true
var _status_announcement: String = ""
var _preferred_theme: String = ""
var _active_palette: Dictionary = {}
var _styled_mode_id: String = ""
var _host: JavaScriptObject
var _loading_finished_callback: JavaScriptObject
var _loading_revealed: bool = false
var _hidden_callback: JavaScriptObject
var _visible_callback: JavaScriptObject
var _motion_callback: JavaScriptObject
var _input_cancel_callback: JavaScriptObject
var _pointer_release_callback: JavaScriptObject
var growth := GrowthState.new()
var _growth_button: GrowthBadge
var _growth_bar: ProgressBar
var _growth_summary: Label
var _growth_save_failed: bool = false
var _catalog_age: int = 3
var _growth_published: String = ""
var _growth_view_published: String = ""
var _round_id: String = ""
var _round_context: Dictionary = {}
var _home_context: Dictionary = {}
var _round_content: Dictionary = {}
var _learning_theme_key: String = ""
var _screen_veil: ScreenVeil
var _round_result: Dictionary = {}


func _ready() -> void:
	get_window().title = Data.GAME_NAME
	var initial_process_mode := process_mode
	if OS.has_feature("web"):
		process_mode = Node.PROCESS_MODE_DISABLED
		await get_tree().process_frame
		await get_tree().process_frame
	theme = Theme.new()
	theme.default_font_size = 24
	theme.default_font = Style.BODY_FONT
	_build_controls()
	_build_vocabulary_prompt()
	if OS.has_feature("web"):
		await get_tree().process_frame
	if not data.load_all():
		_show_error(data.error)
		return
	growth.configure(data.words)
	_growth_save_failed = not growth.load_state()
	coin_wallet.load_state()
	_coin_counter.available = coin_wallet.ready
	_coin_flight.sync(coin_wallet.balance)
	_load_collected_rewards()
	_build_collection()
	if OS.has_feature("web"):
		await get_tree().process_frame
	model.changed.connect(_refresh)
	resized.connect(_layout)
	resized.connect(func() -> void:
		_cancel_upgrade_charging()
		if _campaign != null and is_instance_valid(_campaign.upgrades):
			_campaign.upgrades.cancel_press())
	get_viewport().size_changed.connect(_layout)
	get_viewport().gui_focus_changed.connect(_on_upgrade_focus_changed)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_presentation.load_preferences(DisplayServer.accessibility_should_reduce_animation() == 1)
	_preferred_theme = _presentation.preferred_theme
	reduced_motion = _presentation.reduced_motion
	_jelly_backdrop.set_reduced_motion(reduced_motion)
	if _screen_veil != null:
		_screen_veil.set_reduced_motion(reduced_motion)
	WordArt.set_reduced_motion(reduced_motion)
	audio.set_muted(_presentation.muted)
	call_deferred("_sync_controller_accept_startup")
	_connect_browser()
	_jelly_rewards.save_path = jelly_reward_save_path
	_jelly_rewards.connect_storage(_host)
	_campaign = JellyCampaign.new()
	_campaign.configure(self, jelly_campaign_save_path, _host)
	process_mode = initial_process_mode
	_vocabulary_catalog = JSON.parse_string(FileAccess.get_file_as_string("res://data/vocabulary-packs.json"))
	add_child(vocabulary_loader)
	vocabulary_loader.configure(_host)
	vocabulary_loader.age_ready.connect(_on_vocabulary_ready)
	vocabulary_loader.age_failed.connect(_on_vocabulary_failed)
	vocabulary_loader.progress_changed.connect(_on_vocabulary_progress)
	_vocabulary_initialized = true
	# Native assets are already local. Web users reach the shared Home before
	# downloading a curriculum they may never select.
	if not vocabulary_loader._native:
		_finish_vocabulary_boot()
	elif new_round() or _pending_vocabulary_round.is_empty():
		_finish_vocabulary_boot()


func _finish_vocabulary_boot() -> void:
	if not _vocabulary_booting:
		return
	_vocabulary_booting = false
	if OS.has_feature("web") and _campaign != null:
		_has_entered_game = true
		_campaign.open_map()
	else:
		_show_mode_menu()
	if _host != null:
		get_tree().paused = true
		_loading_finished_callback = JavaScriptBridge.create_callback(_on_loading_finished)
		_host.ready(_loading_finished_callback)
	_prefetch_vocabulary()


func _build_vocabulary_prompt() -> void:
	_vocabulary_prompt = Panel.new()
	_vocabulary_prompt.name = "VocabularyLoading"
	_vocabulary_prompt.z_index = 200
	_vocabulary_prompt.process_mode = Node.PROCESS_MODE_ALWAYS
	_vocabulary_prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vocabulary_prompt.add_theme_stylebox_override("panel", Style.box(Color("#1a2f2a", 0.56), Color.TRANSPARENT, 0, 0))
	add_child(_vocabulary_prompt)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vocabulary_prompt.add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.parchment_panel(1.0, 24.0, 20.0))
	center.add_child(card)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 270
	column.add_theme_constant_override("separation", 16)
	card.add_child(column)
	_vocabulary_label = Style.label("Preparing stage words…", 20)
	_vocabulary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vocabulary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_vocabulary_label)
	_vocabulary_progress = ProgressBar.new()
	_vocabulary_progress.custom_minimum_size.y = 14
	_vocabulary_progress.show_percentage = false
	_vocabulary_progress.add_theme_stylebox_override("background", Style.box(Style.SOFT, Style.EDGE, 7, 1))
	_vocabulary_progress.add_theme_stylebox_override("fill", Style.box(Style.GOOD, Style.GOOD.darkened(0.15), 7, 1))
	column.add_child(_vocabulary_progress)
	_vocabulary_retry = Button.new()
	_vocabulary_retry.name = "VocabularyRetry"
	_vocabulary_retry.text = "Try again"
	Style.action_button(_vocabulary_retry, Style.GOOD, true)
	UiClick.bind_button(_vocabulary_retry)
	_vocabulary_retry.pressed.connect(_retry_vocabulary)
	column.add_child(_vocabulary_retry)
	_vocabulary_back = Button.new()
	_vocabulary_back.name = "VocabularyBack"
	_vocabulary_back.text = "Back"
	Style.quiet_button(_vocabulary_back, Style.GOOD)
	UiClick.bind_button(_vocabulary_back)
	_vocabulary_back.pressed.connect(_cancel_vocabulary_round)
	column.add_child(_vocabulary_back)
	_vocabulary_prompt.hide()


func _wait_for_vocabulary(arguments: Array, requested_age: int = 0) -> void:
	_pending_vocabulary_round = arguments
	_pending_vocabulary_stage = arguments.is_empty()
	_pending_vocabulary_age = requested_age if requested_age > 0 else growth.learning_age()
	if not _vocabulary_prompt.visible:
		_vocabulary_previous_pause = get_tree().paused
		_stop_controller_actions()
		audio.halt()
		_vocabulary_prompt.show()
		_vocabulary_prompt.move_to_front()
		_sync_reward_confetti()
		get_tree().paused = true
	_update_vocabulary_prompt()
	if str(vocabulary_loader.status(_pending_vocabulary_age).state) == "idle":
		vocabulary_loader.request_age(_pending_vocabulary_age)


func _update_vocabulary_prompt() -> void:
	var age: int = _pending_vocabulary_age if _pending_vocabulary_age > 0 else growth.learning_age()
	var state: Dictionary = vocabulary_loader.status(age)
	_vocabulary_label.text = "Words could not be loaded.\nPlease try again." if state.state == "failed" else "Loading Age %s words…" % ("12+" if age == 12 else str(age))
	_vocabulary_progress.value = float(state.progress) * 100.0
	_vocabulary_retry.visible = state.state == "failed"
	_vocabulary_back.visible = not _vocabulary_booting
	if _vocabulary_retry.visible:
		_vocabulary_retry.grab_focus()
	elif _vocabulary_back.visible:
		_vocabulary_back.grab_focus()
	_publish_growth_view()


func _retry_vocabulary() -> void:
	if not _pending_vocabulary_round.is_empty() or _pending_vocabulary_stage:
		vocabulary_loader.request_age(_pending_vocabulary_age)


func _close_vocabulary_prompt() -> void:
	if not _vocabulary_prompt.visible:
		return
	_vocabulary_prompt.hide()
	get_tree().paused = _vocabulary_previous_pause
	_sync_reward_confetti()
	_controller_accept_needs_release = _controller_accept_is_pressed()


func _cancel_vocabulary_round() -> void:
	if _vocabulary_booting:
		return
	_pending_vocabulary_round.clear()
	var stage_wait: bool = _pending_vocabulary_stage
	_pending_vocabulary_stage = false
	_pending_vocabulary_age = 0
	_close_vocabulary_prompt()
	if _campaign != null and _campaign.starting:
		_campaign.cancel_start()
	if stage_wait:
		_show_mode_menu()
	_refresh()
	_default_focus().grab_focus()
	_restore_mode_music()
	_publish_growth_view()


func _on_vocabulary_ready(age: int) -> void:
	if collection_page.visible and age == _catalog_age:
		_show_age_catalog()
	if age == _pending_vocabulary_age and (not _pending_vocabulary_round.is_empty() or _pending_vocabulary_stage):
		_resume_vocabulary_round.call_deferred()
	_prefetch_vocabulary()
	_publish_growth_view()


func _resume_vocabulary_round() -> void:
	if (_pending_vocabulary_round.is_empty() and not _pending_vocabulary_stage) or _page_hidden or not vocabulary_loader.is_ready(_pending_vocabulary_age):
		return
	if _pending_vocabulary_stage:
		_pending_vocabulary_stage = false
		_pending_vocabulary_age = 0
		_close_vocabulary_prompt()
		_sync_jelly()
		_advance_word_jelly_stages(0.0)
		_restore_mode_music()
		return
	var arguments: Array = _pending_vocabulary_round.duplicate()
	_pending_vocabulary_round.clear()
	_pending_vocabulary_age = 0
	_close_vocabulary_prompt()
	if not new_round.callv(arguments):
		return
	var was_booting: bool = _vocabulary_booting
	_finish_vocabulary_boot()
	if not was_booting:
		_default_focus().grab_focus()
		audio.interact(model.theme_id)


func _on_vocabulary_failed(age: int, message: String) -> void:
	if _host != null and _vocabulary_booting:
		_host.vocabularyLoadingHint(age, "failed", vocabulary_loader.status(age).progress, message)
	_on_vocabulary_progress(age, 0.0)


func _on_vocabulary_progress(age: int, _progress: float) -> void:
	if _vocabulary_prompt.visible and age == _pending_vocabulary_age:
		_update_vocabulary_prompt()
	if collection_page.visible and age == _catalog_age:
		_show_age_catalog()
	_publish_growth_view()


func _prefetch_vocabulary() -> void:
	if not _vocabulary_initialized or _vocabulary_booting or not growth.ready:
		return
	if not OS.has_feature("web") and not _has_entered_game and _home_context.is_empty():
		return
	var age: int = growth.learning_age()
	if str(vocabulary_loader.status(age).state) == "idle":
		vocabulary_loader.request_age(age)
	var state: Dictionary = growth.snapshot()
	if age < 12 and float(state.progress) >= 0.9 and str(vocabulary_loader.status(age + 1).state) == "idle":
		vocabulary_loader.request_age(age + 1)


func _vocabulary_snapshot() -> Dictionary:
	var age: int = growth.learning_age()
	var state: Dictionary = vocabulary_loader.status(age)
	var states: Dictionary = {}
	for value in range(3, 13):
		states[str(value)] = vocabulary_loader.status(value)
	return {"age": age, "status": state.state, "progress": state.progress,
		"ready": vocabulary_loader.is_ready(age), "pending_age": _pending_vocabulary_age,
		"pending_action": "stage" if _pending_vocabulary_stage else "round" if not _pending_vocabulary_round.is_empty() else "",
		"states": states}


func _on_loading_finished(_args: Array) -> void:
	if _loading_revealed:
		return
	_loading_revealed = true
	_stop_controller_actions()
	get_tree().paused = false
	if _campaign != null and is_instance_valid(_campaign.map) and _campaign.map.visible:
		_campaign.map._layout()
		_campaign.map.focus_frontier.call_deferred()
		_publish_active_jelly()
	_restore_mode_music()


func _build_controls() -> void:
	_background = ColorRect.new()
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_background)
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_jelly_backdrop = JellyBackdrop.new()
	_jelly_backdrop.name = "JellyGarden"
	add_child(_jelly_backdrop)
	_jelly_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_jelly_backdrop.hide()
	var margins := MarginContainer.new()
	margins.name = "GameArea"
	_content_margins = margins
	margins.minimum_size_changed.connect(_fit_content.call_deferred)
	add_child(margins)
	margins.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	for edge in ["left", "top", "right", "bottom"]:
		margins.add_theme_constant_override("margin_" + edge, 12)
	var column := VBoxContainer.new()
	_main_column = column
	column.add_theme_constant_override("separation", 8)
	margins.add_child(column)
	var header := Control.new()
	_header = header
	header.resized.connect(_layout_game_heading)
	column.add_child(header)
	_header_duck_slot = Panel.new()
	_header_duck_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_header_duck_slot)
	_header_duck_art_slot = Control.new()
	_header_duck_art_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_duck_slot.add_child(_header_duck_art_slot)
	_header_spacer = Control.new()
	_header_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_header_spacer)
	_mode_heading_button = Icons.new()
	_mode_heading_button.set("symbol", Icons.Symbol.HOME)
	_mode_heading_button.name = "Home"
	_set_accessibility_name(_mode_heading_button, "Home. Return to Pip's world home")
	_mode_heading_button.pressed.connect(_toggle_mode_menu)
	_header_spacer.add_child(_mode_heading_button)
	_coin_counter = CoinCounter.new()
	_header_spacer.resized.connect(_layout_game_heading)
	_mode_heading_button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mode_heading = Style.label("Jelly Words", 22)
	_mode_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_spacer.add_child(_mode_heading)
	_toolbar = HBoxContainer.new()
	_toolbar.alignment = BoxContainer.ALIGNMENT_END
	_toolbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_toolbar)
	_toolbar.resized.connect(_layout_game_heading)
	_growth_button = GrowthBadge.new()
	UiClick.bind_button(_growth_button)
	_growth_button.pressed.connect(_show_collection)
	_header_duck_slot.add_child(_growth_button)
	header.add_child(_coin_counter)
	collection_button = _growth_button
	_growth_bar = _growth_button.bar
	_build_mode_menu()
	_word_jelly = WordJelly.new()
	_word_jelly.name = "JellyWords"
	_word_jelly.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_word_jelly.interaction_allowed = func() -> bool: return _mode_id == "word_jelly" and _jelly_interaction_allowed()
	_word_jelly.credit_collection = _credit_word_jelly
	_word_jelly.game.credit_combo = _credit_word_jelly_combo
	_word_jelly.game.finish_feedback_ready = func() -> bool:
		return _word_jelly._finish_feedback_ready() and not _coin_flight.snapshot().active \
			and absf(_coin_counter.displayed - float(_coin_counter.target)) <= 0.001
	_word_jelly.purchase_powerup = _purchase_word_jelly_powerup
	# An unavailable wallet is distinct from a known zero balance.
	_word_jelly.coin_balance = func() -> int:
		return coin_wallet.balance if coin_wallet.ready and coin_wallet.error.is_empty() else -1
	_word_jelly.collected.connect(_word_jelly_collected)
	_word_jelly.word_requested.connect(_jelly_hear.bind("word_jelly"))
	_word_jelly.word_merged.connect(_word_jelly_merged)
	_word_jelly.combo_coins_earned.connect(_word_jelly_combo_earned)
	_word_jelly.batch_collection_started.connect(func() -> void: audio.stop_voice())
	_word_jelly.game.challenge_stage_reached.connect(_challenge_stage_reached)
	_word_jelly.stage_clear_announced.connect(func() -> void:
		if _mode_id == "word_jelly" and not _page_hidden and not _mode_menu_open():
			audio.play_round_end(false)
			if not reduced_motion:
				_reward_confetti.burst(_round_id + ":round-clear"))
	_word_jelly.audio_requested.connect(_jelly_audio.bind("word_jelly"))
	_word_jelly.word_attempted.connect(_jelly_growth_answer.bind("word_jelly"))
	_word_jelly.round_finished.connect(_jelly_finished.bind("word_jelly"))
	_word_jelly.finish_requested.connect(_request_jelly_finish.bind("word_jelly"))
	_word_jelly.pause_requested.connect(_pause_jelly)
	_word_jelly.publication_overrides = _jelly_publication_overrides.bind("word_jelly")
	_word_jelly.publication_status = _jelly_publication_status.bind("word_jelly")
	_word_jelly.serialized_changed.connect(_publish_serialized_jelly.bind("word_jelly"))
	_word_jelly.hide()
	column.add_child(_word_jelly)
	_word_jelly.finish_button.finish_committed.connect(_jelly_finish_pulled.bind("word_jelly"))
	_word_jelly.host_header_chest(header)
	_word_jelly.finish_button.reparent(_toolbar, false)
	_word_jelly.finish_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_jelly_rewards = PopRewardRoom.new()
	_jelly_rewards.credit_coins = _credit_chest_coins
	_jelly_rewards.reserve_chest_reward = _reserve_chest_reward
	_jelly_rewards.chest_reward = _chest_reward
	_jelly_rewards.coins_released.connect(_present_room_coins)
	_jelly_rewards.name = "JellyRewardRoom"
	_jelly_rewards.storage_kind = "jelly"
	_jelly_rewards.max_chests = 0
	_jelly_rewards.allow_repeated_themes = true
	_jelly_rewards.page_size = 3
	_jelly_rewards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_jelly_rewards.interaction_allowed = func() -> bool: return _jelly_rewards_shown and _is_jelly_mode() and not collection_page.visible and not _page_hidden and not _mode_menu_open()
	_jelly_rewards.exit_requested.connect(_hide_jelly_rewards)
	_jelly_rewards.replay_requested.connect(_replay_jelly)
	_jelly_rewards.campaign_result_accepted.connect(func() -> void: _campaign.accept_result())
	_jelly_rewards.campaign_retry_requested.connect(func() -> void: _campaign.accept_result("retry"))
	_jelly_rewards.upgrades_requested.connect(func() -> void: _campaign.accept_result("upgrades"))
	_jelly_rewards.challenge_record_broken.connect(func(round_id: String) -> void:
		if round_id != _round_id or _page_hidden or not _jelly_rewards_shown:
			return
		audio.play_jelly_cue("goal_complete")
		if not reduced_motion and _reward_confetti_allowed():
			_sync_reward_confetti()
			_reward_confetti.burst(round_id + ":challenge-record"))
	_jelly_rewards.chest_audio_requested.connect(_pop_chest_audio)
	_jelly_rewards.chest_cue_requested.connect(func(theme_id: String, cue: String, step: int) -> void:
		if _jelly_rewards_shown and _is_jelly_mode() and not _page_hidden and not collection_page.visible and not _mode_menu_open():
			audio.chest_cue(theme_id, cue, step))
	_jelly_rewards.changed.connect(_publish_jelly_rewards)
	_jelly_rewards.settlement_retry_requested.connect(_retry_storage)
	_jelly_rewards.hide()
	column.add_child(_jelly_rewards)
	_jelly_rewards_parent = column
	_settlement_dialog = SettlementDialog.new()
	add_child(_settlement_dialog)
	_settlement_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_round_end = RoundEnd.new()
	add_child(_round_end)
	_round_end.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_round_end.completed.connect(_round_end_completed)
	_round_end.cue_requested.connect(_round_end_cue)
	_jelly_rewards.home_requested.connect(func() -> void: _settlement_dialog.home_requested.emit())
	_settlement_dialog.home_requested.connect(_show_mode_menu)
	_message = Style.label("", 16)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_message.hide()
	column.add_child(_message)
	_storage_retry_button = Button.new()
	_storage_retry_button.name = "RetryRewards"
	_storage_retry_button.text = "Retry rewards"
	_storage_retry_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiClick.bind_button(_storage_retry_button)
	_storage_retry_button.pressed.connect(_retry_storage)
	_storage_retry_button.hide()
	header.add_child(_storage_retry_button)
	header.move_child(_storage_retry_button, 0)
	_build_collection_shell()
	audio = Audio.new()
	add_child(audio)
	audio.status_changed.connect(_audio_status)
	duck = Mascot.new()
	duck.z_index = 80
	duck.pressed.connect(_play_duck)
	duck.focus_entered.connect(func() -> void:
		if collection_page.visible:
			_ensure_collection_focus_visible(duck))
	duck.hide()
	add_child(duck)
	_set_accessibility_name(duck, "Pip the duck. Press for a new move.")
	_settlement_dialog.close()
	_coin_flight = CoinFlight.new()
	_coin_flight.counter = _coin_counter
	_coin_flight.release_sound.connect(audio.play_coin_release)
	_coin_flight.arrival_sound.connect(audio.play_coin_arrival)
	_coin_flight.spend_sound.connect(audio.play_coin_spend)
	_coin_flight.settled.connect(audio.stop_coin_sounds)
	add_child(_coin_flight)
	_coin_flight.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reward_confetti = RewardConfetti.new()
	add_child(_reward_confetti)
	_finish_confirmation = FinishConfirmation.new()
	add_child(_finish_confirmation)
	_finish_confirmation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_finish_confirmation.canceled.connect(_cancel_jelly_finish)
	_finish_confirmation.confirmed.connect(_confirm_jelly_finish)
	_finish_confirmation.resized.connect(_publish_finish_confirmation.call_deferred)
	_finish_confirmation.keep_playing_button.focus_entered.connect(_publish_finish_confirmation.call_deferred)
	_finish_confirmation.finish_button.focus_entered.connect(_publish_finish_confirmation.call_deferred)
	_jelly_pause_shade = ColorRect.new()
	_jelly_pause_shade.name = "JellyPauseShade"
	_jelly_pause_shade.color = Color(Style.INK, 0.32)
	_jelly_pause_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_jelly_pause_shade.z_index = 100
	_jelly_pause_shade.gui_input.connect(_on_jelly_pause_shade_input)
	add_child(_jelly_pause_shade)
	_jelly_pause_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_jelly_pause_shade.hide()
	_screen_veil = ScreenVeil.new()
	add_child(_screen_veil)
	_screen_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visibility_changed.connect(_sync_reward_confetti)
	# Input is dispatched child-first; observe it before interactive descendants consume it.
	var observer := InputActivityObserver.new()
	observer.name = "InputActivity"
	observer.observed.connect(_observe_activity)
	add_child(observer)


func _build_mode_menu() -> void:
	_mode_menu = Control.new()
	_mode_menu.name = "HomeScreen"
	_mode_menu.z_index = 100
	_mode_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_mode_menu)
	_mode_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mode_menu.hide()
	var shade := ColorRect.new()
	shade.color = Color(Style.INK, 0.32)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mode_menu.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mode_panel = GameLibrary.new()
	_mode_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_mode_panel.scroll.interaction_allowed = func() -> bool:
		return _mode_menu_open() and not _page_hidden and not collection_page.visible \
			and not (is_instance_valid(_vocabulary_prompt) and _vocabulary_prompt.visible)
	_mode_menu.add_child(_mode_panel)
	_mode_buttons = _mode_panel.buttons
	theme_buttons = _mode_panel.theme_buttons
	_mode_panel.theme_requested.connect(_choose_world)
	_mode_panel.mode_requested.connect(_choose_mode_from_menu)
	_mode_panel.collection_requested.connect(_show_collection)
	_mode_panel.sound_toggled.connect(_toggle_library_sound)
	_mode_panel.learning_continue_requested.connect(_continue_learning_context)
	_mode_panel.storage_retry_requested.connect(_retry_storage)


func _toggle_library_sound() -> void:
	if not _mode_menu_open():
		return
	_toggle_sound_preference()


func _toggle_sound_preference() -> void:
	audio.set_muted(not audio.muted)
	_play_ui_click()
	_presentation.muted = audio.muted
	_save_presentation()


func _save_presentation() -> void:
	_mode_panel.configure(_mode_id if _home_can_continue() else "", audio.muted, reduced_motion)
	if _host != null:
		_host.presentationSettings(reduced_motion, audio.muted)
	var saved: bool = _presentation.save_preferences()
	_announce_status(("Sound off." if audio.muted else "Sound on.") + ("" if saved else " Preferences could not be saved on this device. Your choices work for this visit."))


func _mode_menu_open() -> bool:
	return is_instance_valid(_mode_menu) and _mode_menu.visible


func _toggle_mode_menu() -> void:
	if _campaign != null and _campaign.is_bound_round() and not _campaign.is_open() \
		and _word_jelly.game.phase == "playing":
		if not _word_jelly.game.stage_ending():
			_request_jelly_finish("word_jelly", true)
		return
	var was_open: bool = _mode_menu_open()
	_show_mode_menu()
	if was_open != _mode_menu_open():
		_play_ui_click()


func _play_ui_click(source: Control = null) -> void:
	if _page_hidden or not is_instance_valid(audio):
		return
	if source != null and (not _valid_focus(source) or source.is_queued_for_deletion()):
		return
	if source != null and collection_page.is_ancestor_of(source) \
		and _collection_multi_touch:
		return
	audio.play_ui_click()


func trigger_haptic(kind: String = "tap") -> void:
	if reduced_motion or _page_hidden or _host == null:
		return
	if _host.has_method("haptic"):
		_host.haptic(kind)


func pulse_screen_veil(tint: Color = Style.PAPER) -> void:
	if is_instance_valid(_screen_veil) and not _vocabulary_booting and not _page_hidden:
		_screen_veil.pulse(tint)


func _sync_music_filter() -> void:
	if not is_instance_valid(audio):
		return
	var muffled: bool = _jelly_pause_open() or _finish_confirmation_open() \
		or _settlement_dialog_open() or (is_instance_valid(collection_page) and collection_page.visible)
	audio.set_music_muffled(muffled, reduced_motion)


func _show_mode_menu() -> void:
	if _campaign != null and _campaign.settling:
		return
	if _mode_menu_open() or _finish_confirmation_open() or _jelly_pause_open() or _page_hidden or collection_page.visible:
		return
	if not _settle_completed_round_rewards():
		return
	_mode_menu.show()
	pulse_screen_veil(Style.PAPER)
	_coin_flight.sync(coin_wallet.balance)
	_sync_reward_confetti()
	_on_input_canceled()
	_stop_controller_actions()
	_jelly_rewards.pause()
	_sync_jelly()
	audio.stop_voice()
	duck.settle()
	_mode_menu_focus_modes.clear()
	for node in find_children("*", "Control", true, false):
		var control := node as Control
		if not _mode_menu.is_ancestor_of(control) and not _vocabulary_prompt.is_ancestor_of(control):
			_mode_menu_focus_modes[control] = control.focus_mode
			control.focus_mode = Control.FOCUS_NONE
	_fit_mode_buttons()
	_refresh_learning_home()
	_update_duck()
	_default_focus().grab_focus()
	_restore_mode_music()
	_announce_status("Home." + (" Select %s to continue your round." % MODES[_mode_id] if _can_continue_round() else " Select Jelly Words to play."))


func _current_round_ended() -> bool:
	return is_instance_valid(_active_jelly()) and _active_jelly().game.phase == "finished"


func _can_continue_round() -> bool:
	return _has_entered_game and not _round_id.is_empty() and not _current_round_ended()


func _home_can_continue() -> bool:
	return _can_continue_round() and _matches_current_learning_context(_mode_id)


func _matches_current_learning_context(mode: String) -> bool:
	var desired: Dictionary = _desired_learning_context(mode)
	if mode == "word_jelly" and (_word_jelly_stages != null \
		or (_word_jelly != null and _word_jelly.game.stage_run != null)) and _round_context.get("track") == "growth" \
		and desired.get("track") == "growth":
		# A staged game already spans ages. Pip growing must not reset its board
		# when the player returns from Home; receipts keep the frozen round age.
		desired["module_id"] = _round_context.module_id
	return LearningContext.same_round(_round_context, desired)


func _settle_completed_round_rewards() -> bool:
	if not _current_round_ended():
		return true
	# Home and replay share the same durable receipts as opening by hand.
	# Settle an in-flight opening before leaving, including an incomplete hold.
	_stop_round_end()
	_controller_holding_jelly_chest = false
	if not _save_jelly_round_reward() or not _jelly_rewards.collect_all_coins():
		_show_jelly_rewards()
		_announce_status("Your coins are waiting to be saved. Choose Retry save.")
		return false
	_coin_flight.sync(coin_wallet.balance)
	return true


func _hide_mode_menu(restore_focus: bool = true, resume_game: bool = true) -> void:
	if not _mode_menu_open():
		return
	_mode_menu_pointer = -2
	_mode_menu.hide()
	if resume_game:
		pulse_screen_veil(Style.PAPER)
	_sync_reward_confetti()
	for control in _mode_menu_focus_modes:
		if is_instance_valid(control):
			control.focus_mode = _mode_menu_focus_modes[control]
	_mode_menu_focus_modes.clear()
	_publish_library.call_deferred()
	if resume_game and not _page_hidden and not collection_page.visible:
		_sync_jelly()
	_update_duck()
	if resume_game and not audio.muted and not audio.active:
		_restore_mode_music()
	if restore_focus:
		_default_focus().grab_focus()
	if restore_focus:
		_announce_status("%s. Let's play." % MODES[_mode_id])


func _choose_mode_from_menu(id: String) -> void:
	choose_mode(id)


func _desired_learning_context(mode: String) -> Dictionary:
	return LearningContext.growth(growth.learning_age(), mode)


func _continue_learning_context(context: Dictionary) -> void:
	choose_mode(str(context.get("mode", "word_jelly")))


func _refresh_learning_home() -> void:
	if is_instance_valid(_mode_panel):
		_refresh_home_storage_recovery()


func _refresh_home_storage_recovery() -> void:
	var message := ""
	var detail := ""
	if not growth.ready:
		message = "Your learning progress could not be loaded. Choose Retry saving before you play."
		detail = growth.error
	elif _save_error:
		message = "Your rewards could not be saved. Choose Retry saving."
		detail = medal_progress.error
	elif not coin_wallet.ready or not coin_wallet.error.is_empty():
		message = "Your coins are unavailable. Choose Retry saving to recover them."
		detail = coin_wallet.error
	elif _growth_save_failed:
		message = "Your learning progress could not be saved. Choose Retry saving."
		detail = growth.error
	elif _journey_save_failed:
		message = "Your preferences could not be saved. Choose Retry saving."
	_mode_panel.configure_storage_recovery(message, detail if not detail.is_empty() else message)


func _build_collection_shell() -> void:
	collection_page = Panel.new()
	collection_page.name = "GrowthNotebook"
	collection_page.z_index = 50
	add_child(collection_page)
	collection_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_collection_margins = MarginContainer.new()
	collection_page.add_child(_collection_margins)
	_collection_margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_collection_column = VBoxContainer.new()
	_collection_margins.add_child(_collection_column)
	_collection_header = HBoxContainer.new()
	_collection_column.add_child(_collection_header)
	_collection_title = Style.label("Word library", 22)
	_collection_title.clip_text = true
	_collection_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_collection_header.add_child(_collection_title)
	_collection_back = Icons.new()
	_collection_back.name = "GrowthBack"
	_collection_back.symbol = Icons.Symbol.BACK
	_set_accessibility_name(_collection_back, "Back to game")
	UiClick.bind_button(_collection_back)
	_collection_back.pressed.connect(_back_from_collection)
	_collection_header.add_child(_collection_back)
	_growth_summary = Style.label("", 15)
	_growth_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_collection_column.add_child(_growth_summary)
	_build_age_choices()
	_age_catalog = AgeWordCatalog.new()
	_age_catalog.interaction_allowed = _can_browse_collection
	_age_catalog.hear_requested.connect(_hear_catalog_word)
	_age_catalog.retry_requested.connect(func() -> void:
		if _can_browse_collection():
			vocabulary_loader.request_age(_catalog_age))
	_collection_column.add_child(_age_catalog)
	collection_page.hide()


func _build_age_choices() -> void:
	_age_choices = VBoxContainer.new()
	_collection_column.add_child(_age_choices)
	_age_navigation = HBoxContainer.new()
	_age_choices.add_child(_age_navigation)
	_age_previous = Icons.new()
	_age_previous.name = "GrowthAgePrevious"
	_age_previous.symbol = Icons.Symbol.BACK
	_set_accessibility_name(_age_previous, "Earlier ages")
	_age_previous.pressed.connect(_scroll_age_choices.bind(-1))
	UiClick.bind_button(_age_previous)
	_age_navigation.add_child(_age_previous)
	_age_scroll = ReviewScroll.new()
	_age_scroll.interaction_allowed = _can_browse_collection
	_age_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_age_navigation.add_child(_age_scroll)
	_age_next = Icons.new()
	_age_next.name = "GrowthAgeNext"
	_age_next.symbol = Icons.Symbol.NEXT
	_set_accessibility_name(_age_next, "Later ages")
	_age_next.pressed.connect(_scroll_age_choices.bind(1))
	UiClick.bind_button(_age_next)
	_age_navigation.add_child(_age_next)
	_age_navigation.resized.connect(_refresh_age_navigation)
	_age_scroll.get_h_scroll_bar().changed.connect(_refresh_age_navigation)
	_age_scroll.get_h_scroll_bar().value_changed.connect(func(_value: float) -> void: _refresh_age_navigation())
	_age_row = HBoxContainer.new()
	_age_scroll.add_child(_age_row)
	for band in Data.age_bands():
		var button := Button.new()
		button.name = "GrowthAge" + str(band.id)
		button.text = str(band.label)
		_set_accessibility_name(button, str(band.name))
		button.toggle_mode = true
		button.pressed.connect(_choose_age_band.bind(str(band.id)))
		button.focus_entered.connect(_ensure_collection_focus_visible.bind(button))
		UiClick.bind_button(button)
		_age_row.add_child(button)
		_age_buttons[band.id] = button
	_age_notice = Style.label("", 13)
	_age_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_age_choices.add_child(_age_notice)


func _refresh_age_navigation() -> void:
	if not is_instance_valid(_age_row):
		return
	var overflow: bool = _age_row.get_combined_minimum_size().x > _age_navigation.size.x
	_age_previous.visible = overflow
	_age_next.visible = overflow
	_age_previous.disabled = _age_scroll.scroll_horizontal <= 0
	var bar := _age_scroll.get_h_scroll_bar()
	_age_next.disabled = bar.value >= bar.max_value - bar.page - 1


func _scroll_age_choices(direction: int) -> void:
	if not _can_browse_collection():
		return
	_age_scroll.cancel_drag()
	_age_scroll.scroll_horizontal += roundi(_age_scroll.size.x * 0.75) * direction
	_refresh_age_navigation()


func _choose_age_band(id: String) -> void:
	if not _can_browse_collection():
		return
	_catalog_age = int(id)
	_refresh_age_choices()
	_show_age_catalog()


func _can_browse_collection() -> bool:
	return collection_page.visible and not _page_hidden and not _collection_multi_touch


func _show_age_catalog() -> void:
	if not collection_page.visible or not _vocabulary_initialized:
		return
	audio.stop_voice()
	var band: Dictionary = Data.age_band(str(_catalog_age))
	if _catalog_age > growth.learning_age():
		band.name += " · Preview"
	var words: Array = data.words.filter(func(word: Dictionary) -> bool: return Data.word_age(word) == _catalog_age)
	if not vocabulary_loader.is_ready(_catalog_age):
		_age_catalog.show_loading(band, words.size(), vocabulary_loader.status(_catalog_age), Data.theme(model.theme_id))
		_age_catalog.show()
		if str(vocabulary_loader.status(_catalog_age).state) == "idle":
			vocabulary_loader.request_age(_catalog_age)
		return
	_age_catalog.configure(words, band, Data.theme(model.theme_id), growth.snapshot())
	_age_catalog.show()


func _hear_catalog_word(word: Dictionary) -> void:
	if not _can_browse_collection() or not _age_catalog.visible or _age_catalog.scroll.is_scrolling():
		return
	audio.interact(model.theme_id)
	audio.say("res://" + str(word.audio))
	_announce_status(str(word.text) + (". " + str(word.meaning) if word.has("meaning") else ""))


func _back_from_collection() -> void:
	if _can_browse_collection():
		_hide_collection()


func _refresh_age_choices() -> void:
	for id in _age_buttons:
		var selected: bool = int(id) == _catalog_age
		var button: Button = _age_buttons[id]
		button.set_pressed_no_signal(selected)
		button.set("accessibility_description", "Preview: complete the previous age's words to unlock" if int(id) > growth.learning_age() else "Review this age's words")
	_style_age_buttons()
	_age_notice.text = "Preview only · Master your current age's words to unlock this set." if _catalog_age > growth.learning_age() else "Master a word with %d correct answers in a row. Mistakes reset its streak." % GrowthState.MASTERY_STREAK
	_age_notice.set("accessibility_description", "Earned levels and unlocked ages are kept when a word's streak resets.")
	if _growth_save_failed:
		_age_notice.text = "Learning progress could not be saved. Return to the game and choose Retry saving."
	_refresh_growth()


func _build_collection() -> void:
	_refresh_collection()
	_layout_collection()


func _can_choose_world() -> bool:
	# Learning-path selection owns the current theme. Historical preferences and
	# reward identities remain available for save compatibility.
	return false


func _choose_world(id: String) -> void:
	if not _can_choose_world():
		return
	choose_theme(id)


func _sync_collected_rewards() -> void:
	collected_rewards = medal_progress.legacy_rewards.duplicate()
	for id in medal_progress.counts:
		if medal_progress.count_for(id) > 0:
			collected_rewards[id] = true


func _refresh_collection() -> void:
	_sync_collected_rewards()
	_refresh_age_choices()
	if collection_page.visible:
		_age_choices.visible = true
		_age_catalog.visible = true
		_show_age_catalog()
	_layout_collection()


func _collection_rails() -> Array[ReviewScroll]:
	var rails: Array[ReviewScroll] = []
	for rail in [_age_scroll]:
		if is_instance_valid(rail):
			rails.append(rail)
	return rails


func _cancel_collection_rails() -> void:
	for rail in _collection_rails():
		rail.cancel_drag()
	if is_instance_valid(_age_catalog):
		_age_catalog.cancel_input()


func _set_accessibility_name(control: Control, label: String) -> void:
	for property in control.get_property_list():
		if property.name == "accessibility_name":
			control.set("accessibility_name", label)
			return


func new_round(seed_value: int = -1, repeat_lesson: bool = false, adventure_id: String = "", next_mode: String = "", required_word_id: String = "", resume_saved_treasure: bool = true) -> bool:
	if _rebuilding:
		return false
	_close_jelly_pause(false)
	_close_finish_confirmation(true, false)
	var requested_mode: String = next_mode if not next_mode.is_empty() else _mode_id
	if not MODES.has(requested_mode):
		requested_mode = "word_jelly"
	var next_context: Dictionary = _desired_learning_context(requested_mode)
	if _campaign != null and _campaign.starting:
		next_context = _campaign.request_context.duplicate(true)
	if not growth.ready:
		_growth_save_failed = true
		_refresh()
		_layout()
		return false
	if not vocabulary_loader.is_ready(growth.learning_age()):
		_wait_for_vocabulary([seed_value, repeat_lesson, adventure_id, next_mode, required_word_id, resume_saved_treasure])
		return false
	var content: Dictionary = LearningContent.resolve_growth(next_context, data.words, true)
	if not content.ok:
		_show_error(content.error)
		return false
	_coin_flight.sync(coin_wallet.balance)
	if not _settle_jelly_round():
		return false
	var next_jelly_stages: WordJellyStages
	var next_campaign: Dictionary = {}
	if seed_value < 0:
		seed_value = int(randi())
	var stage_words: Array
	if _campaign != null and _campaign.starting:
		next_campaign = _campaign.prepare_plan(content.words.filter(_jelly_stage_assessable), seed_value)
		if not next_campaign.get("ok", false):
			_announce_status(str(next_campaign.error))
			return false
		stage_words = next_campaign.words
	else:
		next_jelly_stages = WordJellyStages.new()
		next_jelly_stages.configure(content.words.filter(_jelly_stage_assessable), _jelly_word_mastered, seed_value)
		if next_jelly_stages.words.is_empty():
			_announce_status("All available Jelly Words are mastered.")
			return false
		stage_words = next_jelly_stages.words
	var missing_age: int = _jelly_stage_missing_age(stage_words)
	if missing_age > 0:
		_wait_for_vocabulary([seed_value, repeat_lesson, adventure_id, next_mode, required_word_id, resume_saved_treasure], missing_age)
		return false
	if resume_saved_treasure and (next_mode.is_empty() or next_mode == _mode_id) and _jelly_rewards.has_pending():
		_hide_mode_menu(false, false)
		_stop_round_end()
		_show_jelly_rewards()
		return false
	_hide_mode_menu(false, false)
	_stop_round_end()
	_rebuilding = true
	_word_jelly.stop()
	_word_jelly_stages = null
	_word_jelly_credits.clear()
	_jelly_rewards.pause()
	_jelly_rewards_shown = false
	_jelly_rewards.set_result_context({})
	_restore_jelly_reward_host()
	_controller_holding_jelly_chest = false
	_mode_id = "word_jelly"
	duck.settle()
	_save_error = not _progress_ready
	audio.halt()
	var prepared: bool = model.prepare_activity(_mode_id, str(growth.learning_age()), seed_value, repeat_lesson, next_context)
	if not prepared:
		_rebuilding = false
		_show_error(model.error)
		return false
	_round_context = LearningContext.freeze(next_context)
	_round_content = content
	if _has_entered_game:
		_home_context = next_context.duplicate(true)
	_round_id = "word_jelly:" + GrowthState.make_round_id()
	_word_jelly.game.commit_collection = Callable()
	_clear_reward_confetti()
	_round_result.clear()
	_jelly_reward_saved = false
	_jelly_reward_theme = ""
	model.set_theme("spring")
	_word_jelly.game.practice_weight_for = _practice_weight
	_word_jelly.game.allow_cross_age = true
	var jelly_words: Array = next_jelly_stages.words if next_campaign.is_empty() \
		else next_campaign.words.slice(0, 4) if next_campaign.kind == "challenge" else next_campaign.words
	if not _word_jelly.configure(jelly_words, growth.learning_age(), Data.theme(model.theme_id), data.chests, reduced_motion, seed_value):
		_rebuilding = false
		_show_error(_word_jelly.game.error)
		return false
	if not next_campaign.is_empty():
		if not _word_jelly.game.bind_stage(next_campaign):
			_rebuilding = false
			_show_error(_word_jelly.game.error)
			return false
		_campaign.round_started()
		_word_jelly.set_stage_progress(_jelly_campaign_snapshot(), true)
		_word_jelly._layout()
	else:
		_word_jelly_stages = next_jelly_stages
		_jelly_stage_check_left = 0.0
		_word_jelly.set_stage_progress(_jelly_stage_snapshot())
	if resume_saved_treasure and _jelly_rewards.has_pending():
		_jelly_rewards.configure_saved(data.chests, reduced_motion)
		_jelly_rewards_shown = true
	_rebuilding = false
	_learning_theme_key = ""
	_refresh()
	_layout()
	return true


func choose_mode(id: String) -> void:
	if not _mode_menu_open() or _page_hidden or not MODES.has(id) or collection_page.visible:
		return
	var has_active_round: bool = _has_entered_game and not _round_id.is_empty() and not _current_round_ended()
	_has_entered_game = true
	if id == "word_jelly" and _campaign != null and (not has_active_round or _mode_id != "word_jelly" \
		or _word_jelly.game.stage_run != null or not _matches_current_learning_context(id)):
		_campaign.open_map()
		return
	if id == _mode_id and has_active_round and _matches_current_learning_context(id):
		_hide_mode_menu(false, true)
		_refresh()
		_default_focus().grab_focus()
		audio.interact(model.theme_id)
		return
	# A failed reward settlement must expose the current game's save retry.
	if new_round(-1, id != _mode_id, "", id):
		_default_focus().grab_focus()
		if not _page_hidden:
			audio.interact(model.theme_id)


func _is_jelly_mode() -> bool:
	return _mode_id == "word_jelly"


func _jelly_stage_assessable(word: Dictionary) -> bool:
	# An image-free atomic word has no independently solved spelling task.
	return not str(word.get("image", "")).is_empty() or word.get("morphology", {}).get("kind", "atomic") != "atomic"


func _jelly_word_mastered(word: Dictionary) -> bool:
	return growth.is_mastered(str(word.id))


func _jelly_stage_snapshot() -> Dictionary:
	var state: Dictionary = _word_jelly_stages.snapshot()
	state["practice"] = _jelly_practice(_word_jelly_stages.words)
	return state


func _jelly_practice(words: Array) -> Array[Dictionary]:
	var practice: Array[Dictionary] = []
	for word: Dictionary in words:
		var mastered: bool = _jelly_word_mastered(word)
		var current: int = growth.streak(str(word.id))
		practice.append({"id": str(word.id), "text": str(word.text), "image": str(word.get("image", "")), "mastered": mastered,
			"current": GrowthState.MASTERY_STREAK if mastered else current, "required": GrowthState.MASTERY_STREAK})
	return practice


func _jelly_campaign_snapshot() -> Dictionary:
	var state: Dictionary = _word_jelly.game.stage_run.snapshot()
	if state.kind == "challenge":
		state["challenge_best_stage"] = _campaign.store.challenge_best_stage(_campaign.active_context_key)
	return state


func _game_heading_text() -> String:
	if _mode_id == "word_jelly" and is_instance_valid(_word_jelly) and _word_jelly.game.stage_run != null:
		var run = _word_jelly.game.stage_run
		return "Challenge · %d" % run.challenge_stage if run.kind == "challenge" else "Stage %d" % run.number
	return str(MODES[_mode_id])


func _sync_stage_heading() -> void:
	if _mode_heading == null:
		return
	var text: String = _game_heading_text()
	if _mode_heading.text != text:
		_mode_heading.text = text
		_layout_game_heading()


func _challenge_stage_reached(stage: int) -> void:
	_campaign.record_challenge_stage(stage)
	_sync_stage_heading()
	if (stage == 3 or stage >= 5 and stage % 5 == 0) and _mode_id == "word_jelly" and _word_jelly.game.stage_run != null:
		_word_jelly.set_stage_progress(_jelly_campaign_snapshot(), true)
	if stage > 1 and not reduced_motion and not _round_id.is_empty() and _reward_confetti_allowed():
		_sync_reward_confetti()
		_reward_confetti.burst_small("%s:challenge:stage:%d" % [_round_id, stage - 1])


func _jelly_stage_missing_age(words: Array) -> int:
	for word: Dictionary in words:
		if not vocabulary_loader.is_ready(Data.word_age(word)):
			return Data.word_age(word)
	return 0


func _refresh_jelly_stage_targets() -> void:
	if _mode_id == "word_jelly" and _word_jelly.game.stage_run != null and not _rebuilding:
		_word_jelly.set_stage_progress(_jelly_campaign_snapshot())
		_sync_stage_heading()
		return
	if _word_jelly_stages == null or _mode_id != "word_jelly" or _rebuilding:
		return
	var retired: Array[String] = _word_jelly_stages.refresh()
	if not retired.is_empty():
		_word_jelly.game.retire_mastered_words(retired)
	_word_jelly.set_stage_progress(_jelly_stage_snapshot())


func _advance_word_jelly_stages(delta: float) -> void:
	if _mode_id == "word_jelly" and _word_jelly.game.stage_run != null:
		if _jelly_interaction_allowed():
			_jelly_stage_check_left -= delta
			if _jelly_stage_check_left <= 0.0:
				_jelly_stage_check_left = 0.10
				_refresh_jelly_stage_targets()
		return
	if _word_jelly_stages == null or _mode_id != "word_jelly" or _rebuilding \
		or not _jelly_interaction_allowed() or _vocabulary_prompt.visible or _word_jelly.game.phase != "playing" or _word_jelly.game.paused:
		return
	_jelly_stage_check_left -= delta
	if _jelly_stage_check_left <= 0.0:
		_jelly_stage_check_left = 0.1
		_refresh_jelly_stage_targets()
	if not _word_jelly_stages.remaining.is_empty():
		return
	if _growth_save_failed:
		return
	_request_word_jelly_stage_confetti()
	# Wait for all receipts and active operations before changing the supply.
	if not _word_jelly.game.stage_transition_ready():
		return
	if _word_jelly._practice_panel.feedback_active():
		return
	var next_words: Array[Dictionary] = _word_jelly_stages.next_words()
	if next_words.is_empty():
		_word_jelly_stages.begin_next()
		_word_jelly.set_stage_progress(_jelly_stage_snapshot(), true)
		_word_jelly.game.finish_round("mastered")
		_announce_status("All available Jelly Words mastered. Beautiful work!")
		return
	var missing_age: int = _jelly_stage_missing_age(next_words)
	if missing_age > 0:
		_wait_for_vocabulary([], missing_age)
		return
	if not _word_jelly.game.replace_stage_words(next_words, growth.learning_age()):
		return
	_word_jelly_stages.begin_next()
	_word_jelly.set_stage_progress(_jelly_stage_snapshot(), true)
	_word_jelly.game.drop_now()
	_word_jelly._sync_tiles()
	_word_jelly._layout()
	audio.play_jelly_cue("reward")
	_announce_status("Stage %d! %d new words to master." % [_word_jelly_stages.number, _word_jelly_stages.words.size()])


func _active_jelly():
	return _word_jelly


func _jelly_interaction_allowed() -> bool:
	return _is_jelly_mode() and not _jelly_rewards_shown and not _round_end_active() \
		and not (_campaign != null and _campaign.is_open()) \
		and not _jelly_pause_open() \
		and not (_word_jelly != null and bool(_word_jelly.game.combo_snapshot().pending)) \
		and not _rebuilding and not _page_hidden \
		and not collection_page.visible and not _mode_menu_open() and not _finish_confirmation_open() and not _vocabulary_prompt.visible


func _jelly_pause_open() -> bool:
	return not _jelly_pause_round.is_empty()


func _pause_jelly() -> void:
	if _jelly_pause_open():
		_resume_jelly()
		return
	if not _jelly_interaction_allowed() or _active_jelly().game.phase != "playing":
		return
	_jelly_pause_round = _round_id
	_on_input_canceled()
	_stop_controller_actions()
	_controller_accept_needs_release = true
	audio.stop_voice()
	audio.stop_coin_sounds()
	_sync_jelly()
	_sync_reward_confetti()
	_jelly_pause_focus_modes.clear()
	for control in find_children("*", "Control", true, false):
		if control != _jelly_pause_button and not _jelly_pause_button.is_ancestor_of(control):
			_jelly_pause_focus_modes[control] = control.focus_mode
			control.focus_mode = Control.FOCUS_NONE
	_jelly_pause_button.grab_focus()
	_announce_status("Paused. Resume when you are ready.")
	_publish_jelly_pause()


func _close_jelly_pause(resume_game: bool = true) -> void:
	if not _jelly_pause_open():
		return
	var same_round: bool = _jelly_pause_round == _round_id
	_jelly_pause_shade.hide()
	_jelly_pause_round = ""
	if is_instance_valid(_jelly_pause_button):
		_jelly_pause_button.set_paused_state(false)
	for control in _jelly_pause_focus_modes:
		if is_instance_valid(control):
			control.focus_mode = _jelly_pause_focus_modes[control]
	_jelly_pause_focus_modes.clear()
	_stop_controller_actions()
	if resume_game and same_round:
		_sync_jelly()
		_sync_reward_confetti()
		_restore_mode_music()
		_default_focus().grab_focus()
		_announce_status("Keep playing.")
	_publish_jelly_pause()


func _on_jelly_pause_shade_input(event: InputEvent) -> void:
	if not _jelly_pause_open() or _page_hidden:
		return
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) \
		or (event is InputEventScreenTouch and event.pressed):
		_resume_jelly()
		get_viewport().set_input_as_handled()


func _resume_jelly() -> void:
	if not _page_hidden:
		_close_jelly_pause()


func _jelly_finish_pulled(source_mode: String) -> void:
	if source_mode == _mode_id and _jelly_pause_open() and not _page_hidden:
		_close_jelly_pause()


func _publish_jelly_pause() -> void:
	if _is_jelly_mode() and is_instance_valid(_active_jelly()):
		_publish_active_jelly()


func _finish_confirmation_open() -> bool:
	return is_instance_valid(_finish_confirmation) and _finish_confirmation.visible


func _publish_finish_confirmation() -> void:
	if _finish_confirmation_open():
		_publish_active_jelly()


func _request_jelly_finish(source_mode: String, return_home: bool = false) -> void:
	if source_mode == _mode_id and _jelly_pause_open() and not _page_hidden:
		_close_jelly_pause()
	if source_mode != _mode_id or not _jelly_interaction_allowed() \
		or not (_word_jelly.can_finish_round() if _mode_id == "word_jelly" else _active_jelly()._can_play()) \
		or _active_jelly()._pointer != JellyMatch.NO_POINTER:
		return
	_finish_confirmation_mode = _mode_id
	_finish_confirmation_round = _round_id
	_finish_confirmation_generation = _active_jelly()._generation
	_finish_confirmation_home = return_home
	var return_to_map: bool = return_home and OS.has_feature("web") and _campaign != null and _campaign.is_bound_round()
	_finish_confirmation.configure(Data.theme(model.theme_id), reduced_motion)
	_finish_confirmation.set_labels(
		"Return to the map?" if return_to_map else "Leave Jelly Words?" if return_home else "Finish this round?",
		"Collect merged jellies and save your rewards before returning to the stage map."
		if return_to_map else "Collect merged jellies and save your rewards before going Home."
		if return_home else "Your collected rewards will be kept.",
		"Keep playing", "Back to map" if return_to_map else "Exit" if return_home else "Finish")
	_finish_confirmation.open()
	_sync_reward_confetti()
	_on_input_canceled()
	_stop_controller_actions()
	_controller_accept_needs_release = true
	audio.stop_voice()
	_sync_jelly()
	_finish_confirmation_focus_modes.clear()
	for control in find_children("*", "Control", true, false):
		if not _finish_confirmation.is_ancestor_of(control):
			_finish_confirmation_focus_modes[control] = control.focus_mode
			control.focus_mode = Control.FOCUS_NONE
	_finish_confirmation.keep_playing_button.grab_focus()
	_announce_status(
		"Return to the map? Keep playing, or Back to map to collect and save your rewards."
		if return_to_map else "Leave Jelly Words? Keep playing, or Exit to collect and settle your rewards before returning Home."
		if return_home else "Finish this round? Keep playing, or Finish to see your score. Your collected rewards will be kept.")
	_publish_active_jelly()


func _close_finish_confirmation(resume_game: bool = true, restore_focus: bool = true) -> void:
	if not _finish_confirmation_open():
		return
	_finish_confirmation.close()
	_sync_reward_confetti()
	_finish_confirmation_mode = ""
	_finish_confirmation_round = ""
	_finish_confirmation_generation = -1
	_finish_confirmation_home = false
	for control in _finish_confirmation_focus_modes:
		if is_instance_valid(control):
			control.focus_mode = _finish_confirmation_focus_modes[control]
	_finish_confirmation_focus_modes.clear()
	_stop_controller_actions()
	if resume_game:
		_sync_jelly()
	if restore_focus and not _page_hidden:
		_default_focus().grab_focus()


func _cancel_jelly_finish() -> void:
	if not _finish_confirmation_open() or _page_hidden:
		return
	_close_finish_confirmation()
	_announce_status("Keep playing.")


func _confirm_jelly_finish() -> void:
	if not _finish_confirmation_open() or _page_hidden:
		return
	var same_round: bool = _is_jelly_mode() and _mode_id == _finish_confirmation_mode \
		and _round_id == _finish_confirmation_round \
		and _active_jelly()._generation == _finish_confirmation_generation
	var return_home: bool = _finish_confirmation_home
	_close_finish_confirmation(false, false)
	if same_round and _jelly_interaction_allowed():
		if _campaign != null and _campaign.is_bound_round():
			_campaign.return_home_after_settlement = return_home and not OS.has_feature("web")
		# Settle while paused so confirming cannot advance a queued motion or reward.
		_active_jelly().game.finish_round()
		_sync_jelly()
	else:
		_sync_jelly()


func _sync_jelly() -> void:
	if not is_instance_valid(_word_jelly):
		return
	_sync_round_end()
	_sync_settlement_dialog()
	if _campaign != null and _campaign.map != null:
		_campaign.set_active(not _page_hidden and not _rebuilding \
			and not collection_page.visible and not _mode_menu_open())
	var allowed: bool = _jelly_interaction_allowed()
	_word_jelly.pause(not allowed, _jelly_pause_open())
	_word_jelly.finish_button.set_paused_state(_jelly_pause_open() and _mode_id == "word_jelly")
	_jelly_pause_button.visible = _is_jelly_mode() and _word_jelly.game.phase == "playing" \
		and not collection_page.visible and not _mode_menu_open() and not _jelly_rewards_shown \
		and not _finish_confirmation_open() and not _round_end_active()
	_jelly_pause_button.disabled = not allowed and not (_jelly_pause_open() and not _page_hidden)
	_jelly_pause_shade.visible = _jelly_pause_open() and not _page_hidden
	_jelly_backdrop.visible = _is_jelly_mode() and (_word_jelly.visible or (_jelly_rewards_shown and not _jelly_rewards._result_context.is_empty())) and not _page_hidden and not collection_page.visible
	var backdrop_chapter: int = 0
	if _mode_id == "word_jelly" and _word_jelly.game.stage_run != null:
		backdrop_chapter = _word_jelly.game.stage_run._chapter if _word_jelly.game.stage_run.kind == "main" \
			else ((_word_jelly.game.stage_run.challenge_stage - 1) % 11) + 1
	_jelly_backdrop.set_chapter(backdrop_chapter)
	var atmosphere: Dictionary = _jelly_backdrop.atmosphere()
	_word_jelly.apply_atmosphere(atmosphere)
	_word_jelly.set_learning_backdrop(false)
	_jelly_backdrop.set_ambient_active(allowed and _word_jelly.game.phase == "playing")
	if not allowed:
		audio.stop_jelly_sounds()
		if _mode_id == "word_jelly":
			audio.stop_pair_feedback()
	if _jelly_rewards_shown and _is_jelly_mode() and not _page_hidden and not collection_page.visible and not _mode_menu_open():
		_jelly_rewards.resume()
	if _settlement_dialog_open() and not _valid_focus(get_viewport().gui_get_focus_owner()):
		_default_focus().grab_focus()
	_publish_active_jelly()
	_publish_jelly_rewards(_jelly_rewards.snapshot())
	_sync_music_filter()


func _jelly_hear(word: Dictionary, source_mode: String = "") -> void:
	if (source_mode.is_empty() or source_mode == _mode_id) and _jelly_interaction_allowed():
		audio.interact(model.theme_id)
		audio.say("res://" + str(word.audio))


func _word_jelly_merged(word: Dictionary) -> void:
	if _mode_id == "word_jelly" and _jelly_interaction_allowed():
		audio.interact(model.theme_id)
		# Each accepted merge speaks now, even if an earlier word is still playing.
		audio.say("res://" + str(word.audio))


func _jelly_audio(cue: String, source_mode: String = "") -> void:
	if cue == "finish_ready" and source_mode == _mode_id and _jelly_pause_open() and not _page_hidden:
		audio.play_jelly_cue(cue)
		return
	if (not source_mode.is_empty() and source_mode != _mode_id) or not _jelly_interaction_allowed():
		return
	if cue == "merge":
		trigger_haptic("merge")
	elif cue.begins_with("merge-impact:"):
		var parts: PackedStringArray = cue.split(":")
		var kind: String = parts[1] if parts.size() > 1 else "word"
		var lv: int = int(parts[2]) if parts.size() > 2 and parts[2].is_valid_int() else 1
		if _jelly_backdrop != null and _jelly_backdrop.visible:
			if kind == "upgrade":
				_jelly_backdrop.pulse_ambient_glow(clampf(0.45 + float(lv) * 0.07, 0.45, 0.92), Color("#fff0a8"), 0.36)
			elif kind == "word":
				_jelly_backdrop.pulse_ambient_glow(0.34, Color("#d8fff0"), 0.28)
	elif cue.begins_with("merge-upgrade:"):
		trigger_haptic("merge_up")
	elif cue == "contact_match":
		trigger_haptic("tap")
	elif cue == "boss-win":
		trigger_haptic("boss_power")
		if _jelly_backdrop != null and _jelly_backdrop.visible:
			_jelly_backdrop.trigger_boss_shockwave(1.22, Color("#fff2a6"), Vector2(0.18, 1.0))
	elif cue == "boss-hit-power":
		trigger_haptic("boss_power")
		if _jelly_backdrop != null and _jelly_backdrop.visible:
			_jelly_backdrop.trigger_boss_shockwave(1.05, Color("#ffe384"), Vector2(0.28, 0.96))
	elif cue == "boss-ward-break":
		trigger_haptic("impact")
		if _jelly_backdrop != null and _jelly_backdrop.visible:
			_jelly_backdrop.trigger_boss_shockwave(0.76, Color("#98ebff"), Vector2(0.22, 0.97))
	elif cue == "boss-hit-heavy":
		trigger_haptic("impact")
		if _jelly_backdrop != null and _jelly_backdrop.visible:
			_jelly_backdrop.trigger_boss_shockwave(0.58, Color("#ffd574"), Vector2(0.20, 0.98))
	elif cue == "boss-thaw":
		trigger_haptic("dodge")
	elif cue in ["boss-hit", "boss-clone-pop", "goal_complete", "blast_wave"]:
		trigger_haptic("impact")
		if _jelly_backdrop != null and _jelly_backdrop.visible:
			var glow_tint := Color("#d7b5ff") if cue == "boss-clone-pop" else Color("#ffe896")
			_jelly_backdrop.pulse_ambient_glow(0.56 if cue == "blast_wave" else 0.42, glow_tint, 0.34)
	elif cue.begins_with("collect-punch:"):
		var parts: PackedStringArray = cue.split(":")
		var lv: int = int(parts[1]) if parts.size() > 1 and parts[1].is_valid_int() else 1
		var batch_step: int = int(parts[3]) if parts.size() > 3 and parts[3].is_valid_int() else 0
		if _jelly_backdrop != null and _jelly_backdrop.visible and (lv >= 2 or batch_step == 0):
			var strength: float = clampf(0.32 + float(lv - 1) * 0.09, 0.32, 0.95) * (0.48 if batch_step > 0 else 1.0)
			var glow_col := Color("#ffe99c") if lv >= 4 else Color("#d6fff2")
			_jelly_backdrop.pulse_ambient_glow(strength, glow_col, 0.42 if lv >= 4 else 0.28)
	elif cue.begins_with("jelly-collect-lv"):
		var level_num: int = cue.trim_prefix("jelly-collect-lv").to_int()
		if level_num >= 4:
			trigger_haptic("impact")
		else:
			trigger_haptic("merge")
	if cue == "danger_end":
		audio.stop_jelly_danger()
	elif cue in ["wrong", "powerup_wrong"]:
		audio.play_pair_feedback(false)
	elif cue == "powerup_success":
		audio.stop_jelly_danger()
		audio.play_pair_feedback(true)
	elif cue in ["powerup_fragment_launch", "fragment_appear"]:
		audio.play_fragment_appearance()
	elif cue in ["powerup_fragment", "fragment_arrive"]:
		audio.play_fragment_arrival()
	else:
		if cue == "pick" and _mode_id == "word_jelly" and not _word_jelly.game.powerup_active():
			audio.stop_pair_feedback()
		audio.play_jelly_cue(cue)


func _purchase_word_jelly_powerup(event_id: String, kind: String, price: int) -> Dictionary:
	if _mode_id != "word_jelly" or not _jelly_interaction_allowed() or event_id.is_empty() \
		or not WordJelly.WordModel.POWERUP_PRICES.has(kind):
		return {"ok": false, "error": "This powerup cannot be used yet."}
	if not coin_wallet.ready or not coin_wallet.error.is_empty():
		coin_wallet.load_state()
	var receipt: String = _round_id + ":" + event_id
	# An old callback still refers to its paid price after the next price rises.
	# The wallet rechecks the saved snapshot before accepting that duplicate.
	if not _word_jelly.game.powerup_quote_is_current(event_id, kind, price) and not coin_wallet.has_purchase(receipt, price):
		return {"ok": false, "error": "This powerup price is no longer current."}
	var result: Dictionary = coin_wallet.spend(receipt, price)
	_coin_counter.available = coin_wallet.ready and coin_wallet.error.is_empty()
	if bool(result.get("ok", false)) and not bool(result.get("duplicate", false)):
		var title: String = {"auto_merge": "Auto merge", "family_merge": "Word auto merge"}[kind]
		var goal: Button = _word_jelly.goal_merge_button() if kind == "family_merge" else null
		if goal != null:
			var item: Dictionary = goal.get("_goal")
			var coin_rect: Rect2 = goal.get("_coin_rect")
			title = "Auto merge " + str(item.text)
			_coin_flight.reduced_motion = reduced_motion
			_coin_flight.spend(result, goal.get_global_transform() * coin_rect.get_center(),
				_jelly_pause_button.get_global_rect().position.y > _coin_counter.get_global_rect().end.y)
		else:
			_coin_flight.sync(coin_wallet.balance)
		_announce_status("%s purchased for %d coins. Total: %d coins." % [title, price, coin_wallet.balance])
	elif bool(result.get("duplicate", false)):
		_announce_status("This powerup purchase was already processed. No more coins were spent.")
	elif str(result.get("reason", "")) == "insufficient":
		_announce_status("Not enough coins. This powerup costs %d coins." % price)
	else:
		_announce_status("Your purchase could not be saved. No coins were spent.")
	_coin_counter._update_description()
	_coin_counter.queue_redraw()
	_publish_coins()
	return result


func _jelly_growth_answer(id: String, words: Array[String], correct: bool, source_mode: String = "") -> void:
	# Leaving Home can settle an already-paid Word Jelly pickup while input is blocked.
	# Its receipt still belongs to the current round until settlement returns.
	var settling_collection: bool = source_mode == "word_jelly" and correct and _jelly_settling
	if (source_mode.is_empty() or source_mode == _mode_id) and (_jelly_interaction_allowed() or settling_collection):
		_record_growth(id, words, correct)


func _credit_word_jelly(event_id: String, amount: int) -> Dictionary:
	if _mode_id != "word_jelly" or (not _jelly_interaction_allowed() and not _jelly_settling) or event_id.is_empty() \
		or amount <= 0 or amount % CoinWallet.PURCHASE_UNIT != 0:
		return {"ok": false, "duplicate": false, "amount": 0, "error": "This word cannot be collected yet."}
	var receipt: String = _round_id + ":" + event_id
	if not coin_wallet.ready or not coin_wallet.error.is_empty():
		coin_wallet.load_state()
	var credit: Dictionary = coin_wallet.credit_amount(receipt, amount)
	_coin_counter.available = coin_wallet.ready and bool(credit.get("ok", false))
	_coin_counter._update_description()
	_coin_counter.queue_redraw()
	_publish_coins()
	if bool(credit.get("ok", false)):
		# Keep the first committed result until the view finishes removing the tile.
		# An idempotent retry must not replace its pending visual amount with zero.
		if not _word_jelly_credits.has(event_id):
			_word_jelly_credits[event_id] = credit
	else:
		_refresh()
	return credit


func _credit_word_jelly_combo(event_id: String, amount: int) -> Dictionary:
	if _mode_id != "word_jelly" or _round_id.is_empty() or event_id.is_empty() or amount < 1 or amount > 6:
		return {"ok": false, "error": "This combo reward is no longer active."}
	if not coin_wallet.ready or not coin_wallet.error.is_empty():
		coin_wallet.load_state()
	var result: Dictionary = coin_wallet.credit_amount(_round_id + ":combo:" + event_id, amount)
	_coin_counter.available = coin_wallet.ready and bool(result.get("ok", false))
	var key: String = "combo:" + event_id
	if bool(result.get("ok", false)) and not bool(result.get("duplicate", false)) \
		and not _word_jelly_credits.has(key):
		_word_jelly_credits[key] = result
	_coin_counter._update_description()
	_coin_counter.queue_redraw()
	_publish_coins()
	if not bool(result.get("ok", false)):
		call_deferred("_refresh")
	return result


func _word_jelly_collected(event_id: String, _word: Dictionary, _amount: int, _fragments: int, origin: Vector2) -> void:
	_present_word_jelly_credit(event_id, origin)


func _word_jelly_combo_earned(event_id: String, origin: Vector2) -> void:
	_present_word_jelly_credit("combo:" + event_id, origin, true)


func _present_word_jelly_credit(event_id: String, origin: Vector2, combo: bool = false) -> void:
	if _mode_id != "word_jelly" or not _word_jelly_credits.has(event_id):
		return
	var reward: Dictionary = _word_jelly_credits[event_id]
	_word_jelly_credits.erase(event_id)
	if _jelly_interaction_allowed():
		_coin_flight.reduced_motion = reduced_motion
		_coin_flight.present(_round_id + ":" + event_id, reward, origin, true, "combo" if combo else "reward")
	else:
		_coin_flight.sync(coin_wallet.balance)
	if int(reward.get("amount", 0)) > 0:
		_announce_status("%s. %d coins. Total: %d coins." % [
			"Combo bonus" if combo else "Word collected", reward.amount, coin_wallet.balance])
	_publish_coins()


func _jelly_finished(result: Dictionary, source_mode: String = "") -> void:
	if (not source_mode.is_empty() and source_mode != _mode_id) or not _is_jelly_mode() or not _round_result.is_empty():
		return
	_close_jelly_pause(false)
	_close_finish_confirmation(false, false)
	_round_result = result.duplicate(true)
	var tier: int = int(result.get("chest_tier", 0))
	_jelly_reward_theme = JellyRewardProgress.theme_for_tier(tier) if tier > 0 else model.theme_id
	if result.has("campaign"):
		_campaign.capture_result(result)
	audio.stop_jelly_sounds()
	if _mode_id == "word_jelly":
		audio.stop_pair_feedback()
		audio.stop_voice()
	var count: int = int(result.get("chest_count", 0))
	if count > 0:
		_save_jelly_round_reward()
		_jelly_rewards.pause()
	if _jelly_settling:
		return
	if result.has("campaign") and result.campaign.get("outcome", "") == "cleared":
		_campaign.begin_settlement()
		_refresh()
		return
	_stop_controller_actions()
	_controller_accept_needs_release = _controller_accept_is_pressed()
	audio.halt()
	var failed: bool = str(result.get("reason", "")) in ["danger", "timeout"]
	_round_end.begin(_round_id, failed, reduced_motion)
	_sync_round_end()
	if _round_end.is_visible_in_tree():
		_round_end.grab_focus()
	_announce_status(("Game over. " if failed else "Round complete. ") + "Preparing your results.")
	_refresh()


func _round_end_active() -> bool:
	return is_instance_valid(_round_end) and _round_end.is_active()


func _sync_round_end() -> void:
	if not _round_end_active():
		return
	var allowed: bool = not _page_hidden and not _rebuilding \
		and not collection_page.visible and not _mode_menu_open()
	_round_end.reduced_motion = reduced_motion
	_round_end.set_paused(not allowed)
	if not allowed:
		audio.stop_round_end()


func _round_end_cue(round_id: String, failed: bool) -> void:
	if round_id != _round_id or _page_hidden or _mode_menu_open() or collection_page.visible:
		return
	audio.interact(model.theme_id, false)
	audio.play_round_end(failed)
	if not failed and not reduced_motion and (not _round_result.has("campaign") \
		or _round_result.campaign.get("outcome", "") == "cleared"):
		_reward_confetti.burst(round_id + ":round-clear")


func _round_end_completed(round_id: String) -> void:
	if round_id != _round_id or not _jelly_round_ended():
		return
	audio.stop_round_end()
	if _round_result.has("campaign"):
		_campaign.begin_settlement()
		return
	_show_jelly_rewards()
	_announce_status(_jelly_result_summary())


func _stop_round_end() -> void:
	if is_instance_valid(_round_end):
		_round_end.stop()
	if is_instance_valid(audio):
		audio.stop_round_end()


func _jelly_result_summary() -> String:
	var summary: String = "Round results. Score: %d. Chests: %d." % [int(_round_result.get("score", 0)), int(_round_result.get("chest_count", 0))]
	var tier: int = int(_round_result.get("chest_tier", 0))
	return summary + " Chest level: %d." % tier if tier > 0 else summary


func _save_jelly_round_reward() -> bool:
	var count: int = int(_round_result.get("chest_count", 0))
	if count <= 0 or _jelly_reward_saved:
		return true
	# Keep the earned tier durable before presenting or collecting the reward.
	_jelly_reward_saved = _jelly_rewards.configure(_round_id, 1, _jelly_reward_theme, data.chests, reduced_motion,
		int(_round_result.get("chest_tier", 0)))
	return _jelly_reward_saved


func _settle_jelly_round() -> bool:
	if not _is_jelly_mode() or not is_instance_valid(_active_jelly()):
		return true
	_jelly_settling = true
	_active_jelly().cancel_input()
	_active_jelly().game.finish_round()
	if _mode_id == "word_jelly" and _word_jelly.game.stage_run != null:
		if not _word_jelly.game.settle_stage_finish():
			_jelly_settling = false
			_announce_status(_word_jelly.game.error)
			return false
	_jelly_settling = false
	var reward_saved: bool = _save_jelly_round_reward()
	if not reward_saved or _jelly_rewards._save_failed or _jelly_rewards._unsaved_index >= 0:
		_hide_mode_menu(false, false)
		_stop_round_end()
		_show_jelly_rewards()
		_announce_status("Your treasure is waiting to be saved. Choose Retry save.")
		return false
	return true


func _replay_jelly() -> void:
	if _campaign != null and _campaign.settling:
		return
	if not _is_jelly_mode() or _active_jelly().game.phase != "finished" or _rebuilding \
			or _round_end_active() or _page_hidden \
			or collection_page.visible or _mode_menu_open():
		return
	_controller_holding_jelly_chest = false
	if not _settle_completed_round_rewards():
		return
	_coin_flight.sync(coin_wallet.balance)
	if new_round(-1, false, "", _mode_id, "", false):
		audio.interact(model.theme_id)
		_default_focus().grab_focus()


func _show_jelly_rewards() -> void:
	if not _is_jelly_mode() or _round_end_active() or collection_page.visible or _page_hidden:
		return
	if int(_round_result.get("chest_count", 0)) > 0:
		_save_jelly_round_reward()
	elif _jelly_round_ended():
		_jelly_rewards.configure_empty_result(_round_id, data.chests, reduced_motion)
	elif not _jelly_rewards.configure_saved(data.chests, reduced_motion) and not _jelly_rewards.has_pending():
		return
	_jelly_rewards.set_result_context(_round_result if _active_jelly().game.phase == "finished" else {}, _round_id)
	_jelly_rewards.set_companion(_jelly_reward_theme, growth.age)
	_stop_controller_actions()
	_controller_accept_needs_release = _controller_accept_is_pressed()
	_active_jelly().cancel_input()
	audio.halt()
	_jelly_rewards_shown = true
	_refresh()
	_default_focus().grab_focus()


func _hide_jelly_rewards() -> void:
	if _jelly_round_ended():
		_show_mode_menu()
		return
	_coin_flight.sync(coin_wallet.balance)
	_jelly_rewards.pause()
	_controller_holding_jelly_chest = false
	_jelly_rewards_shown = false
	# A restored reward batch precedes a fresh board.
	if _jelly_rewards.has_pending():
		_show_mode_menu()
	else:
		_refresh()
	_publish_jelly_rewards(_jelly_rewards.snapshot())
	_default_focus().grab_focus()


func _jelly_round_ended() -> bool:
	return _is_jelly_mode() and not _round_result.is_empty() and _active_jelly().game.phase == "finished"


func _settlement_dialog_open() -> bool:
	return is_instance_valid(_settlement_dialog) and _settlement_dialog.is_visible_in_tree()


func _sync_settlement_dialog() -> void:
	if not is_instance_valid(_settlement_dialog):
		return
	if _round_end_active():
		_settlement_dialog.close()
		return
	var content: Control = null
	var has_chest: bool = false
	var title: String = "Round complete"
	if _is_jelly_mode() and _jelly_rewards_shown:
		content = _jelly_rewards
		# Restored treasure has no current-round result, but still belongs in
		# the modal above a paused board rather than the retired treasure page.
		has_chest = not _jelly_rewards._cards.is_empty()
		title = "Your treasure"
		if _jelly_round_ended():
			has_chest = int(_round_result.get("chest_count", 0)) > 0
			title = "Game over" if str(_round_result.get("reason", "")) in ["danger", "timeout"] else "Round complete"
			if _round_result.has("campaign"):
				title = "Stage %d cleared!" % int(_round_result.campaign.number) if _round_result.campaign.outcome == "cleared" \
					else "Time's up" if _round_result.campaign.outcome == "timeout" else "Challenge complete" \
					if _round_result.campaign.kind == "challenge" else "Try again"
	if content != null and not _mode_menu_open() and not collection_page.visible and not _page_hidden and not _rebuilding:
		if _settlement_dialog._room != content or content.get_parent() != _settlement_dialog.panel \
			or _settlement_dialog._has_chest != has_chest or _settlement_dialog._palette.get("id", "") != model.theme_id \
			or _settlement_dialog._reduced_motion != reduced_motion or _settlement_dialog._title != title:
			_settlement_dialog.configure(content, Data.theme(model.theme_id), reduced_motion, has_chest, title)
		content.show()
		_settlement_dialog.open(true)
	else:
		_settlement_dialog.close()
	if is_instance_valid(_coin_flight):
		_coin_flight.z_index = 95 if _settlement_dialog_open() else 85
	_sync_music_filter()


func _restore_jelly_reward_host() -> void:
	_settlement_dialog.close()
	if _jelly_rewards.get_parent() != _jelly_rewards_parent:
		_jelly_rewards.reparent(_jelly_rewards_parent, false)
	_coin_flight.z_index = 85


func _publish_jelly(state: Dictionary, source_mode: String = "") -> void:
	if _host == null or (not source_mode.is_empty() and source_mode != _mode_id):
		return
	if _mode_id == "word_jelly" and _word_jelly._publish_lean():
		return
	var value: Dictionary = state.duplicate()
	value.merge(_jelly_publication_overrides(state, source_mode), true)
	_host.jellyStatus(JSON.stringify(value))


func _publish_active_jelly() -> void:
	if _host == null:
		return
	var view = _active_jelly()
	if _mode_id == "word_jelly" and view._publish_lean():
		return
	_publish_jelly(view.snapshot())


func _jelly_publication_status(source_mode: String = "") -> Dictionary:
	if _host == null or (not source_mode.is_empty() and source_mode != _mode_id):
		return {}
	var view = _active_jelly()
	return {
		"schema": 1, "diagnostics": false, "mode": _mode_id, "round_id": _round_id,
		"visible": _jelly_publication_visible(), "phase": view.game.phase,
		"paused": view._paused, "pause": {"active": _jelly_pause_open()},
		"error": view.game.error,
		"campaign_map": {"visible": _campaign != null and _campaign.is_open()},
	}


func _jelly_publication_visible() -> bool:
	return _is_jelly_mode() and _active_jelly().is_visible_in_tree() and not _jelly_rewards_shown \
		and not collection_page.visible and not _page_hidden \
		and not _mode_menu_open() and not (_campaign != null and _campaign.is_open())


func _publish_serialized_jelly(serialized: String, source_mode: String = "") -> void:
	if _host == null or (not source_mode.is_empty() and source_mode != _mode_id):
		return
	_host.jellyStatus(serialized)


func _jelly_publication_overrides(state: Dictionary, source_mode: String = "") -> Dictionary:
	if _host == null or (not source_mode.is_empty() and source_mode != _mode_id):
		return {}
	return {
		"visible": _jelly_publication_visible(),
		"mode": _mode_id,
		"round_id": _round_id,
		"finish_confirmation": _finish_confirmation.snapshot() if is_instance_valid(_finish_confirmation) else {"visible": false},
		"pause_button": state.get("finish", {}).duplicate(true),
		"pause_menu": {"visible": false, "retired": true},
		"pause": {"active": _jelly_pause_open(), "shade_visible": _jelly_pause_shade.is_visible_in_tree()},
		"campaign_map": _campaign.snapshot() if _campaign != null else {"visible": false},
		"game_over": _settlement_dialog.snapshot() if is_instance_valid(_settlement_dialog) else {"visible": false},
		"game_over_sequence": _round_end.snapshot() if is_instance_valid(_round_end) else {"active": false},
	}


func _publish_jelly_rewards(state: Dictionary) -> void:
	# Saving or opening a chest can disable the focused action or rebuild it.
	if _settlement_dialog_open() and not _jelly_rewards._paused and not _valid_focus(get_viewport().gui_get_focus_owner()):
		_default_focus().grab_focus()
	if _host != null:
		var value: Dictionary = state.duplicate(true)
		value["visible"] = _is_jelly_mode() and _jelly_rewards_shown and not collection_page.visible and not _page_hidden and not _mode_menu_open()
		value["mode"] = _mode_id
		value["game_over"] = _settlement_dialog.snapshot() if is_instance_valid(_settlement_dialog) else {"visible": false}
		_host.jellyRewardStatus(JSON.stringify(value))


func _react_to_gameplay(correct: bool) -> void:
	if collection_page.visible or _page_hidden:
		return
	duck.react_gameplay(correct)


func _pop_chest_audio(action: String, theme_id: String, progress: float) -> void:
	if action == "stop":
		audio.stop_chest_performance()
	elif action in ["cancel", "release"]:
		audio.stop_chest_charge()
	elif action == "finish":
		audio.finish_chest_motion()
	elif _is_jelly_mode() and _jelly_rewards_shown and not _page_hidden and not collection_page.visible:
		match action:
			"prepare":
				audio.interact(theme_id)
				audio.stop_voice()
				audio.prepare_chest(theme_id)
			"charge": audio.set_chest_charge(progress)
			"tension": audio.set_chest_tension(progress)
			"reward": audio.chest_reward(theme_id, progress > 0.0)


func _reward_confetti_allowed() -> bool:
	return is_visible_in_tree() and not _page_hidden and not _rebuilding \
		and is_instance_valid(collection_page) and not collection_page.visible and not _mode_menu_open() \
		and not _finish_confirmation_open() and not _jelly_pause_open() and not (is_instance_valid(_vocabulary_prompt) and _vocabulary_prompt.visible)


func _sync_reward_confetti() -> void:
	if not is_instance_valid(_reward_confetti):
		return
	var reading_rect := Rect2()
	if _mode_id == "word_jelly" and _jelly_rewards_shown and _settlement_dialog_open() \
		and _round_result.get("campaign", {}).get("kind") == "challenge":
		reading_rect = _settlement_dialog.panel.get_global_rect()
	_reward_confetti.set_reading_rect(reading_rect)
	if reduced_motion and _reward_confetti.is_active():
		_reward_confetti.clear()
	_reward_confetti.set_paused(reduced_motion or not _reward_confetti_allowed())


func _clear_reward_confetti() -> void:
	_confetti_reward_keys.clear()
	if is_instance_valid(_reward_confetti):
		_reward_confetti.clear()


func _request_word_jelly_stage_confetti() -> void:
	if reduced_motion or _round_id.is_empty() or _word_jelly_stages.words.is_empty() \
		or not _word_jelly_stages.remaining.is_empty() or not _reward_confetti_allowed():
		return
	var key: String = "%s:word_jelly:stage:%d" % [_round_id, _word_jelly_stages.number]
	if _confetti_reward_keys.has(key):
		return
	_confetti_reward_keys[key] = true
	_sync_reward_confetti()
	_reward_confetti.burst_small(key)


func _refresh() -> void:
	if _rebuilding:
		return
	var theme_key: String = model.theme_id + ":growth_garden"
	var theme_changed: bool = _learning_theme_key != theme_key
	if theme_changed:
		_learning_theme_key = theme_key
		_active_palette = Data.theme(model.theme_id)
		_mode_panel.apply_learning_palette(_active_palette)
		audio.prepare_chest(model.theme_id)
	var palette: Dictionary = _active_palette
	_background.color = Style.PAPER.lerp(palette.background, 0.16)
	if theme_changed:
		collection_page.add_theme_stylebox_override("panel", Style.box(_background.color, Color.TRANSPARENT, 0, 0))
	_mode_panel.configure_theme(model.theme_id, false, _journey_save_failed)
	var mode_changed: bool = theme_changed or _styled_mode_id != _mode_id
	var current_mode_button: Button = _mode_panel.button_for_mode(_mode_id) if _home_can_continue() else null
	for button: Button in _mode_buttons:
		button.set_pressed_no_signal(button == current_mode_button)
		button.disabled = false
		if mode_changed:
			Style.quiet_button(button, palette.accent)
			button.add_theme_font_size_override("font_size", 16)
	if mode_changed:
		_fit_mode_buttons()
	if theme_changed:
		var jelly_palette: Dictionary = palette
		if _is_jelly_mode() and _word_jelly.game.phase == "finished" and not _jelly_reward_theme.is_empty():
			jelly_palette = Data.theme(_jelly_reward_theme)
		_word_jelly.apply_theme(jelly_palette, data.chests)
		Style.square_icon_button(_collection_back, palette.accent)
		Style.button(_storage_retry_button, palette.accent)
	if mode_changed:
		_styled_mode_id = _mode_id
	var playing: bool = model.phase in ["waiting", "matching", "feedback"]
	_storage_retry_button.add_theme_font_size_override("font_size", 16)
	_storage_retry_button.text = "Retry rewards" if _save_error else "Retry saving"
	_storage_retry_button.set("accessibility_description", coin_wallet.error if not coin_wallet.error.is_empty() else medal_progress.error if _save_error else growth.error)
	_storage_retry_button.visible = (_save_error or _journey_save_failed or _growth_save_failed or not coin_wallet.ready or not coin_wallet.error.is_empty())
	if _campaign != null and (not _campaign.error.is_empty() or _word_jelly.game.stage_ending() and not _word_jelly.game.error.is_empty()):
		_storage_retry_button.visible = true
		_storage_retry_button.set("accessibility_description",
			_campaign.error if not _campaign.error.is_empty() else _word_jelly.game.error)
	_refresh_growth()
	_refresh_home_storage_recovery()
	_word_jelly.visible = playing and _mode_id == "word_jelly" and not collection_page.visible
	_jelly_rewards.visible = playing and _is_jelly_mode() and not collection_page.visible and _jelly_rewards_shown
	_sync_jelly()
	_message.hide()
	_sync_reward_confetti()
	if playing and _mode_id == "word_jelly":
		_message.text = "Build words and match their pictures. Merge the same word to add its levels, up to Lv9. Tap merged jellies to collect."
	_sync_settlement_dialog()
	if _host != null:
		_host.background("#" + palette.background.to_html(false), "#" + palette.accent.to_html(false), "#" + palette.light.to_html(false), model.theme_id)
	if _save_error:
		_message.text = "Rewards are unavailable. You can keep practising." if playing else "Reward progress: " + medal_progress.error
	elif _journey_save_failed and playing:
		_message.text = "Your preferences could not be saved. Choose Retry saving."
	_sync_growth_load_notice()
	if _jelly_pause_open():
		_announce_status("Paused. Resume when you are ready.")
	elif _finish_confirmation_open():
		_announce_status("Finish this round? Keep playing, or Finish to see your score. Your collected rewards will be kept.")
	elif collection_page.visible:
		_announce_collection_state()
	else:
		_announce_status(_message.text)
	if _host != null:
		_host.selectionStatus("")
	var blocked_controls: Dictionary = _collection_focus_modes
	for control in blocked_controls:
		if is_instance_valid(control):
			control.focus_mode = Control.FOCUS_NONE
	for control in _mode_menu_focus_modes:
		if is_instance_valid(control):
			control.focus_mode = Control.FOCUS_NONE
	for control in _finish_confirmation_focus_modes:
		if is_instance_valid(control):
			control.focus_mode = Control.FOCUS_NONE
	for control in _jelly_pause_focus_modes:
		if is_instance_valid(control):
			control.focus_mode = Control.FOCUS_NONE
	_settlement_dialog._layout()
	_fit_mode_buttons.call_deferred()
	if theme_changed:
		_layout_collection.call_deferred()
	_update_duck()
	_refresh_controller_focus()


func _hear_word(word: Dictionary) -> void:
	if collection_page.visible:
		return
	audio.interact(model.theme_id)
	audio.stop_pair_feedback()
	audio.say("res://" + word.audio)
	duck.react("curious")
	_announce_status(str(word.text) + ". Look at the picture and say the word.")


func _refresh_controller_focus() -> void:
	if not _controller_mode or collection_page.visible:
		return
	if _finish_confirmation_open() or _jelly_pause_open():
		if not _valid_focus(get_viewport().gui_get_focus_owner()):
			_default_focus().grab_focus()
		return
	if _mode_menu_open():
		if not _valid_focus(get_viewport().gui_get_focus_owner()):
			_default_focus().grab_focus()
		return
	if not _valid_focus(get_viewport().gui_get_focus_owner()):
		_default_focus().grab_focus()


func _layout() -> void:
	if _main_column == null:
		return
	_cancel_collection_rails()
	_fit_mode_buttons.call_deferred()
	_message.hide()
	_sync_growth_load_notice()
	_layout_collection()
	_settlement_dialog._layout()
	_update_duck()
	_fit_content.call_deferred()


func _short_game_header() -> bool:
	var height: float = size.y * Style.ui_scale(self)
	return _is_jelly_mode() and height <= 440


func _stacked_game_header() -> bool:
	var width: float = size.x * Style.ui_scale(self)
	return width < 520 or (width < 600 and not _short_game_header())


func _fit_content() -> void:
	if _content_margins != null:
		var scale: float = Style.ui_scale(self)
		var short_header: bool = _short_game_header()
		for edge in ["top", "bottom"]:
			_content_margins.add_theme_constant_override("margin_" + edge, ceili((4 if short_header else 12) / scale))
		for edge in ["left", "right"]:
			_content_margins.add_theme_constant_override("margin_" + edge, ceili(12 / scale))
		var area: Vector2 = size * scale
		area.x = minf(area.x, GAME_AREA_MAX_SIZE.x)
		if area.x >= GAME_AREA_DESKTOP_WIDTH:
			if size.x >= size.y:
				area.y = minf(area.y, 1040.0)
		# Explicit sizing also lets containers shrink after transient child minima change.
		_content_margins.size = area / scale
		_content_margins.position = ((size - _content_margins.size) * 0.5).max(Vector2.ZERO)


func _fit_mode_buttons() -> void:
	var css_scale: float = Style.ui_scale(self)
	var short_header: bool = _short_game_header()
	_header_spacer.show()
	var gap: int = ceili((4 if short_header or size.x * css_scale < 360 else 8) / css_scale)
	_main_column.add_theme_constant_override("separation", gap)
	_header.custom_minimum_size.y = ceilf((88 if _stacked_game_header() else 44 if short_header else 56) / css_scale)
	_toolbar.add_theme_constant_override("separation", gap)
	_toolbar.custom_minimum_size.x = 0.0
	_header_duck_slot.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var accent: Color = _active_palette.get("accent", Style.GOOD)
	var heading_focus: int = _mode_heading_button.focus_mode
	Style.square_icon_button(_mode_heading_button, accent)
	_mode_heading_button.focus_mode = heading_focus
	_mode_heading_button.custom_minimum_size = Vector2.ZERO
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var surface := _mode_heading_button.get_theme_stylebox(state) as StyleBoxFlat
		if surface != null:
			surface.set_content_margin_all(6.0 / css_scale)
	_mode_heading_button.set("accessibility_name", "Home. Return to Pip's world home")
	_mode_heading.text = _game_heading_text()
	_mode_heading.add_theme_font_size_override("font_size", ceili((20 if size.x * css_scale >= 680 else 16) / css_scale))
	_layout_game_heading()
	_mode_panel.configure(_mode_id if _home_can_continue() else "", audio.muted if audio != null else false, reduced_motion)
	_mode_panel.configure_growth(growth.snapshot())
	_mode_panel.coin_counter.available = coin_wallet.ready and coin_wallet.error.is_empty()
	_mode_panel.set_home_coins(coin_wallet.balance)
	_layout_mode_menu()
	_layout_mode_menu.call_deferred()
	var compact_retry: bool = size.x * css_scale < 680
	_storage_retry_button.text = "Retry" if compact_retry else "Retry rewards" if _save_error else "Retry saving"
	_set_accessibility_name(_storage_retry_button, "Retry rewards" if _save_error else "Retry saving")
	_storage_retry_button.custom_minimum_size = Vector2(52 if compact_retry else 96, 44) / css_scale
	_storage_retry_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_storage_retry_button.add_theme_font_size_override("font_size", ceili(14 / css_scale))
	_style_growth_progress()
	_layout_game_heading()
	# Retry text and the Pip cluster can shrink after the header first expands.
	_content_margins.queue_sort.call_deferred()


func _layout_game_heading() -> void:
	if _growth_button == null or _storage_retry_button == null:
		return
	var scale: float = Style.ui_scale(self)
	var stacked: bool = _stacked_game_header()
	var short_header: bool = _short_game_header()
	var row: float = (44.0 if stacked or short_header else 56.0) / scale
	var gap: float = (8.0 if size.x * scale < 680 else 16.0) / scale
	var pip_side: float = (44.0 if stacked or short_header else 56.0) / scale
	var profile_width: float = (120.0 if short_header else 132.0 if stacked else 140.0) / scale
	_header_duck_slot.position = Vector2.ZERO
	_header_duck_slot.size = Vector2(profile_width, row)
	_header_duck_art_slot.position = Vector2(0, (row - pip_side) * 0.5)
	_header_duck_art_slot.size = Vector2.ONE * pip_side
	_growth_button.position = Vector2(pip_side + 6.0 / scale, (row - 44.0 / scale) * 0.5)
	_growth_button.size = Vector2(profile_width - _growth_button.position.x, 44.0 / scale)
	_layout_coin_counter()
	_toolbar.reset_size()
	_toolbar.position = Vector2(_header.size.x - _toolbar.size.x, 44.0 / scale) if stacked else Vector2(_coin_counter.position.x - gap - _toolbar.size.x, (row - _toolbar.size.y) * 0.5)
	var right: float = _toolbar.position.x - gap if _toolbar.get_minimum_size().x > 0.0 else _header.size.x if stacked else _coin_counter.position.x - gap
	if _is_jelly_mode() and is_instance_valid(_word_jelly) and _word_jelly.has_header_chest():
		var dock_size: Vector2 = Vector2.ONE * 44.0 / scale
		var dock_x: float = (profile_width + _coin_counter.position.x - dock_size.x) * 0.5 if stacked else right - dock_size.x
		_word_jelly._header_chest_host.position = Vector2(dock_x, (row - dock_size.y) * 0.5)
		_word_jelly._header_chest_host.size = dock_size
		_word_jelly.layout_header_chest()
		if not stacked:
			right = dock_x - gap
	if _storage_retry_button.visible:
		_storage_retry_button.reset_size()
		_storage_retry_button.position = Vector2(right - _storage_retry_button.size.x, (44.0 if stacked else 0.0) / scale + (row - _storage_retry_button.size.y) * 0.5)
		right = _storage_retry_button.position.x - gap
	var left: float = 0.0 if stacked else profile_width + gap
	_header_spacer.position = Vector2(left, 44.0 / scale if stacked else 0.0)
	_header_spacer.size = Vector2(maxf(0.0, right - left), row)
	_mode_heading_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_mode_heading_button.size = Vector2.ONE * 44.0 / scale
	_mode_heading_button.position = Vector2(0, (row - 44.0 / scale) * 0.5)
	_mode_heading_button.show()
	_mode_heading.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_mode_heading.position = Vector2(50.0 / scale, 0)
	_mode_heading.size = Vector2(maxf(0, _header_spacer.size.x - 50.0 / scale), row)
	_mode_heading.clip_text = true
	_mode_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if stacked else HORIZONTAL_ALIGNMENT_CENTER


func _layout_coin_counter() -> void:
	var scale: float = Style.ui_scale(self)
	var row: float = (44.0 if _stacked_game_header() or _short_game_header() else 56.0) / scale
	_coin_counter.position = Vector2(maxf(0.0, _header.size.x - _coin_counter.size.x), (row - _coin_counter.size.y) * 0.5)
	_coin_counter.queue_redraw()


func _layout_mode_menu() -> void:
	var css_scale: float = Style.ui_scale(self)
	_mode_panel.fit(size, css_scale)
	_mode_panel.position = Vector2.ZERO
	_publish_library.call_deferred()


func _publish_library() -> void:
	if _host == null:
		return
	var value := JSON.stringify(_mode_panel.snapshot())
	if value != _library_published:
		_library_published = value
		_host.libraryStatus(value)


func _style_header_action(button: Button, accent: Color) -> void:
	Style.square_icon_button(button, accent)
	var scale: float = Style.ui_scale(self)
	var radius: int = ceili(12 / scale)
	button.add_theme_stylebox_override("normal", Style.box(accent.lightened(0.94), Color.TRANSPARENT, radius, 0))
	button.add_theme_stylebox_override("disabled", Style.box(Style.SOFT, Color.TRANSPARENT, radius, 0))


func _layout_collection() -> void:
	if not is_instance_valid(_age_catalog):
		return
	var scale: float = Style.ui_scale(self)
	var compact: bool = size.y * scale < 500
	_growth_summary.visible = not compact
	_age_notice.visible = not compact
	_age_catalog.meaning_label.visible = not compact or _age_catalog.meaning_label.text != "Tap a word to hear it."
	var padding: int = ceili((8 if compact else 14) / scale)
	for edge in ["left", "right"]:
		_collection_margins.add_theme_constant_override("margin_" + edge, maxi(padding, roundi((size.x - 1000 / scale) * 0.5)))
	for edge in ["top", "bottom"]:
		_collection_margins.add_theme_constant_override("margin_" + edge, padding)
	_collection_column.add_theme_constant_override("separation", ceili(8 / scale))
	_collection_header.add_theme_constant_override("separation", ceili(8 / scale))
	_collection_title.add_theme_font_size_override("font_size", ceili(21 / scale))
	_growth_summary.add_theme_font_size_override("font_size", ceili(13 / scale))
	_growth_summary.add_theme_color_override("font_color", Style.MUTED)
	_age_notice.add_theme_font_size_override("font_size", ceili(12 / scale))
	_age_notice.add_theme_color_override("font_color", Style.MUTED)
	_age_scroll.custom_minimum_size.y = ceilf(44 / scale)
	_age_navigation.add_theme_constant_override("separation", ceili(4 / scale))
	for arrow in [_age_previous, _age_next]:
		Style.square_icon_button(arrow, Style.GOOD)
	_age_row.add_theme_constant_override("separation", ceili(6 / scale))
	for button in _age_buttons.values():
		button.custom_minimum_size = Vector2(48, 44) / scale
	_style_age_buttons()
	Style.square_icon_button(_collection_back, Style.GOOD)
	_refresh_age_navigation.call_deferred()


func _style_age_buttons() -> void:
	if _age_buttons.is_empty():
		return
	var scale: float = Style.ui_scale(self)
	for id in _age_buttons:
		var button: Button = _age_buttons[id]
		var selected: bool = int(id) == _catalog_age
		var locked_preview: bool = int(id) > growth.learning_age()
		Style.action_button(button, Style.GOOD, selected)
		button.custom_minimum_size = Vector2(48, 44) / scale
		button.add_theme_font_size_override("font_size", ceili(14 / scale))
		if locked_preview and not selected:
			button.add_theme_color_override("font_color", Style.MUTED)


func choose_theme(id: String) -> void:
	if not model.set_theme(id):
		return
	_preferred_theme = id
	_save_journey()
	if _mode_menu_open():
		_announce_status(str(Data.theme(id).name) + " theme selected." + (" Changes not saved. Tap a theme to retry." if _journey_save_failed else ""))
	if collection_page.visible:
		_refresh_collection()
		_announce_collection_state()
	duck.react("happy")
	audio.interact(model.theme_id)


func set_reduced_motion(value: bool) -> void:
	reduced_motion = value
	_sync_reward_confetti()
	WordArt.set_reduced_motion(value)
	if _host != null:
		_host.presentationSettings(value, audio.muted)
	_word_jelly.set_reduced_motion(value)
	if _campaign != null and _campaign.is_open():
		_campaign.set_reduced_motion(value)
	_jelly_backdrop.set_reduced_motion(value)
	if is_instance_valid(_screen_veil):
		_screen_veil.set_reduced_motion(value)
	_jelly_rewards.set_reduced_motion(value)
	if duck != null:
		duck.set_reduced_motion(value)
	if not data.words.is_empty():
		_refresh()


func _credit_coins(id: String, tier: int) -> Dictionary:
	if not coin_wallet.ready or not coin_wallet.error.is_empty():
		coin_wallet.load_state()
	var result: Dictionary = coin_wallet.credit(id, tier)
	_update_coin_credit_status(result)
	return result


func _chest_reward(id: String) -> Dictionary:
	return coin_wallet.chest_reward(id)


func _reserve_chest_reward(id: String, tier: int) -> Dictionary:
	if not coin_wallet.ready or not coin_wallet.error.is_empty():
		coin_wallet.load_state()
	var pip_level: int = growth.level
	if not coin_wallet.has_chest_reward_context(id):
		if not growth.ready:
			_growth_save_failed = not growth.load_state()
			if not growth.ready:
				return {"ok": false, "reward": {}, "error": "Load Pip's learning progress before saving this chest reward."}
		pip_level = growth.level
	var result: Dictionary = coin_wallet.reserve_chest(id, tier, pip_level)
	_coin_counter.available = coin_wallet.ready and bool(result.get("ok", false))
	_coin_counter._update_description()
	_coin_counter.queue_redraw()
	return result


func _credit_chest_coins(id: String, tier: int) -> Dictionary:
	var reserved: Dictionary = _reserve_chest_reward(id, tier)
	if not bool(reserved.get("ok", false)):
		return {"ok": false, "duplicate": false, "amount": 0, "balance": coin_wallet.balance,
			"error": str(reserved.get("error", "This chest reward could not be saved."))}
	var result: Dictionary = coin_wallet.credit_chest(id, tier, int(reserved.reward.pip_level))
	_update_coin_credit_status(result)
	return result


func _update_coin_credit_status(result: Dictionary) -> void:
	_coin_counter.available = coin_wallet.ready and bool(result.ok)
	_coin_counter._update_description()
	_coin_counter.queue_redraw()
	if result.ok and result.duplicate and not _coin_flight.snapshot().active \
		and not _jelly_rewards_shown:
		_coin_flight.sync(coin_wallet.balance)


func _present_room_coins(id: String, reward: Dictionary, origin: Vector2, animate: bool) -> void:
	_present_coins(id, reward, origin, animate)


func _present_coins(id: String, reward: Dictionary, origin: Vector2, animate: bool = true) -> void:
	if animate and not _page_hidden and not collection_page.visible and not _mode_menu_open():
		_coin_flight.reduced_motion = reduced_motion
		_coin_flight.present(id, reward, origin, true)
	else:
		_coin_flight.sync(coin_wallet.balance)
	if int(reward.get("amount", 0)) > 0:
		_announce_status(("%d star-weighted clear coins. Total: %d coins." if id.ends_with(":stage-clear")
			else "%d coins from your chest. Total: %d coins.") % [reward.amount, coin_wallet.balance])


func _retry_reward_save() -> void:
	if not _save_error or collection_page.visible:
		return
	if not _progress_ready:
		_load_collected_rewards()
		if _progress_ready:
			_build_collection()
		_refresh()
	if not _valid_focus(get_viewport().gui_get_focus_owner()):
		_default_focus().grab_focus()


func on_page_hidden() -> void:
	if is_instance_valid(_jelly_pause_button):
		_jelly_pause_button.cancel_pull(true)
	if is_instance_valid(_finish_confirmation):
		_finish_confirmation.cancel_input()
	_reward_confetti.set_paused(true)
	_coin_flight.sync(coin_wallet.balance)
	audio.stop_ui_click()
	_mode_panel.pip.set_idle_paused(true)
	_mode_panel.scroll.cancel_drag()
	_mode_panel.finish_previews()
	if is_instance_valid(_jelly_rewards):
		_jelly_rewards.pause()
		_word_jelly.pause(true, _jelly_pause_open())
	if not _page_hidden:
		_resume_music_after_background = audio.active and audio.music.playing and not audio.muted
	_page_hidden = true
	_sync_jelly()
	_publish_jelly_rewards(_jelly_rewards.snapshot())
	_pointer_focus_active = false
	_proactive_touches.clear()
	_collection_multi_touch = false
	_cancel_collection_rails()
	_stop_controller_actions()
	audio.halt()
	duck.settle()
	duck.set_idle_paused(true)


func on_page_visible() -> void:
	if not _pending_vocabulary_round.is_empty() or _pending_vocabulary_stage:
		_resume_vocabulary_round.call_deferred()
	var resume_music: bool = _page_hidden and _resume_music_after_background
	_page_hidden = false
	_resume_music_after_background = false
	_sync_reward_confetti()
	duck.set_idle_paused(false)
	_mode_panel.pip.set_idle_paused(false)
	_mode_panel.resume_previews()
	_sync_jelly()
	if resume_music:
		_restore_mode_music()


func _restore_mode_music() -> void:
	# Building Home happens behind the Web loader; its first music belongs to
	# the accepted Enter gesture, after the host reveals the game.
	if OS.has_feature("web") and not _loading_revealed:
		return
	if _page_hidden or _jelly_pause_open() or _round_end_active() or (is_instance_valid(_vocabulary_prompt) and _vocabulary_prompt.visible):
		return
	# Resume the current room's music only. Interrupted words, quacks and reward
	# cues were cancelled on exit and must never replay when the page returns.
	audio.interact(model.theme_id)


func _notification(what: int) -> void:
	# Web focus/visibility is coordinated by the host; native desktop focus
	# loss must also cancel any unfinished chest gesture.
	var native_focus_out: bool = not OS.has_feature("web") and what == NOTIFICATION_APPLICATION_FOCUS_OUT
	var native_focus_in: bool = not OS.has_feature("web") and what == NOTIFICATION_APPLICATION_FOCUS_IN
	if (what == NOTIFICATION_APPLICATION_PAUSED or native_focus_out) and audio != null:
		on_page_hidden()
	elif (what == NOTIFICATION_APPLICATION_RESUMED or native_focus_in) and duck != null:
		on_page_visible()


func _observe_activity(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			_proactive_touches[event.index] = true
		else:
			_proactive_touches.erase(event.index)
		if _proactive_touches.size() > 1:
			_collection_multi_touch = true
			_cancel_collection_rails()
		elif _proactive_touches.is_empty():
			_collection_multi_touch = false
	var meaningful: bool = false
	if event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton:
		meaningful = event.is_pressed() and not event.is_echo()
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		meaningful = true
	elif event is InputEventMouseMotion:
		meaningful = event.button_mask != 0 and event.relative != Vector2.ZERO
	elif event is InputEventJoypadMotion:
		meaningful = absf(event.axis_value) > 0.3
	if meaningful and duck != null:
		duck.note_activity()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer_focus_active = event.pressed and not event.canceled
	elif event is InputEventScreenTouch:
		_pointer_focus_active = event.pressed and not event.canceled
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_pointer_focus_active = false
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) \
		or (event is InputEventScreenTouch and event.pressed):
		_navigation_focus_active = false
		if _is_jelly_mode() and is_instance_valid(_active_jelly()):
			var view = _active_jelly()
			if view._tiles.values().has(get_viewport().gui_get_focus_owner()):
				view.grab_focus()
	elif event is InputEventKey and event.pressed and not event.echo:
		var entering_navigation: bool = not _navigation_focus_active
		_navigation_focus_active = true
		# A pointer-started board keeps a neutral focus anchor until navigation
		# begins. Promote it once; later Tab cycles must reach older jellies too.
		if entering_navigation and _is_jelly_mode() and is_instance_valid(_active_jelly()) and _active_jelly().has_focus():
			for action: String in ["ui_focus_next", "ui_focus_prev", "ui_left", "ui_right", "ui_up", "ui_down"]:
				if event.is_action_pressed(action):
					_default_focus().grab_focus()
					get_viewport().set_input_as_handled()
					break


func _input(event: InputEvent) -> void:
	if _campaign != null and _campaign.is_open() and not _vocabulary_prompt.visible and not collection_page.visible:
		var upgrade_accept: bool = (event is InputEventKey and event.is_action("ui_accept")) \
			or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A)
		if upgrade_accept and (_controller_holding_upgrade or _upgrade_charge_focused()):
			if event.is_pressed():
				if not event.is_echo() and not _controller_holding_upgrade and not _page_hidden:
					if event is InputEventJoypadButton:
						if not _controller_accept_needs_release:
							_controller_accept_needs_release = true
							_controller_accept()
					else:
						_controller_accept()
			else:
				_cancel_upgrade_charging()
				if event is InputEventJoypadButton:
					_controller_accept_needs_release = false
			get_viewport().set_input_as_handled()
			return
		if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A:
			return
		if event.is_action_pressed("ui_cancel"):
			_cancel_upgrade_charging()
			_campaign._home()
			get_viewport().set_input_as_handled()
		return
	if _jelly_pause_open():
		if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P) \
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
			_resume_jelly()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev"):
			_jelly_pause_button.grab_focus()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventJoypadButton:
			if event.button_index == JOY_BUTTON_A:
				if not event.pressed:
					_controller_accept_needs_release = false
				elif not _controller_accept_needs_release and not _page_hidden:
					_controller_accept()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.echo and event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P and _jelly_interaction_allowed():
		_pause_jelly()
		get_viewport().set_input_as_handled()
		return
	if _round_end_active() and _round_end.is_visible_in_tree():
		get_viewport().set_input_as_handled()
		return
	if _settlement_dialog_open():
		if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_B and event.pressed):
			if _is_jelly_mode() and _jelly_rewards_shown and _jelly_rewards._result_context.is_empty():
				_controller_back()
			_stop_controller_actions()
			_on_input_canceled()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey:
			for action: String in ["ui_left", "ui_right", "ui_up", "ui_down"]:
				if event.is_action_pressed(action):
					_move_focus({"ui_left": Vector2.LEFT, "ui_right": Vector2.RIGHT,
						"ui_up": Vector2.UP, "ui_down": Vector2.DOWN}[action])
					get_viewport().set_input_as_handled()
					return
		if event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev"):
			var controls: Array[Control] = _focus_candidates()
			if not controls.is_empty():
				var index: int = controls.find(get_viewport().gui_get_focus_owner())
				var direction: int = -1 if event.is_action_pressed("ui_focus_prev") else 1
				controls[posmod(index + direction, controls.size())].grab_focus()
			get_viewport().set_input_as_handled()
			return
		if (event is InputEventKey and event.is_action_pressed("ui_accept") and event.echo) \
			or (event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_B]):
			get_viewport().set_input_as_handled()
			return
	if _finish_confirmation_open():
		if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_B and event.pressed):
			_cancel_jelly_finish()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.is_action_pressed("ui_accept") and event.echo:
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev"):
			var target: Button = _finish_confirmation.finish_button if get_viewport().gui_get_focus_owner() == _finish_confirmation.keep_playing_button else _finish_confirmation.keep_playing_button
			target.grab_focus()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_B]:
			get_viewport().set_input_as_handled()
			return
	if _mode_menu_open():
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			return
		if event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START]:
			get_viewport().set_input_as_handled()
			return
	# Handle mapped controller events before GUI defaults can activate or move focus.
	if event is InputEventJoypadButton:
		if event.pressed:
			_enter_controller_mode()
		if event.button_index == JOY_BUTTON_A:
			if event.pressed:
				if not _controller_accept_needs_release:
					_controller_accept()
			elif _controller_holding_upgrade:
				_controller_accept_needs_release = false
				_cancel_upgrade_charging()
			elif _controller_holding_jelly_chest:
				_controller_accept_needs_release = false
				_controller_holding_jelly_chest = false
				_jelly_rewards.end_hold()
			else:
				_controller_accept_needs_release = false
			get_viewport().set_input_as_handled()
		elif event.pressed and event.button_index == JOY_BUTTON_B:
			_controller_back()
			get_viewport().set_input_as_handled()
		elif event.pressed and event.button_index in [JOY_BUTTON_Y, JOY_BUTTON_START]:
			_toggle_collection()
			get_viewport().set_input_as_handled()
		elif event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			_cycle_theme(-1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
			get_viewport().set_input_as_handled()
		elif event.button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
			_controller_dpad = Vector2(
				int(Input.is_joy_button_pressed(event.device, JOY_BUTTON_DPAD_RIGHT)) - int(Input.is_joy_button_pressed(event.device, JOY_BUTTON_DPAD_LEFT)),
				int(Input.is_joy_button_pressed(event.device, JOY_BUTTON_DPAD_DOWN)) - int(Input.is_joy_button_pressed(event.device, JOY_BUTTON_DPAD_UP)))
			_update_controller_navigation()
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		if absf(event.axis_value) >= 0.55:
			_enter_controller_mode()
		if event.axis == JOY_AXIS_LEFT_X:
			_controller_stick.x = event.axis_value
		else:
			_controller_stick.y = event.axis_value
		_update_controller_navigation()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_controller_back()


func _enter_controller_mode() -> void:
	var entering_navigation: bool = not _navigation_focus_active
	_controller_mode = true
	_navigation_focus_active = true
	if not _valid_focus(get_viewport().gui_get_focus_owner()) \
		or (entering_navigation and _is_jelly_mode() and _active_jelly().has_focus()):
		_default_focus().grab_focus()


func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected:
		_stop_controller_actions()
		if Input.get_connected_joypads().is_empty():
			_controller_mode = false


func _stop_controller_actions() -> void:
	_cancel_upgrade_charging()
	if _campaign != null and is_instance_valid(_campaign.upgrades):
		_campaign.upgrades.cancel_press()
	_controller_stick = Vector2.ZERO
	_controller_dpad = Vector2.ZERO
	_controller_last_direction = Vector2.ZERO
	_controller_repeat_elapsed = 0.0
	if _controller_holding_jelly_chest:
		_controller_holding_jelly_chest = false
		_jelly_rewards.cancel_input()
	_controller_accept_needs_release = _controller_accept_is_pressed()


func _controller_accept_is_pressed() -> bool:
	if _host != null:
		# The Web controller's first native sample can arrive after the scene starts.
		return bool(_host.controllerAcceptHeld())
	var devices: Array = Input.get_connected_joypads()
	if not devices.has(0):
		devices.append(0)
	for device in devices:
		if Input.is_joy_button_pressed(int(device), JOY_BUTTON_A):
			return true
	return false


func _sync_controller_accept_startup() -> void:
	await get_tree().process_frame
	_controller_accept_needs_release = _controller_accept_is_pressed()


func _controller_accept() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if _upgrade_charge_focused():
		_campaign.upgrades.activate_primary_action()
		return
	if _jelly_rewards_shown and _is_jelly_mode() and _valid_focus(focused) and _jelly_rewards.is_chest_control(focused):
		_controller_holding_jelly_chest = true
		_jelly_rewards.begin_hold(focused)
		return
	if _valid_focus(focused) and focused is Button:
		(focused as Button).pressed.emit()
	else:
		_default_focus().grab_focus()


func _controller_back() -> void:
	if _jelly_pause_open():
		_resume_jelly()
		return
	if _finish_confirmation_open():
		_cancel_jelly_finish()
		return
	if _mode_menu_open():
		return
	if _controller_holding_jelly_chest:
		_controller_holding_jelly_chest = false
		_jelly_rewards.cancel_input()
		_controller_accept_needs_release = _controller_accept_is_pressed()
		return
	if collection_page.visible:
		_collection_back.pressed.emit()
	elif _is_jelly_mode():
		if _jelly_rewards_shown and _jelly_rewards._result_context.is_empty():
			_jelly_rewards._back.pressed.emit()
		else:
			_active_jelly().cancel_input()
			_toggle_mode_menu()


func _toggle_collection() -> void:
	if collection_page.visible:
		_collection_back.pressed.emit()
	else:
		collection_button.pressed.emit()


func _cycle_theme(step: int) -> void:
	if not _can_choose_world():
		return
	var index: int = Model.THEMES.find(model.theme_id)
	if index < 0:
		index = 0
	_play_ui_click()
	choose_theme(Model.THEMES[posmod(index + step, Model.THEMES.size())])


func _update_controller_navigation() -> void:
	var direction := Vector2.ZERO
	var movement: Vector2 = _controller_dpad if _controller_dpad != Vector2.ZERO else _controller_stick
	if absf(movement.x) >= 0.55 or absf(movement.y) >= 0.55:
		if absf(movement.x) > absf(movement.y):
			direction = Vector2.RIGHT if movement.x > 0.0 else Vector2.LEFT
		else:
			direction = Vector2.DOWN if movement.y > 0.0 else Vector2.UP
	if direction == Vector2.ZERO:
		_controller_last_direction = Vector2.ZERO
		_controller_repeat_elapsed = 0.0
	elif direction != _controller_last_direction:
		_controller_last_direction = direction
		_controller_repeat_elapsed = 0.0
		_move_focus(direction)


func _move_focus(direction: Vector2) -> void:
	var candidates: Array[Control] = _focus_candidates()
	if candidates.is_empty():
		return
	var current := get_viewport().gui_get_focus_owner()
	if not candidates.has(current):
		candidates[0].grab_focus()
		return
	var side: int = SIDE_LEFT if direction == Vector2.LEFT else SIDE_RIGHT if direction == Vector2.RIGHT else SIDE_TOP if direction == Vector2.UP else SIDE_BOTTOM
	var neighbor_path: NodePath = current.get_focus_neighbor(side)
	if not neighbor_path.is_empty():
		var neighbor := current.get_node_or_null(neighbor_path) as Control
		if candidates.has(neighbor):
			neighbor.grab_focus()
			return
	var current_center: Vector2 = _focus_center(current)
	var best: Control = null
	var best_score := INF
	for candidate in candidates:
		if candidate == current:
			continue
		var delta: Vector2 = _focus_center(candidate) - current_center
		if delta.dot(direction) <= 1.0:
			continue
		var score: float = absf(delta.cross(direction)) * 4.0 + delta.length()
		if score < best_score:
			best_score = score
			best = candidate
	if best != null:
		best.grab_focus()


func _focus_center(control: Control) -> Vector2:
	var center: Vector2 = control.get_global_rect().get_center()
	if collection_page.visible:
		for rail in _collection_rails():
			if rail.is_ancestor_of(control):
				center.x += rail.scroll_horizontal
				break
	return center


func _focus_candidates() -> Array[Control]:
	var result: Array[Control] = []
	for node in find_children("*", "Control", true, false):
		var control := node as Control
		if _valid_focus(control):
			result.append(control)
	if _settlement_dialog_open() and result.size() > 1:
		result.erase(_settlement_dialog.panel)
	result.sort_custom(func(a: Control, b: Control) -> bool:
		var ac := _focus_center(a)
		var bc := _focus_center(b)
		return ac.y < bc.y if not is_equal_approx(ac.y, bc.y) else ac.x < bc.x
	)
	return result


func _valid_focus(control: Control) -> bool:
	if not is_instance_valid(control) or not control.is_visible_in_tree() or control.focus_mode == Control.FOCUS_NONE \
		or (control is Button and (control as Button).disabled):
		return false
	if _jelly_pause_open():
		return control == _jelly_pause_button
	if _campaign != null and _campaign.is_open() and not _vocabulary_prompt.visible and not collection_page.visible:
		return _campaign.allows_focus(control)
	if _finish_confirmation_open():
		return _finish_confirmation.is_ancestor_of(control)
	if is_instance_valid(_vocabulary_prompt) and _vocabulary_prompt.visible:
		return _vocabulary_prompt.is_ancestor_of(control)
	if _mode_menu_open():
		return _mode_panel.is_ancestor_of(control)
	if collection_page.visible and is_instance_valid(control) and control != duck and not collection_page.is_ancestor_of(control):
		return false
	if _settlement_dialog_open():
		return _settlement_dialog.is_ancestor_of(control)
	if _round_end_active() and _round_end.is_visible_in_tree():
		return control == _round_end
	return true


func _default_focus() -> Control:
	if _campaign != null and _campaign.is_open() and not _vocabulary_prompt.visible and not collection_page.visible:
		return _campaign.default_focus()
	if _jelly_pause_open():
		return _jelly_pause_button
	if _finish_confirmation_open():
		return _finish_confirmation.keep_playing_button
	if is_instance_valid(_vocabulary_prompt) and _vocabulary_prompt.visible:
		return _vocabulary_retry if _vocabulary_retry.visible else _vocabulary_back
	if _mode_menu_open():
		var current_mode_button: Button = _mode_panel.button_for_mode(_mode_id) if _can_continue_round() else null
		return current_mode_button if current_mode_button != null and current_mode_button.is_visible_in_tree() else _mode_panel.learning_focus()
	if collection_page.visible:
		return _collection_back
	if _round_end_active() and _round_end.is_visible_in_tree():
		return _round_end
	if _jelly_rewards_shown:
		for control in _jelly_rewards.navigation_controls():
			if _valid_focus(control):
				return control
		return _settlement_dialog.panel
	# Automatic handoffs after a pointer gesture must not look like a
	# selected jelly. Keep every tile available to keyboard navigation.
	if not _navigation_focus_active and _word_jelly._can_play():
		return _word_jelly
	var jelly_focus: Control = _word_jelly.default_focus()
	return jelly_focus if _valid_focus(jelly_focus) else collection_button


func _ensure_collection_focus_visible(control: Control) -> void:
	if collection_page.visible and not _pointer_focus_active:
		_reveal_catalog_control(control, true)


func _reveal_catalog_control(target: Control, explicit_focus: bool = false) -> void:
	for rail in _collection_rails():
		if not rail.is_ancestor_of(target):
			continue
		if rail.is_pointer_active() or (rail.is_scrolling() and not explicit_focus):
			return
		if explicit_focus:
			rail.cancel_drag()
		rail.ensure_control_visible(target)
		return


func _audio_status(message: String) -> void:
	if _host != null:
		_host.audioStatus(message)


func _announce_status(message: String) -> void:
	_status_announcement = message
	if _host != null:
		_host.announce(message)


func _show_error(message: String) -> void:
	_word_jelly.hide()
	_settlement_dialog.close()
	for button in theme_buttons + _mode_buttons + [collection_button]:
		button.disabled = true
		button.focus_mode = Control.FOCUS_NONE
	_message.text = message
	_message.show()
	_message.add_theme_color_override("font_color", Style.WRONG)
	if OS.has_feature("web"):
		var host: JavaScriptObject = JavaScriptBridge.get_interface("wordBuddiesHost")
		if host != null:
			host.fail(message)


func _connect_browser() -> void:
	if not OS.has_feature("web"):
		return
	_host = JavaScriptBridge.get_interface("wordBuddiesHost")
	if _host == null:
		return
	_word_jelly.publication_diagnostics = bool(_host.jellyDiagnosticsEnabled())
	_hidden_callback = JavaScriptBridge.create_callback(func(_arguments: Array) -> void: on_page_hidden())
	_visible_callback = JavaScriptBridge.create_callback(func(_arguments: Array) -> void: on_page_visible())
	_motion_callback = JavaScriptBridge.create_callback(func(arguments: Array) -> void:
		set_reduced_motion(bool(arguments[0])))
	_input_cancel_callback = JavaScriptBridge.create_callback(_on_input_canceled)
	_pointer_release_callback = JavaScriptBridge.create_callback(func(arguments: Array) -> void:
		_on_pointer_released(int(arguments[0])))
	_host.observe(_hidden_callback, _motion_callback, _visible_callback, _input_cancel_callback, _pointer_release_callback)
	_host.presentationSettings(reduced_motion, audio.muted)


func _exit_tree() -> void:
	_clear_reward_confetti()
	_stop_round_end()


func _upgrade_charge_focused() -> bool:
	return _campaign != null and is_instance_valid(_campaign.upgrades) and _campaign.upgrades.visible \
		and not _campaign.upgrades.is_offer() and _valid_focus(_campaign.upgrades._buy) \
		and get_viewport().gui_get_focus_owner() == _campaign.upgrades._buy


func _on_upgrade_focus_changed(_control: Control) -> void:
	if _controller_holding_upgrade and not _upgrade_charge_focused():
		_cancel_upgrade_charging()


func _cancel_upgrade_charging() -> void:
	_controller_holding_upgrade = false
	if _campaign != null and is_instance_valid(_campaign.upgrades):
		_campaign.upgrades.stop_charging()


func _on_pointer_released(pointer: int) -> void:
	_word_jelly.release_pointer(pointer)
	_cancel_upgrade_charging()


func _on_input_canceled(_arguments: Array = []) -> void:
	_cancel_upgrade_charging()
	if _campaign != null and is_instance_valid(_campaign.upgrades):
		_campaign.upgrades.cancel_press()
	if is_instance_valid(_jelly_pause_button):
		_jelly_pause_button.cancel_pull(true)
	if is_instance_valid(_finish_confirmation):
		_finish_confirmation.cancel_input()
	_mode_menu_pointer = -2
	if is_instance_valid(_mode_panel):
		_mode_panel.scroll.cancel_drag()
	_proactive_touches.clear()
	_pointer_focus_active = false
	_jelly_rewards.cancel_input()
	_word_jelly.cancel_input()
	duck.note_activity()
	_cancel_collection_rails()


func _process(delta: float) -> void:
	var art_delta: float = _word_jelly.game.presentation_delta(delta) if _mode_id == "word_jelly" else delta
	if not _jelly_pause_open():
		WordArt.advance(art_delta, not _page_hidden and not _mode_menu_open())
	_jelly_backdrop.motion_scale = _word_jelly.game.gameplay_time_scale() if _mode_id == "word_jelly" else 1.0
	_advance_ui(delta)


func _advance_ui(delta: float, _hold_delta: float = -1.0) -> void:
	var was_ending: bool = _round_end_active()
	_sync_round_end()
	_advance_word_jelly_stages(delta)
	if was_ending:
		_round_end.advance(delta)
	_sync_reward_confetti()
	_reward_confetti.advance(delta)
	_coin_flight.reduced_motion = reduced_motion
	if _page_hidden or collection_page.visible or _mode_menu_open():
		if _coin_flight.snapshot().active:
			_coin_flight.sync(coin_wallet.balance)
	elif not _jelly_pause_open() and not _finish_confirmation_open():
		_coin_flight.advance(delta)
	_sync_settlement_dialog()
	if _campaign != null:
		_campaign.advance(delta)
	_publish_left -= delta
	if _publish_left <= 0.0:
		_publish_left = 0.05
		_publish_growth_view()
		_publish_coins()
		if _mode_menu_open():
			_publish_library()
	_update_duck()
	if _controller_last_direction != Vector2.ZERO:
		_controller_repeat_elapsed += delta
		if _controller_repeat_elapsed >= 0.34:
			_controller_repeat_elapsed = 0.18
			_move_focus(_controller_last_direction)


func _save_journey() -> void:
	_presentation.preferred_theme = _preferred_theme
	_journey_save_failed = not _presentation.save_preferences()
	_refresh()


func _retry_storage() -> void:
	if collection_page.visible:
		return
	if not coin_wallet.ready or not coin_wallet.error.is_empty():
		coin_wallet.load_state()
		_coin_counter.available = coin_wallet.ready
		_coin_flight.sync(coin_wallet.balance)
	if _mode_id == "word_jelly" and coin_wallet.ready and coin_wallet.error.is_empty():
		_word_jelly.game.retry_combo_credit()
	if _campaign != null:
		_campaign.retry()
	if _save_error:
		_retry_reward_save()
	if _journey_save_failed:
		_save_journey()
	if not growth.ready:
		_growth_save_failed = not growth.load_state()
	else:
		_growth_save_failed = not bool(growth.retry_pending().save_ok)
	_refresh_jelly_stage_targets()
	if growth.ready and _round_id.is_empty():
		new_round()
	_refresh_growth()
	_refresh()
	if not _valid_focus(get_viewport().gui_get_focus_owner()):
		_default_focus().grab_focus()


func _show_collection() -> void:
	if collection_page.visible or _finish_confirmation_open() or _jelly_pause_open():
		return
	_coin_flight.sync(coin_wallet.balance)
	_collection_from_home = _mode_menu_open()
	var from_map: bool = _campaign != null and is_instance_valid(_campaign.map) and _campaign.map.visible
	_hide_mode_menu(false, false)
	_set_accessibility_name(_collection_back, "Back to home" if _collection_from_home else "Back to map" if from_map else "Back to game")
	_focus_before_collection = get_viewport().gui_get_focus_owner()
	_word_jelly.pause(true)
	_jelly_rewards.pause()
	audio.stop_jelly_sounds()
	audio.stop_voice()
	duck.settle()
	_cancel_collection_rails()
	_collection_focus_modes.clear()
	for control in find_children("*", "Control", true, false):
		if not collection_page.is_ancestor_of(control):
			_collection_focus_modes[control] = control.focus_mode
			control.focus_mode = Control.FOCUS_NONE
	_catalog_age = growth.learning_age()
	collection_page.z_index = 120 if from_map else 50
	collection_page.show()
	collection_page.move_to_front()
	pulse_screen_veil(Style.PAPER)
	_sync_jelly()
	_publish_jelly_rewards(_jelly_rewards.snapshot())
	_refresh_collection()
	_collection_back.grab_focus()
	_update_duck()
	_announce_collection_state()


func _hide_collection() -> void:
	audio.stop_voice()
	_cancel_collection_rails()
	collection_page.hide()
	collection_page.z_index = 50
	if not _collection_from_home:
		pulse_screen_veil(Style.PAPER)
	for control in _collection_focus_modes:
		if is_instance_valid(control):
			control.focus_mode = _collection_focus_modes[control]
	_collection_focus_modes.clear()
	if _collection_from_home:
		_collection_from_home = false
		_show_mode_menu()
	elif _campaign != null and is_instance_valid(_campaign.map) and _campaign.map.visible:
		_campaign.map.configure(_campaign._map_state(), reduced_motion)
	_refresh()
	_sync_music_filter()
	if _valid_focus(_focus_before_collection):
		_focus_before_collection.grab_focus()
	else:
		_default_focus().grab_focus()


func _announce_collection_state() -> void:
	var announcement := _collection_title.text + ". " + _growth_summary.text + " " + _age_notice.text
	if _journey_save_failed:
		announcement += " Theme preference not saved. Return Home to retry."
	_announce_status(announcement)


func _publish_coins() -> void:
	if _host == null:
		return
	var state: Dictionary = _coin_flight.snapshot()
	state["balance"] = coin_wallet.balance
	state["available"] = coin_wallet.ready and coin_wallet.error.is_empty()
	var value: String = JSON.stringify(state)
	if value != _coin_published:
		_coin_published = value
		_host.coinStatus(value)


func _load_collected_rewards() -> void:
	_progress_ready = medal_progress.load_progress()
	if _progress_ready:
		for mode in ["match", "memory"]:
			var pair: Dictionary = medal_progress.pair_round(mode)
			if pair.get("awarded", false) and not pair.get("settled", false):
				var credit: Dictionary = _credit_chest_coins("pair:" + mode + ":" + str(pair.id), int(pair.get("tier", 1)))
				_progress_ready = credit.ok and medal_progress.settle_pair_reward(mode, pair.id)
				if not _progress_ready:
					break
	_save_error = not _progress_ready
	_coin_flight.sync(coin_wallet.balance)
	_sync_collected_rewards()


func _update_duck() -> void:
	if duck == null or audio == null:
		return
	_header_duck_slot.show()
	var in_collection: bool = collection_page.visible
	var visible_here: bool = not in_collection and not _mode_menu_open()
	duck.set_outfit_theme(model.theme_id)
	duck.set_reduced_motion(reduced_motion)
	duck.set_speaking(visible_here and audio.available and audio.active and not audio.muted and audio.voice.playing)
	var active_phase: String = _word_jelly.game.phase if _is_jelly_mode() else model.phase
	var quiet_phase: bool = in_collection or active_phase in ["waiting", "matching"]
	var voice_busy: bool = audio.voice.playing
	duck.set_proactive_allowed(visible_here and quiet_phase and not _mode_menu_open()
		and not voice_busy and not duck.speaking
		and not _pointer_focus_active and _proactive_touches.is_empty()
		and _controller_last_direction == Vector2.ZERO
		and not Input.is_anything_pressed())
	if not visible_here:
		duck.hide()
		return
	var slot: Control = _header_duck_art_slot
	if not slot.is_visible_in_tree():
		duck.set_proactive_allowed(false)
		duck.hide()
		return
	var parent: Control = slot
	if duck.get_parent() != parent:
		duck.reparent(parent)
	var rect: Rect2 = slot.get_global_rect()
	if rect.position == Vector2.ZERO or rect.size.x <= 0 or rect.size.y <= 0:
		duck.hide()
		return
	duck.compact = false
	var pip_identity: String = "Pip" if _pip_age_description.is_empty() else "Pip · " + _pip_age_description
	_set_accessibility_name(duck, pip_identity + ". Press for a new move.")
	duck.position = parent.get_global_transform().affine_inverse() * rect.position
	duck.custom_minimum_size = Vector2(72, 72).min(rect.size) if in_collection else Vector2.ZERO
	duck.size = rect.size
	duck.show()
	duck.set_attention("")
	var accent: Color = Data.THEMES[model.theme_id].accent
	if duck.accent != accent:
		duck.accent = accent
		duck.queue_redraw()


func _play_duck() -> void:
	if _page_hidden or not duck.is_visible_in_tree() or collection_page.visible or _mode_menu_open():
		return
	if duck.is_manual_action_busy():
		return
	var tricks: Array = duck.age_actions()
	var caption: String = duck.perform_trick(tricks[_duck_trick_index % tricks.size()])
	if caption.is_empty():
		return
	_duck_trick_index += 1
	audio.interact(model.theme_id)
	_announce_status("Pip says hello! " + caption)


func _learning_words() -> Array:
	var age: int = growth.learning_age()
	var words: Array = data.words.filter(func(word: Dictionary) -> bool:
		return Data.word_age(word) == age).duplicate(true)
	for word: Dictionary in words:
		word["_practice_weight"] = _practice_weight(word)
	return words


func _practice_weight(word: Dictionary) -> float:
	return WordSampler.MASTERED_WEIGHT if growth.is_mastered(str(word.id)) else 1.0


func _record_growth(attempt_id: String, words: Array, correct: bool) -> void:
	if _round_id.is_empty():
		return
	var was_failed: bool = _growth_save_failed
	var result: Dictionary = growth.record_attempt(_round_id + ":" + attempt_id, words, correct, _mode_id == "word_jelly")
	_growth_save_failed = not bool(result.save_ok)
	_refresh_jelly_stage_targets()
	_refresh_growth()
	if _growth_save_failed != was_failed:
		_refresh.call_deferred()
	if bool(result.get("aged_up", false)):
		_announce_status("Pip grew to %s! %s. Meet Pip's new look." % [growth.snapshot().age_label, growth.snapshot().label])
	elif bool(result.leveled_up):
		_announce_status("%s! Keep mastering new words to grow." % growth.snapshot().label)


func _sync_growth_load_notice() -> void:
	if growth.ready or _mode_menu_open():
		return
	_message.text = "Your learning progress could not be loaded.\nChoose Retry saving before you play."
	_message.show()


func _refresh_growth() -> void:
	_prefetch_vocabulary()
	if not is_instance_valid(_growth_button):
		return
	var state: Dictionary = growth.snapshot()
	_word_jelly.set_pip_level(int(state.get("level", 0)) if state.get("ready", false) else 0)
	_mode_panel.configure_growth(state)
	if is_instance_valid(duck):
		duck.set_growth_age(growth.age)
	_jelly_rewards.set_companion(_jelly_rewards.pip.theme_id, growth.age)
	_growth_button.configure(state)
	_growth_button.show()
	_pip_age_description = str(state.age_label) if state.ready else ""
	_collection_title.text = "Word library"
	var level_summary: String = "Lv99 reached!" if state.level_completed else "%d new %s to Lv%d" % [state.level_remaining, "word" if state.level_remaining == 1 else "words", state.level + 1]
	var age_target: String = "Age 12+" if state.learning_age == 12 else "Age %d" % state.learning_age
	_growth_summary.text = "%d words learned · %s\n%s · %d / %d mastered%s" % [state.lifetime_mastered, level_summary, age_target, state.mastered, state.total, " · All ages unlocked!" if state.completed else ""] if state.ready else "Learning progress is unavailable. Retry saving to load it."
	var serialized: String = JSON.stringify(state)
	if _host != null and serialized != _growth_published:
		_growth_published = serialized
		_host.growthStatus(serialized)


func _style_growth_progress() -> void:
	var scale: float = Style.ui_scale(self)
	var width: float = size.x * scale
	var coin_width: float = 84.0 if width < 680 else 100.0 if coin_wallet.balance < 1000000 else 124.0
	var coin_height: float = 28.0
	_coin_counter.size = Vector2(coin_width, coin_height) / scale
	_growth_button.fit_companion(scale)
	_layout_coin_counter()


func _publish_growth_view() -> void:
	if _host == null or not is_instance_valid(_growth_button):
		return
	var controls: Array = [_growth_control(_growth_button), _growth_control(_growth_bar)]
	for control: Control in [_mode_heading_button, _coin_counter, _storage_retry_button]:
		controls.append(_growth_control(control))
	var state := {"visible": collection_page.visible, "controls": controls}
	state["game_area"] = _growth_control(_content_margins)
	state["settlement"] = _settlement_dialog.snapshot()
	state["background_game"] = _growth_control(_word_jelly)
	state["pip"] = _growth_control(duck)
	state.pip["age"] = duck.growth_age
	state.pip["action"] = duck._idle_action
	state.pip["signature_actions"] = duck.age_actions()
	state["vocabulary"] = _vocabulary_snapshot()
	if is_instance_valid(_vocabulary_prompt) and _vocabulary_prompt.visible:
		controls.append(_growth_control(_vocabulary_retry))
		controls.append(_growth_control(_vocabulary_back))
	if collection_page.visible:
		state["catalog"] = _age_catalog.snapshot()
		state.catalog["viewport_rect"] = _growth_control(_age_catalog.scroll).rect
		state.catalog.erase("growth")
		state.catalog.erase("word_ids")
		state["notice"] = _age_notice.text
		for control in _focus_candidates():
			controls.append(_growth_control(control))
	else:
		state["board"] = _growth_control(_word_jelly)
	var serialized := JSON.stringify(state)
	if serialized != _growth_view_published:
		_growth_view_published = serialized
		_host.growthView(serialized)


func _growth_control(control: Control) -> Dictionary:
	var rect := control.get_global_rect()
	var result := {"name": str(control.name), "visible": control.is_visible_in_tree(),
		"focused": control.has_focus(),
		"disabled": control.disabled if control is BaseButton else false,
		"text": control.text if control is Button or control is Label else "",
		"description": str(control.get("accessibility_name")),
		"rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y]}
	if control is Range:
		result["value"] = control.value
		result["max_value"] = control.max_value
	return result
