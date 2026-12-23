extends Control
## An inert scenic route; the campaign coordinator owns progress and rewards.

signal stage_selected(number: int)
signal challenge_selected
signal home_requested
signal collection_requested
signal sound_toggled
signal retry_requested
signal upgrades_requested
signal rpg_requested
signal chapter_milestone_requested(chapter: int, threshold: int)
signal changed

const Style = preload("res://scripts/ui_style.gd")
const Scroll = preload("res://scripts/result_scroll.gd")
const Catalog = preload("res://scripts/word_jelly_stage_catalog.gd")
const Economy = preload("res://scripts/coin_economy.gd")
const Icons = preload("res://scripts/icon_button.gd")
const LevelBadge = preload("res://scripts/word_jelly_level_badge.gd")
const BossCatalog = preload("res://scripts/word_jelly_boss_catalog.gd")
const Rating = preload("res://scripts/word_jelly_stage_banner.gd")
const Pip = preload("res://scripts/word_jelly_map_pip.gd")
const SKY = preload("res://assets/images/jelly-match/sky/day.png")
const STAGE_OPEN = preload("res://assets/images/ui/jelly-map/stage-open.png")
const STAGE_LOCKED = preload("res://assets/images/ui/jelly-map/stage-locked.png")
const STAGE_BOSS = preload("res://assets/images/ui/jelly-map/stage-boss.png")
const MEDAL = preload("res://assets/images/ui/mastery-medal.webp")
const COIN = preload("res://assets/coins/gold-coin.png")
const PLAY = preload("res://assets/images/ui/controls/player-play.svg")
const LOCK = preload("res://assets/images/ui/controls/lock.svg")
const GLOW = preload("res://assets/chests/shared/effects/portal_glow.png")
const SPARKLE = preload("res://assets/chests/shared/effects/sparkle.png")
const RAYS = preload("res://assets/chests/shared/effects/rays.png")
const DEPART_SECONDS: float = 0.18
const RUN_SECONDS: float = 1.12
const JUMP_SECONDS: float = 0.52
const LAND_SECONDS: float = 0.24
const ROUTE_SECONDS: float = DEPART_SECONDS + RUN_SECONDS
const UNLOCK_SECONDS: float = JUMP_SECONDS + LAND_SECONDS
const RUN_ROUTE_END: float = 0.82
const STAGES_PER_CHAPTER: int = 9
const BOSS_PORTRAIT = preload("res://assets/pirate/pirate-portrait.png")
const SCENERY: Array[Texture2D] = [
	preload("res://assets/images/jelly-match/garden/hills.png"),
	preload("res://assets/images/jelly-match/garden/tree.png"),
	preload("res://assets/images/jelly-campaign/tree-pine.png"),
	preload("res://assets/images/jelly-campaign/cottage.png"),
	preload("res://assets/images/jelly-campaign/tree-orange.png"),
	preload("res://assets/images/jelly-campaign/tree-snow.png"),
	preload("res://assets/images/jelly-campaign/tree-pine-snow.png"),
	preload("res://assets/images/jelly-campaign/tree-palm.png"),
	preload("res://assets/images/jelly-campaign/cactus.png"),
	preload("res://assets/images/jelly-campaign/mountains.png"),
	preload("res://assets/images/jelly-campaign/castle.png")]
const HILLS = preload("res://assets/images/jelly-match/garden/hills.png")
const FOLIAGE = preload("res://assets/images/jelly-match/garden/foliage.png")
const TREE = preload("res://assets/images/jelly-match/garden/tree-long.png")
const CLOUD = preload("res://assets/images/jelly-match/garden/cloud.png")
const CLOUD_BANK = preload("res://assets/images/jelly-match/garden/cloud-bank.png")
const MUSHROOM = preload("res://assets/images/jelly-match/environment/mushroom.png")
const BUSH = preload("res://assets/images/jelly-match/environment/bush.png")
const STAR_ICON = preload("res://assets/images/ui/jelly-goals/star.webp")
const FADE = preload("res://scripts/scenic_art_fade.gdshader")
# Eleven distinct storybook biomes (Ch1 Meadow .. Ch11 Castle Gardens): sky atmosphere,
# lush rolling islands, winding water/meadow accents, floating motes, and chapter banner trims.
const BIOMES: Array[Dictionary] = [
	{"sky": Color("#dff3ff"), "hill": Color("#83d48c"), "hill_hi": Color("#b4eba3"), "cliff": Color("#b9966f"),
		"meadow": Color("#75ca7e"), "accent": Color("#ffe278"), "water": Color("#6cc9df"), "banner_edge": Color("#7db36b"),
		"banner_bg": Color("#f9fdf2"), "mote": Color("#fff59d"), "trail": Color("#f8eed6"), "trail_rim": Color("#cfb685"), "kind": "meadow"},
	{"sky": Color("#d5f2e6"), "hill": Color("#62be88"), "hill_hi": Color("#96dfb1"), "cliff": Color("#9e8364"),
		"meadow": Color("#59b47f"), "accent": Color("#a9f0c2"), "water": Color("#5bbcd0"), "banner_edge": Color("#539e72"),
		"banner_bg": Color("#f3fcf6"), "mote": Color("#c8ffd4"), "trail": Color("#f7f1db"), "trail_rim": Color("#c2b386"), "kind": "grove"},
	{"sky": Color("#d4e7f5"), "hill": Color("#4da37c"), "hill_hi": Color("#78c9a1"), "cliff": Color("#877a6e"),
		"meadow": Color("#43926f"), "accent": Color("#d4f4a4"), "water": Color("#4da8c4"), "banner_edge": Color("#3f8567"),
		"banner_bg": Color("#f1f9f5"), "mote": Color("#e0ffbf"), "trail": Color("#f4ecda"), "trail_rim": Color("#b3a080"), "kind": "pine"},
	{"sky": Color("#e3f0f8"), "hill": Color("#75c782"), "hill_hi": Color("#a8e3a8"), "cliff": Color("#b68d68"),
		"meadow": Color("#69bc78"), "accent": Color("#ffd07b"), "water": Color("#5cc4e8"), "banner_edge": Color("#c2894e"),
		"banner_bg": Color("#fffaf0"), "mote": Color("#fff0a8"), "trail": Color("#fbf1dc"), "trail_rim": Color("#cca878"), "kind": "creek"},
	{"sky": Color("#fce9d2"), "hill": Color("#df9b56"), "hill_hi": Color("#f5c278"), "cliff": Color("#a96b45"),
		"meadow": Color("#d28b49"), "accent": Color("#ffde7a"), "water": Color("#e8a660"), "banner_edge": Color("#c46f2b"),
		"banner_bg": Color("#fff7ec"), "mote": Color("#ffb65c"), "trail": Color("#fdf0d7"), "trail_rim": Color("#c98f55"), "kind": "autumn"},
	{"sky": Color("#e4f0fb"), "hill": Color("#d9ecfb"), "hill_hi": Color("#f4fbff"), "cliff": Color("#8da9c4"),
		"meadow": Color("#c9e2f5"), "accent": Color("#a6e4ff"), "water": Color("#7bc2e6"), "banner_edge": Color("#6d9ec7"),
		"banner_bg": Color("#f4faff"), "mote": Color("#ffffff"), "trail": Color("#f7fbff"), "trail_rim": Color("#9db8d1"), "kind": "snow"},
	{"sky": Color("#d4e3f7"), "hill": Color("#b8d7f0"), "hill_hi": Color("#e2f1fc"), "cliff": Color("#7592b0"),
		"meadow": Color("#a2c6e4"), "accent": Color("#b2e9ff"), "water": Color("#66aede"), "banner_edge": Color("#5582ad"),
		"banner_bg": Color("#eff7ff"), "mote": Color("#e3f6ff"), "trail": Color("#f2f8ff"), "trail_rim": Color("#8ba7c4"), "kind": "frost"},
	{"sky": Color("#c8f1f5"), "hill": Color("#f4dc98"), "hill_hi": Color("#fff0be"), "cliff": Color("#cfab6a"),
		"meadow": Color("#ecd186"), "accent": Color("#79edd8"), "water": Color("#38c5d9"), "banner_edge": Color("#2a9cb0"),
		"banner_bg": Color("#f2fdfd"), "mote": Color("#fff7b2"), "trail": Color("#fff7e2"), "trail_rim": Color("#d8b872"), "kind": "lagoon"},
	{"sky": Color("#fde2c4"), "hill": Color("#e39d66"), "hill_hi": Color("#f5c18e"), "cliff": Color("#b56c47"),
		"meadow": Color("#d98f58"), "accent": Color("#ffd97d"), "water": Color("#cc7c4e"), "banner_edge": Color("#ba6738"),
		"banner_bg": Color("#fff6ed"), "mote": Color("#ffe296"), "trail": Color("#fdebd4"), "trail_rim": Color("#c78556"), "kind": "desert"},
	{"sky": Color("#d9d8f5"), "hill": Color("#8b94bd"), "hill_hi": Color("#b8c0e0"), "cliff": Color("#666e94"),
		"meadow": Color("#7c86b0"), "accent": Color("#e0d6ff"), "water": Color("#6e84bd"), "banner_edge": Color("#6a6fa3"),
		"banner_bg": Color("#f5f5ff"), "mote": Color("#ede8ff"), "trail": Color("#f4f2fc"), "trail_rim": Color("#9698bf"), "kind": "peaks"},
	{"sky": Color("#ebd9fa"), "hill": Color("#78be94"), "hill_hi": Color("#aee3be"), "cliff": Color("#8f789c"),
		"meadow": Color("#6bb288"), "accent": Color("#ffd86b"), "water": Color("#7a9fe0"), "banner_edge": Color("#a8742a"),
		"banner_bg": Color("#fffaf0"), "mote": Color("#ffe480"), "trail": Color("#fdf3dc"), "trail_rim": Color("#c89e4e"), "kind": "castle"}
]
const STAGE_BADGE_HINTS: Dictionary = {
	3: "Pirate Boss", 5: "Pirate Boss", 7: "Pirate Boss", 9: "Ch.1 Boss",
	18: "Ch.2 Boss", 27: "Pirate Raid", 36: "Ch.4 Boss", 45: "Pirate Raid",
	54: "Pirate Raid", 63: "Ch.7 Boss", 72: "Pirate Raid", 81: "Pirate Raid",
	90: "Pirate Raid", 99: "Final Boss"
}
var _state: Dictionary = {}
var _scroll := Scroll.new()
var _content := Control.new()
var _sky := TextureRect.new()
var _heading: Label
var _subtitle: Label
var _wallet: Label
var _wallet_icon: TextureRect
var _wallet_pill := Panel.new()
var _merged_level_badge := LevelBadge.new()
var _upgrades := Button.new()
var _upgrade_label: Label
var _upgrade_sparkle: TextureRect
var _frontier_pill: Button
var _play_cta: Button
var _sound_button: Button
var _dock_plate := Panel.new()
var _rpg_pill: Button
var _status: Label
var _home: Button
var _challenge: Button
var _retry: Button
var _chapter_index: int = 0
var _pip := Pip.new()
var _nodes: Array[Dictionary] = []
var _chapters: Array[Dictionary] = []
var _scale: float = 1.0
var _publish_pending: bool = false
var _reduced_motion: bool = false
var _active: bool = true
var _effect_elapsed: float = 0.0
var _unlock_from: int = 0
var _unlock_elapsed: float = ROUTE_SECONDS + UNLOCK_SECONDS
var _hovered_stage: int = 0
var _pressed_stage: int = 0
var _route_points := PackedVector2Array()
var _earned_points := PackedVector2Array()
var _journey_curve := Curve2D.new()
var _journey_camera_follow: bool = false
var _header_plate := Panel.new()
var _biome_backdrop := Control.new()
var _ambient_overlay := Control.new()
var _island_specs: Array[Dictionary] = []
var _motes: Array[Dictionary] = []
var _clouds: Array[Dictionary] = []
var _decor_props: Array[TextureRect] = []
var _chapter_rail := Control.new()
var _chapter_dots: Array[Button] = []


func _init() -> void:
	name = "JellyStageMap"
	z_index = 90
	mouse_filter = Control.MOUSE_FILTER_STOP
	_sky.texture = SKY
	_sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.modulate = Color(0.93, 0.98, 1.0, 1.0)
	add_child(_sky)
	_biome_backdrop.name = "BiomeAtmosphere"
	_biome_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_biome_backdrop.draw.connect(_draw_atmosphere)
	add_child(_biome_backdrop)
	_header_plate.name = "MapHeaderPlate"
	_header_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_header_plate)
	_heading = _label(self, "Pip's World", 30)
	_heading.add_theme_font_override("font", Style.DISPLAY_FONT)
	_subtitle = _label(self, "99-Stage Journey", 14)
	_wallet_pill.name = "MapWalletPill"
	_wallet_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wallet_pill)
	_wallet = _label(self, "", 16)
	_wallet_icon = _image(self, COIN)
	_home = Button.new()
	_home.name = "MapWordLibrary"
	_home.text = "Lv0 · Words"
	_home.accessibility_name = "Word library and Pip level"
	add_child(_home)
	_home.pressed.connect(func() -> void:
		collection_requested.emit()
		home_requested.emit())
	_sound_button = Button.new()
	_sound_button.name = "MapSound"
	_sound_button.text = "Sound"
	_sound_button.accessibility_name = "Sound on. Toggle game audio"
	add_child(_sound_button)
	_sound_button.pressed.connect(func() -> void:
		if _active:
			sound_toggled.emit())
	_status = _label(self, "", 15)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_retry = _button("Retry", "Retry stage loading or saving")
	_retry.pressed.connect(func() -> void: retry_requested.emit())
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.interaction_allowed = func() -> bool:
		return _active and is_visible_in_tree() and not bool(_state.get("loading", false))
	_scroll.held_button_changed.connect(func(button: Button) -> void:
		_set_pressed(int(button.get_meta("map_stage", 0)) if is_instance_valid(button) else 0))
	_scroll.user_scroll_delta.connect(_on_user_scroll)
	add_child(_scroll)
	_dock_plate.name = "MapDockPlate"
	_dock_plate.z_index = 4
	_dock_plate.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dock_plate)
	_upgrades.name = "JellyUpgrades"
	_upgrades.z_index = 5
	add_child(_upgrades)
	_upgrades.add_child(_merged_level_badge)
	_upgrade_label = _label(_upgrades, "Upgrade", 13)
	_upgrade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upgrade_sparkle = _image(_upgrades, SPARKLE)
	_upgrade_sparkle.modulate = Color("#ffd859")
	_upgrade_sparkle.hide()
	_upgrades.pressed.connect(func() -> void:
		if _active and not _upgrades.disabled:
			upgrades_requested.emit())
	_challenge = Button.new()
	_challenge.name = "MapChallenge"
	_challenge.z_index = 5
	_challenge.text = "Challenge"
	_challenge.icon = MEDAL
	_challenge.expand_icon = true
	_challenge.accessibility_name = "Survival Challenge. 75 seconds. Collect words for extra time."
	add_child(_challenge)
	_challenge.pressed.connect(func() -> void:
		if not _challenge.disabled:
			challenge_selected.emit())
	_play_cta = _button("Play Stage 1", "Play your current frontier stage")
	_play_cta.name = "MapPlayStage"
	_play_cta.z_index = 5
	_play_cta.icon = PLAY
	_play_cta.expand_icon = true
	_play_cta.pressed.connect(func() -> void:
		if _active and not _play_cta.disabled:
			var frontier: int = mini(clampi(int(_state.get("highest_cleared", 0)), 0, 99) + 1, 99)
			stage_selected.emit(frontier))
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_content)
	_content.mouse_filter = Control.MOUSE_FILTER_PASS
	_content.draw.connect(_draw_route)
	for chapter in range(11):
		var banner := Panel.new()
		banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.z_index = 2
		_content.add_child(banner)
		var title: Label = _label(banner, Catalog.CHAPTERS[chapter], 27)
		title.add_theme_font_override("font", Style.DISPLAY_FONT)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var number: Label = _label(banner, "CHAPTER %02d" % (chapter + 1), 11)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var star_icon: TextureRect = _image(banner, STAR_ICON)
		var milestone := Button.new()
		milestone.name = "ChapterMilestone%d" % (chapter + 1)
		milestone.z_index = 3
		milestone.focus_mode = Control.FOCUS_NONE
		milestone.pressed.connect(_claim_chapter_milestone.bind(chapter + 1))
		_content.add_child(milestone)
		milestone.hide()
		var left: TextureRect = _image(_content, SCENERY[chapter])
		var right: TextureRect = _image(_content, SCENERY[chapter])
		var mid_left: TextureRect = _image(_content, SCENERY[chapter])
		var mid_right: TextureRect = _image(_content, BUSH if chapter in [0, 1, 2, 3, 10] else SCENERY[chapter])
		var accent_prop: TextureRect = _image(_content, MUSHROOM if chapter in [0, 1, 2, 3, 4] else SCENERY[chapter])
		var hills: TextureRect = _image(_content, HILLS)
		hills.stretch_mode = TextureRect.STRETCH_SCALE
		hills.modulate = Color(0.65, 0.92, 0.84, 0.58)
		var fade := ShaderMaterial.new()
		fade.shader = FADE
		hills.material = fade
		if chapter in [0, 9]:
			left.material = fade
			right.material = fade
			mid_left.material = fade
		var shrubs: TextureRect = _image(_content, FOLIAGE)
		var grove: TextureRect = _image(_content, TREE)
		var cloud_a: TextureRect = _image(_content, CLOUD_BANK if chapter % 2 == 0 else CLOUD)
		var cloud_b: TextureRect = _image(_content, CLOUD if chapter % 2 == 0 else CLOUD_BANK)
		_chapters.append({"banner": banner, "title": title, "number": number, "star_icon": star_icon,
			"milestone": milestone, "milestone_threshold": 0, "left": left, "right": right,
			"mid_left": mid_left, "mid_right": mid_right, "accent_prop": accent_prop,
			"hills": hills, "shrubs": shrubs, "grove": grove, "cloud_a": cloud_a, "cloud_b": cloud_b})
	_ambient_overlay.name = "MapAmbientLife"
	_ambient_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ambient_overlay.z_index = 3
	_ambient_overlay.draw.connect(_draw_ambient_life)
	_content.add_child(_ambient_overlay)
	_seed_ambient_life()
	for number in range(1, 100):
		var button := Button.new()
		button.name = "Stage%d" % number
		button.z_index = 1
		button.set_meta("map_stage", number)
		button.add_theme_font_override("font", Style.HEADING_FONT)
		button.add_theme_color_override("font_color", Style.INK)
		button.add_theme_color_override("font_disabled_color", Style.DISABLED_INK)
		button.add_theme_color_override("font_hover_color", Style.INK)
		button.add_theme_color_override("font_pressed_color", Style.GOOD)
		button.focus_mode = Control.FOCUS_ALL
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		button.pressed.connect(_select.bind(number))
		_content.add_child(button)
		button.focus_entered.connect(_reveal_stage.bind(number))
		button.focus_entered.connect(func() -> void:
			if number == int(_state.get("highest_cleared", 0)) + 1 and _active:
				_pip.react("curious"))
		button.focus_entered.connect(_sync_guide)
		button.focus_exited.connect(_sync_guide)
		button.mouse_entered.connect(_hover_stage.bind(number))
		button.mouse_exited.connect(func() -> void:
			if _hovered_stage == number:
				_hover_stage(0))
		button.button_down.connect(_set_pressed.bind(number))
		button.button_up.connect(_set_pressed.bind(0))
		var halo: TextureRect = _image(button, GLOW)
		var face: TextureRect = _image(button, STAGE_OPEN)
		var glint: TextureRect = _image(button, SPARKLE)
		var label: Label = _label(button, str(number), 30)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var rating := Panel.new()
		rating.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(rating)
		var stars: Array[TextureRect] = []
		for index in range(3):
			stars.append(_image(button, Rating.STAR_TEXTURES[index]))
		var next: TextureRect = _image(button, PLAY)
		next.modulate = Style.GOOD
		var next_label: Label = _label(button, "Play", 12)
		var lock_glow: TextureRect = _image(button, GLOW)
		lock_glow.modulate = Color(0.73, 0.86, 1.0, 0.24)
		var padlock: TextureRect = _image(button, LOCK)
		var boss_frame: TextureRect = _image(_content, STAGE_BOSS)
		boss_frame.modulate = Color.WHITE
		boss_frame.visible = number == 99
		var boss_aura: TextureRect = _image(_content, RAYS)
		boss_aura.modulate = Color(0.38, 0.16, 0.56, 0.74)
		boss_aura.visible = number == 99
		var boss_picture := TextureButton.new()
		boss_picture.name = "BossPortrait%d" % number
		boss_picture.z_index = 1
		boss_picture.texture_normal = BOSS_PORTRAIT
		boss_picture.texture_disabled = BOSS_PORTRAIT
		boss_picture.ignore_texture_size = true
		boss_picture.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		boss_picture.focus_mode = Control.FOCUS_NONE
		boss_picture.pressed.connect(_select.bind(number))
		_content.add_child(boss_picture)
		boss_picture.hide()
		_nodes.append({"number": number, "button": button, "face": face, "label": label,
			"halo": halo, "glint": glint, "hover": 0.0, "face_rest": Vector2.ZERO,
			"stars": stars, "rating": rating, "next": next, "next_label": next_label,
			"boss": boss_picture, "boss_frame": boss_frame, "boss_aura": boss_aura,
			"padlock": padlock, "lock_glow": lock_glow})
	_pip.name = "MapPip"
	_pip.accessibility_name = "Pip. Your journey companion."
	_pip.disabled = true
	_pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pip.focus_mode = Control.FOCUS_NONE
	_pip.set_idle_paused(true)
	_content.add_child(_pip)
	_frontier_pill = _button("Stage 1", "Return to your current frontier stage")
	_frontier_pill.name = "BackToFrontier"
	_frontier_pill.z_index = 4
	_frontier_pill.focus_mode = Control.FOCUS_ALL
	_frontier_pill.pressed.connect(func() -> void:
		if _active and not _frontier_pill.disabled:
			focus_frontier())
	_frontier_pill.hide()
	_rpg_pill = _button("Adventurer Pack", "Open Pip's Adventurer Pack: build, relics, quests, and codex")
	_rpg_pill.name = "JellyRpgEntry"
	_rpg_pill.z_index = 5
	_rpg_pill.focus_mode = Control.FOCUS_ALL
	_rpg_pill.pressed.connect(func() -> void:
		if _active and not _rpg_pill.disabled:
			rpg_requested.emit())
	_rpg_pill.hide()
	_chapter_rail.name = "ChapterQuickRail"
	_chapter_rail.z_index = 4
	_chapter_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_chapter_rail)
	for ch_idx in range(11):
		var dot := Button.new()
		dot.name = "ChapterJump%d" % (ch_idx + 1)
		dot.focus_mode = Control.FOCUS_NONE
		dot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		dot.accessibility_name = "Jump to Chapter %d %s" % [ch_idx + 1, Catalog.CHAPTERS[ch_idx]]
		dot.pressed.connect(func() -> void: show_chapter(ch_idx + 1))
		_chapter_rail.add_child(dot)
		_chapter_dots.append(dot)
	resized.connect(_layout)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_scroll.cancel_drag()
			_clear_response()
		set_process(is_visible_in_tree() and _active and not _reduced_motion))
	visibility_changed.connect(_sync_guide)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void:
		queue_redraw()
		_clear_response()
		_refresh_viewport.call_deferred()
		_queue_changed())
	set_process(false)
	hide()


func _ready() -> void:
	get_viewport().size_changed.connect(_layout.call_deferred)
	_layout()


func _label(parent: Node, text: String, pixels: int) -> Label:
	var label: Label = Style.label(text, pixels)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", Style.HEADING_FONT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _button(text: String, description: String) -> Button:
	var button := Button.new()
	button.text = text
	button.accessibility_name = description
	Style.action_button(button, Style.GOOD)
	add_child(button)
	return button


func _image(parent: Node, texture: Texture2D) -> TextureRect:
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	return image


func _queue_changed() -> void:
	if _publish_pending or not is_inside_tree():
		return
	_publish_pending = true
	_publish_changed.call_deferred()


func _publish_changed() -> void:
	_publish_pending = false
	if is_visible_in_tree():
		changed.emit()


func configure(state: Dictionary, reduced_motion: bool = false) -> void:
	var previous: int = int(_state.get("highest_cleared", -1))
	var highest: int = clampi(int(state.get("highest_cleared", 0)), 0, 99)
	var same_context: bool = _state.get("context_key", "") == state.get("context_key", "")
	if previous != highest or not same_context:
		_scroll.cancel_drag()
		_clear_response()
		_pip.reset_rest()
		_chapter_index = mini(highest, 98) / STAGES_PER_CHAPTER
	_reduced_motion = reduced_motion
	if previous >= 0 and highest == previous + 1 and highest < 99 \
		and same_context:
		_unlock_from = highest
		_unlock_elapsed = ROUTE_SECONDS + UNLOCK_SECONDS if reduced_motion else 0.0
		_journey_camera_follow = not reduced_motion
	elif highest != previous or not same_context:
		_unlock_from = 0
		_unlock_elapsed = ROUTE_SECONDS + UNLOCK_SECONDS
		_journey_camera_follow = false
	if reduced_motion:
		_unlock_elapsed = ROUTE_SECONDS + UNLOCK_SECONDS
		_journey_camera_follow = false
	_state = state.duplicate(true)
	_pip.set_growth_age(int(state.get("pip_age", 0)))
	_pip.set_reduced_motion(reduced_motion)
	_pip.set_proactive_allowed(false)
	var blocked: bool = bool(state.get("loading", false)) or not str(state.get("error", "")).is_empty()
	if blocked:
		_scroll.cancel_drag()
		_clear_response()
		_unlock_elapsed = ROUTE_SECONDS + UNLOCK_SECONDS
		_journey_camera_follow = false
	for item: Dictionary in _nodes:
		var number: int = int(item.number)
		var stars: int = int(state.get("best_stars", {}).get(str(number), 0))
		item.button.disabled = number > mini(highest + 1, 99) or blocked
		item.button.focus_mode = Control.FOCUS_ALL if not item.button.disabled else Control.FOCUS_NONE
		item.button.accessibility_name = "Stage %d. %d of 3 stars. %s." % [
			number, stars, "Replay" if number <= highest else "Next" if number == highest + 1 else "Locked"]
		var unlocked: bool = number <= mini(highest + 1, 99)
		var is_boss_stage: bool = number == 99 or number > 1 and number in state.get("boss_markers", [])
		item.face.texture = STAGE_BOSS if (unlocked and is_boss_stage) else STAGE_OPEN if unlocked else STAGE_LOCKED
		item.label.add_theme_color_override("font_color", Color("#fff6d6") if (unlocked and is_boss_stage) else Style.INK if unlocked else Color("#3c4e57"))
		for index in range(3):
			item.stars[index].visible = number <= highest
			item.stars[index].modulate = Color.WHITE if index < stars else Color(0.57, 0.49, 0.36, 0.28)
		item.next.visible = number == highest + 1
		item.next_label.visible = item.next.visible
		item.rating.visible = number <= mini(highest + 1, 99)
		item["boss_marker"] = number == 99 or number > 1 and number in state.get("boss_markers", [])
		item.boss.visible = bool(item.boss_marker)
		item.boss.disabled = item.button.disabled
		if item.boss.visible:
			item.button.accessibility_name += " Pirate Boss encounter."
			item.boss.accessibility_name = item.button.accessibility_name
	_challenge.disabled = blocked
	_challenge.focus_mode = Control.FOCUS_NONE if blocked else Control.FOCUS_ALL
	_upgrades.disabled = blocked
	_upgrades.focus_mode = Control.FOCUS_NONE if blocked else Control.FOCUS_ALL
	var frontier_stage: int = mini(highest + 1, 99)
	_play_cta.disabled = blocked
	_play_cta.focus_mode = Control.FOCUS_NONE if blocked else Control.FOCUS_ALL
	_play_cta.text = "Play Stage %d" % frontier_stage
	_play_cta.accessibility_name = "Play Stage %d. Launch your next stage immediately." % frontier_stage
	var pip_lv: int = int(state.get("pip_level", 0))
	_home.text = "Lv%d · Words" % pip_lv if state.has("pip_level") else "Words"
	_home.accessibility_name = "Word library and Pip level %d. Back to library." % pip_lv
	var is_muted: bool = bool(state.get("muted", false))
	_sound_button.visible = state.has("muted")
	_sound_button.text = "Muted" if is_muted else "Sound"
	_sound_button.accessibility_name = "Sound off. Turn game sound on" if is_muted else "Sound on. Mute game sound"
	_sound_button.focus_mode = Control.FOCUS_ALL if _sound_button.visible else Control.FOCUS_NONE
	var affordable: bool = not blocked and bool(state.get("upgrade_affordable", false))
	var prestige: int = int(state.get("prestige_rank", 0))
	_upgrade_sparkle.visible = affordable
	_upgrade_label.text = "Crown ★%d" % prestige if prestige > 0 else "Upgrade"
	_upgrades.accessibility_name = "Jelly Lv%d. Auto merge Lv%d. Star charm Lv%d.%s Open permanent upgrades.%s Higher levels cost coins." % [
		int(state.get("merged_level", 1)), int(state.get("auto_merge_level", 1)),
		int(state.get("star_charm_level", 1)),
		" Golden Crown rank %d." % prestige if prestige > 0 else "",
		" An upgrade is ready." if affordable else ""]
	_refresh_chapter_milestones(blocked)
	_wallet.text = str(int(state.get("coins", 0)))
	_wallet.set("accessibility_name", "%s saved coins" % _wallet.text)
	_status.text = str(state.get("error", "")) if not str(state.get("error", "")).is_empty() \
		else "Loading stage %d..." % int(state.get("pending_stage", 0)) if state.get("loading", false) else ""
	_status.add_theme_color_override("font_color", Style.WRONG if not str(state.get("error", "")).is_empty() else Style.INK)
	_retry.visible = not str(state.get("error", "")).is_empty()
	_status.visible = not _status.text.is_empty()
	_refresh_locks()
	set_process(is_visible_in_tree() and _active and not _reduced_motion)
	_layout()
	if is_visible_in_tree() and previous >= 0 and (previous != highest or not same_context):
		focus_frontier.call_deferred()


func set_reduced_motion(value: bool) -> void:
	if value != _reduced_motion:
		configure(_state, value)


func open(state: Dictionary, reduced_motion: bool = false) -> void:
	configure(state, reduced_motion)
	show()
	if not _journey_active():
		_pip.reset_rest()
	_layout()
	focus_frontier.call_deferred()


func close() -> void:
	_scroll.cancel_drag()
	_unlock_elapsed = ROUTE_SECONDS + UNLOCK_SECONDS
	_journey_camera_follow = false
	_pip.set_journey_pose("", _unlock_elapsed, 1.0, 1.0)
	_refresh_locks()
	hide()


func _hover_stage(number: int) -> void:
	_hovered_stage = number if number > 0 and not _nodes[number - 1].button.disabled \
		and _nodes[number - 1].button.is_visible_in_tree() and _active else 0
	_pose_nodes()
	_sync_guide()
	_queue_changed()


func _observe_pip_input(event: InputEvent) -> void:
	if not _active or not _pip.is_visible_in_tree() or _pip._idle_paused:
		return
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		return
	if (event is InputEventMouseMotion or event is InputEventScreenDrag) and _scroll.is_pointer_active():
		return
	var point: Vector2
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		point = event.position
	elif event is InputEventMouseButton or event is InputEventScreenTouch:
		if not event.pressed:
			return
		point = event.position
	else:
		return
	# Observe input without taking it from the medallion or scroll container.
	if _scroll.get_global_rect().has_point(point) and _pip.get_global_rect().has_point(point):
		_pip.pointer_activity()


func _on_user_scroll(distance: float) -> void:
	_journey_camera_follow = false
	_sync_guide()
	if _active and _pip.is_visible_in_tree() and not _pip._idle_paused:
		_pip.scroll_motion(distance)
		_queue_changed()


func _set_pressed(number: int) -> void:
	if number == _pressed_stage:
		return
	_pressed_stage = number if number > 0 and _active and is_visible_in_tree() else 0
	_pose_nodes()
	_sync_guide()
	_queue_changed()


func _clear_response() -> void:
	_hovered_stage = 0
	_pressed_stage = 0
	for item: Dictionary in _nodes:
		item.hover = 0.0
	_pose_nodes()
	_sync_guide()


func focus_frontier() -> void:
	if not is_visible_in_tree():
		return
	var index: int = mini(clampi(int(_state.get("highest_cleared", 0)), 0, 99), 98)
	var button: Button = _nodes[index].button
	if not button.disabled:
		_reveal_stage(index + 1)
		button.grab_focus()
	else:
		_home.grab_focus()


func _claim_chapter_milestone(chapter: int) -> void:
	if not _active or not is_visible_in_tree() or chapter < 1 or chapter > _chapters.size():
		return
	var threshold: int = int(_chapters[chapter - 1].get("milestone_threshold", 0))
	if threshold > 0:
		chapter_milestone_requested.emit(chapter, threshold)


func _chapter_earned_stars(chapter: int) -> int:
	var supplied: Dictionary = _state.get("chapter_stars", {})
	if supplied.has(chapter):
		return int(supplied[chapter])
	if supplied.has(str(chapter)):
		return int(supplied[str(chapter)])
	var ratings: Dictionary = _state.get("best_stars", {})
	var total: int = 0
	var first: int = (chapter - 1) * STAGES_PER_CHAPTER + 1
	for number in range(first, first + STAGES_PER_CHAPTER):
		total += int(ratings.get(str(number), 0))
	return total


func _refresh_chapter_milestones(blocked: bool) -> void:
	var claimed: Array = _state.get("chapter_milestones", [])
	for index in range(_chapters.size()):
		var chapter: int = index + 1
		var section: Dictionary = _chapters[index]
		var stars: int = _chapter_earned_stars(chapter)
		var next_claim: int = 0
		for threshold: int in Economy.CHAPTER_STAR_MILESTONES:
			if stars >= threshold and ("%d:%d" % [chapter, threshold]) not in claimed:
				next_claim = threshold
				break
		section["milestone_threshold"] = next_claim
		var button: Button = section.milestone
		button.visible = next_claim > 0
		button.disabled = blocked or next_claim <= 0
		if next_claim > 0:
			var coins: int = Economy.chapter_milestone_reward(next_claim)
			button.text = "Claim +%d" % coins
			button.accessibility_name = "Claim %d coins for reaching %d stars in %s" % [
				coins, next_claim, Catalog.CHAPTERS[index]]


func _sync_frontier_pill() -> void:
	if _frontier_pill == null or _nodes.is_empty():
		return
	var blocked: bool = bool(_state.get("loading", false)) or not str(_state.get("error", "")).is_empty()
	var highest: int = clampi(int(_state.get("highest_cleared", 0)), 0, 99)
	var frontier: int = mini(highest + 1, 99)
	var frontier_chapter: int = (frontier - 1) / STAGES_PER_CHAPTER
	var far_away: bool = abs(_chapter_index - frontier_chapter) >= 2
	_frontier_pill.visible = is_visible_in_tree() and not blocked and far_away
	_frontier_pill.disabled = blocked
	if _frontier_pill.visible:
		_frontier_pill.text = "↑ Stage %d" % frontier if frontier_chapter > _chapter_index else "↓ Stage %d" % frontier
		_frontier_pill.accessibility_name = "Jump back to frontier Stage %d" % frontier


func _select(number: int) -> void:
	if number < 1 or number > Catalog.MAX_STAGE or not _active or not is_visible_in_tree():
		return
	if _nodes[number - 1].button.disabled or not _nodes[number - 1].button.is_visible_in_tree():
		return
	var item: Dictionary = _nodes[number - 1]
	var viewport: Rect2 = _scroll.get_global_rect()
	if not viewport.intersects(item.button.get_global_rect()) \
		and not (item.boss.is_visible_in_tree() and viewport.intersects(item.boss.get_global_rect())):
		return
	stage_selected.emit(number)


func show_chapter(number: int) -> bool:
	if number < 1 or number > Catalog.CHAPTERS.size() or not _active or not is_visible_in_tree() \
		or _state.get("loading", false) or not str(_state.get("error", "")).is_empty():
		return false
	_scroll.cancel_drag()
	_journey_camera_follow = false
	_clear_response()
	var frontier: int = mini(clampi(int(_state.get("highest_cleared", 0)), 0, 99) + 1, 99)
	var first: int = (number - 1) * STAGES_PER_CHAPTER + 1
	var anchor: int = frontier if frontier >= first and frontier < first + STAGES_PER_CHAPTER else first
	_reveal_stage(anchor)
	return true


func _reveal_stage(number: int) -> void:
	if number < 1 or number > Catalog.MAX_STAGE or not is_visible_in_tree():
		return
	_scroll.cancel_drag()
	_pip.cancel_scroll_motion()
	if _journey_active() and _journey_camera_follow and number == _unlock_from + 1:
		_frame_journey()
		_refresh_viewport()
		return
	_journey_camera_follow = false
	var button: Button = _nodes[number - 1].button
	_scroll.ensure_control_visible(button)
	var maximum: float = _scroll.get_v_scroll_bar().max_value - _scroll.get_v_scroll_bar().page
	_scroll.scroll_vertical = roundi(clampf(button.position.y - (_scroll.size.y - button.size.y) * 0.45, 0.0, maximum))
	if number == 99 and _nodes[98].boss_frame.get_rect().merge(button.get_rect()).size.y + 8.0 / _scale <= _scroll.size.y:
		var portrait_top: int = maxi(0, floori(_nodes[98].boss_frame.position.y - 8.0 / _scale))
		var button_bottom: int = maxi(0, ceili(button.get_rect().end.y - _scroll.size.y))
		_scroll.scroll_vertical = maxi(button_bottom, mini(_scroll.scroll_vertical, portrait_top))
	var focus_bounds: Rect2 = button.get_rect()
	if number == int(_state.get("highest_cleared", 0)) + 1:
		focus_bounds = focus_bounds.merge(_pip.get_rect())
	if _nodes[number - 1].boss.visible:
		focus_bounds = focus_bounds.merge(_nodes[number - 1].boss.get_rect())
	for section: Dictionary in _chapters:
		var banner: Rect2 = section.banner.get_rect()
		if banner.position.y < _scroll.scroll_vertical and banner.end.y > _scroll.scroll_vertical:
			var aligned: int = ceili(banner.end.y + 4.0 / _scale)
			if aligned <= maximum and focus_bounds.position.y >= aligned \
				and focus_bounds.end.y <= aligned + _scroll.size.y:
				_scroll.scroll_vertical = aligned
	_refresh_viewport()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not _active:
		return
	_observe_pip_input(event)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
		if not _state.get("loading", false) and str(_state.get("error", "")).is_empty():
			_scroll.cancel_drag()
			_clear_response()
			_scroll.scroll_by_user(roundi(_scroll.size.y * (0.85 if event.keycode == KEY_PAGEDOWN else -0.85)))
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventJoypadButton or event.button_index != JOY_BUTTON_A:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is Button and is_ancestor_of(focused):
		if event.pressed and not focused.disabled:
			focused.pressed.emit()
		get_viewport().set_input_as_handled()


func navigation_controls() -> Array[Control]:
	var controls: Array[Control] = []
	if not is_visible_in_tree():
		return controls
	controls.append(_home)
	if _sound_button.is_visible_in_tree() and not _sound_button.disabled:
		controls.append(_sound_button)
	if not _play_cta.disabled:
		controls.append(_play_cta)
	if not _upgrades.disabled:
		controls.append(_upgrades)
	if not _challenge.disabled:
		controls.append(_challenge)
	if _retry.visible:
		controls.append(_retry)
	if _frontier_pill.is_visible_in_tree() and not _frontier_pill.disabled:
		controls.append(_frontier_pill)
	if _rpg_pill.is_visible_in_tree() and not _rpg_pill.disabled:
		controls.append(_rpg_pill)
	for item: Dictionary in _nodes:
		if item.button.is_visible_in_tree() and not item.button.disabled:
			controls.append(item.button)
	return controls


func _layout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var s: float = Style.ui_scale(self)
	_scale = s
	_sky.size = size
	_biome_backdrop.size = size
	_biome_backdrop.position = Vector2.ZERO
	var css_w: float = size.x * s
	var css_h: float = size.y * s
	var narrow: bool = css_w < 700.0
	var compact_h: bool = css_h <= 430.0
	var width: float = minf(size.x - 24.0 / s, 1000.0 / s)
	var left: float = (size.x - width) * 0.5
	var top: float = (8.0 if compact_h else 12.0) / s
	var header_bottom: float = top + (54.0 if compact_h else 62.0) / s
	_header_plate.position = Vector2(0.0, 0.0)
	_header_plate.size = Vector2(size.x, header_bottom)
	var hdr_box := StyleBoxFlat.new()
	hdr_box.bg_color = Color("#fffbf2", 0.94)
	hdr_box.border_color = Color("#cbb284", 0.88)
	hdr_box.border_width_bottom = maxi(2, ceili(3.0 / s))
	hdr_box.shadow_color = Color("#1e312c", 0.13)
	hdr_box.shadow_size = ceili(10.0 / s)
	hdr_box.shadow_offset = Vector2(0.0, 3.0 / s)
	_header_plate.add_theme_stylebox_override("panel", hdr_box)

	# Top-left: Word Library / Pip Level pill (serves as _home contract)
	Style.action_button(_home, Style.GOOD, false)
	_home.custom_minimum_size = Vector2.ZERO
	var home_font_px: int = ceili((12.0 if narrow else 13.5) / s)
	_home.add_theme_font_size_override("font_size", home_font_px)
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var surf: StyleBox = _home.get_theme_stylebox(st)
		surf.content_margin_left = (8.0 if narrow else 12.0) / s
		surf.content_margin_right = (8.0 if narrow else 12.0) / s
		surf.content_margin_top = 4.0 / s
		surf.content_margin_bottom = 4.0 / s
	var home_label_w: float = _home.get_theme_font("font").get_string_size(_home.text, HORIZONTAL_ALIGNMENT_LEFT, -1, home_font_px).x
	var home_w: float = maxf(ceilf(44.0 / s), ceilf(home_label_w + (20.0 if narrow else 28.0) / s))
	var hdr_btn_h: float = ceilf(44.0 / s)
	var hdr_btn_y: float = (header_bottom - hdr_btn_h) * 0.5
	_home.position = Vector2(left, hdr_btn_y)
	_home.size = Vector2(home_w, hdr_btn_h)

	# Top-right: Sound toggle (when app supplies mute state) + Gold Coins capsule
	var right_edge: float = left + width
	if _sound_button.visible:
		var muted: bool = bool(_state.get("muted", false))
		Style.action_button(_sound_button, Style.MUTED if muted else Style.GOOD, false)
		_sound_button.custom_minimum_size = Vector2.ZERO
		var snd_px: int = ceili((11.5 if narrow else 13.0) / s)
		_sound_button.add_theme_font_size_override("font_size", snd_px)
		for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			var surf: StyleBox = _sound_button.get_theme_stylebox(st)
			surf.content_margin_left = 8.0 / s
			surf.content_margin_right = 8.0 / s
			surf.content_margin_top = 4.0 / s
			surf.content_margin_bottom = 4.0 / s
		var snd_w: float = maxf(ceilf(44.0 / s), ceilf(_sound_button.get_theme_font("font").get_string_size(_sound_button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, snd_px).x + 20.0 / s))
		_sound_button.size = Vector2(snd_w, hdr_btn_h)
		_sound_button.position = Vector2(right_edge - snd_w, hdr_btn_y)
		right_edge = _sound_button.position.x - 8.0 / s

	_wallet.visible = true
	var wallet_pixels: int = ceili((14.5 if narrow else 16.0) / s)
	_wallet.add_theme_font_size_override("font_size", wallet_pixels)
	var wallet_ink: float = _wallet.get_theme_font("font").get_string_size(_wallet.text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, wallet_pixels).x
	var wallet_end: float = right_edge - 9.0 / s
	_wallet.position = Vector2(wallet_end - wallet_ink, hdr_btn_y)
	_wallet.size = Vector2(wallet_ink, hdr_btn_h)
	_wallet.add_theme_color_override("font_color", Color("#563812"))
	_wallet_icon.size = Vector2.ONE * (20.0 if narrow else 22.0) / s
	_wallet_icon.position = Vector2(_wallet.position.x - (24.0 if narrow else 28.0) / s,
		hdr_btn_y + (hdr_btn_h - _wallet_icon.size.y) * 0.5)
	var pill_left: float = _wallet_icon.position.x - 8.0 / s
	var pill_right: float = right_edge
	_wallet_pill.position = Vector2(pill_left, hdr_btn_y + 4.0 / s)
	_wallet_pill.size = Vector2(maxf(44.0 / s, pill_right - pill_left), hdr_btn_h - 8.0 / s)
	_wallet_pill.add_theme_stylebox_override("panel", Style.tactile_pill(Color("#fff4ce"), Color("#c98c24"), 18.0, s, 3.2, false, Color("#6e440c")))

	# Top-center title & live status subtitle
	_heading.position = Vector2(_home.get_rect().end.x + 10.0 / s, (4.0 if compact_h else 8.0) / s)
	var title_end: float = _wallet_pill.position.x - 10.0 / s
	var title_width: float = maxf(1.0, title_end - _heading.position.x)
	var heading_pixels: int = ceili((20.0 if narrow or compact_h else 27.0) / s)
	var heading_font: Font = _heading.get_theme_font("font")
	var heading_ink: float = heading_font.get_string_size(_heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, heading_pixels).x
	if heading_ink > title_width:
		heading_pixels = maxi(1, floori(heading_pixels * title_width / heading_ink))
	_heading.add_theme_font_size_override("font_size", heading_pixels)
	_heading.size = Vector2(title_width, (24.0 if compact_h else 30.0) / s)
	_subtitle.position = Vector2(_heading.position.x, _heading.position.y + _heading.size.y - 2.0 / s)
	_subtitle.size = Vector2(title_width, 19.0 / s)
	var highest: int = int(_state.get("highest_cleared", 0))
	var frontier_stage: int = mini(highest + 1, 99)
	var target: int = BossCatalog.chase_target(highest)
	_subtitle.text = "Stage %d / 99" % frontier_stage if narrow else "Stage %d / 99 · Collect words, earn stars" % frontier_stage
	if highest > 0 and target > 0:
		_subtitle.text = "Pirate · Stage %d" % target if narrow else "Catch Pirate · Stage %d" % target
	elif highest == 99:
		_subtitle.text = "Compass recovered!" if 8 in _state.get("boss_victories", []) \
			else "99 adventures complete"
	var sub_px: int = ceili((11.5 if narrow else 13.0) / s)
	var sub_font: Font = _subtitle.get_theme_font("font")
	var sub_ink: float = sub_font.get_string_size(_subtitle.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_px).x
	if sub_ink > title_width:
		sub_px = maxi(1, floori(sub_px * title_width / sub_ink))
	_subtitle.add_theme_font_size_override("font_size", sub_px)
	_subtitle.add_theme_color_override("font_color", Color("#35554c"))

	var status_height: float = 64.0 / s if _status.visible else 0.0
	_status.position = Vector2(left, header_bottom)
	_status.size = Vector2(width - (84.0 / s if _retry.visible else 0.0), status_height)
	_status.add_theme_font_size_override("font_size", ceili(14.0 / s))
	_retry.position = Vector2(left + width - 78.0 / s, header_bottom + 8.0 / s)
	_retry.size = Vector2(78, 44) / s

	# Bottom Main Lobby Action Dock — sits cleanly BELOW _scroll so NO dock button ever overlaps the map viewport!
	var rpg_ready: bool = _state.has("rpg_claimable")
	var blocked: bool = bool(_state.get("loading", false)) or not str(_state.get("error", "")).is_empty()
	var two_row_dock: bool = narrow and not compact_h
	var dock_btn_h: float = ceilf(44.0 / s)
	var dock_cta_h: float = ceilf((46.0 if compact_h else 50.0) / s)
	var dock_pad_v: float = (6.0 if compact_h else 10.0) / s
	var dock_gap: float = 8.0 / s
	var dock_h: float = (dock_pad_v * 2.0 + dock_cta_h + dock_gap + dock_btn_h) if two_row_dock else (dock_pad_v * 2.0 + dock_cta_h)
	var dock_top: float = size.y - dock_h
	_dock_plate.position = Vector2(0.0, dock_top)
	_dock_plate.size = Vector2(size.x, dock_h)
	var dock_box := StyleBoxFlat.new()
	dock_box.bg_color = Color("#fffbf2", 0.96)
	dock_box.border_color = Color("#cbb284", 0.88)
	dock_box.border_width_top = maxi(2, ceili(2.5 / s))
	dock_box.shadow_color = Color("#1e312c", 0.14)
	dock_box.shadow_size = ceili(10.0 / s)
	dock_box.shadow_offset = Vector2(0.0, -3.0 / s)
	_dock_plate.add_theme_stylebox_override("panel", dock_box)

	# Style primary Play Stage CTA
	Style.action_button(_play_cta, Color("#1f7d57"), true)
	_play_cta.custom_minimum_size = Vector2.ZERO
	_play_cta.add_theme_font_size_override("font_size", ceili((15.5 if narrow or compact_h else 17.0) / s))
	_play_cta.add_theme_constant_override("icon_max_width", ceili(18.0 / s))
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var surf: StyleBox = _play_cta.get_theme_stylebox(st)
		surf.content_margin_left = 12.0 / s
		surf.content_margin_right = 12.0 / s
		surf.content_margin_top = 4.0 / s
		surf.content_margin_bottom = 4.0 / s

	# Style Challenge button
	Style.action_button(_challenge, Style.GOOD, false)
	_challenge.custom_minimum_size = Vector2.ZERO
	_challenge.add_theme_font_size_override("font_size", ceili((13.0 if narrow else 14.0) / s))
	_challenge.add_theme_constant_override("icon_max_width", ceili((18.0 if narrow else 22.0) / s))
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var surface: StyleBox = _challenge.get_theme_stylebox(state)
		surface.content_margin_left = 8.0 / s
		surface.content_margin_right = 8.0 / s
		surface.content_margin_top = 4.0 / s
		surface.content_margin_bottom = 4.0 / s

	# Style Upgrades button (with merged level badge + affordable gold glow)
	var affordable: bool = not _upgrades.disabled and bool(_state.get("upgrade_affordable", false))
	Style.action_button(_upgrades, Color("#b57a20") if affordable else Style.GOOD)
	_upgrades.custom_minimum_size = Vector2.ZERO
	if affordable:
		_upgrades.add_theme_stylebox_override("normal", Style.gold_button_box(s, false, false))
		_upgrades.add_theme_stylebox_override("hover", Style.gold_button_box(s, true, false))
		_upgrades.add_theme_stylebox_override("pressed", Style.gold_button_box(s, false, true))
		_upgrade_label.add_theme_color_override("font_color", Color("#563812"))
	else:
		_upgrades.add_theme_stylebox_override("normal", Style.tactile_pill(Color("#f2fbf4"), Color("#8eb99a"), 14.0, s, 4.0, false))
		_upgrades.add_theme_stylebox_override("hover", Style.tactile_pill(Color("#ffffff"), Color("#5d9973"), 14.0, s, 4.2, false))
		_upgrades.add_theme_stylebox_override("pressed", Style.tactile_pill(Color("#dcf2e3"), Color("#3e7c5a"), 14.0, s, 4.0, true))
		_upgrade_label.add_theme_color_override("font_color", Style.INK)

	# Style Adventurer Pack (RPG) pill inside the dock
	_rpg_pill.visible = rpg_ready and not blocked and is_visible_in_tree()
	_rpg_pill.disabled = blocked
	if rpg_ready:
		var claims: int = int(_state.get("rpg_claimable", 0))
		var stance_badge: String = str(_state.get("rpg_stance_badge", "PACK"))
		_rpg_pill.text = "%s · %d!" % [stance_badge, claims] if claims > 0 else stance_badge
		_rpg_pill.accessibility_name = "Pip's Adventurer Pack. %s.%s" % [
			stance_badge, " %d rewards ready to claim." % claims if claims > 0 else ""]
		Style.action_button(_rpg_pill, Style.AMBER_INK if claims > 0 else Style.GOOD, claims > 0)
		if claims > 0:
			_rpg_pill.add_theme_stylebox_override("normal", Style.gold_button_box(s, false, false))
			_rpg_pill.add_theme_stylebox_override("hover", Style.gold_button_box(s, true, false))
			_rpg_pill.add_theme_stylebox_override("pressed", Style.gold_button_box(s, false, true))
			_rpg_pill.add_theme_color_override("font_color", Color("#563812"))
			_rpg_pill.add_theme_constant_override("outline_size", 0)
		_rpg_pill.custom_minimum_size = Vector2.ZERO
		_rpg_pill.add_theme_font_size_override("font_size", ceili((12.0 if narrow else 13.0) / s))

	# Position Dock controls cleanly:
	# - Narrow Portrait (two rows): Row 1 = full-width Hero `Play Stage N`; Row 2 = `Upgrades` | `Challenge` | `Pack`
	# - Wide / Landscape (single row): `Upgrades` | `Play Stage N` (hero center) | `Challenge` | `Pack`
	var dock_w: float = minf(width, (460.0 if two_row_dock else 920.0) / s)
	var dock_x: float = (size.x - dock_w) * 0.5
	if two_row_dock:
		_play_cta.position = Vector2(dock_x, dock_top + dock_pad_v)
		_play_cta.size = Vector2(dock_w, dock_cta_h)
		var row2_y: float = _play_cta.position.y + dock_cta_h + dock_gap
		var has_rpg: bool = _rpg_pill.visible
		var gaps_total: float = dock_gap * (2.0 if has_rpg else 1.0)
		var avail: float = maxf(1.0, dock_w - gaps_total)
		var upg_w: float = floorf(avail * (0.44 if has_rpg else 0.56))
		var ch_w: float = floorf(avail * (0.34 if has_rpg else 0.44))
		var rpg_w: float = maxf(44.0 / s, avail - upg_w - ch_w)
		_upgrades.position = Vector2(dock_x, row2_y)
		_upgrades.size = Vector2(upg_w, dock_btn_h)
		_challenge.position = Vector2(_upgrades.position.x + upg_w + dock_gap, row2_y)
		_challenge.size = Vector2(ch_w, dock_btn_h)
		if has_rpg:
			_rpg_pill.position = Vector2(_challenge.position.x + ch_w + dock_gap, row2_y)
			_rpg_pill.size = Vector2(rpg_w, dock_btn_h)
	else:
		var row_y: float = dock_top + dock_pad_v
		var has_rpg: bool = _rpg_pill.visible
		var gaps_total: float = dock_gap * (3.0 if has_rpg else 2.0)
		var avail: float = maxf(1.0, dock_w - gaps_total)
		var upg_w: float = minf(190.0 / s, floorf(avail * (0.28 if has_rpg else 0.34)))
		var ch_w: float = minf(148.0 / s, floorf(avail * (0.22 if has_rpg else 0.28)))
		var rpg_w: float = minf(124.0 / s, floorf(avail * 0.18)) if has_rpg else 0.0
		var cta_w: float = maxf(130.0 / s, avail - upg_w - ch_w - rpg_w)
		var used_w: float = upg_w + cta_w + ch_w + rpg_w + gaps_total
		var start_x: float = (size.x - used_w) * 0.5
		_upgrades.position = Vector2(start_x, row_y + (dock_cta_h - dock_btn_h) * 0.5)
		_upgrades.size = Vector2(upg_w, dock_btn_h)
		_play_cta.position = Vector2(_upgrades.position.x + upg_w + dock_gap, row_y)
		_play_cta.size = Vector2(cta_w, dock_cta_h)
		_challenge.position = Vector2(_play_cta.position.x + cta_w + dock_gap, row_y + (dock_cta_h - dock_btn_h) * 0.5)
		_challenge.size = Vector2(ch_w, dock_btn_h)
		if has_rpg:
			_rpg_pill.position = Vector2(_challenge.position.x + ch_w + dock_gap, row_y + (dock_cta_h - dock_btn_h) * 0.5)
			_rpg_pill.size = Vector2(rpg_w, dock_btn_h)

	# Fit Upgrades inner badge & text cleanly inside _upgrades.size
	_merged_level_badge.set_level(int(_state.get("merged_level", 1)))
	_merged_level_badge.tooltip_text = ""
	var badge_w: float = minf(92.0 / s, _upgrades.size.x * 0.52)
	_merged_level_badge.layout_badge(Rect2(Vector2(6.0 / s, (_upgrades.size.y - 28.0 / s) * 0.5), Vector2(badge_w, 28.0 / s)), s)
	_merged_level_badge.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var upg_txt_x: float = badge_w + 8.0 / s
	var upg_txt_w: float = maxf(1.0, _upgrades.size.x - upg_txt_x - 6.0 / s)
	var upg_font_px: int = ceili((12.0 if narrow else 13.0) / s)
	var upg_font: Font = _upgrade_label.get_theme_font("font")
	var upg_ink: float = upg_font.get_string_size(_upgrade_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, upg_font_px).x
	if upg_ink > upg_txt_w:
		upg_font_px = maxi(1, floori(upg_font_px * upg_txt_w / upg_ink))
	_upgrade_label.position = Vector2(upg_txt_x, 0.0)
	_upgrade_label.size = Vector2(upg_txt_w, _upgrades.size.y)
	_upgrade_label.add_theme_font_size_override("font_size", upg_font_px)
	_upgrade_sparkle.size = Vector2.ONE * 16.0 / s
	_upgrade_sparkle.position = Vector2(_upgrades.size.x - 14.0 / s, 2.0 / s)

	# Ensure Challenge label + medal fit cleanly on every narrow screen
	var ch_surface: StyleBox = _challenge.get_theme_stylebox("normal")
	var ch_inner_w: float = maxf(1.0, _challenge.size.x - ch_surface.get_minimum_size().x)
	var ch_px: int = ceili((12.5 if narrow else 14.0) / s)
	var ch_icon_w: float = (16.0 if narrow else 22.0) / s
	_challenge.add_theme_constant_override("icon_max_width", ceili(ch_icon_w))
	var ch_gap: float = float(_challenge.get_theme_constant("h_separation"))
	var ch_font: Font = _challenge.get_theme_font("font")
	while ch_px > 9 and ch_font.get_string_size(_challenge.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ch_px).x + ch_icon_w + ch_gap > ch_inner_w:
		ch_px -= 1
	_challenge.add_theme_font_size_override("font_size", ch_px)

	_content.custom_minimum_size.x = 0.0
	_scroll.position = Vector2(left, header_bottom + status_height)
	_scroll.size = Vector2(width, maxf(1.0, dock_top - _scroll.position.y))
	var chapter_height: float = 1160.0 / s
	var summit_space: float = 132.0 / s
	var node_size := Vector2(98, 104) / s
	var amplitude: float = minf(width * 0.27, 240.0 / s)
	for index in range(_chapters.size()):
		var section: Dictionary = _chapters[index]
		var biome: Dictionary = BIOMES[index]
		var y: float = summit_space + (_chapters.size() - 1 - index) * chapter_height
		var banner_width: float = minf(width - 16.0 / s, 340.0 / s)
		section.banner.position = Vector2((width - banner_width) * 0.5,
			y + chapter_height - 76.0 / s)
		section.banner.size = Vector2(banner_width, 52.0 / s)
		section.banner.clip_contents = false
		var banner_style: StyleBoxFlat = Style.chapter_banner_box(s)
		banner_style.bg_color = biome.banner_bg
		banner_style.border_color = biome.banner_edge
		banner_style.content_margin_top = 0.0
		banner_style.content_margin_bottom = 0.0
		section.banner.add_theme_stylebox_override("panel", banner_style)
		var chapter_title_width: float = banner_width - 24.0 / s
		var chapter_stars: int = _chapter_earned_stars(index + 1)
		var num_px: int = ceili(11.0 / s)
		section.number.text = "CH %02d · %d-%d · %d/27" % [
			index + 1, index * STAGES_PER_CHAPTER + 1, (index + 1) * STAGES_PER_CHAPTER, chapter_stars]
		section.number.add_theme_color_override("font_color", biome.banner_edge.darkened(0.28))
		section.number.add_theme_font_size_override("font_size", num_px)
		section.number.position = Vector2(12.0 / s, 27.0 / s)
		section.number.size = Vector2(chapter_title_width - 16.0 / s, 18.0 / s)
		var num_font: Font = section.number.get_theme_font("font")
		var num_w: float = num_font.get_string_size(section.number.text, HORIZONTAL_ALIGNMENT_LEFT, -1, num_px).x
		var star_sz: float = 13.0 / s
		var star_icon: TextureRect = section.star_icon
		star_icon.size = Vector2.ONE * star_sz
		star_icon.position = Vector2(section.number.position.x + (section.number.size.x + num_w) * 0.5 + 3.0 / s,
			section.number.position.y + (section.number.size.y - star_sz) * 0.5)
		star_icon.modulate = Color("#f6bd34") if chapter_stars > 0 else Color("#9e9a8a", 0.55)
		section.title.position = Vector2(12.0 / s, 3.0 / s)
		section.title.size = Vector2(chapter_title_width, 24.0 / s)
		section.title.add_theme_color_override("font_color", Style.INK)
		# Keep horizontal scenery cleanly clear of the stage buttons on narrow phones while rich on desktop.
		var milestone: Button = section.milestone
		Style.action_button(milestone, Color("#a36927"))
		milestone.custom_minimum_size = Vector2.ZERO
		milestone.add_theme_stylebox_override("normal", Style.gold_button_box(s, false))
		milestone.add_theme_stylebox_override("hover", Style.gold_button_box(s, true))
		milestone.add_theme_color_override("font_color", Color("#563812"))
		milestone.add_theme_font_size_override("font_size", ceili(11.5 / s))
		milestone.size = Vector2(minf(112.0 / s, banner_width * 0.40), 28.0 / s)
		# Place milestone claim pill cleanly beside the chapter banner (right side, or tucked cleanly below banner)
		# so it NEVER collides with Stage 1 / 10 / 19 medallion above the banner!
		var side_space: float = width - section.banner.get_rect().end.x - 10.0 / s
		if side_space >= milestone.size.x:
			milestone.position = Vector2(section.banner.get_rect().end.x + 8.0 / s,
				section.banner.position.y + (section.banner.size.y - milestone.size.y) * 0.5)
		else:
			milestone.position = Vector2(section.banner.position.x + (banner_width - milestone.size.x) * 0.5,
				section.banner.get_rect().end.y + 3.0 / s)
		var pixels: int = ceili((18.0 if size.x * s < 600.0 else 20.0) / s)
		var title_font: Font = section.title.get_theme_font("font")
		while pixels > 1 and title_font.get_string_size(section.title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > chapter_title_width:
			pixels -= 1
		section.title.add_theme_font_size_override("font_size", pixels)
		# Rich layered biome scenery: horizon hills, left/right landmarks, mid-slope flora, and drifting clouds.
		var scenery_width: float = minf(width * 0.36, 265.0 / s)
		var mid_width: float = minf(width * 0.27, 200.0 / s)
		var prop_width: float = minf(width * 0.14, 104.0 / s)
		section.hills.position = Vector2(0, y + chapter_height - 320.0 / s)
		section.hills.size = Vector2(width, 300.0 / s)
		section.hills.modulate = biome.hill.lerp(Color.WHITE, 0.22)
		section.hills.modulate.a = 0.56
		# Bottom-left landmark anchored cleanly along the left valley margin
		section.left.position = Vector2(6.0 / s, y + chapter_height - 345.0 / s)
		section.left.size = Vector2(scenery_width, 235.0 / s)
		section.left.modulate = Color.WHITE.lerp(biome.sky, 0.08)
		section.left.modulate.a = 0.96
		# Upper-right landmark perched on upper-right valley overlook
		section.right.position = Vector2(width - scenery_width - 6.0 / s, y + 235.0 / s)
		section.right.size = Vector2(scenery_width, 240.0 / s)
		section.right.modulate = Color.WHITE.lerp(biome.sky, 0.06)
		section.right.modulate.a = 0.96
		# Mid-left secondary biome landmark (fills the upper-left valley cleanly without crowding the path)
		section.mid_left.position = Vector2(10.0 / s, y + 175.0 / s)
		section.mid_left.size = Vector2(mid_width, 185.0 / s)
		section.mid_left.modulate = Color.WHITE.lerp(biome.sky, 0.10)
		section.mid_left.modulate.a = 0.92
		# Mid-right secondary shrub / companion flora
		section.mid_right.position = Vector2(width - mid_width * 0.85 - 10.0 / s, y + 570.0 / s)
		section.mid_right.size = Vector2(mid_width * 0.82, 148.0 / s)
		section.mid_right.modulate = Color.WHITE.lerp(biome.hill_hi, 0.12)
		section.mid_right.modulate.a = 0.94
		# Story accent prop tucked into outer margin so it never collides with stage medallions
		var accent_left: bool = index % 2 == 0
		section.accent_prop.position = Vector2(18.0 / s if accent_left else width - prop_width - 18.0 / s,
			y + (535.0 if accent_left else 785.0) / s)
		section.accent_prop.size = Vector2(prop_width, prop_width * 0.88)
		section.accent_prop.modulate = Color(1.0, 1.0, 1.0, 0.94)
		section.shrubs.position = Vector2(18.0 / s, y + chapter_height - 146.0 / s)
		section.shrubs.size = Vector2(minf(width * 0.34, 240.0 / s), 86.0 / s)
		section.shrubs.modulate = Color.WHITE.lerp(biome.hill_hi, 0.18)
		section.shrubs.modulate.a = 0.92
		section.grove.position = Vector2(width - minf(width * 0.28, 195.0 / s) - 10.0 / s, y + chapter_height - 295.0 / s)
		section.grove.size = Vector2(minf(width * 0.28, 195.0 / s), 220.0 / s)
		section.grove.modulate = Color.WHITE.lerp(biome.hill_hi, 0.15)
		section.grove.modulate.a = 0.88
		# Soft sunlit clouds tucked at opposite sides of each chapter
		var cloud_w: float = minf(width * 0.34, 240.0 / s)
		section.cloud_a.position = Vector2(width * 0.04, y + 56.0 / s)
		section.cloud_a.size = Vector2(cloud_w, cloud_w * 0.48)
		section.cloud_a.modulate = Color(1.0, 1.0, 1.0, 0.46)
		section.cloud_b.position = Vector2(width - cloud_w * 0.92 - width * 0.03, y + 730.0 / s)
		section.cloud_b.size = Vector2(cloud_w * 0.88, cloud_w * 0.42)
		section.cloud_b.modulate = Color(1.0, 1.0, 1.0, 0.40)
		for key: String in ["left", "right", "mid_left", "mid_right", "accent_prop", "grove", "shrubs"]:
			section[key].pivot_offset = Vector2(section[key].size.x * 0.5, section[key].size.y)
	for item: Dictionary in _nodes:
		var number: int = int(item.number)
		var chapter: int = (number - 1) / STAGES_PER_CHAPTER
		var step: int = (number - 1) % STAGES_PER_CHAPTER
		var center := Vector2(width * 0.5 + sin(float(step) * PI * 0.5) * amplitude,
			summit_space + (_chapters.size() - chapter) * chapter_height - (136.0 + step * 116.0) / s)
		var button: Button = item.button
		button.visible = true
		item.boss.visible = bool(item.get("boss_marker", number == 99))
		item.boss_frame.visible = number == 99
		item.boss_aura.visible = number == 99
		button.position = center - node_size * 0.5
		button.size = node_size
		item.face.position = Vector2(11, 0) / s
		item.face_rest = item.face.position
		item.face.size = Vector2.ONE * 76.0 / s
		item.face.pivot_offset = item.face.size * 0.5
		item.halo.position = Vector2(-11, -22) / s
		item.halo.size = Vector2.ONE * 120.0 / s
		item.glint.position = Vector2(17, 8) / s
		item.glint.size = Vector2.ONE * 15.0 / s
		var focus := Style.box(Color.TRANSPARENT, Color("#fff0bd"), ceili(39.0 / s), maxi(1, roundi(2.0 / s)))
		focus.expand_margin_left = -10.0 / s
		focus.expand_margin_right = -10.0 / s
		focus.expand_margin_top = 1.0 / s
		focus.expand_margin_bottom = -27.0 / s
		button.add_theme_stylebox_override("focus", focus)
		item.label.position = item.face.position + Vector2(0, 8) / s
		item.label.size = Vector2(76, 60) / s
		item.label.add_theme_font_size_override("font_size", ceili((32.0 if number == highest + 1 else 30.0) / s))
		item.rating.position = Vector2(8, 78) / s
		item.rating.size = Vector2(82, 24) / s
		item.rating.add_theme_stylebox_override("panel",
			Style.tactile_pill(Color("#258a62") if number == highest + 1 else Color("#fffaf0"),
				Color("#175c40") if number == highest + 1 else Color("#d2b782"),
				12.0, s, 3.0 if number == highest + 1 else 2.2, false, Color("#154531") if number == highest + 1 else Color("#5e431c")))
		item.next.position = Vector2(24, 83) / s
		item.next.size = Vector2.ONE * 14.0 / s
		item.next.modulate = Color.WHITE if number == highest + 1 else Style.GOOD
		item.next_label.position = Vector2(43, 78) / s
		item.next_label.size = Vector2(37, 24) / s
		item.next_label.add_theme_font_size_override("font_size", ceili(12.0 / s))
		item.next_label.add_theme_color_override("font_color", Color.WHITE if number == highest + 1 else Style.GOOD)
		item.lock_glow.position = Vector2(56, 43) / s
		item.lock_glow.size = Vector2.ONE * 36.0 / s
		item.padlock.position = Vector2(65, 52) / s
		item.padlock.size = Vector2.ONE * 19.0 / s
		item.padlock.pivot_offset = item.padlock.size * 0.5
		var boss_size: float = minf(124.0 / s, maxf(68.0 / s, _scroll.size.y - node_size.y - 26.0 / s)) \
			if number == 99 else 68.0 / s
		item.boss.position = button.position + Vector2((node_size.x - boss_size) * 0.5, -boss_size)
		if number == highest + 1 and item.boss.visible:
			var on_right: bool = width - button.get_rect().end.x >= button.position.x
			var frame_margin: float = 18.0 / s if number == 99 else 0.0
			var room: float = maxf(button.position.x, width - button.get_rect().end.x)
			boss_size = minf(boss_size, room - 8.0 / s - frame_margin * 2.0)
			item.boss.position = Vector2(button.get_rect().end.x + 8.0 / s + frame_margin if on_right \
				else button.position.x - 8.0 / s - frame_margin - boss_size,
				button.position.y + 8.0 / s - boss_size * 0.5)
		elif item.boss.visible and number % STAGES_PER_CHAPTER == 0 and number < 99:
			# Place chapter-end Pirate beside its stage medallion so Pirate's hat never touches the next chapter's banner!
			var side_right: bool = (number / STAGES_PER_CHAPTER) % 2 == 1
			var bx: float = button.get_rect().end.x + 6.0 / s if side_right else button.position.x - boss_size - 6.0 / s
			item.boss.position = Vector2(clampf(bx, 4.0 / s, width - boss_size - 4.0 / s),
				button.position.y + (node_size.y - boss_size) * 0.25)
		item.boss.size = Vector2.ONE * boss_size
		item.boss_aura.position = item.boss.position - Vector2.ONE * 16.0 / s
		item.boss_aura.size = item.boss.size + Vector2.ONE * 32.0 / s
		item.boss_frame.position = item.boss.position - Vector2.ONE * 18.0 / s
		item.boss_frame.size = item.boss.size + Vector2.ONE * 36.0 / s
		for index in range(3):
			var star: TextureRect = item.stars[index]
			star.position = Vector2((14.0 + index * 24.0) / s, 79.0 / s)
			star.size = Vector2.ONE * 22.0 / s
	_content.custom_minimum_size = Vector2(0.0, summit_space + chapter_height * _chapters.size())
	_content.size.x = width
	_ambient_overlay.position = Vector2.ZERO
	_ambient_overlay.size = Vector2(width, _content.custom_minimum_size.y)
	_layout_chapter_rail(left, width, s)
	var curve := Curve2D.new()
	var earned := Curve2D.new()
	for item: Dictionary in _nodes:
		var center: Vector2 = item.button.get_rect().get_center()
		curve.add_point(center, Vector2(0, 40.0 / s), Vector2(0, -40.0 / s))
		if int(item.number) <= highest:
			earned.add_point(center, Vector2(0, 40.0 / s), Vector2(0, -40.0 / s))
	_route_points = curve.get_baked_points()
	_earned_points = earned.get_baked_points()
	_pip.custom_minimum_size = Vector2.ZERO
	_pip.size = Vector2(112, 84) / s
	Style.action_button(_frontier_pill, Style.GOOD)
	_frontier_pill.custom_minimum_size = Vector2.ZERO
	_frontier_pill.add_theme_stylebox_override("normal",
		Style.tactile_pill(Color("#fffaf0"), Color("#6d9f80"), 18.0, s, 4.0, false))
	_frontier_pill.add_theme_stylebox_override("hover",
		Style.tactile_pill(Color("#ffffff"), Style.GOOD, 18.0, s, 4.2, false))
	_frontier_pill.add_theme_stylebox_override("pressed",
		Style.tactile_pill(Color("#e5f4ea"), Style.GOOD, 18.0, s, 4.0, true))
	_frontier_pill.add_theme_font_size_override("font_size", ceili(13.0 / s))
	var pill_h: float = ceilf(44.0 / s)
	var fp_max_w: float = minf(152.0 / s, width * 0.56)
	_frontier_pill.size = Vector2(maxf(104.0 / s, fp_max_w), pill_h)
	_frontier_pill.position = Vector2(left + (width - _frontier_pill.size.x) * 0.5, _scroll.get_rect().end.y - pill_h - 10.0 / s)
	_cache_journey_route()
	_position_guide()
	_refresh_locks()
	_refresh_viewport()
	_biome_backdrop.queue_redraw()
	_content.queue_redraw()
	_ambient_overlay.queue_redraw()
	_queue_changed()


func _process(delta: float) -> void:
	if not _active or _reduced_motion or not is_visible_in_tree() or not is_finite(delta) or delta <= 0.0:
		return
	_effect_elapsed += minf(delta, 0.1)
	var unlocking: bool = _unlock_elapsed < ROUTE_SECONDS + UNLOCK_SECONDS
	if unlocking:
		_unlock_elapsed = minf(ROUTE_SECONDS + UNLOCK_SECONDS, _unlock_elapsed + minf(delta, 0.1))
	_refresh_locks(true)
	_pose_nodes(delta)
	if _journey_active() and _journey_camera_follow:
		_frame_journey()
	_sync_guide()
	_pose_scenery()
	_ambient_overlay.queue_redraw()
	if unlocking:
		_content.queue_redraw()
		_queue_changed()


func set_active(active: bool) -> void:
	if active == _active:
		return
	_active = active
	set_process(is_visible_in_tree() and active and not _reduced_motion)
	if not active:
		_scroll.cancel_drag()
		_clear_response()
	_layout()


func set_audio_enabled(value: bool) -> void:
	_pip.set_audio_enabled(value)


func _sync_guide() -> void:
	if not is_inside_tree() or _nodes.is_empty():
		return
	var highest: int = clampi(int(_state.get("highest_cleared", 0)), 0, 99)
	var viewport: Rect2 = _scroll.get_global_rect()
	var supported_node: Button = _nodes[mini(highest, 98)].button
	_pip.visible = is_visible_in_tree() and highest < 99 \
		and not bool(_state.get("loading", false)) and str(_state.get("error", "")).is_empty() \
		and viewport.intersects(_pip.get_global_rect() if _journey_active() else supported_node.get_global_rect())
	var on_screen: bool = _pip.is_visible_in_tree() \
		and _scroll.get_global_rect().intersects(_pip.get_global_rect())
	_pip.set_idle_paused(not on_screen or not _active)
	_pip.set_interaction_active(on_screen and _active and highest < 99 and not _journey_active() \
		and (_hovered_stage == highest + 1 or _pressed_stage == highest + 1 \
			or _reduced_motion and _nodes[highest].button.has_focus()))


func _position_guide() -> void:
	if _nodes.is_empty() or _pip.size.x <= 0.0:
		return
	var highest: int = clampi(int(_state.get("highest_cleared", 0)), 0, 98)
	var support: Vector2 = _stage_support(highest + 1)
	if _journey_active():
		var sample: Dictionary = _journey_sample()
		support = sample.support
		_pip.set_journey_pose(sample.phase, _unlock_elapsed, sample.progress, sample.direction)
	else:
		_pip.set_journey_pose("", _unlock_elapsed, 1.0, 1.0)
	_pip.position = support - _pip.support_point()
	_pip.perch_direction = -1.0 if _pip.get_global_rect().get_center().x \
		> _scroll.get_global_rect().get_center().x else 1.0


func _stage_support(number: int) -> Vector2:
	var item: Dictionary = _nodes[clampi(number - 1, 0, 98)]
	var face: TextureRect = item.face
	return item.button.position + face.get_transform() * Vector2(face.size.x * 0.5, 0.0)


func _journey_active() -> bool:
	return _unlock_from > 0 and _unlock_from < _nodes.size() and not _reduced_motion \
		and _unlock_elapsed < ROUTE_SECONDS + UNLOCK_SECONDS


func _cache_journey_route() -> void:
	_journey_curve.clear_points()
	if _unlock_from <= 0 or _unlock_from >= _nodes.size():
		return
	_journey_curve.add_point(_nodes[_unlock_from - 1].button.get_rect().get_center(),
		Vector2.ZERO, Vector2(0, -40.0 / _scale))
	_journey_curve.add_point(_nodes[_unlock_from].button.get_rect().get_center(),
		Vector2(0, 40.0 / _scale), Vector2.ZERO)
	_journey_curve.get_baked_length()


func _journey_sample() -> Dictionary:
	var source: Vector2 = _stage_support(_unlock_from)
	var target: Vector2 = _stage_support(_unlock_from + 1)
	var length: float = _journey_curve.get_baked_length()
	var launch: Vector2 = _journey_curve.sample_baked(length * RUN_ROUTE_END)
	var support: Vector2 = target
	var phase: String = "land"
	var p: float = clampf((_unlock_elapsed - ROUTE_SECONDS - JUMP_SECONDS) / LAND_SECONDS, 0.0, 1.0)
	var tangent: Vector2 = target - launch
	if _unlock_elapsed < DEPART_SECONDS:
		phase = "depart"
		p = clampf(_unlock_elapsed / DEPART_SECONDS, 0.0, 1.0)
		var road_start: Vector2 = _journey_curve.sample_baked(0.0)
		support = source.lerp(road_start, smoothstep(0.0, 1.0, p))
		tangent = _journey_curve.sample_baked(minf(length, 12.0 / _scale)) - road_start
	elif _unlock_elapsed < ROUTE_SECONDS:
		phase = "run"
		p = clampf((_unlock_elapsed - DEPART_SECONDS) / RUN_SECONDS, 0.0, 1.0)
		var distance: float = length * RUN_ROUTE_END * smoothstep(0.0, 1.0, p)
		support = _journey_curve.sample_baked(distance)
		tangent = _journey_curve.sample_baked(minf(length, distance + 6.0 / _scale)) \
			- _journey_curve.sample_baked(maxf(0.0, distance - 6.0 / _scale))
	elif _unlock_elapsed < ROUTE_SECONDS + JUMP_SECONDS:
		phase = "jump"
		p = clampf((_unlock_elapsed - ROUTE_SECONDS) / JUMP_SECONDS, 0.0, 1.0)
		support = launch.lerp(target, p) + Vector2(0, -sin(p * PI) * 64.0 / _scale)
	var direction: float = signf(tangent.x) if absf(tangent.x) > 1.0 / _scale \
		else signf(target.x - source.x) if absf(target.x - source.x) > 1.0 / _scale else _pip.perch_direction
	return {"phase": phase, "progress": p, "support": support, "direction": direction,
		"source_support": source, "target_support": target}


func _frame_journey() -> void:
	if not _journey_active():
		return
	# Camera framing stays planted while the arriving medallion pulses below Pip.
	var source: Vector2 = _nodes[_unlock_from - 1].button.position + Vector2(49, 0) / _scale
	var target: Vector2 = _nodes[_unlock_from].button.position + Vector2(49, 0) / _scale
	var bounds := Rect2(source - _pip.support_point(), _pip.size)
	bounds = bounds.merge(Rect2(target - _pip.support_point(), _pip.size))
	bounds = bounds.merge(_nodes[_unlock_from - 1].button.get_rect())
	bounds = bounds.merge(_nodes[_unlock_from].button.get_rect()).grow(12.0 / _scale)
	var offset: float = bounds.get_center().y - _scroll.size.y * 0.5
	if bounds.size.y > _scroll.size.y:
		offset = (_pip.position + _pip.support_point()).y - _scroll.size.y * 0.62
	var maximum: float = maxf(0.0, _scroll.get_v_scroll_bar().max_value - _scroll.get_v_scroll_bar().page)
	_scroll.scroll_vertical = roundi(clampf(offset, 0.0, maximum))


func _refresh_viewport() -> void:
	if _nodes.is_empty() or _chapters.is_empty():
		return
	var center: float = _scroll.scroll_vertical + _scroll.size.y * 0.5
	_chapter_index = clampi(_chapters.size() - 1 - floori((center - 132.0 / _scale) / (1160.0 / _scale)),
		0, _chapters.size() - 1)
	_refresh_locks(true)
	_pose_nodes()
	_pose_scenery()
	_sync_guide()
	_sync_frontier_pill()
	_sync_chapter_rail()
	_biome_backdrop.queue_redraw()
	_content.queue_redraw()
	_ambient_overlay.queue_redraw()


func _pose_nodes(delta: float = 0.0) -> void:
	if _nodes.is_empty():
		return
	var highest: int = clampi(int(_state.get("highest_cleared", 0)), 0, 99)
	var viewport: Rect2 = _scroll.get_global_rect()
	for item: Dictionary in _nodes:
		if not viewport.intersects(item.button.get_global_rect()) and is_zero_approx(float(item.hover)):
			continue
		var available: bool = not item.button.disabled and _active
		var hovering: bool = available and _hovered_stage == int(item.number)
		var holding: bool = available and _pressed_stage == int(item.number)
		var before: float = float(item.hover)
		item.hover = (1.0 if hovering else 0.0) if _reduced_motion else \
			move_toward(float(item.hover), 1.0 if hovering else 0.0, delta / 0.14)
		if before != float(item.hover) and float(item.hover) == (1.0 if hovering else 0.0):
			_queue_changed()
		var current: bool = int(item.number) == highest + 1
		var release: float = float(item.get("unlock_scale", 1.0))
		item.face.scale = Vector2.ONE * release * (1.0 + (0.04 if current else 0.0)
			+ 0.045 * float(item.hover) - (0.10 if holding else 0.0))
		item.face.position = item.face_rest + Vector2(0, -3.0 * float(item.hover) + (3.0 if holding else 0.0)) / _scale
		item.label.position = item.face.position + Vector2(0, 8) / _scale
		item.halo.visible = available and (current or hovering)
		item.halo.modulate = Color(1.0, 0.85, 0.40, 0.50 + (0.08 * sin(_effect_elapsed * 1.9) if not _reduced_motion else 0.0)) \
			if current else Color(0.64, 1.0, 0.82, 0.36 * float(item.hover))
		item.glint.visible = current and available
		item.glint.modulate = Color(1.0, 0.96, 0.73,
			0.80 if _reduced_motion else 0.10 + 0.80 * pow(maxf(0.0, cos(_effect_elapsed * 1.6)), 8.0))
	_position_guide()


func _pose_scenery() -> void:
	if _chapters.is_empty():
		return
	for index in range(_chapters.size()):
		var section: Dictionary = _chapters[index]
		var section_y: float = (132.0 + (_chapters.size() - 1 - index) * 1160.0) / _scale
		if not _reduced_motion and (section_y > _scroll.scroll_vertical + _scroll.size.y
			or section_y + 1160.0 / _scale < _scroll.scroll_vertical):
			continue
		var wind: float = 0.0 if _reduced_motion else sin(_effect_elapsed * 0.95 + index * 0.7)
		var wind2: float = 0.0 if _reduced_motion else sin(_effect_elapsed * 0.72 + index * 1.4 + 1.1)
		for key: String in ["grove", "shrubs", "left", "right", "mid_left", "mid_right", "accent_prop"]:
			var flexible: bool = key in ["grove", "shrubs", "mid_right", "accent_prop"] or index in [1, 2, 4, 5, 6, 7]
			var sway: float = wind2 if key in ["mid_left", "mid_right", "accent_prop"] else wind
			section[key].rotation = sway * (0.009 if key == "shrubs" else 0.014 if key == "accent_prop" else 0.012) if flexible else 0.0


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		set_active(false)
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		set_active(true)


func _refresh_locks(visible_only: bool = false) -> void:
	var highest: int = clampi(int(_state.get("highest_cleared", 0)), 0, 99)
	for item: Dictionary in _nodes:
		var number: int = int(item.number)
		var arriving: bool = _unlock_from > 0 and number == _unlock_from + 1
		if visible_only and (not item.button.is_visible_in_tree() \
			or not arriving and not _scroll.get_global_rect().intersects(item.button.get_global_rect())):
			continue
		var p: float = clampf((_unlock_elapsed - ROUTE_SECONDS) / UNLOCK_SECONDS, 0.0, 1.0) if arriving else 1.0
		var locked: bool = number > mini(highest + 1, 99)
		var is_boss_stage: bool = bool(item.get("boss_marker", number == 99))
		item.face.texture = STAGE_LOCKED if locked or (arriving and p <= 0.0) else (STAGE_BOSS if is_boss_stage else STAGE_OPEN)
		item["unlock_scale"] = 1.0 + 0.12 * sin(p * PI) if arriving and not _reduced_motion else 1.0
		item.padlock.visible = locked or (arriving and p < 1.0)
		item.lock_glow.visible = item.padlock.visible
		item.padlock.modulate = Color(0.89, 0.95, 1.0, 1.0 if locked else 1.0 - p)
		item.padlock.scale = Vector2.ONE * (1.0 + 0.45 * p if arriving and not locked else 1.0)
		item.padlock.rotation = sin(p * TAU * 2.0) * 0.22 * (1.0 - p) if arriving and not _reduced_motion else 0.0
		item.lock_glow.modulate.a = (0.22 if _reduced_motion else 0.22 + 0.09 * sin(_effect_elapsed * 1.8 + number)) \
			* (1.0 if locked else 1.0 - p)


func _seed_ambient_life() -> void:
	_motes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261202
	for chapter in range(11):
		for idx in range(7):
			_motes.append({
				"chapter": chapter,
				"x_ratio": rng.randf_range(0.06, 0.94),
				"y_ratio": rng.randf_range(0.08, 0.90),
				"radius": rng.randf_range(2.6, 5.2),
				"speed": rng.randf_range(0.45, 1.05),
				"phase": rng.randf_range(0.0, TAU),
				"drift_x": rng.randf_range(12.0, 28.0),
				"drift_y": rng.randf_range(8.0, 20.0),
				"sparkle": idx % 3 == 0
			})


func _layout_chapter_rail(left: float, width: float, s: float) -> void:
	var show_rail: bool = size.x * s >= 440.0 and not _chapter_dots.is_empty()
	_chapter_rail.visible = show_rail
	if not show_rail:
		return
	var rail_w: float = 20.0 / s
	var dot_h: float = 14.0 / s
	var gap: float = 6.0 / s
	var count: int = _chapter_dots.size()
	var total_h: float = float(count) * dot_h + float(count - 1) * gap
	var max_rail_h: float = maxf(80.0 / s, _scroll.size.y - 68.0 / s)
	if total_h > max_rail_h:
		dot_h = maxf(8.0 / s, (max_rail_h - float(count - 1) * 4.0 / s) / float(count))
		gap = 4.0 / s
		total_h = float(count) * dot_h + float(count - 1) * gap
	var rail_x: float = minf(size.x - rail_w - 6.0 / s, left + width + 10.0 / s)
	if rail_x + rail_w > size.x - 4.0 / s:
		rail_x = size.x - rail_w - 6.0 / s
	var rail_y: float = _scroll.position.y + maxf(8.0 / s, (max_rail_h - total_h) * 0.44)
	_chapter_rail.position = Vector2(rail_x, rail_y)
	_chapter_rail.size = Vector2(rail_w, total_h)
	for i in range(count):
		var dot: Button = _chapter_dots[i]
		# Top dot = Ch.11 (Castle Gardens), Bottom dot = Ch.1 (Meadow), matching upward climb!
		var row: int = count - 1 - i
		dot.position = Vector2(3.0 / s, float(row) * (dot_h + gap))
		dot.size = Vector2(14.0 / s, dot_h)
		dot.custom_minimum_size = Vector2.ZERO
	_sync_chapter_rail()


func _sync_chapter_rail() -> void:
	if not _chapter_rail.visible or _chapter_dots.is_empty():
		return
	var s: float = maxf(0.1, _scale)
	var highest: int = clampi(int(_state.get("highest_cleared", 0)), 0, 99)
	var frontier_ch: int = mini(highest, 98) / STAGES_PER_CHAPTER
	var blocked: bool = bool(_state.get("loading", false)) or not str(_state.get("error", "")).is_empty()
	for i in range(_chapter_dots.size()):
		var dot: Button = _chapter_dots[i]
		var biome: Dictionary = BIOMES[i]
		var active: bool = i == _chapter_index
		var reached: bool = i <= frontier_ch
		dot.disabled = blocked
		var fill: Color = biome.banner_edge if active else (biome.hill if reached else Color("#b6c4cf", 0.62))
		var edge: Color = Color("#fffdf5") if active else Color("#ffffff", 0.72 if reached else 0.35)
		var pill := StyleBoxFlat.new()
		pill.bg_color = fill
		pill.border_color = edge
		pill.set_border_width_all(maxi(1, roundi((2.2 if active else 1.2) / s)))
		pill.set_corner_radius_all(ceili(8.0 / s))
		pill.shadow_color = Color("#263e38", 0.22 if active else 0.08)
		pill.shadow_size = ceili((4.0 if active else 2.0) / s)
		pill.shadow_offset = Vector2(0.0, 1.0 / s)
		dot.add_theme_stylebox_override("normal", pill)
		var hover_pill: StyleBoxFlat = pill.duplicate()
		hover_pill.bg_color = fill.lightened(0.18)
		dot.add_theme_stylebox_override("hover", hover_pill)
		dot.add_theme_stylebox_override("pressed", hover_pill)
		dot.add_theme_stylebox_override("disabled", pill)
		dot.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		dot.text = ""
		dot.add_theme_font_override("font", Style.HEADING_FONT)
		dot.add_theme_font_size_override("font_size", ceili(14.0 / s))
		dot.add_theme_color_override("font_color", Color.WHITE)
		dot.add_theme_color_override("font_hover_color", Color.WHITE)


func _draw_atmosphere() -> void:
	if _chapters.is_empty() or _biome_backdrop.size.x <= 0.0 or _biome_backdrop.size.y <= 0.0:
		return
	var s: float = maxf(0.1, _scale)
	var chapter_height: float = 1160.0 / s
	var summit_space: float = 132.0 / s
	var center_y: float = _scroll.scroll_vertical + _scroll.size.y * 0.5
	var raw: float = clampf(float(_chapters.size() - 1) - (center_y - summit_space) / maxf(1.0, chapter_height),
		0.0, float(_chapters.size() - 1))
	var lo: int = clampi(floori(raw), 0, _chapters.size() - 1)
	var hi: int = clampi(lo + 1, 0, _chapters.size() - 1)
	var blend: float = clampf(raw - float(lo), 0.0, 1.0)
	var sky_tint: Color = BIOMES[lo].sky.lerp(BIOMES[hi].sky, blend)
	var accent_tint: Color = BIOMES[lo].accent.lerp(BIOMES[hi].accent, blend)
	var rect := Rect2(Vector2.ZERO, _biome_backdrop.size)
	# Soft vertical biome sky veil so Meadow feels sunlit spring, Amber Orchard glows warm honey,
	# Snowfields turn crisp alpine blue, Palm Lagoon shimmers turquoise, and Castle Gardens glow royal dusk!
	_biome_backdrop.draw_rect(rect, Color(sky_tint.r, sky_tint.g, sky_tint.b, 0.34))
	var lower := Rect2(Vector2(0.0, rect.size.y * 0.45), Vector2(rect.size.x, rect.size.y * 0.55))
	_biome_backdrop.draw_rect(lower, Color(accent_tint.r, accent_tint.g, accent_tint.b, 0.10))
	var sun_center := Vector2(rect.size.x * 0.82, rect.size.y * 0.22)
	var sun_r: float = minf(rect.size.x, rect.size.y) * 0.44
	_biome_backdrop.draw_texture_rect(GLOW, Rect2(sun_center - Vector2.ONE * sun_r, Vector2.ONE * sun_r * 2.0),
		false, Color(accent_tint.r, accent_tint.g, accent_tint.b, 0.22))


func _draw_ellipse_poly(canvas: CanvasItem, center: Vector2, radii: Vector2, color: Color, segments: int = 24) -> void:
	if radii.x <= 0.5 or radii.y <= 0.5:
		return
	var pts := PackedVector2Array()
	pts.resize(segments)
	for i in range(segments):
		var a: float = TAU * float(i) / float(segments)
		pts[i] = center + Vector2(cos(a) * radii.x, sin(a) * radii.y)
	canvas.draw_colored_polygon(pts, color)


func _draw_island_terrace(center: Vector2, radii: Vector2, biome: Dictionary, s: float) -> void:
	# Soft storybook sky shadow, warm earthy cliff underside, rich grass turf, and bright sunlit crest.
	_draw_ellipse_poly(_content, center + Vector2(0.0, radii.y * 0.62), radii * Vector2(1.04, 0.86),
		Color("#2a4a5e", 0.14), 22)
	_draw_ellipse_poly(_content, center + Vector2(0.0, radii.y * 0.34), radii * Vector2(0.96, 0.92),
		biome.cliff, 22)
	_draw_ellipse_poly(_content, center + Vector2(0.0, radii.y * 0.16), radii * Vector2(0.98, 0.86),
		biome.cliff.lightened(0.16), 22)
	_draw_ellipse_poly(_content, center, radii, biome.hill, 24)
	_draw_ellipse_poly(_content, center + Vector2(-radii.x * 0.08, -radii.y * 0.12),
		radii * Vector2(0.84, 0.68), biome.hill_hi, 22)
	# Subtle meadow rim wildflowers / snow pebbles along the edge of the terrace
	var dot_color: Color = Color("#ffffff", 0.72) if biome.kind in ["snow", "frost"] else biome.accent
	for i in range(3):
		var offset := Vector2(lerpf(-0.55, 0.55, float(i) * 0.5) * radii.x, (0.28 - float(i % 2) * 0.18) * radii.y)
		_content.draw_circle(center + offset, 2.8 / s, dot_color)


func _draw_biome_terrains() -> void:
	if _chapters.is_empty():
		return
	var s: float = maxf(0.1, _scale)
	var w: float = _content.size.x
	var chapter_height: float = 1160.0 / s
	var summit_space: float = 132.0 / s
	var view_top: float = float(_scroll.scroll_vertical) - 240.0 / s
	var view_bot: float = float(_scroll.scroll_vertical) + _scroll.size.y + 240.0 / s
	for index in range(_chapters.size()):
		var y: float = summit_space + (_chapters.size() - 1 - index) * chapter_height
		if y + chapter_height < view_top or y > view_bot:
			continue
		var biome: Dictionary = BIOMES[index]
		# 1. Soft biome atmospheric veil & layered distant mountain/meadow silhouettes
		var band_rect := Rect2(Vector2(0.0, y), Vector2(w, chapter_height))
		_content.draw_rect(band_rect, Color(biome.sky.r, biome.sky.g, biome.sky.b, 0.14))
		# Soft organic valley hills framing the lower & mid slopes of each biome
		_draw_ellipse_poly(_content, Vector2(w * 0.22, y + chapter_height * 0.88),
			Vector2(w * 0.46, 145.0 / s), Color(biome.hill.r, biome.hill.g, biome.hill.b, 0.30), 28)
		_draw_ellipse_poly(_content, Vector2(w * 0.78, y + chapter_height * 0.85),
			Vector2(w * 0.48, 160.0 / s), Color(biome.meadow.r, biome.meadow.g, biome.meadow.b, 0.28), 28)
		_draw_ellipse_poly(_content, Vector2(w * 0.14, y + chapter_height * 0.34),
			Vector2(w * 0.30, 96.0 / s), Color(biome.hill_hi.r, biome.hill_hi.g, biome.hill_hi.b, 0.20), 24)
		_draw_ellipse_poly(_content, Vector2(w * 0.86, y + chapter_height * 0.42),
			Vector2(w * 0.32, 108.0 / s), Color(biome.hill.r, biome.hill.g, biome.hill.b, 0.22), 24)
		# Gentle biome creek / lagoon / snowdrift / sun-ridge ribbon across the valley
		var stream_y: float = y + chapter_height * 0.54
		var stream := PackedVector2Array()
		for step in range(15):
			var t: float = float(step) / 14.0
			var sx: float = lerpf(w * 0.03, w * 0.97, t)
			var sy: float = stream_y + sin(t * TAU + float(index) * 1.1) * (36.0 / s)
			stream.append(Vector2(sx, sy))
		if biome.kind in ["creek", "lagoon", "meadow", "grove", "castle"]:
			_content.draw_polyline(stream, Color(biome.water.r, biome.water.g, biome.water.b, 0.25), 34.0 / s, true)
			_content.draw_polyline(stream, Color(biome.water.lightened(0.48).r, biome.water.lightened(0.48).g, biome.water.lightened(0.48).b, 0.36), 10.0 / s, true)
		else:
			_content.draw_polyline(stream, Color(biome.hill_hi.r, biome.hill_hi.g, biome.hill_hi.b, 0.26), 28.0 / s, true)
		# Crisp biome border ribbon between chapters so every land feels like a distinct storybook world!
		var border_y: float = y + chapter_height - 2.0 / s
		_content.draw_line(Vector2(w * 0.08, border_y), Vector2(w * 0.92, border_y),
			Color(biome.banner_edge.r, biome.banner_edge.g, biome.banner_edge.b, 0.22), 2.0 / s, true)
		# 2. Soft sky-shadow halos under 3D sculpted island landmarks & cozy turf terraces under 2D flora
		var section: Dictionary = _chapters[index]
		for prop_key: String in ["left", "right", "mid_left"]:
			var prop: TextureRect = section[prop_key]
			var foot := Vector2(prop.position.x + prop.size.x * 0.5, prop.get_rect().end.y - 18.0 / s)
			var shadow_r := Vector2(prop.size.x * 0.34, 15.0 / s)
			_draw_ellipse_poly(_content, foot, shadow_r, Color("#24455a", 0.14), 20)
		var mid_r_base := Vector2(section.mid_right.position.x + section.mid_right.size.x * 0.5, section.mid_right.get_rect().end.y - 10.0 / s)
		if index in [0, 1, 2, 3, 10]:
			_draw_island_terrace(mid_r_base, Vector2(minf(w * 0.11, 78.0 / s), 20.0 / s), biome, s)
		else:
			_draw_ellipse_poly(_content, mid_r_base, Vector2(section.mid_right.size.x * 0.32, 12.0 / s), Color("#24455a", 0.14), 18)
		var accent_base := Vector2(section.accent_prop.position.x + section.accent_prop.size.x * 0.5, section.accent_prop.get_rect().end.y - 6.0 / s)
		if index in [0, 1, 2, 3, 4]:
			_draw_island_terrace(accent_base, Vector2(minf(w * 0.08, 52.0 / s), 15.0 / s), biome, s)
		else:
			_draw_ellipse_poly(_content, accent_base, Vector2(section.accent_prop.size.x * 0.32, 10.0 / s), Color("#24455a", 0.14), 16)
		# 3. Cozy grass/stone stepping pads directly beneath each of the 9 stage medallions in this chapter!
		var first_stage: int = index * STAGES_PER_CHAPTER
		var last_stage: int = mini(_nodes.size(), first_stage + STAGES_PER_CHAPTER)
		for st_idx in range(first_stage, last_stage):
			var st_center: Vector2 = _nodes[st_idx].button.get_rect().get_center()
			var is_boss: bool = bool(_nodes[st_idx].get("boss_marker", st_idx == 98))
			var pad_r := Vector2((66.0 if is_boss else 54.0) / s, (26.0 if is_boss else 21.0) / s)
			var pad_center := st_center + Vector2(0.0, 12.0 / s)
			_draw_ellipse_poly(_content, pad_center + Vector2(0.0, 5.0 / s), pad_r, Color("#243f38", 0.14), 18)
			_draw_ellipse_poly(_content, pad_center + Vector2(0.0, 2.5 / s), pad_r * Vector2(0.98, 0.94), biome.cliff, 18)
			_draw_ellipse_poly(_content, pad_center, pad_r * Vector2(0.95, 0.86),
				Color("#9d79c4") if is_boss else biome.hill, 18)
			_draw_ellipse_poly(_content, pad_center - Vector2(0.0, 2.0 / s), pad_r * Vector2(0.76, 0.62),
				Color("#caa8eb") if is_boss else biome.hill_hi, 16)


func _draw_ambient_life() -> void:
	if _chapters.is_empty() or _motes.is_empty():
		return
	var s: float = maxf(0.1, _scale)
	var w: float = _content.size.x
	var chapter_height: float = 1160.0 / s
	var summit_space: float = 132.0 / s
	var view_top: float = float(_scroll.scroll_vertical) - 80.0 / s
	var view_bot: float = float(_scroll.scroll_vertical) + _scroll.size.y + 80.0 / s
	var t: float = 0.0 if _reduced_motion else _effect_elapsed
	for mote: Dictionary in _motes:
		var ch: int = int(mote.chapter)
		var base_y: float = summit_space + (_chapters.size() - 1 - ch) * chapter_height + float(mote.y_ratio) * chapter_height
		if base_y < view_top or base_y > view_bot:
			continue
		var biome: Dictionary = BIOMES[ch]
		var spd: float = float(mote.speed)
		var ph: float = float(mote.phase)
		var dx: float = sin(t * spd + ph) * float(mote.drift_x) / s
		var dy: float = cos(t * spd * 0.78 + ph * 1.3) * float(mote.drift_y) / s
		if biome.kind in ["snow", "frost", "autumn"]:
			# Gentle downward drift for falling snowflakes and autumn leaves
			dy = fposmod(t * 16.0 * spd + ph * 40.0, 120.0) / s - 60.0 / s
		var pos := Vector2(float(mote.x_ratio) * w + dx, base_y + dy)
		var pulse: float = 0.75 if _reduced_motion else 0.45 + 0.55 * (0.5 + 0.5 * sin(t * 2.1 * spd + ph))
		var col: Color = biome.mote
		if bool(mote.sparkle):
			var edge: float = float(mote.radius) * 3.2 / s
			_ambient_overlay.draw_texture_rect(SPARKLE, Rect2(pos - Vector2.ONE * edge * 0.5, Vector2.ONE * edge),
				false, Color(col.r, col.g, col.b, pulse * 0.78))
		else:
			var r: float = float(mote.radius) / s
			_ambient_overlay.draw_circle(pos, r * 1.8, Color(col.r, col.g, col.b, pulse * 0.20))
			_ambient_overlay.draw_circle(pos, r, Color(col.r, col.g, col.b, pulse * 0.76))


func _draw_route() -> void:
	if _nodes.is_empty():
		return
	_draw_biome_terrains()
	var points: PackedVector2Array = _route_points
	if points.size() > 1:
		# Cobblestone storybook trail: soft ground shadow, warm stone rim, cream center & stepping stones.
		_content.draw_polyline(points, Color(0.24, 0.36, 0.30, 0.26), 31.0 / _scale, true)
		_content.draw_polyline(points, Color("#c9af7e"), 23.0 / _scale, true)
		_content.draw_polyline(points, Color("#fdf4dd"), 16.5 / _scale, true)
		_content.draw_polyline(points, Color("#e4cfa0"), 2.5 / _scale, true)
		for idx in range(0, points.size(), 4):
			_content.draw_circle(points[idx], 4.2 / _scale, Color("#e7d4a8", 0.72))
			_content.draw_circle(points[idx] - Vector2(0.8, 0.8) / _scale, 2.2 / _scale, Color("#fffbf0", 0.80))
	if _earned_points.size() > 1:
		_content.draw_polyline(_earned_points, Color("#a86c1c"), 16.0 / _scale, true)
		_content.draw_polyline(_earned_points, Color("#f6cc68"), 10.5 / _scale, true)
		_content.draw_polyline(_earned_points, Color("#fff1bf"), 3.2 / _scale, true)
		for idx in range(0, _earned_points.size(), 4):
			_content.draw_circle(_earned_points[idx], 3.0 / _scale, Color("#fff7d6", 0.92))
	if _unlock_from <= 0 or _unlock_elapsed >= ROUTE_SECONDS + UNLOCK_SECONDS:
		return
	var travel: float = RUN_ROUTE_END * smoothstep(0.0, 1.0,
		clampf((_unlock_elapsed - DEPART_SECONDS) / RUN_SECONDS, 0.0, 1.0))
	if _unlock_elapsed >= ROUTE_SECONDS:
		travel = lerpf(RUN_ROUTE_END, 1.0,
			smoothstep(0.0, 1.0, clampf((_unlock_elapsed - ROUTE_SECONDS) / JUMP_SECONDS, 0.0, 1.0)))
	var trail := PackedVector2Array()
	for index in range(33):
		trail.append(_journey_curve.sample_baked(_journey_curve.get_baked_length() * travel * index / 32.0))
	_content.draw_polyline(trail, Color(1.0, 0.78, 0.25, 0.28), 24.0 / _scale, true)
	_content.draw_polyline(trail, Color("#ffe69b"), 12.0 / _scale, true)
	var head: Vector2 = trail[trail.size() - 1]
	var edge: float = 52.0 / _scale
	_content.draw_texture_rect(GLOW, Rect2(head - Vector2.ONE * edge * 0.5, Vector2.ONE * edge),
		false, Color(1.0, 0.85, 0.4, 0.8))
	_content.draw_texture_rect(SPARKLE, Rect2(head - Vector2.ONE * edge * 0.22, Vector2.ONE * edge * 0.44),
		false, Color("#fff4c4"))
	if _unlock_elapsed > ROUTE_SECONDS:
		var p: float = (_unlock_elapsed - ROUTE_SECONDS) / UNLOCK_SECONDS
		head = _stage_support(_unlock_from + 1)
		_content.draw_texture_rect(RAYS, Rect2(head - Vector2.ONE * edge, Vector2.ONE * edge * 2),
			false, Color(1.0, 0.85, 0.45, 1.0 - p))
		for index in range(8):
			var at: Vector2 = head + Vector2.from_angle(TAU * index / 8.0) * (18.0 + p * 54.0) / _scale
			_content.draw_texture_rect(SPARKLE, Rect2(at - Vector2.ONE * 6.0 / _scale, Vector2.ONE * 12.0 / _scale),
				false, Color(1.0, 0.87, 0.45, 1.0 - p))


func _rect(bounds: Rect2) -> Dictionary:
	return {"x": bounds.position.x, "y": bounds.position.y, "width": bounds.size.x, "height": bounds.size.y}


func _control(control: Control) -> Dictionary:
	return {"visible": control.is_visible_in_tree(), "enabled": not control.disabled,
		"rect": _rect(control.get_global_rect())}


func _point(value: Vector2) -> Dictionary:
	return {"x": value.x, "y": value.y}


func _journey_snapshot() -> Dictionary:
	var support: Vector2 = _pip.position + _pip.support_point()
	var sample: Dictionary = _journey_sample() if _journey_active() else {
		"phase": "done", "progress": 1.0, "direction": _pip.perch_direction,
		"source_support": _stage_support(_unlock_from) if _unlock_from > 0 else support,
		"target_support": _stage_support(_unlock_from + 1) if _unlock_from > 0 else support}
	return {"active": _journey_active(), "from": _unlock_from,
		"to": _unlock_from + 1 if _unlock_from > 0 else 0,
		"phase": sample.phase, "progress": sample.progress, "elapsed": _unlock_elapsed,
		"support": _point(support), "source_support": _point(sample.source_support),
		"target_support": _point(sample.target_support), "direction": sample.direction}


func snapshot() -> Dictionary:
	var stages: Array[Dictionary] = []
	var chapters: Array[Dictionary] = []
	for index in range(_chapters.size()):
		var banner: Panel = _chapters[index].banner
		chapters.append({"index": index + 1, "title": Catalog.CHAPTERS[index],
			"first_stage": index * STAGES_PER_CHAPTER + 1, "last_stage": (index + 1) * STAGES_PER_CHAPTER,
			"rect": _rect(banner.get_global_rect()),
			"visible": banner.is_visible_in_tree() and _scroll.get_global_rect().intersects(banner.get_global_rect())})
	var highest: int = clampi(int(_state.get("highest_cleared", 0)), 0, 99)
	for item: Dictionary in _nodes:
		var number: int = int(item.number)
		stages.append({"number": number, "chapter": ceili(float(number) / 9.0),
			"unlocked": number <= mini(highest + 1, 99),
			"lock_visible": item.padlock.visible,
			"best_stars": int(_state.get("best_stars", {}).get(str(number), 0)),
			"boss": bool(item.get("boss_marker", number == 99)),
			"final_boss": number == 99,
			"boss_rect": _rect(item.boss.get_global_rect()) if item.boss.visible else {},
			"boss_portrait": BOSS_PORTRAIT.resource_path if item.boss.visible else "",
			"rect": _rect(item.button.get_global_rect()),
			"visible": item.button.is_visible_in_tree() and _scroll.get_global_rect().intersects(item.button.get_global_rect())})
	return {"visible": is_visible_in_tree(), "map_rect": _rect(get_global_rect()),
		"heading_rect": _rect(_heading.get_global_rect()),
		"scroll_rect": _rect(_scroll.get_global_rect()), "scroll_offset": _scroll.scroll_vertical,
		"stage_nodes": stages, "challenge": _control(_challenge), "home": _control(_home),
		"layout": "continuous", "chapters": chapters,
		"chapter": {"index": _chapter_index + 1, "count": Catalog.CHAPTERS.size(),
			"title": Catalog.CHAPTERS[_chapter_index], "first_stage": _chapter_index * STAGES_PER_CHAPTER + 1,
			"last_stage": (_chapter_index + 1) * STAGES_PER_CHAPTER},
		"guide": {"visible": _pip.is_visible_in_tree() and _scroll.get_global_rect().intersects(_pip.get_global_rect()),
			"stage": highest + 1 if highest < 99 else 0,
			"age": _pip.growth_age,
			"rect": _rect(_pip.get_global_rect()), "presentation": _pip.rest_snapshot(),
			"journey": _journey_snapshot()},
		"presentation": {"elapsed": _effect_elapsed, "hovered_stage": _hovered_stage, "pressed_stage": _pressed_stage,
			"reduced_motion": _reduced_motion,
			"hover_scale": _nodes[_hovered_stage - 1].face.scale.x if _hovered_stage > 0 else 1.0,
			"pressed_scale": _nodes[_pressed_stage - 1].face.scale.x if _pressed_stage > 0 else 1.0,
			"completed_edges": clampi(highest - (_chapter_index * STAGES_PER_CHAPTER + 1), 0, STAGES_PER_CHAPTER - 1)},
		"retry": _control(_retry), "loading": bool(_state.get("loading", false)),
		"unlock": {"from": _unlock_from, "to": _unlock_from + 1 if _unlock_from > 0 else 0,
			"elapsed": _unlock_elapsed, "phase": "route" if _unlock_elapsed < ROUTE_SECONDS \
				else "node" if _unlock_elapsed < ROUTE_SECONDS + UNLOCK_SECONDS else "done"},
		"error": str(_state.get("error", "")),
		"merged_level": int(_state.get("merged_level", 1)),
		"auto_merge_level": int(_state.get("auto_merge_level", 1)),
		"star_charm_level": int(_state.get("star_charm_level", 1)),
		"prestige_rank": int(_state.get("prestige_rank", 0)),
		"upgrade_affordable": bool(_state.get("upgrade_affordable", false)),
		"chapter_milestones": _state.get("chapter_milestones", []).duplicate(),
		"frontier_pill": _control(_frontier_pill),
		"play_cta": _control(_play_cta),
		"sound_button": _control(_sound_button),
		"rpg_entry": _control(_rpg_pill),
		"final_boss_stage": 99,
		"merged_level_indicator": _merged_level_badge.snapshot(),
		"upgrades_entry": _control(_upgrades),
		"boss_markers": _state.get("boss_markers", []).filter(func(number: int) -> bool: return number > 1),
		"boss_victories": _state.get("boss_victories", []).duplicate()}
