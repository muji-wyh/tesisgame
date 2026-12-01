extends Node

const POP_SLICE_PATH := "res://assets/imported-audio/pop-slice.wav"
const POP_REFERENCE_PATHS := [
	"res://assets/imported-audio/pop-reference/quick.wav",
	"res://assets/imported-audio/pop-reference/juicy.wav",
	"res://assets/imported-audio/pop-reference/crisp.wav",
]
const POP_HIT_CHANNELS := 3
const POP_HIT_GAIN := 0.24
const POP_LAUNCH_PATH := "res://assets/imported-audio/pop-reference/launch.wav"
const POP_LAUNCH_FALLBACK := "res://assets/audio/sfx/pop-launch.wav"
const POP_LAUNCH_GAIN := 0.16
const PAIR_FEEDBACK_PATHS := {
	true: "res://assets/imported-audio/pair-feedback/right.wav",
	false: "res://assets/imported-audio/pair-feedback/wrong.wav",
}
const PAIR_FEEDBACK_GAIN := 0.48
const MEMORY_CHEST_LOSS_PATHS := {
	false: "res://assets/audio/memory-chest/downgrade.wav",
	true: "res://assets/audio/memory-chest/lost.wav",
}
const PAIR_CHEST_DISCOVERY_PATH := "res://assets/audio/pair-chest/discovery.wav"
const PAIR_CHEST_DISCOVERY_GAIN := 0.75
const UI_CLICK_PATH := "res://assets/imported-audio/ui-click/select.wav"
const UI_CLICK_GAIN := 0.48
const COIN_PATH := "res://assets/audio/coins/collect.wav"
const COIN_RELEASE_PATH := "res://assets/audio/coins/release.wav"
const COIN_CHANNELS := 4
const COIN_GAIN := 0.60
const COIN_SPEECH_DB := -6.0
const UPGRADE_COIN_GAIN := 0.28
const UPGRADE_CHARGE_PATH := "res://assets/audio/chest-kenney/charge.wav"
const UPGRADE_CHARGE_GAIN := 0.14
const FRAGMENT_APPEAR_PATH := "res://assets/audio/fragments/appear.wav"
const FRAGMENT_ARRIVE_PATH := "res://assets/audio/fragments/arrive.wav"
const FRAGMENT_CHANNELS := 4
const FRAGMENT_GAIN := 0.45
const FRAGMENT_MIN_INTERVAL_MS := 60
const PENTATONIC_SCALE: Array[float] = [1.0, 1.122462, 1.259921, 1.498307, 1.681793, 2.0]
const FRAGMENT_CHAIN_RESET_MS := 950
const MUSIC_BUS_NAME := "Music"
const MUSIC_LPF_OPEN_HZ := 20500.0
const MUSIC_LPF_MUFFLED_HZ := 920.0
const MUSIC_MUFFLED_DB := -3.5
const MUSIC_CROSSFADE_SECONDS := 0.45
const JELLY_PATHS := {
	"pop": "res://assets/audio/jelly-match/collect-pop.wav",
	"jelly-collect-lv2": "res://assets/audio/jelly-match/collect-lv2.wav",
	"jelly-collect-lv3": "res://assets/audio/jelly-match/collect-lv3.wav",
	"jelly-collect-lv4": "res://assets/audio/jelly-match/collect-lv4.wav",
	"jelly-collect-lv5": "res://assets/audio/jelly-match/collect-lv5.wav",
	"jelly-collect-lv6": "res://assets/audio/jelly-match/collect-lv6.wav",
	"jelly-collect-lv7": "res://assets/audio/jelly-match/collect-lv7.wav",
	"jelly-collect-lv8": "res://assets/audio/jelly-match/collect-lv8.wav",
	"jelly-collect-lv9": "res://assets/audio/jelly-match/collect-lv9.wav",
	"finish_ready": "res://assets/audio/jelly-finish/ready.ogg",
	"blast_wave": "res://assets/audio/chest-kenney/settle.wav",
	"blast_mark": "res://assets/audio/chest-kenney/step-detail.wav",
	"goal_complete": "res://assets/audio/chest-kenney/reward.wav",
	"boss-taunt": "res://assets/audio/jelly-boss/bramble-laugh.ogg",
	"boss-throw": "res://assets/audio/fragments/appear.wav",
	"boss-hit": "res://assets/audio/chest-kenney/step-detail.wav",
	"boss-hit-heavy": "res://assets/audio/chest-kenney/settle.wav",
	"boss-hit-power": "res://assets/audio/jelly-combo/crown.wav",
	"boss-ward-break": "res://assets/audio/chest-kenney/unlock.wav",
	"boss-clone-pop": "res://assets/audio/chest-kenney/release.wav",
	"boss-kick": "res://assets/audio/chest-kenney/settle.wav",
	"boss-unlock": "res://assets/audio/chest-kenney/step-detail.wav",
	"boss-thaw": "res://assets/audio/chest-kenney/reward.wav",
	"boss-trick": "res://assets/audio/fragments/appear.wav",
	"boss-win": "res://assets/audio/chest-kenney/reward.wav",
	"pick": UI_CLICK_PATH,
	"release": "res://assets/imported-audio/chest-reference/step.wav",
	"land": "res://assets/audio/jelly-match/land.wav",
	"contact": "res://assets/imported-audio/jelly-interaction/contact.wav",
	"contact_match": "res://assets/audio/jelly-impact/contact-snap.wav",
	"merge": "res://assets/imported-audio/jelly-interaction/merge-together-v3.wav",
	"merge-snap": "res://assets/audio/jelly-impact/merge-snap.wav",
	"merge-thump": "res://assets/audio/jelly-impact/merge-thump.wav",
	"collect-charge": "res://assets/audio/jelly-impact/collect-charge.wav",
	"wrong-bounce": "res://assets/audio/jelly-impact/wrong-bounce.wav",
	"danger": "res://assets/audio/jelly-match/danger.wav",
	"reward": "res://assets/imported-audio/chest-reference/reward.wav",
	"assemble": "res://assets/imported-audio/chest-reference/step-detail.wav",
}
const JELLY_GAINS := {
	"finish_ready": 0.40,
	"blast_wave": 0.55, "blast_mark": 0.36,
	"goal_complete": 0.42,
	"boss-taunt": 0.28, "boss-throw": 0.32, "boss-hit": 0.44, "boss-hit-heavy": 0.56,
	"boss-hit-power": 0.52, "boss-ward-break": 0.50, "boss-clone-pop": 0.42, "boss-kick": 0.52,
	"boss-unlock": 0.46, "boss-thaw": 0.40, "boss-trick": 0.35, "boss-win": 0.52,
	"pick": 0.64, "release": 0.38, "land": 0.35, "contact": 1.0, "contact_match": 0.78,
	"merge": 1.0, "merge-snap": 0.86, "merge-thump": 0.72, "collect-charge": 0.42, "wrong-bounce": 0.66,
	"pop": 0.90, "danger": 0.52, "reward": 0.36,
	"assemble": 0.28,
	"jelly-collect-lv2": 0.90, "jelly-collect-lv3": 0.90,
	"jelly-collect-lv4": 0.90, "jelly-collect-lv5": 0.90,
	"jelly-collect-lv6": 0.90, "jelly-collect-lv7": 0.90,
	"jelly-collect-lv8": 0.90, "jelly-collect-lv9": 0.90,
}
const JELLY_SECONDARY_CUES := ["pick", "release", "land", "contact", "contact_match", "blast_mark", "collect-charge", "wrong-bounce"]
const JELLY_SPEECH_DB: float = -6.0
const JELLY_LEVEL_CHANNELS: int = 8
const JELLY_IMPACT_CHANNELS: int = 6
const MAJOR_SCALE: Array[float] = [1.0, 1.122462, 1.259921, 1.334840, 1.498307, 1.681793, 1.887749, 2.0]
const WORD_JELLY_COMBO_PATHS: Array[String] = [
	"res://assets/audio/jelly-combo/step.wav",
	"res://assets/audio/jelly-combo/bright.wav",
	"res://assets/audio/jelly-combo/crown.wav",
]
const WORD_JELLY_COMBO_GAINS: Array[float] = [0.40, 0.44, 0.48]
const WORD_JELLY_COMBO_CHANNELS: int = 3
const ROUND_END_PATHS: Dictionary = {
	false: PAIR_CHEST_DISCOVERY_PATH,
	true: MEMORY_CHEST_LOSS_PATHS[true],
}
const ROUND_CELEBRATION_PATHS := {
	"step": "res://assets/imported-audio/chest-reference/step.wav",
	"step-detail": "res://assets/imported-audio/chest-reference/step-detail.wav",
	"reward": "res://assets/imported-audio/chest-reference/reward.wav",
}
const ROUND_CELEBRATION_GAINS := {"step": 0.32, "step-detail": 0.28, "reward": 0.44}
const ROUND_CELEBRATION_CHANNELS := 2
const ROUND_CELEBRATION_MUSIC_DB := -6.0
const ROUND_CELEBRATION_SPEECH_DB := -8.0
const POP_SLICE_PATHS := [
	"res://assets/imported-audio/pop-slices/apple.wav",
	"res://assets/imported-audio/pop-slices/orange.wav",
	"res://assets/imported-audio/pop-slices/watermelon.wav",
	"res://assets/imported-audio/pop-slices/pineapple.wav",
	"res://assets/imported-audio/pop-slices/banana.wav",
	"res://assets/imported-audio/pop-slices/strawberry.wav",
	"res://assets/imported-audio/pop-slices/peach.wav",
	"res://assets/imported-audio/pop-slices/coconut.wav",
]
const ChestSoundBank = preload("res://scripts/chest_sound_bank.gd")
const ChestFeel = preload("res://scripts/chest_feel.gd")
const ProfessionalMedia = preload("res://scripts/professional_media_access.gd")
const CHEST_EVENT_CHANNELS := 3

signal status_changed(message: String)

var music: AudioStreamPlayer
var _music_fade: AudioStreamPlayer
var _music_crossfade_elapsed: float = MUSIC_CROSSFADE_SECONDS
var _music_muffled: bool = false
var _music_muffle_blend: float = 0.0
var _music_bus_index: int = -1
var _music_lpf: AudioEffectLowPassFilter
var effect: AudioStreamPlayer
var round_end: AudioStreamPlayer
var voice: AudioStreamPlayer
var pop_launch: AudioStreamPlayer
var pair_feedback: AudioStreamPlayer
var pair_chest_discovery: AudioStreamPlayer
var ui_click: AudioStreamPlayer
var upgrade_milestone: AudioStreamPlayer
var upgrade_charge: AudioStreamPlayer
var chest_charge: AudioStreamPlayer
var muted: bool = false
var active: bool = false
var current_theme: String = ""
var cache: Dictionary = {}
var available: bool = true
var _playback_requests: Dictionary = {}
var _music_error: bool = false
var _pop_slice_paths: Array[String] = []
var _pop_slice_rng := RandomNumberGenerator.new()
var _last_pop_slice_path: String = ""
var _pop_players: Array[AudioStreamPlayer] = []
var _pop_next_player: int = 0
var _pop_last_player: AudioStreamPlayer
var _pop_launch_path: String = POP_LAUNCH_FALLBACK
var _speech_debug_mix: float = 1.0
var _chest_charge_active: bool = false
var _chest_charge_progress: float = -1.0
var _chest_tension_progress: float = -1.0
var _chest_last_hold_pulse: int = 0
var _chest_last_tension_pulse: int = 0
var _chest_anticipating: bool = false
var _chest_motion_finished: bool = false
var _chest_music_duck: float = 1.0
var _chest_charge_loop: AudioStreamWAV
var _chest_theme: String = "spring"
var _chest_phase: String = "idle"
var _chest_seen: Dictionary = {}
var _chest_rewarded: bool = false
var _chest_players: Array[AudioStreamPlayer] = []
var _chest_next_player: int = 0
var _chest_fallbacks: Dictionary = {}
var _round_celebration_id: String = ""
var _round_celebration_seen: Dictionary = {}
var _round_celebration_players: Array[AudioStreamPlayer] = []
var _round_celebration_gains: Dictionary = {}
var _round_celebration_next_player: int = 0
var _jelly_players: Array[AudioStreamPlayer] = []
var _jelly_level_players: Array[AudioStreamPlayer] = []
var _jelly_combo_players: Array[AudioStreamPlayer] = []
var _jelly_impact_players: Array[AudioStreamPlayer] = []
var _jelly_combo_next: int = 0
var _jelly_impact_next: int = 0
var _jelly_level_next: int = 0
var _jelly_gains: Dictionary = {}
var _jelly_cues: Dictionary = {}
var _jelly_next_player: int = 0
var _coin_players: Array[AudioStreamPlayer] = []
var _coin_next_player: int = 0
var _coin_gains: Dictionary = {}
var _upgrade_charging := false
var _upgrade_charge_mix := 0.0
var _upgrade_charge_time := 0.0
var _fragment_players: Array[AudioStreamPlayer] = []
var _fragment_next_player: int = 0
var _fragment_last_ms: Dictionary = {}
var _fragment_chain_step: int = 0
var _fragment_chain_ms: int = 0


func _ready() -> void:
	set_process(false)
	_pop_slice_rng.randomize()
	_stream(JELLY_PATHS["pop"])
	for impact_cue: String in ["merge-snap", "merge-thump", "collect-charge", "contact_match", "wrong-bounce"]:
		_stream(JELLY_PATHS[impact_cue])
	for path: String in WORD_JELLY_COMBO_PATHS:
		_stream(path)
	for path in POP_SLICE_PATHS:
		if ResourceLoader.exists(path):
			_pop_slice_paths.append(path)
	var reference_paths: Array[String] = []
	for path: String in POP_REFERENCE_PATHS:
		var stream: AudioStream = load(path) if ResourceLoader.exists(path) else null
		if stream is AudioStreamWAV and not stream.stereo and stream.mix_rate == 44100 \
			and stream.format == AudioStreamWAV.FORMAT_16_BITS and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED \
			and stream.get_length() >= 0.20 and stream.get_length() <= 0.50:
			reference_paths.append(path)
			cache[path] = stream
	if reference_paths.size() == POP_REFERENCE_PATHS.size():
		_pop_slice_paths = reference_paths
	for index in range(POP_HIT_CHANNELS):
		_pop_players.append(_player(POP_HIT_GAIN))
	pop_launch = _player(POP_LAUNCH_GAIN)
	var launch_stream: AudioStream = load(POP_LAUNCH_PATH) if ResourceLoader.exists(POP_LAUNCH_PATH) else null
	if launch_stream is AudioStreamWAV and not launch_stream.stereo and launch_stream.mix_rate == 44100 \
		and launch_stream.format == AudioStreamWAV.FORMAT_16_BITS and launch_stream.loop_mode == AudioStreamWAV.LOOP_DISABLED \
		and launch_stream.get_length() >= 0.1 and launch_stream.get_length() <= 0.3:
		_pop_launch_path = POP_LAUNCH_PATH
		cache[POP_LAUNCH_PATH] = launch_stream
	_stream(_pop_launch_path)
	pair_feedback = _player(PAIR_FEEDBACK_GAIN)
	for path: String in PAIR_FEEDBACK_PATHS.values():
		_stream(path)
	for path: String in MEMORY_CHEST_LOSS_PATHS.values():
		_stream(path)
	ui_click = _player(UI_CLICK_GAIN)
	_stream(UI_CLICK_PATH)
	_stream(COIN_PATH)
	_stream(COIN_RELEASE_PATH)
	_stream(UPGRADE_CHARGE_PATH, true)
	_stream(FRAGMENT_APPEAR_PATH)
	_stream(FRAGMENT_ARRIVE_PATH)
	_setup_music_bus()
	music = _player(0.12)
	_music_fade = _player(0.0001)
	if _music_bus_index >= 0:
		music.bus = MUSIC_BUS_NAME
		_music_fade.bus = MUSIC_BUS_NAME
	effect = _player(0.24)
	round_end = _player(0.55)
	for path: String in ROUND_END_PATHS.values():
		_stream(path)
	voice = _player(0.64)
	voice.finished.connect(_voice_finished)
	if OS.has_feature("web"):
		available = bool(JavaScriptBridge.eval("Boolean(window.AudioContext || window.webkitAudioContext)"))


func _setup_music_bus() -> void:
	# On single-threaded Web export, Godot's WebAudio sample driver does not process
	# GDScript AudioEffects and dynamic AudioServer.add_bus() can re-sync Master bus routing.
	# Keep Web BGM on Master and apply warm volume ducking directly instead.
	if OS.has_feature("web"):
		_music_bus_index = -1
		_music_lpf = null
		return
	_music_bus_index = AudioServer.get_bus_index(MUSIC_BUS_NAME)
	if _music_bus_index < 0:
		_music_bus_index = AudioServer.bus_count
		AudioServer.add_bus(_music_bus_index)
		AudioServer.set_bus_name(_music_bus_index, MUSIC_BUS_NAME)
		AudioServer.set_bus_send(_music_bus_index, &"Master")
	for index in range(AudioServer.get_bus_effect_count(_music_bus_index)):
		var existing: AudioEffect = AudioServer.get_bus_effect(_music_bus_index, index)
		if existing is AudioEffectLowPassFilter:
			_music_lpf = existing
			break
	if _music_lpf == null:
		_music_lpf = AudioEffectLowPassFilter.new()
		_music_lpf.cutoff_hz = MUSIC_LPF_OPEN_HZ
		_music_lpf.resonance = 0.5
		AudioServer.add_bus_effect(_music_bus_index, _music_lpf)
	_apply_music_filter()


func _teardown_music_bus() -> void:
	_music_lpf = null
	if _music_bus_index >= 0 and _music_bus_index < AudioServer.bus_count \
		and AudioServer.get_bus_name(_music_bus_index) == MUSIC_BUS_NAME:
		AudioServer.remove_bus(_music_bus_index)
	_music_bus_index = -1


func _apply_music_filter() -> void:
	var blend: float = clampf(_music_muffle_blend, 0.0, 1.0)
	if _music_bus_index < 0 or _music_bus_index >= AudioServer.bus_count:
		_update_music_gain()
		return
	if _music_lpf != null:
		# Perceptually smooth logarithmic sweep between 20.5 kHz (open) and 920 Hz (under-blanket pause).
		var open_log: float = log(MUSIC_LPF_OPEN_HZ)
		var muffled_log: float = log(MUSIC_LPF_MUFFLED_HZ)
		_music_lpf.cutoff_hz = exp(lerpf(open_log, muffled_log, blend))
	AudioServer.set_bus_volume_db(_music_bus_index, MUSIC_MUFFLED_DB * blend)


func set_music_muffled(enabled: bool, immediate: bool = false) -> void:
	_music_muffled = enabled
	if immediate:
		_music_muffle_blend = 1.0 if enabled else 0.0
		_apply_music_filter()
		return
	var target: float = 1.0 if enabled else 0.0
	if not is_equal_approx(_music_muffle_blend, target):
		set_process(true)


func music_muffled() -> bool:
	return _music_muffled


func music_lpf_cutoff() -> float:
	return _music_lpf.cutoff_hz if _music_lpf != null else MUSIC_LPF_OPEN_HZ


func _player(gain: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.volume_db = linear_to_db(gain)
	add_child(player)
	return player


func interact(theme_id: String, play_music: bool = true) -> void:
	if muted:
		return
	if not available:
		active = false
		stop_round_celebration()
		status_changed.emit("Sound is not available in this browser.")
		return
	active = true
	status_changed.emit("")
	if not play_music:
		stop_music()
		return
	if current_theme == theme_id and music.playing and not _music_error:
		return
	var previous_stream: AudioStream = music.stream if music != null and music.playing and not current_theme.is_empty() and current_theme != theme_id else null
	var previous_pos: float = music.get_playback_position() if previous_stream != null else 0.0
	if previous_stream != null and _music_fade != null:
		_music_fade.stop()
		_music_fade.stream = previous_stream
		_music_fade.volume_db = music.volume_db
		_music_fade.play(previous_pos)
		_music_crossfade_elapsed = 0.0
		set_process(true)
	else:
		_stop_music_fade()
	current_theme = theme_id
	_play(music, "res://assets/audio/bgm/" + theme_id + ".wav", true)


func play_round_end(failed: bool) -> void:
	if muted or not active or not available:
		return
	_play(round_end, ROUND_END_PATHS[failed])


func stop_round_end() -> void:
	if round_end != null:
		_stop(round_end)
		round_end.stream = null


func cue(effect_id: String = "", voice_id: String = "") -> void:
	if muted or not active or not available:
		return
	if not effect_id.is_empty():
		var path: String = "res://assets/audio/sfx/" + effect_id + ".wav"
		if effect_id == "pop-slice":
			if _speech_debug_mix > 0.0:
				_play_pop_slice()
		elif effect_id == "pop-launch":
			if _speech_debug_mix > 0.0:
				_play(pop_launch, _pop_launch_path)
		else:
			_play(effect, path)
	if not voice_id.is_empty():
		say("res://assets/audio/voice/" + voice_id + ".wav")


func _play_pop_slice() -> void:
	# Short overlapping slices keep simultaneous words from cutting off each
	# other. A fourth hit replaces the oldest of three fixed channels.
	var player: AudioStreamPlayer = _pop_players[_pop_next_player]
	_pop_next_player = (_pop_next_player + 1) % _pop_players.size()
	_pop_last_player = player
	_play(player, _next_pop_slice())


func play_pair_feedback(correct: bool) -> void:
	if not muted and active and available and _speech_debug_mix > 0.0:
		_play(pair_feedback, PAIR_FEEDBACK_PATHS[correct])


func play_memory_chest_loss(lost: bool) -> void:
	# The chest response replaces the wrong-answer sound on the same bounded
	# player, so navigation, pause, mute and round reset cancel both alike.
	if not muted and active and available and _speech_debug_mix > 0.0:
		_play(pair_feedback, MEMORY_CHEST_LOSS_PATHS[lost])


func stop_pair_feedback() -> void:
	if pair_feedback != null:
		_stop(pair_feedback)
		pair_feedback.stream = null


func play_ui_click() -> void:
	# Navigation can run while gameplay audio is inactive or the microphone is on.
	if not muted and available and _speech_debug_mix > 0.0:
		_play(ui_click, UI_CLICK_PATH)


func stop_ui_click() -> void:
	if ui_click != null:
		_stop(ui_click)
		ui_click.stream = null


func play_coin_release() -> void:
	_play_coin(COIN_RELEASE_PATH)


func play_coin_arrival() -> void:
	_play_coin(COIN_PATH)


func play_coin_spend() -> void:
	# Handling the saved payment shares the acquired physical coin recording.
	_play_coin(COIN_PATH)


func play_upgrade_coin_spend() -> void:
	# Frequent wallet debits sit below the sustained charge and milestone cues.
	_play_coin(COIN_PATH, UPGRADE_COIN_GAIN)


func _play_coin(path: String, gain: float = COIN_GAIN) -> void:
	if muted or not active or not available:
		return
	if _coin_players.is_empty():
		for index in range(COIN_CHANNELS):
			_coin_players.append(_player(COIN_GAIN))
	# Four short tails can overlap without stealing chest cues or pronunciation.
	var player: AudioStreamPlayer = _coin_players[_coin_next_player]
	_coin_next_player = (_coin_next_player + 1) % COIN_CHANNELS
	_coin_gains[player] = gain
	_update_coin_gain()
	_play(player, path)
	set_process(true)


func stop_coin_sounds() -> void:
	for player: AudioStreamPlayer in _coin_players:
		_stop(player)
		player.stream = null
	_coin_next_player = 0


func _update_coin_gain() -> void:
	var duck: float = COIN_SPEECH_DB if voice != null and voice.playing else 0.0
	for player: AudioStreamPlayer in _coin_players:
		player.volume_db = linear_to_db(float(_coin_gains.get(player, COIN_GAIN))) + duck


func play_fragment_appearance() -> void:
	_play_fragment(FRAGMENT_APPEAR_PATH)


func play_fragment_arrival() -> void:
	_play_fragment(FRAGMENT_ARRIVE_PATH)


func _play_fragment(path: String) -> void:
	if muted or not active or not available:
		return
	var now: int = Time.get_ticks_msec()
	if _fragment_last_ms.has(path) and now - int(_fragment_last_ms[path]) < FRAGMENT_MIN_INTERVAL_MS:
		return
	_fragment_last_ms[path] = now
	if _fragment_players.is_empty():
		for index in range(FRAGMENT_CHANNELS):
			_fragment_players.append(_player(FRAGMENT_GAIN))
	# Group simultaneous fragments without stealing merges, warning beats or coins.
	var player: AudioStreamPlayer = _fragment_players[_fragment_next_player]
	_fragment_next_player = (_fragment_next_player + 1) % FRAGMENT_CHANNELS
	if path == FRAGMENT_ARRIVE_PATH:
		if now - _fragment_chain_ms > FRAGMENT_CHAIN_RESET_MS:
			_fragment_chain_step = 0
		var note_index: int = mini(_fragment_chain_step, PENTATONIC_SCALE.size() - 1)
		player.pitch_scale = PENTATONIC_SCALE[note_index]
		_fragment_chain_step += 1
		_fragment_chain_ms = now
	else:
		player.pitch_scale = 1.0
	_update_fragment_gain()
	_play(player, path)
	set_process(true)


func stop_fragment_sounds() -> void:
	for player: AudioStreamPlayer in _fragment_players:
		_stop(player)
		player.stream = null
		player.pitch_scale = 1.0
	_fragment_next_player = 0
	_fragment_last_ms.clear()
	_fragment_chain_step = 0
	_fragment_chain_ms = 0


func _update_fragment_gain() -> void:
	var duck: float = JELLY_SPEECH_DB if voice != null and voice.playing else 0.0
	for player: AudioStreamPlayer in _fragment_players:
		player.volume_db = linear_to_db(FRAGMENT_GAIN) + duck


func play_pair_chest_discovery() -> void:
	if muted or not active or not available:
		return
	if pair_chest_discovery == null:
		pair_chest_discovery = _player(PAIR_CHEST_DISCOVERY_GAIN)
	_update_jelly_gain()
	_play(pair_chest_discovery, PAIR_CHEST_DISCOVERY_PATH)
	set_process(true)


func stop_pair_chest_discovery() -> void:
	if pair_chest_discovery != null:
		_stop(pair_chest_discovery)
		pair_chest_discovery.stream = null


func play_jelly_cue(cue_name: String) -> void:
	if cue_name.begins_with("jelly-combo-"):
		var count_text: String = cue_name.trim_prefix("jelly-combo-")
		if count_text.is_valid_int():
			play_word_jelly_combo(int(count_text))
		return
	if cue_name.begins_with("merge-impact:"):
		# 0ms A/V-locked 3-layer Nintendo merge impact:
		# (1) crisp snap pop, (2) bouncy low-mid rubbery thump, (3) harmonic scale chime.
		var parts: PackedStringArray = cue_name.split(":")
		var kind: String = parts[1] if parts.size() > 1 else "word"
		var lv: int = int(parts[2]) if parts.size() > 2 and parts[2].is_valid_int() else 1
		var cmb: int = int(parts[3]) if parts.size() > 3 and parts[3].is_valid_int() else 0
		var is_upg: bool = kind == "upgrade"
		var scale_idx: int = clampi((lv - 1) + maxi(0, cmb - 1), 0, PENTATONIC_SCALE.size() - 1)
		var pent: float = PENTATONIC_SCALE[scale_idx]
		var snap_pitch: float = clampf(0.96 + float(mini(lv, 8)) * 0.045 + float(mini(cmb, 6)) * 0.03, 0.94, 1.42)
		_play_impact_layer(str(JELLY_PATHS["merge-snap"]), 0.72 if is_upg else (0.64 if kind == "word" else 0.50), snap_pitch)
		var thump_gain: float = clampf(0.56 + float(mini(lv, 8)) * 0.035, 0.56, 0.84) if is_upg else (0.48 if kind == "word" else 0.34)
		var thump_pitch: float = clampf(1.04 - float(mini(lv, 8)) * 0.025, 0.82, 1.06)
		_play_impact_layer(str(JELLY_PATHS["merge-thump"]), thump_gain, thump_pitch)
		if is_upg:
			var chime_path: String = WORD_JELLY_COMBO_PATHS[2 if lv >= 4 else 1]
			_play_impact_layer(chime_path, 0.44 + minf(0.14, float(lv) * 0.015), clampf(0.94 + (pent - 1.0) * 0.62, 0.94, 1.56))
		elif kind == "word":
			_play_impact_layer(WORD_JELLY_COMBO_PATHS[0], 0.34, clampf(0.96 + (pent - 1.0) * 0.48, 0.96, 1.42))
		else:
			_play_impact_layer(WORD_JELLY_COMBO_PATHS[0], 0.20, clampf(1.0 + float(mini(cmb, 5)) * 0.05, 1.0, 1.25))
		return
	if cue_name.begins_with("collect-charge:"):
		var lv_str: String = cue_name.trim_prefix("collect-charge:")
		var lv: int = int(lv_str) if lv_str.is_valid_int() else 1
		var pitch: float = clampf(1.12 - float(mini(lv, 9) - 1) * 0.045, 0.76, 1.15)
		_play_impact_layer(str(JELLY_PATHS["collect-charge"]), 0.36 + minf(0.18, float(lv - 1) * 0.025), pitch)
		return
	if cue_name.begins_with("collect-punch:"):
		# 0ms A/V-locked punch layer fired alongside the preserved approved collect-pop/lv2..9 audio!
		var parts: PackedStringArray = cue_name.split(":")
		var lv: int = int(parts[1]) if parts.size() > 1 and parts[1].is_valid_int() else 1
		var cmb: int = int(parts[2]) if parts.size() > 2 and parts[2].is_valid_int() else 0
		var batch_step: int = int(parts[3]) if parts.size() > 3 and parts[3].is_valid_int() else 0
		var thump_gain: float = clampf(0.42 + float(mini(lv, 9) - 1) * 0.055, 0.42, 0.82) * (0.72 if batch_step > 0 else 1.0)
		var thump_pitch: float = clampf(1.12 - float(mini(lv, 9) - 1) * 0.035, 0.80, 1.14)
		_play_impact_layer(str(JELLY_PATHS["merge-thump"]), thump_gain, thump_pitch)
		if batch_step > 0:
			# Mario coin-run major scale climb across sequential auto-collect pops!
			var note: float = MAJOR_SCALE[posmod(batch_step - 1, MAJOR_SCALE.size())]
			_play_impact_layer(WORD_JELLY_COMBO_PATHS[1 if batch_step >= 4 else 0], 0.30, clampf(0.88 * note, 0.88, 1.82))
		elif lv >= 2 or cmb >= 2:
			var note_idx: int = clampi(maxi(lv - 2, cmb - 1), 0, PENTATONIC_SCALE.size() - 1)
			_play_impact_layer(WORD_JELLY_COMBO_PATHS[2 if lv >= 5 else 1], 0.34, clampf(0.95 * PENTATONIC_SCALE[note_idx], 0.95, 1.65))
		return
	if cue_name.begins_with("merge-upgrade:"):
		var parts: PackedStringArray = cue_name.split(":")
		var lv: int = int(parts[1]) if parts.size() > 1 and parts[1].is_valid_int() else 2
		var cmb: int = int(parts[2]) if parts.size() > 2 and parts[2].is_valid_int() else 1
		# Light confirmation chime on accept; main Nintendo crunch hits at MERGE_IMPACT_P via merge-impact.
		_play_impact_accent(WORD_JELLY_COMBO_PATHS[1 if lv < 5 else 2], 0.24 + minf(0.08, float(lv) * 0.01),
			clampf(0.96 + float(mini(lv, 8)) * 0.045 + float(mini(cmb, 6)) * 0.025, 0.95, 1.48))
		return
	if cue_name.begins_with("merge-chain:"):
		var cmb_str: String = cue_name.trim_prefix("merge-chain:")
		var cmb: int = int(cmb_str) if cmb_str.is_valid_int() else 2
		var pent: float = PENTATONIC_SCALE[clampi(cmb - 1, 0, PENTATONIC_SCALE.size() - 1)]
		_play_impact_accent(WORD_JELLY_COMBO_PATHS[0], 0.20, clampf(0.92 + (pent - 1.0) * 0.42, 0.92, 1.34))
		return
	if muted or not active or not available or not JELLY_PATHS.has(cue_name):
		return
	if cue_name.begins_with("jelly-collect-lv"):
		_play_jelly_level(cue_name)
		return
	if cue_name == "danger":
		stop_jelly_danger()
	if _jelly_players.is_empty():
		for index in range(3):
			var channel: AudioStreamPlayer = _player(1.0)
			channel.finished.connect(func() -> void: _jelly_cues.erase(channel))
			_jelly_players.append(channel)
	var player: AudioStreamPlayer = _jelly_players[_jelly_next_player]
	if cue_name != "danger" and _jelly_cues.get(player, "") == "danger":
		# A concurrent merge must not steal the still-active countdown warning.
		player = _jelly_players[(_jelly_next_player + 1) % _jelly_players.size()]
	if cue_name in JELLY_SECONDARY_CUES:
		# Short input and material cues must not steal answers, rewards or warnings.
		var idle: Array[AudioStreamPlayer] = []
		for candidate: AudioStreamPlayer in _jelly_players:
			if not candidate.playing and not _jelly_cues.has(candidate):
				idle.append(candidate)
		if idle.is_empty():
			return
		player = idle[0]
	_jelly_next_player = (_jelly_players.find(player) + 1) % _jelly_players.size()
	_jelly_gains[player] = float(JELLY_GAINS[cue_name])
	_jelly_cues[player] = cue_name
	_update_jelly_gain()
	player.pitch_scale = 1.18 if cue_name == "contact_match" else 1.14 if cue_name == "pick" else 0.78 if cue_name == "boss-hit-heavy" else 1.06 if cue_name == "boss-ward-break" else 1.0
	_play(player, JELLY_PATHS[cue_name])
	if cue_name == "boss-hit":
		# Punchy sub-thud under the crisp hit detail for physical impact weight.
		_play_impact_accent(str(JELLY_PATHS["boss-kick"]), 0.34, 0.84)
	elif cue_name == "boss-hit-power":
		_play_impact_accent(str(JELLY_PATHS["boss-kick"]), 0.48, 0.72)
	elif cue_name == "boss-win":
		_play_impact_accent(str(JELLY_PATHS["boss-kick"]), 0.44, 0.76)
	set_process(true)


func _play_impact_accent(path: String, gain: float, pitch: float) -> void:
	if muted or not active or not available or path.is_empty():
		return
	if _jelly_combo_players.is_empty():
		for index in range(WORD_JELLY_COMBO_CHANNELS):
			var channel: AudioStreamPlayer = _player(1.0)
			channel.finished.connect(func() -> void: _jelly_cues.erase(channel))
			_jelly_combo_players.append(channel)
	var player: AudioStreamPlayer = _jelly_combo_players[_jelly_combo_next]
	_jelly_combo_next = (_jelly_combo_next + 1) % WORD_JELLY_COMBO_CHANNELS
	_jelly_gains[player] = gain
	_jelly_cues[player] = "impact-layer"
	player.pitch_scale = clampf(pitch, 0.5, 2.0)
	_update_jelly_gain()
	_play(player, path)
	set_process(true)


func _play_impact_layer(path: String, gain: float, pitch: float) -> void:
	if muted or not active or not available or path.is_empty():
		return
	if _jelly_impact_players.is_empty():
		for index in range(JELLY_IMPACT_CHANNELS):
			var channel: AudioStreamPlayer = _player(1.0)
			channel.finished.connect(func() -> void: _jelly_cues.erase(channel))
			_jelly_impact_players.append(channel)
	# Dedicated 6-channel impact pool on Master bus: layers snap + thump + chime
	# concurrently without ever stealing combo, level, warning, or speech lanes.
	var player: AudioStreamPlayer = _jelly_impact_players[_jelly_impact_next]
	_jelly_impact_next = (_jelly_impact_next + 1) % JELLY_IMPACT_CHANNELS
	_jelly_gains[player] = gain
	_jelly_cues[player] = "impact-foley"
	player.pitch_scale = clampf(pitch, 0.5, 2.0)
	_update_jelly_gain()
	_play(player, path)
	set_process(true)


func set_upgrade_charging(value: bool) -> void:
	if not value:
		_upgrade_charging = false
		# Cancel preparation immediately; an audible loop gets a short release.
		if upgrade_charge != null and not upgrade_charge.playing:
			_stop(upgrade_charge)
			upgrade_charge.stream = null
		if upgrade_charge != null:
			set_process(true)
		return
	if muted or not active or not available or _upgrade_charging:
		return
	_upgrade_charging = true
	if upgrade_charge == null:
		upgrade_charge = _player(0.0001)
	set_process(true)
	if upgrade_charge.playing:
		return
	_upgrade_charge_time = 0.0
	await _play(upgrade_charge, UPGRADE_CHARGE_PATH, true)
	if not _upgrade_charging:
		_stop(upgrade_charge)
		upgrade_charge.stream = null


func stop_upgrade_charge() -> void:
	_upgrade_charging = false
	_upgrade_charge_mix = 0.0
	if upgrade_charge != null:
		_stop(upgrade_charge)
		upgrade_charge.stream = null


func _advance_upgrade_charge(delta: float) -> void:
	if upgrade_charge == null or (not _upgrade_charging and upgrade_charge.stream == null):
		return
	var step: float = clampf(delta, 0.0, 0.05)
	_upgrade_charge_time += step
	var target: float = 1.0 if _upgrade_charging and upgrade_charge.playing else 0.0
	_upgrade_charge_mix = move_toward(_upgrade_charge_mix, target, step / (0.08 if _upgrade_charging else 0.07))
	var duck: float = 0.45 if upgrade_milestone != null and upgrade_milestone.playing else 1.0
	var speech_db: float = COIN_SPEECH_DB if voice != null and voice.playing else 0.0
	upgrade_charge.volume_db = linear_to_db(maxf(0.0001, UPGRADE_CHARGE_GAIN * _upgrade_charge_mix * duck)) + speech_db
	upgrade_charge.pitch_scale = 1.0 + sin(_upgrade_charge_time * 2.2) * 0.025
	if not _upgrade_charging and is_zero_approx(_upgrade_charge_mix):
		stop_upgrade_charge()


func play_upgrade_milestone() -> void:
	if muted or not active or not available:
		return
	if upgrade_milestone == null:
		upgrade_milestone = _player(float(JELLY_GAINS.goal_complete))
		upgrade_milestone.finished.connect(stop_upgrade_milestone)
	_update_jelly_gain()
	# Board input stays paused on the upgrade page; its cue cancellation must
	# not silence this separate, committed milestone.
	await _play(upgrade_milestone, str(JELLY_PATHS.goal_complete))
	if upgrade_milestone.playing:
		set_process(true)


func stop_upgrade_milestone() -> void:
	if upgrade_milestone != null:
		_stop(upgrade_milestone)
		upgrade_milestone.stream = null


static func word_jelly_combo_profile(count: int) -> Dictionary:
	if count < 1:
		return {}
	var tier: int = 2 if count >= 5 else 1 if count >= 3 else 0
	# Cumulative levels, not every successful action, receive this rising accent.
	var pitch: float = pow(2.0, 1.0 - exp(-float(count - 1) / 3.0))
	return {"count": count, "tier": tier, "path": WORD_JELLY_COMBO_PATHS[tier],
		"gain": WORD_JELLY_COMBO_GAINS[tier], "pitch": pitch}


func play_word_jelly_combo(count: int) -> void:
	if count < 1 or muted or not active or not available:
		return
	var profile: Dictionary = word_jelly_combo_profile(count)
	if _jelly_combo_players.is_empty():
		for index in range(WORD_JELLY_COMBO_CHANNELS):
			var channel: AudioStreamPlayer = _player(1.0)
			channel.finished.connect(func() -> void: _jelly_cues.erase(channel))
			_jelly_combo_players.append(channel)
	# The three short accents have their own pool; combo beats cannot cut speech,
	# collection fireworks, contact feedback or the danger countdown.
	var player: AudioStreamPlayer = _jelly_combo_players[_jelly_combo_next]
	_jelly_combo_next = (_jelly_combo_next + 1) % WORD_JELLY_COMBO_CHANNELS
	_jelly_gains[player] = float(profile.gain)
	_jelly_cues[player] = "jelly-combo-%d" % count
	player.pitch_scale = float(profile.pitch)
	_update_jelly_gain()
	_play(player, str(profile.path))
	set_process(true)


func _play_jelly_level(cue_name: String) -> void:
	# Eight independent tails cover overlapping level collection recordings.
	# Board contact and warning cues cannot steal these accents.
	if _jelly_level_players.is_empty():
		for index in range(JELLY_LEVEL_CHANNELS):
			var channel: AudioStreamPlayer = _player(1.0)
			channel.finished.connect(func() -> void: _jelly_cues.erase(channel))
			_jelly_level_players.append(channel)
	var player: AudioStreamPlayer = _jelly_level_players[_jelly_level_next]
	_jelly_level_next = (_jelly_level_next + 1) % JELLY_LEVEL_CHANNELS
	_jelly_gains[player] = float(JELLY_GAINS[cue_name])
	_jelly_cues[player] = cue_name
	player.pitch_scale = 1.0
	_update_jelly_gain()
	_play(player, JELLY_PATHS[cue_name])
	set_process(true)


func _update_jelly_gain() -> void:
	var duck_db: float = JELLY_SPEECH_DB if voice != null and voice.playing else 0.0
	if pair_chest_discovery != null:
		pair_chest_discovery.volume_db = linear_to_db(PAIR_CHEST_DISCOVERY_GAIN) + duck_db
	if upgrade_milestone != null:
		upgrade_milestone.volume_db = linear_to_db(float(JELLY_GAINS.goal_complete)) + duck_db
	for player: AudioStreamPlayer in _jelly_players + _jelly_level_players + _jelly_combo_players + _jelly_impact_players:
		player.volume_db = linear_to_db(float(_jelly_gains.get(player, 1.0))) + duck_db


func stop_jelly_danger() -> void:
	# Cancel pending requests as well as audible tails once a clear makes space.
	# Replacing a countdown beat also prevents stacked warning recordings.
	for player: AudioStreamPlayer in _jelly_players:
		if _jelly_cues.get(player, "") == "danger":
			_stop(player)
			player.stream = null
			_jelly_cues.erase(player)


func stop_jelly_sounds() -> void:
	stop_fragment_sounds()
	for player: AudioStreamPlayer in _jelly_players + _jelly_level_players + _jelly_combo_players + _jelly_impact_players:
		_stop(player)
		player.stream = null
	_jelly_cues.clear()
	_jelly_next_player = 0
	_jelly_level_next = 0
	_jelly_combo_next = 0
	_jelly_impact_next = 0


func begin_round_celebration(round_id: String) -> void:
	if round_id.is_empty() or muted or not active or not available:
		stop_round_celebration()
		return
	if _round_celebration_id == round_id:
		return
	stop_round_celebration()
	_round_celebration_id = round_id
	for path: String in ROUND_CELEBRATION_PATHS.values():
		_stream(path)
	_update_music_gain()
	set_process(true)


func play_round_celebration_cue(round_id: String, cue_name: String) -> void:
	if muted or not active or not available:
		stop_round_celebration()
		return
	if round_id.is_empty() or round_id != _round_celebration_id \
		or not ROUND_CELEBRATION_PATHS.has(cue_name) or _round_celebration_seen.has(cue_name):
		return
	# These are presentation beats, independent of opening or saving a chest.
	# A missing recording consumes its cue without delaying the visual timeline.
	_round_celebration_seen[cue_name] = true
	if _round_celebration_players.is_empty():
		for index in range(ROUND_CELEBRATION_CHANNELS):
			var channel: AudioStreamPlayer = _player(1.0)
			channel.finished.connect(_round_celebration_event_finished.bind(channel))
			_round_celebration_players.append(channel)
	var player: AudioStreamPlayer = _round_celebration_players[_round_celebration_next_player]
	_round_celebration_next_player = (_round_celebration_next_player + 1) % ROUND_CELEBRATION_CHANNELS
	_round_celebration_gains[player] = float(ROUND_CELEBRATION_GAINS[cue_name])
	player.pitch_scale = 1.0
	_update_round_celebration_gain()
	player.stream = null
	_play(player, ROUND_CELEBRATION_PATHS[cue_name])


func _round_celebration_event_finished(player: AudioStreamPlayer) -> void:
	if not player.playing:
		player.stream = null


func stop_round_celebration() -> void:
	_round_celebration_id = ""
	_round_celebration_seen.clear()
	_round_celebration_next_player = 0
	for player: AudioStreamPlayer in _round_celebration_players:
		_stop(player)
		player.stream = null
		player.volume_db = linear_to_db(float(_round_celebration_gains.get(player, 1.0)))
	set_process(not _jelly_players.is_empty() or not _jelly_level_players.is_empty() or not _jelly_combo_players.is_empty() or not _jelly_impact_players.is_empty() or not _coin_players.is_empty() or not _fragment_players.is_empty() \
		or (upgrade_milestone != null and upgrade_milestone.playing) or _upgrade_charging \
		or (upgrade_charge != null and upgrade_charge.playing))
	_update_music_gain()


func _update_round_celebration_gain() -> void:
	var speaking: bool = voice != null and voice.playing
	var duck: float = ROUND_CELEBRATION_SPEECH_DB if speaking and not _round_celebration_id.is_empty() else 0.0
	for player: AudioStreamPlayer in _round_celebration_players:
		player.volume_db = linear_to_db(float(_round_celebration_gains.get(player, 1.0))) + duck


func _process(delta: float) -> void:
	var step: float = clampf(delta, 0.0, 0.05) if is_finite(delta) and delta > 0.0 else 0.0
	var muffle_target: float = 1.0 if _music_muffled else 0.0
	var muffle_moving: bool = not is_equal_approx(_music_muffle_blend, muffle_target)
	if muffle_moving and step > 0.0:
		var rate: float = 1.0 / (0.26 if _music_muffled else 0.32)
		_music_muffle_blend = move_toward(_music_muffle_blend, muffle_target, step * rate)
		_apply_music_filter()
		muffle_moving = not is_equal_approx(_music_muffle_blend, muffle_target)
	if muted or not active or not available:
		stop_round_celebration()
		stop_pair_chest_discovery()
		stop_jelly_sounds()
		stop_upgrade_milestone()
		stop_upgrade_charge()
		stop_coin_sounds()
		_stop_music_fade()
		if not muffle_moving:
			set_process(false)
		return
	var crossfading: bool = _advance_music_crossfade(step)
	var jelly_playing: bool = (pair_chest_discovery != null and pair_chest_discovery.playing) \
		or (upgrade_milestone != null and upgrade_milestone.playing) or _upgrade_charging \
		or (upgrade_charge != null and upgrade_charge.playing)
	_advance_upgrade_charge(delta)
	for player: AudioStreamPlayer in _jelly_players + _jelly_level_players + _jelly_combo_players + _jelly_impact_players:
		jelly_playing = jelly_playing or player.playing
	_update_jelly_gain()
	var coin_playing: bool = false
	for player: AudioStreamPlayer in _coin_players:
		coin_playing = coin_playing or player.playing
	_update_coin_gain()
	var fragment_playing: bool = false
	for player: AudioStreamPlayer in _fragment_players:
		fragment_playing = fragment_playing or player.playing
	_update_fragment_gain()
	if _round_celebration_id.is_empty() and not jelly_playing and not coin_playing and not fragment_playing \
		and not crossfading and not muffle_moving:
		set_process(false)
		return
	# Actual playback, including a natural word ending, controls the cue mix.
	_update_round_celebration_gain()


func _advance_music_crossfade(step: float) -> bool:
	if _music_fade == null or not _music_fade.playing:
		_music_crossfade_elapsed = MUSIC_CROSSFADE_SECONDS
		return false
	_music_crossfade_elapsed = minf(MUSIC_CROSSFADE_SECONDS, _music_crossfade_elapsed + step)
	var p: float = clampf(_music_crossfade_elapsed / MUSIC_CROSSFADE_SECONDS, 0.0, 1.0)
	if p >= 1.0:
		_stop_music_fade()
		_update_music_gain()
		return false
	var target_linear: float = _target_music_linear()
	_music_fade.volume_db = linear_to_db(maxf(0.0001, target_linear * (1.0 - p)))
	if music != null and music.playing:
		music.volume_db = linear_to_db(maxf(0.0001, target_linear * p))
	return true


func _stop_music_fade() -> void:
	_music_crossfade_elapsed = MUSIC_CROSSFADE_SECONDS
	if _music_fade != null:
		_music_fade.stop()
		_music_fade.stream = null


func last_pop_player() -> AudioStreamPlayer:
	return _pop_last_player


func stop_pop_slices() -> void:
	for player: AudioStreamPlayer in _pop_players:
		_stop(player)
		player.stream = null
	_pop_next_player = 0
	_pop_last_player = null


func stop_pop_sounds() -> void:
	stop_pop_slices()
	if pop_launch != null:
		_stop(pop_launch)
		pop_launch.stream = null


func _next_pop_slice() -> String:
	# Use a separate generator so sound choices never change the vocabulary or rewards.
	var choices: Array[String] = _pop_slice_paths.duplicate()
	if choices.size() > 1:
		choices.erase(_last_pop_slice_path)
	if choices.is_empty():
		# External source audio stays private; clean checkouts can still play.
		return POP_SLICE_PATH if ResourceLoader.exists(POP_SLICE_PATH) else "res://assets/audio/sfx/select.wav"
	_last_pop_slice_path = choices[_pop_slice_rng.randi_range(0, choices.size() - 1)]
	return _last_pop_slice_path


func set_speech_debug_mix(value: float) -> bool:
	if value not in [0.0, 0.35, 1.0]:
		return false
	_speech_debug_mix = value
	# Only the microphone-competing gameplay channels participate in this
	# temporary comparison. Music, spoken words and rewards keep their mix.
	for player: AudioStreamPlayer in _pop_players:
		player.volume_db = linear_to_db(maxf(0.0001, POP_HIT_GAIN * value))
	if pop_launch != null:
		pop_launch.volume_db = linear_to_db(maxf(0.0001, POP_LAUNCH_GAIN * value))
	if pair_feedback != null:
		pair_feedback.volume_db = linear_to_db(maxf(0.0001, PAIR_FEEDBACK_GAIN * value))
	if ui_click != null:
		ui_click.volume_db = linear_to_db(maxf(0.0001, UI_CLICK_GAIN * value))
	if value == 0.0:
		stop_ui_click()
		stop_pop_sounds()
		stop_pair_feedback()
	return true


func prepare_chest(theme_id: String) -> void:
	var theme: String = ChestSoundBank.theme_id(theme_id)
	if theme != _chest_theme or _chest_phase == "finished":
		stop_chest_performance()
	_chest_theme = theme
	for cue_name: String in ChestSoundBank.CUES:
		var path: String = ChestSoundBank.path_for(theme, cue_name)
		_stream(path, cue_name == "charge")


func _chest_stream(theme: String, cue_name: String) -> AudioStreamWAV:
	var path: String = ChestSoundBank.path_for(theme, cue_name)
	var stream: AudioStream = _stream(path, cue_name == "charge")
	if stream is AudioStreamWAV:
		return stream
	# Recorded cues are shared; their emergency material textures are themed.
	var fallback_key: String = "%s/%s" % [ChestSoundBank.theme_id(theme), cue_name]
	if not _chest_fallbacks.has(fallback_key):
		_chest_fallbacks[fallback_key] = ChestSoundBank.fallback(theme, cue_name)
	return _chest_fallbacks[fallback_key]


func _ensure_chest_players() -> void:
	if chest_charge != null:
		return
	chest_charge = _player(0.075)
	for index in range(CHEST_EVENT_CHANNELS):
		var player: AudioStreamPlayer = _player(0.36)
		player.finished.connect(_chest_event_finished.bind(player))
		_chest_players.append(player)


func _chest_event_finished(player: AudioStreamPlayer) -> void:
	if not player.playing:
		player.stream = null


func _play_chest_event(cue_name: String, gain: float = 0.36, pitch: float = 1.0) -> void:
	_ensure_chest_players()
	# A fixed three-channel ring bounds overlap even under rapid input. Reusing
	# a channel replaces its old sound; it never creates a queued callback.
	var player: AudioStreamPlayer = _chest_players[_chest_next_player]
	_chest_next_player = (_chest_next_player + 1) % CHEST_EVENT_CHANNELS
	player.stop()
	player.stream = _chest_stream(_chest_theme, cue_name)
	player.pitch_scale = pitch
	player.volume_db = linear_to_db(gain)
	player.play()


func chest_cue(theme_id: String, cue_name: String, step: int = 0) -> void:
	if muted or not active or not available or _chest_motion_finished:
		return
	var theme: String = ChestSoundBank.theme_id(theme_id)
	if cue_name.begins_with("charge_step"):
		if cue_name != "charge_step":
			step = cue_name.trim_prefix("charge_step").to_int()
		cue_name = "step"
	if cue_name == "press":
		if _chest_phase == "holding" and theme == _chest_theme:
			return
		stop_chest_performance()
		_chest_theme = theme
		_chest_phase = "holding"
	elif cue_name == "opening":
		if theme != _chest_theme or _chest_phase in ["opening", "finished", "cancelled"]:
			return
		# Direct openings (including reduced motion) are an explicit start too.
		_chest_phase = "opening"
		_chest_rewarded = false
		_start_chest_tension()
	elif theme != _chest_theme:
		return
	var event_key: String = cue_name + str(step)
	if _chest_seen.has(event_key):
		return
	match cue_name:
		"press":
			_play_chest_event("press", 0.33)
		"step":
			if _chest_phase not in ["holding", "opening"] or step < 1 or step > 3:
				return
			# Progress stars stay silent; the shared hold and opening beats own
			# the full rhythm, without extra clicks between their strikes.
			pass
		"hold_pulse":
			if _chest_phase != "holding" or not _chest_charge_active or step <= _chest_last_hold_pulse or step > ChestFeel.HOLD_PULSE_TIMES.size():
				return
			_chest_last_hold_pulse = step
			var energy: float = ChestFeel.tension(float(ChestFeel.HOLD_PULSE_TIMES[step - 1]) - ChestFeel.HOLD_SECONDS)
			_play_chest_pulse(energy)
		"cancel":
			if _chest_phase not in ["holding", "opening"]:
				return
			stop_chest_performance()
			_chest_phase = "cancelled"
			_play_chest_event("cancel", 0.22)
		"opening":
			# Keep the sustained material bed alive through the hold transition.
			# An additional attack here would sound like another buildup starting.
			pass
		"tension_pulse":
			if _chest_phase != "opening" or _chest_anticipating or _chest_tension_progress < 0.0 or step <= _chest_last_tension_pulse or step > ChestFeel.PULSE_TIMES.size():
				return
			_chest_last_tension_pulse = step
			# Read the strike's own timestamp, not the previous UI frame's energy.
			var energy: float = ChestFeel.tension(float(ChestFeel.PULSE_TIMES[step - 1]))
			_play_chest_pulse(energy)
		"anticipation":
			if _chest_phase != "opening" or _chest_tension_progress < 0.0 or _chest_seen.has("unlock0"):
				return
			# Progress may already have quieted the bed on this frame. The
			# one-shot remains independently deduplicated by its delivered cue.
			_hold_chest_anticipation()
			_play_chest_event("opening", 0.32)
		"unlock", "release", "settle":
			if _chest_phase != "opening":
				return
			if cue_name == "unlock":
				if _chest_tension_progress < 0.0:
					return
				_hold_chest_anticipation()
			else:
				_chest_anticipating = true
			if cue_name == "release" or cue_name == "settle":
				# Unlock stays inside the breath. Release takes over the sound field,
				# even when a long frame skipped the transition or unlock cue.
				stop_chest_charge()
				if cue_name == "release":
					# Give the release impact and expanding bloom a clear onset.
					# The held breath and latch should not mask that contact.
					for player: AudioStreamPlayer in _chest_players:
						player.stop()
						player.stream = null
				# Keep the physical release and landing in front of the music.
				# Completion restores the normal mix after the material tail.
				_chest_music_duck = 0.45 if cue_name == "settle" else 0.20
				_update_music_gain()
			_play_chest_event(cue_name, 0.86 if cue_name == "release" else (0.055 if cue_name == "unlock" else 0.42))
		_:
			return
	_chest_seen[event_key] = true


func _play_chest_pulse(energy: float) -> void:
	# Three short recorded attacks follow the shared physical beat sequence.
	# Preserve their pitch and leave headroom for the longer opening flourish.
	_play_chest_event(ChestSoundBank.pulse_cue(energy), lerpf(0.30, 0.56, energy), 1.0)


func chest_reward(theme_id: String, explicit_retry: bool = false) -> void:
	# The caller invokes this only after the reward save succeeds. The material
	# opening cues never contain this success accent, so a failed save stays quiet.
	if muted or not active or not available or _chest_rewarded:
		return
	var resumed_receipt: bool = explicit_retry and _chest_phase in ["idle", "cancelled"]
	if ChestSoundBank.theme_id(theme_id) != _chest_theme or (_chest_phase != "opening" and not resumed_receipt):
		return
	# A user-requested successful save retry may follow a background or mute
	# that cleared the performance. Acknowledge that save without replaying its
	# old press, charge, opening or release beats.
	_chest_rewarded = true
	_chest_phase = "finished"
	stop_chest_charge()
	_chest_music_duck = 1.0
	_update_music_gain()
	_play_chest_event("reward", 0.54)


func set_chest_charge(progress: float) -> void:
	if not is_finite(progress):
		return
	if muted or not active or not available:
		stop_chest_performance()
		return
	if _chest_phase in ["opening", "finished"]:
		return
	if not _chest_charge_active:
		# Only the hold's explicit beginning arms playback. A late progress event
		# after cancel, mute or completion cannot start another sound.
		if progress != 0.0:
			return
		_ensure_chest_players()
		_chest_charge_loop = _chest_stream(_chest_theme, "charge")
		if _chest_phase != "holding":
			_chest_seen.clear()
			_chest_rewarded = false
			_chest_phase = "holding"
		_chest_charge_active = true
		_chest_charge_progress = 0.0
		chest_charge.stream = _chest_charge_loop
		_apply_chest_tension_energy(0.0)
		chest_charge.play()
	# Both phases share one energy curve. Reaching the hold threshold changes
	# who owns progress, never the texture, playback position or intensity.
	_chest_charge_progress = maxf(_chest_charge_progress, clampf(progress, 0.0, 1.0))
	_apply_chest_tension_energy(ChestFeel.tension((_chest_charge_progress - 1.0) * ChestFeel.HOLD_SECONDS))


func _start_chest_tension() -> void:
	_ensure_chest_players()
	var continuing: bool = _chest_charge_active and chest_charge.playing and chest_charge.stream == _chest_charge_loop
	_chest_charge_active = false
	_chest_charge_progress = -1.0
	_chest_tension_progress = 0.0
	_chest_last_tension_pulse = 0
	_chest_anticipating = false
	if not continuing:
		_chest_charge_loop = _chest_stream(_chest_theme, "charge")
		chest_charge.stream = _chest_charge_loop
	set_chest_tension(ChestFeel.tension(0.0))
	if not continuing:
		chest_charge.play()


func set_chest_tension(progress: float) -> void:
	if not is_finite(progress):
		return
	if muted or not active or not available:
		stop_chest_performance()
		return
	# Only an explicit opening arms this bed. Frame updates cannot revive it
	# after anticipation, interruption or completion.
	if _chest_phase != "opening" or _chest_anticipating or _chest_tension_progress < 0.0:
		return
	_chest_tension_progress = maxf(_chest_tension_progress, clampf(progress, 0.0, 1.0))
	if _chest_tension_progress >= 1.0:
		# The steady held state must survive a frame that skips the short
		# breath cue. This changes the mix without replaying that one-shot.
		_hold_chest_anticipation()
	else:
		_apply_chest_tension_energy(_chest_tension_progress)


func _hold_chest_anticipation() -> void:
	if _chest_anticipating:
		return
	_chest_anticipating = true
	for player: AudioStreamPlayer in _chest_players:
		player.stop()
		player.stream = null
	if chest_charge != null and chest_charge.playing:
		chest_charge.pitch_scale = 1.42
		chest_charge.volume_db = linear_to_db(0.025)
	_chest_music_duck = 0.06
	_update_music_gain()


func _apply_chest_tension_energy(energy: float) -> void:
	# Pressure supports the accelerating attacks without masking their rhythm.
	# The shared early-rising curve makes the confirmation hold feel active too.
	chest_charge.pitch_scale = lerpf(0.92, 1.42, energy)
	chest_charge.volume_db = linear_to_db(lerpf(0.035, 0.22, energy))
	_chest_music_duck = lerpf(0.68, 0.20, energy)
	_update_music_gain()


func stop_chest_charge() -> void:
	_chest_charge_active = false
	_chest_charge_progress = -1.0
	_chest_tension_progress = -1.0
	if chest_charge != null:
		chest_charge.stop()
		chest_charge.stream = null


func finish_chest_motion() -> void:
	if _chest_phase != "opening" or _chest_motion_finished:
		return
	# The shorter physical timeline can finish before the recorded release tail
	# or persistence. Keep only that already-playing tail; a skipped release must
	# stay silent while its receipt waits for a successful save acknowledgement.
	_chest_motion_finished = true
	_chest_anticipating = true
	stop_chest_charge()
	var release_stream: AudioStream = _chest_stream(_chest_theme, "release") if _chest_seen.has("release0") else null
	for player: AudioStreamPlayer in _chest_players:
		if release_stream != null and player.playing and player.stream == release_stream:
			continue
		player.stop()
		player.stream = null
	_chest_music_duck = 1.0
	_update_music_gain()


func stop_chest_performance() -> void:
	stop_chest_charge()
	for player: AudioStreamPlayer in _chest_players:
		player.stop()
		player.stream = null
	_chest_phase = "idle"
	_chest_seen.clear()
	_chest_rewarded = false
	_chest_next_player = 0
	_chest_last_hold_pulse = 0
	_chest_last_tension_pulse = 0
	_chest_anticipating = false
	_chest_motion_finished = false
	_chest_music_duck = 1.0
	_update_music_gain()


func say(path: String) -> void:
	if muted or not active:
		return
	_play(voice, path)


func _play(player: AudioStreamPlayer, path: String, loop: bool = false) -> void:
	_stop(player)
	var request_id: int = _playback_requests[player]
	var stream: AudioStream = await _stream(path, loop)
	# State callbacks may cancel or replace this request during preparation.
	if request_id != _playback_requests[player] or (not active and player != ui_click) or muted or not available:
		return
	if stream == null:
		if player == music:
			current_theme = ""
			_music_error = true
		status_changed.emit("Sound could not load. You can keep playing. Tap a card to try again.")
		return
	player.stream = stream
	if player == music:
		_music_error = false
		status_changed.emit("")
		_update_music_gain()
	player.play()
	if player == voice:
		_update_music_gain()


func _stream(path: String, loop: bool = false) -> AudioStream:
	if ProfessionalMedia.is_professional(path):
		# The selected module was verified before play. Its lease owns this stream;
		# retaining it in the permanent Growth cache would defeat media eviction.
		return ProfessionalMedia.resource(path) as AudioStream
	# Every recording is already in the startup pack. Loading a stream only
	# reads local resources; gameplay never waits for an audio HTTP request.
	if cache.has(path):
		return cache[path]
	var resource: Resource
	if ResourceLoader.exists(path):
		resource = load(path)
	if resource is AudioStream:
		if not loop:
			cache[path] = resource
		elif resource is AudioStreamWAV:
			var looping: AudioStreamWAV = resource.duplicate()
			looping.loop_mode = AudioStreamWAV.LOOP_FORWARD
			looping.loop_begin = 0
			looping.loop_end = int(round(looping.get_length() * looping.mix_rate))
			cache[path] = looping
	return cache.get(path)


func _stop(player: AudioStreamPlayer) -> void:
	_playback_requests[player] = _playback_requests.get(player, 0) + 1
	player.stop()
	if player.stream != null and player.stream.has_meta("professional_media"):
		player.stream = null
	if player == voice:
		_voice_finished()


func _voice_finished() -> void:
	_update_music_gain()


func _target_music_linear() -> float:
	var speaking: bool = voice != null and voice.playing
	var celebration_scale: float = db_to_linear(ROUND_CELEBRATION_MUSIC_DB) if not _round_celebration_id.is_empty() else 1.0
	var muffle_scale: float = db_to_linear(MUSIC_MUFFLED_DB * clampf(_music_muffle_blend, 0.0, 1.0)) if _music_bus_index < 0 else 1.0
	return (0.04 if speaking else 0.12) * _chest_music_duck * celebration_scale * muffle_scale


func _update_music_gain() -> void:
	if music != null:
		var speaking: bool = voice != null and voice.playing
		var celebration_db: float = ROUND_CELEBRATION_MUSIC_DB if not _round_celebration_id.is_empty() else 0.0
		var muffle_db: float = MUSIC_MUFFLED_DB * clampf(_music_muffle_blend, 0.0, 1.0) if _music_bus_index < 0 else 0.0
		var base_db: float = linear_to_db((0.04 if speaking else 0.12) * _chest_music_duck) + celebration_db + muffle_db
		if _music_fade != null and _music_fade.playing and _music_crossfade_elapsed < MUSIC_CROSSFADE_SECONDS:
			var p: float = clampf(_music_crossfade_elapsed / MUSIC_CROSSFADE_SECONDS, 0.0, 1.0)
			music.volume_db = linear_to_db(maxf(0.0001, db_to_linear(base_db) * maxf(0.05, p)))
		else:
			music.volume_db = base_db
	_update_round_celebration_gain()
	_update_coin_gain()
	_update_fragment_gain()


func set_muted(value: bool) -> void:
	muted = value
	if muted:
		stop_ui_click()
		halt()
	status_changed.emit("")


func stop_music() -> void:
	current_theme = ""
	_stop_music_fade()
	_stop(music)


func stop_voice() -> void:
	if voice != null:
		_stop(voice)


func halt(keep_pair_feedback: bool = false) -> void:
	# Screen changes silence gameplay, while their short UI acknowledgement finishes.
	# Muting, backgrounding and shutdown explicitly stop the UI channel too.
	active = false
	stop_pair_chest_discovery()
	if not keep_pair_feedback:
		stop_pair_feedback()
	stop_pop_sounds()
	stop_jelly_sounds()
	stop_upgrade_milestone()
	stop_upgrade_charge()
	stop_coin_sounds()
	stop_round_celebration()
	stop_round_end()
	stop_chest_performance()
	stop_voice()
	if music != null:
		stop_music()
		_stop(effect)
		music.volume_db = linear_to_db(0.12)


func _exit_tree() -> void:
	stop_ui_click()
	set_music_muffled(false, true)
	halt()
	if music != null:
		music.bus = &"Master"
	if _music_fade != null:
		_music_fade.bus = &"Master"
	_teardown_music_bus()
