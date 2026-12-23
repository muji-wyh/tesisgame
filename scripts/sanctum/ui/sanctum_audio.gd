extends Node
## Sanctum Audio Engine — Strictly routes ALL players on Master Bus 0!
## (Preserves Godot 4.7.2 single-threaded WebAudio invariant: NEVER calls AudioServer.add_bus()).

const SFX_SNAP := preload("res://assets/audio/jelly-impact/merge-snap.wav")
const SFX_THUMP := preload("res://assets/audio/jelly-impact/merge-thump.wav")
const SFX_CONTACT := preload("res://assets/audio/jelly-impact/contact-snap.wav")
const SFX_WRONG := preload("res://assets/audio/jelly-impact/wrong-bounce.wav")
const SFX_COMBO_STEP := preload("res://assets/audio/jelly-combo/step.wav")
const SFX_COMBO_BRIGHT := preload("res://assets/audio/jelly-combo/bright.wav")
const SFX_COMBO_CROWN := preload("res://assets/audio/jelly-combo/crown.wav")
const SFX_COIN := preload("res://assets/audio/coins/collect.wav")
const SFX_CLICK := preload("res://assets/imported-audio/ui-click/select.wav")
const SFX_LEVEL_UP := preload("res://assets/audio/pair-chest/discovery.wav")
const SFX_DEFEAT := preload("res://assets/audio/memory-chest/lost.wav")
const BGM_SANCTUM := preload("res://assets/audio/bgm/space.wav")

var muted: bool = false
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _bgm: AudioStreamPlayer


func _ready() -> void:
	for _i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_pool.append(p)
	_bgm = AudioStreamPlayer.new()
	_bgm.bus = "Master"
	_bgm.stream = BGM_SANCTUM
	_bgm.volume_db = -18.0
	add_child(_bgm)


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
		start_bgm()


func start_bgm() -> void:
	if muted or _bgm == null:
		return
	if _bgm.stream == null:
		_bgm.stream = BGM_SANCTUM
	if not _bgm.playing:
		_bgm.play()


func _play(stream: AudioStream, pitch: float = 1.0, db: float = -10.0) -> void:
	if muted or stream == null or _sfx_pool.is_empty():
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = stream
	p.pitch_scale = clampf(pitch, 0.55, 2.2)
	p.volume_db = db
	p.play()


func play_click() -> void:
	_play(SFX_CLICK, 1.05, -11.0)


func play_select() -> void:
	_play(SFX_CONTACT, 1.15, -12.0)


func play_invalid() -> void:
	_play(SFX_WRONG, 0.92, -10.0)


func play_match(cascade: int, is_frenzy: bool) -> void:
	var pitch := 0.96 + minf(0.65, float(maxi(0, cascade - 1)) * 0.11) + (0.08 if is_frenzy else 0.0)
	_play(SFX_SNAP, pitch, -9.5)
	if cascade >= 2:
		_play(SFX_COMBO_BRIGHT if cascade >= 4 else SFX_COMBO_STEP, pitch, -10.5)
	if cascade >= 5 or is_frenzy:
		_play(SFX_THUMP, 0.95, -9.0)


func play_totem() -> void:
	_play(SFX_COMBO_CROWN, 1.0, -8.5)
	_play(SFX_THUMP, 0.82, -9.5)


func play_enemy_hit() -> void:
	_play(SFX_THUMP, 0.72, -9.0)


func play_level_up() -> void:
	_play(SFX_LEVEL_UP, 1.06, -9.0)


func play_evolution() -> void:
	_play(SFX_LEVEL_UP, 0.92, -8.5)
	_play(SFX_COMBO_CROWN, 1.12, -9.0)


func play_coin() -> void:
	_play(SFX_COIN, 1.08, -11.0)


func play_defeat() -> void:
	_play(SFX_DEFEAT, 0.95, -9.5)
