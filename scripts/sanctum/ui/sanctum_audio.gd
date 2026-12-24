extends Node
## Sanctum Audio Engine — Dark-Fantasy Dynamic BGM (Sanctuary / Combat / Boss) + Montezuma Dark & Kenney RPG Foley SFX.
## Strictly routes ALL players on Master Bus 0!
## (Preserves Godot 4.7.2 single-threaded WebAudio invariant: NEVER calls AudioServer.add_bus()).

const Catalog = preload("res://scripts/sanctum/core/sanctum_catalog.gd")
const Board = preload("res://scripts/sanctum/core/match3_board.gd")

# Authentic Dark-Fantasy Foley UI & Board Interaction SFX (no more single collision_box reuse!)
const SFX_CLICK := preload("res://assets/sanctum/audio/sfx_dark/button_clicked.ogg")
const SFX_PARCHMENT := preload("res://assets/sanctum/audio/sfx_dark/ui_parchment.ogg")
const SFX_SELECT := preload("res://assets/sanctum/audio/sfx_dark/ui_select_metal.ogg")
const SFX_SKILL_CAST := preload("res://assets/sanctum/audio/sfx_dark/skill_cast.ogg")
const SFX_SLASH_BLADE := preload("res://assets/sanctum/audio/sfx_dark/slash_blade.ogg")
const SFX_LOOT_COINS := preload("res://assets/sanctum/audio/sfx_dark/loot_coins.ogg")
const SFX_INVALID := preload("res://assets/sanctum/audio/sfx_dark/collision_box.ogg")
const SFX_HINT := preload("res://assets/sanctum/audio/sfx_dark/hint.ogg")
const SFX_TILE_LAND := preload("res://assets/sanctum/audio/sfx_dark/collision_box.ogg")

# Match-3 Pop & 6-Step Montezuma Escalating Combo Chain SFX
const SFX_MATCH_BASE := preload("res://assets/sanctum/audio/sfx_dark/gem_bar.ogg")
const SFX_MATCH_GOLD := preload("res://assets/sanctum/audio/sfx_dark/gold_destroy.ogg")
const SFX_MATCH_CRUSH := preload("res://assets/sanctum/audio/sfx_dark/ground_destroy.ogg")
const SFX_COMBO_2 := preload("res://assets/sanctum/audio/sfx_dark/combo2.ogg")
const SFX_COMBO_3 := preload("res://assets/sanctum/audio/sfx_dark/combo3.ogg")
const SFX_COMBO_4 := preload("res://assets/sanctum/audio/sfx_dark/combo4.ogg")
const SFX_COMBO_5 := preload("res://assets/sanctum/audio/sfx_dark/combo5.ogg")
const SFX_COMBO_6 := preload("res://assets/sanctum/audio/sfx_dark/combo6.ogg")
const SFX_COMBO_7 := preload("res://assets/sanctum/audio/sfx_dark/combo7.ogg")

# Special Rune Gem Forge & Detonation SFX
const SFX_SPECIAL_FORGE := preload("res://assets/sanctum/audio/sfx_dark/BonusDrop.ogg")
const SFX_LIGHTNING := preload("res://assets/sanctum/audio/sfx_dark/bonus_lightning.ogg")
const SFX_BOMB := preload("res://assets/sanctum/audio/sfx_dark/bonus_bynamite.ogg")
const SFX_PRISM := preload("res://assets/sanctum/audio/sfx_dark/bonus_color_bomb.ogg")
const SFX_FRENZY := preload("res://assets/sanctum/audio/sfx_dark/score_frenzy.ogg")

# Montezuma 5-Color Elemental Totem SFX
const SFX_TOTEM_CRIMSON := preload("res://assets/sanctum/audio/sfx_dark/totem_red2.ogg")
const SFX_TOTEM_AZURE := preload("res://assets/sanctum/audio/sfx_dark/totem_blue2.ogg")
const SFX_TOTEM_JADE := preload("res://assets/sanctum/audio/sfx_dark/totem_green2.ogg")
const SFX_TOTEM_GOLD := preload("res://assets/sanctum/audio/sfx_dark/totem_yellow.ogg")
const SFX_TOTEM_VIOLET := preload("res://assets/sanctum/audio/sfx_dark/totem_purp2.ogg")

# Combat Impacts (<1ms onset punch layers!), Rewards, Chests, Level-Up & Run Outcome SFX
const SFX_HIT_LIGHT := preload("res://assets/sanctum/audio/sfx_dark/collision_box.ogg")
const SFX_HIT_MEDIUM := preload("res://assets/sanctum/audio/sfx_dark/slot_machine_stop.ogg")
const SFX_HIT_HEAVY := preload("res://assets/sanctum/audio/sfx_dark/terminator0.ogg")
const SFX_HIT_WARD_BREAK := preload("res://assets/sanctum/audio/sfx_dark/lizard_stage_3.ogg")
const SFX_HIT_FINISHER := preload("res://assets/sanctum/audio/sfx_dark/totem_red1.ogg")
const SFX_ENEMY_HIT := preload("res://assets/sanctum/audio/sfx_dark/bonus_bynamite.ogg")
const SFX_COIN := preload("res://assets/sanctum/audio/sfx_dark/bonus_coins.ogg")
const SFX_SCORE_TICK := preload("res://assets/sanctum/audio/sfx_dark/score_animation.ogg")
const SFX_CHEST := preload("res://assets/sanctum/audio/sfx_dark/open_box.ogg")
const SFX_LEVEL_UP := preload("res://assets/sanctum/audio/sfx_dark/new_level.ogg")
const SFX_EVOLUTION := preload("res://assets/sanctum/audio/sfx_dark/jackpot.ogg")
const SFX_VICTORY := preload("res://assets/sanctum/audio/sfx_dark/end_level.ogg")
const SFX_MILESTONE := preload("res://assets/sanctum/audio/sfx_dark/achievement_take.ogg")
const SFX_DEFEAT := preload("res://assets/sanctum/audio/sfx_dark/life_lost.ogg")

# Tension, Charge-Break & Adrenaline SFX
const SFX_CHARGE_BREAK := preload("res://assets/sanctum/audio/sfx_dark/super_goal_comleted.ogg")
const SFX_HEAT_SURGE := preload("res://assets/sanctum/audio/sfx_dark/double_score_frenzy.ogg")

# Dynamic Dark-Fantasy BGM Suite (replaces legacy space.wav!)
const BGM_SANCTUM := preload("res://assets/sanctum/audio/bgm/bgm_sanctum.ogg")
const BGM_COMBAT := preload("res://assets/sanctum/audio/bgm/bgm_combat.ogg")
const BGM_BOSS := preload("res://assets/sanctum/audio/bgm/bgm_boss.ogg")

var muted: bool = false
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _bgm: AudioStreamPlayer
var _bgm_mode: String = "sanctum" # sanctum | combat | boss
var _last_land_ms: int = 0
var _last_hit_ms: int = 0


func _ready() -> void:
	for _i in range(16):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_pool.append(p)
	_bgm = AudioStreamPlayer.new()
	_bgm.bus = "Master"
	_bgm.stream = _stream_for_mode("sanctum")
	_bgm.volume_db = -16.0
	_bgm.finished.connect(func() -> void:
		if not muted and _bgm != null and _bgm.stream != null:
			_bgm.play())
	add_child(_bgm)


func _stream_for_mode(mode: String) -> AudioStream:
	if mode == "boss":
		return BGM_BOSS
	if mode == "combat":
		return BGM_COMBAT
	return BGM_SANCTUM


func _exit_tree() -> void:
	halt()


func halt() -> void:
	if _bgm != null:
		_bgm.stop()
		_bgm.stream = null
	for p: AudioStreamPlayer in _sfx_pool:
		if is_instance_valid(p):
			p.stop()
			p.stream = null


func set_muted(val: bool) -> void:
	muted = val
	AudioServer.set_bus_mute(0, muted)
	if muted and _bgm.playing:
		_bgm.stop()
	elif not muted and not _bgm.playing:
		start_bgm(_bgm_mode)


func start_bgm(mode: String = "") -> void:
	if not mode.is_empty():
		_bgm_mode = mode
	if muted or _bgm == null:
		return
	var want := _stream_for_mode(_bgm_mode)
	if _bgm.stream != want:
		_bgm.stop()
		_bgm.stream = want
		_bgm.volume_db = -15.5 if _bgm_mode == "boss" else (-17.5 if _bgm_mode == "combat" else -16.5)
	if not _bgm.playing:
		_bgm.play()


func set_bgm_mode(mode: String) -> void:
	if _bgm_mode == mode and _bgm != null and _bgm.playing:
		return
	_bgm_mode = mode
	if not muted:
		start_bgm(mode)


func _play(stream: AudioStream, pitch: float = 1.0, db: float = -11.0) -> void:
	if muted or stream == null or _sfx_pool.is_empty():
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = stream
	p.pitch_scale = clampf(pitch, 0.55, 2.0)
	p.volume_db = db
	p.play()


func play_click() -> void:
	_play(SFX_CLICK, randf_range(0.96, 1.04), -8.5)


func play_parchment() -> void:
	_play(SFX_PARCHMENT, randf_range(0.94, 1.08), -7.5)


func play_select() -> void:
	_play(SFX_SELECT, randf_range(1.06, 1.18), -9.0)


func play_skill_cast() -> void:
	_play(SFX_SKILL_CAST, randf_range(0.98, 1.06), -6.5)
	_play(SFX_SLASH_BLADE, randf_range(0.92, 1.06), -8.5)


func play_swap_slide() -> void:
	pass


func play_shatter_pop(wave_idx: int, cleared_count: int) -> void:
	if wave_idx < 2 and cleared_count < 4:
		return
	var p := clampf(1.10 + float(maxi(0, wave_idx - 1)) * 0.08, 1.0, 1.75)
	_play(SFX_HIT_LIGHT, p, -11.5)


func play_invalid() -> void:
	_play(SFX_INVALID, 0.68, -7.5)


func play_hint() -> void:
	_play(SFX_HINT, 1.0, -11.5)


func play_tile_land() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_land_ms < 75:
		return
	_last_land_ms = now
	_play(SFX_TILE_LAND, randf_range(0.90, 1.04), -12.5)


func play_match(cascade: int, is_frenzy: bool, dominant_color: int = -1, cleared_count: int = 3) -> void:
	var jitter := randf_range(-0.025, 0.025)
	if cascade <= 1:
		var base_sfx: AudioStream = SFX_MATCH_GOLD if dominant_color == Catalog.Gem.GOLD else (
			SFX_MATCH_CRUSH if cleared_count >= 4 else SFX_MATCH_BASE
		)
		var p := (1.06 if is_frenzy else 1.0) + jitter
		_play(base_sfx, p, -10.5)
		return

	var combo_streams: Array[AudioStream] = [
		SFX_COMBO_2, SFX_COMBO_3, SFX_COMBO_4, SFX_COMBO_5, SFX_COMBO_6, SFX_COMBO_7
	]
	var idx := clampi(cascade - 2, 0, combo_streams.size() - 1)
	var extra_pitch := 1.0 + maxf(0.0, float(cascade - 7)) * 0.05 + (0.04 if is_frenzy else 0.0) + jitter
	_play(combo_streams[idx], extra_pitch, -10.5)


func play_special_forge() -> void:
	_play(SFX_SPECIAL_FORGE, randf_range(0.98, 1.05), -10.5)


func play_special_detonate(special_type: int) -> void:
	match special_type:
		Board.Special.LIGHTNING:
			_play(SFX_LIGHTNING, 1.0, -12.0)
		Board.Special.BOMB:
			_play(SFX_BOMB, 1.0, -11.5)
		Board.Special.PRISM:
			_play(SFX_PRISM, 1.0, -11.0)
		_:
			_play(SFX_MATCH_CRUSH, 1.0, -11.0)


func play_frenzy() -> void:
	_play(SFX_FRENZY, 1.0, -12.0)


func play_charge_break() -> void:
	_play(SFX_SLASH_BLADE, 1.24, -7.0)
	_play(SFX_CHARGE_BREAK, 1.04, -8.5)


func play_heat_surge(tier: int) -> void:
	_play(SFX_HEAT_SURGE, clampf(0.95 + float(tier) * 0.08, 0.9, 1.45), -13.0)


func play_totem(color: int = -1) -> void:
	var sfx: AudioStream = SFX_TOTEM_CRIMSON
	match color:
		Catalog.Gem.CRIMSON:
			sfx = SFX_TOTEM_CRIMSON
		Catalog.Gem.AZURE:
			sfx = SFX_TOTEM_AZURE
		Catalog.Gem.JADE:
			sfx = SFX_TOTEM_JADE
		Catalog.Gem.GOLD:
			sfx = SFX_TOTEM_GOLD
		Catalog.Gem.VIOLET:
			sfx = SFX_TOTEM_VIOLET
		_:
			sfx = SFX_TOTEM_GOLD
	_play(sfx, 1.0, -11.0)


func play_enemy_hit() -> void:
	_play(SFX_ENEMY_HIT, 0.86, -9.5)


func play_impact(tier: String, is_enemy_attack: bool = false, blocked_only: bool = false, hit_index: int = 0) -> void:
	var now := Time.get_ticks_msec()
	if tier in ["light", "medium"] and now - _last_hit_ms < 35:
		return
	_last_hit_ms = now
	var jit := randf_range(-0.03, 0.03)
	var flurry_step := minf(0.32, float(maxi(0, hit_index)) * 0.055)
	if is_enemy_attack:
		if blocked_only:
			_play(SFX_SELECT, 0.88 + jit, -7.5)
			_play(SFX_HIT_WARD_BREAK, 1.18 + jit, -11.5)
		else:
			_play(SFX_SLASH_BLADE, 0.78 + jit, -7.5)
			_play(SFX_ENEMY_HIT, 0.88 + jit, -10.0)
		return
	match tier:
		"finisher":
			_play(SFX_SLASH_BLADE, 0.82 + jit, -7.0)
			_play(SFX_HIT_FINISHER, 1.02 + jit, -8.5)
			_play(SFX_HIT_HEAVY, 0.96 + jit, -10.5)
		"boss_phase2":
			_play(SFX_HIT_FINISHER, 0.76, -8.0)
			_play(SFX_ENEMY_HIT, 0.72, -10.0)
		"charge_break":
			play_charge_break()
		"ward_break":
			_play(SFX_SELECT, 1.25 + jit, -7.5)
			_play(SFX_HIT_WARD_BREAK, 1.08 + jit, -8.5)
		"heavy":
			_play(SFX_SLASH_BLADE, 0.96 + flurry_step * 0.4 + jit, -8.0)
			_play(SFX_HIT_HEAVY, 1.04 + flurry_step * 0.4 + jit, -9.5)
		"medium":
			_play(SFX_SLASH_BLADE, 1.14 + flurry_step * 0.5 + jit, -9.5)
			_play(SFX_HIT_MEDIUM, 1.08 + flurry_step * 0.5 + jit, -12.0)
		_:
			_play(SFX_HIT_LIGHT, 1.26 + flurry_step + jit, -11.0)


func play_chest() -> void:
	_play(SFX_CHEST, 1.0, -11.0)


func play_level_up() -> void:
	_play(SFX_LEVEL_UP, 1.0, -11.0)


func play_evolution() -> void:
	_play(SFX_EVOLUTION, 1.0, -11.0)


func play_victory() -> void:
	_play(SFX_VICTORY, 1.0, -11.0)


func play_milestone() -> void:
	_play(SFX_MILESTONE, 1.0, -11.0)


func play_coin() -> void:
	_play(SFX_LOOT_COINS, randf_range(0.95, 1.06), -8.0)
	_play(SFX_COIN, randf_range(0.98, 1.05), -12.0)


func play_score_tick() -> void:
	_play(SFX_SCORE_TICK, randf_range(0.98, 1.06), -12.0)


func play_map_reveal_cue(cue: String, step_idx: int = 0) -> void:
	match cue:
		"stamp":
			_play(SFX_PARCHMENT, 1.04, -8.5)
			_play(SFX_SELECT, 0.92, -10.0)
		"dash":
			_play(SFX_CLICK, clampf(1.06 + float(step_idx) * 0.055, 1.0, 1.55), -16.0)
		"unlock":
			_play(SFX_SELECT, 1.24, -8.5)
			_play(SFX_SPECIAL_FORGE, 1.08, -11.5)


func play_defeat() -> void:
	_play(SFX_DEFEAT, 1.0, -11.0)
