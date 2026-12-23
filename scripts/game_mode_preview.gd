extends Control
## Decorative demonstrations. Input and gameplay state belong to the parent card.

const Style = preload("res://scripts/ui_style.gd")
const CAT = preload("res://assets/images/ui/modes/cat.webp")
const LILAC = preload("res://assets/images/jelly-match/gel-lilac.png")
const COIN = preload("res://assets/coins/gold-coin.png")
const CHEST = preload("res://assets/chests/shared/ui/chest.png")
const CHEST_OPEN = preload("res://assets/chests/shared/ui/chest-open.png")
const GLOW = preload("res://assets/chests/shared/effects/portal_glow.png")
const SPARKLE = preload("res://assets/chests/shared/effects/sparkle.png")
const DESIGN_SIZE := Vector2(220, 112)
const DURATION := 5.8
const PHASE_OFFSETS := {"word_jelly": 0.0}
const PURPLE := Color("#80719c")

var mode := "word_jelly"
var reduced_motion := true
var highlighted := false
var _elapsed := 0.0
var _paused := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	clip_contents = true
	resized.connect(queue_redraw)
	visibility_changed.connect(_visibility_changed)
	set_process(false)


func configure(id: String) -> void:
	mode = id
	name = "Preview_" + mode
	_elapsed = float(PHASE_OFFSETS.get(mode, 0.0))
	_sync_activity()
	queue_redraw()


func _ready() -> void:
	_sync_activity()


func set_reduced_motion(value: bool) -> void:
	if reduced_motion == value:
		return
	reduced_motion = value
	_sync_activity()
	queue_redraw()


func set_highlighted(value: bool) -> void:
	if highlighted == value:
		return
	highlighted = value
	queue_redraw()


func _visibility_changed() -> void:
	if is_visible_in_tree():
		_paused = false
	_sync_activity()


func _sync_activity() -> void:
	set_process(is_visible_in_tree() and not _paused and not reduced_motion)
	_update_opacity()


func finish_demo() -> void:
	_paused = true
	set_process(false)
	queue_redraw()


func resume_demo() -> void:
	_paused = false
	_sync_activity()
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed = fposmod(_elapsed + delta, DURATION)
	_update_opacity()
	queue_redraw()


func _update_opacity() -> void:
	self_modulate.a = 1.0 if reduced_motion else smoothstep(0.0, 0.22, _elapsed) * (1.0 - smoothstep(5.35, DURATION, _elapsed))


func _draw() -> void:
	var factor: float = minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	if factor <= 0.0:
		return
	draw_set_transform((size - DESIGN_SIZE * factor) * 0.5, 0, Vector2.ONE * factor)
	var moving: bool = not reduced_motion
	if mode == "word_jelly":
		_draw_jelly_words(moving)


func _text(value: String, center: Vector2, font_size: int, color := Style.INK) -> void:
	var font: Font = Style.HEADING_FONT
	var width: float = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, center + Vector2(-width * 0.5, (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5),
		value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _art(texture: Texture2D, rect: Rect2, alpha: float = 1.0) -> void:
	draw_texture_rect(texture, rect, false, Color(1, 1, 1, alpha))


func _hop(start: float, duration: float, height: float) -> float:
	return sin(clampf((_elapsed - start) / duration, 0.0, 1.0) * PI) * height


func _recoil(start: float) -> float:
	var time: float = maxf(0.0, _elapsed - start)
	return sin(time * 18.0) * exp(-time * 5.5)


func _tap(center: Vector2, start: float, color: Color) -> void:
	var time: float = (_elapsed - start) / 0.55
	if time < 0.0 or time > 1.0:
		return
	draw_arc(center, 5.0 + time * 12.0, 0, TAU, 24, Color(color, (1.0 - time) * 0.7), 2.5, true)


func _gel(rect: Rect2, skin: Texture2D, word: String = "", picture: Texture2D = null, opacity: float = 1.0, content_opacity: float = 1.0) -> void:
	_art(skin, rect, opacity)
	if picture != null:
		var side: float = minf(rect.size.x * 0.54, rect.size.y * (0.40 if not word.is_empty() else 0.60))
		var center: Vector2 = rect.get_center() - Vector2(0, rect.size.y * (0.12 if not word.is_empty() else 0.0))
		_art(picture, Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side), opacity * content_opacity)
	if not word.is_empty():
		_text(word, rect.get_center() + Vector2(0, rect.size.y * (0.20 if picture != null else 0.02)), 23 if picture != null else 29, Color(Style.INK, opacity * content_opacity))


func _draw_jelly_words(moving: bool) -> void:
	var arrival: float = smoothstep(0.2, 0.5, _elapsed) if moving else 1.0
	var approach: float = smoothstep(0.8, 1.4, _elapsed) if moving else 1.0
	var fusion: float = smoothstep(1.4, 1.7, _elapsed) if moving else 1.0
	var collect: float = smoothstep(2.55, 2.9, _elapsed) if moving else 0.0
	var opening: float = smoothstep(3.25, 3.85, _elapsed) if moving else 1.0
	var center := Vector2(56, 66 - 12 * (1.0 - arrival))
	if fusion < 1.0:
		var separation: float = lerpf(29.0, 8.0, approach) * (1.0 - fusion)
		var opacity: float = arrival * (1.0 - fusion)
		_gel(Rect2(center - Vector2(separation + 28, 28), Vector2(56, 56)), LILAC, "cat", null, opacity)
		_gel(Rect2(center + Vector2(separation - 28, -28), Vector2(56, 56)), LILAC, "", CAT, opacity)
	if fusion > 0.0:
		var recoil: float = _recoil(1.7) if moving else 0.0
		var press: float = _hop(2.35, 0.35, 0.12) if moving else 0.0
		var dimensions := Vector2(56, 56) * Vector2(1.0 + recoil * 0.12 + press, 1.0 - recoil * 0.10 - press)
		_art(GLOW, Rect2(center - Vector2(43, 43), Vector2(86, 86)), fusion * (1.0 - collect) * 0.55)
		_gel(Rect2(center - dimensions * 0.5 - Vector2(0, collect * 10), dimensions), LILAC, "", null, fusion * (1.0 - collect))
		var content_alpha: float = fusion
		var picture_side: float = lerpf(25, 44, collect)
		var picture_center: Vector2 = center - Vector2(0, 8 + collect * 8)
		_art(CAT, Rect2(picture_center - Vector2.ONE * picture_side * 0.5, Vector2.ONE * picture_side), content_alpha)
		_text("cat", center + Vector2(0, 15), roundi(lerpf(18, 25, collect)), Color(Style.INK, content_alpha))
	if moving:
		_tap(Vector2(80, 85), 2.35, PURPLE)
	var anticipation: float = _hop(3.0, 0.25, 1.5) if moving else 0.0
	var chest_center := Vector2(164, 103 - anticipation)
	var chest_scale: float = lerpf(0.90, 1.0, opening)
	var mouth := Vector2(164, 60)
	if opening > 0.0:
		var glow_size := Vector2(114, 102)
		draw_texture_rect(GLOW, Rect2(Vector2(162, 56) - glow_size * 0.5, glow_size), false, Color(1.0, 0.78, 0.34, opening * 0.55))
	_draw_preview_chest(chest_center, chest_scale, opening)
	if moving and _elapsed < 3.15:
		var flight: float = smoothstep(2.6, 3.12, _elapsed)
		var origin := Vector2(84, 42)
		var point: Vector2 = origin.lerp(mouth, flight) - Vector2(0, sin(flight * PI) * 29)
		var alpha: float = (1.0 - smoothstep(0.88, 1.0, flight)) * smoothstep(1.4, 1.6, _elapsed)
		var fragment_size: Vector2 = CHEST.get_size() * (21.0 / maxf(1.0, CHEST.get_width())) * (1.0 + sin(flight * PI) * 0.20)
		_art(CHEST, Rect2(point - fragment_size * 0.5, fragment_size), alpha)
		if flight > 0.0:
			_art(SPARKLE, Rect2(point - Vector2(16, 5), Vector2(11, 11)), alpha * 0.8)
	if opening > 0.55:
		for index in range(3):
			var flight: float = smoothstep(3.65 + index * 0.12, 4.35 + index * 0.12, _elapsed) if moving else 1.0
			var destination := Vector2(130 + index * 34, 26 - (14 if index == 1 else 0))
			var point: Vector2 = mouth.lerp(destination, flight) - Vector2(0, sin(flight * PI) * 17)
			var coin_size: float = (20 if index != 1 else 24) * smoothstep(0.0, 0.25, flight)
			_art(COIN, Rect2(point - Vector2.ONE * coin_size * 0.5, Vector2.ONE * coin_size))
		for index in range(3):
			var pulse: float = 0.75 + 0.25 * sin(_elapsed * 5 + index * 2) if moving else 1.0
			var point: Vector2 = [Vector2(111, 48), Vector2(210, 56), Vector2(185, 9)][index]
			var side: float = (12 if index == 1 else 9) * pulse
			draw_texture_rect(SPARKLE, Rect2(point - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, Color(1.0, 0.78, 0.25, opening * pulse))


func _draw_preview_chest(base: Vector2, factor: float, opening: float) -> void:
	var canvas: Vector2 = CHEST_OPEN.get_size()
	var scale_value: float = minf(102.0 / maxf(1.0, canvas.x), 88.0 / maxf(1.0, canvas.y)) * factor
	var dimensions: Vector2 = canvas * scale_value
	var rect := Rect2(base - Vector2(dimensions.x * 0.5, dimensions.y), dimensions)
	if opening < 1.0:
		_art(CHEST, rect, 1.0 - opening)
	if opening > 0.0:
		_art(CHEST_OPEN, rect, opening)
