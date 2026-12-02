extends Control
## The durable wallet and this arrival-driven display deliberately differ in flight.

const Style = preload("res://scripts/ui_style.gd")
const COIN = preload("res://assets/coins/gold-coin.png")
var displayed: float = 0.0
var target: int = 0
var reduced_motion: bool = false
var available: bool = true
var _from: float = 0.0
var _elapsed: float = 0.4
var _pulse: float = 0.0
var _duration: float = 0.4
var _spending: bool = false


func _init() -> void:
	name = "CoinBalance"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func sync(value: int) -> void:
	target = value
	displayed = float(value)
	_elapsed = 0.4
	_pulse = 0.0
	_duration = 0.4
	_spending = false
	_update_description()
	queue_redraw()


func arrive(value: int) -> void:
	_duration = 0.4
	_spending = false
	_from = displayed
	target = value
	_elapsed = 0.0
	_pulse = 1.0 if not reduced_motion else 0.0
	if reduced_motion:
		displayed = float(target)
	_update_description()
	queue_redraw()


func debit(before: int, after: int) -> void:
	sync(after)
	if before <= after:
		return
	_from = float(before)
	displayed = float(after if reduced_motion else before)
	_elapsed = 0.0
	_duration = 0.55
	_spending = true
	_pulse = 1.0
	queue_redraw()


func advance(delta: float) -> void:
	var was_pulsing: bool = _pulse > 0.0
	_elapsed = minf(_duration, _elapsed + delta)
	_pulse = maxf(0.0, _pulse - delta * 3.8)
	if displayed != float(target):
		var p: float = _elapsed / _duration
		displayed = lerpf(_from, float(target), 1.0 - pow(1.0 - p, 3.0))
		if _elapsed >= _duration or reduced_motion:
			displayed = float(target)
		queue_redraw()
	elif was_pulsing:
		queue_redraw()


func _update_description() -> void:
	set("accessibility_name", "%d coins" % target if available else "Coin balance unavailable. Retry saving.")


func icon_center() -> Vector2:
	return global_position + Vector2(size.y * 0.52, size.y * 0.5)


func _draw() -> void:
	var s: float = Style.ui_scale(self)
	var u: float = 1.0 / maxf(0.1, s)
	var fill: Color = Color("#fff4cf").lerp(Color("#ffe0b0"), _pulse if _spending else 0.0)
	var border_col: Color = Color("#c48b35").lerp(Color("#d97834"), _pulse if _spending else 0.0)
	var bw: int = maxi(1, roundi(1.8 * u))
	var background := Style.box(fill, border_col, ceili(size.y * 0.5), bw)
	background.border_width_bottom = maxi(bw + 1, ceili(3.4 * u))
	background.shadow_color = Color("#5f3e12", 0.14)
	background.shadow_size = ceili(4.0 * u)
	background.shadow_offset = Vector2(0.0, 2.0 * u)
	var pill_rect := Rect2(Vector2(0.0, 0.0), Vector2(size.x, maxf(1.0, size.y - 2.0 * u)))
	draw_style_box(background, pill_rect)
	# Crisp Nintendo-style top enamel gloss band inside the gold capsule.
	var gloss_h: float = maxf(2.0 * u, pill_rect.size.y * 0.24)
	var gloss_rect := Rect2(Vector2(size.y * 0.36, 2.2 * u), Vector2(maxf(1.0, pill_rect.size.x - size.y * 0.72), gloss_h))
	var gloss := Style.box(Color(1.0, 1.0, 1.0, 0.52), Color.TRANSPARENT, ceili(gloss_h * 0.5), 0)
	draw_style_box(gloss, gloss_rect)
	var coin_size: float = pill_rect.size.y * (0.90 + (-0.10 if _spending else 0.12) * _pulse * (0.0 if reduced_motion else 1.0))
	var coin_center := Vector2(pill_rect.size.y * 0.54, pill_rect.size.y * 0.49)
	draw_circle(coin_center + Vector2(0.0, 1.5 * u), coin_size * 0.42, Color("#8f5d15", 0.18))
	draw_texture_rect(COIN, Rect2(coin_center - Vector2.ONE * coin_size * 0.5, Vector2.ONE * coin_size), false)
	var font: Font = Style.HEADING_FONT
	var text: String = str(maxi(0, floori(displayed) if _spending else target)) if available else "—"
	var digits: int = text.length()
	var pixels: int = ceili(15 / s)
	var width: float = maxf(1.0, size.x - size.y - 8 / s)
	while pixels > ceili(9 / s) and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > width:
		pixels -= 1
	var cell: float = minf(width / digits, font.get_string_size("0", HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x + 1 / s)
	var x: float = size.y + (width - cell * digits) * 0.5
	var baseline: float = (pill_rect.size.y - font.get_height(pixels)) * 0.5 + font.get_ascent(pixels) - 0.5 * u
	var ink_col := Color("#5f3a11")
	if not available:
		draw_string(font, Vector2(x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, width, pixels, ink_col)
		return
	for index in range(digits):
		var place: float = pow(10.0, digits - index - 1)
		var value: float = displayed / place
		var digit: int = floori(value) % 10
		var offset: float = clampf((fmod(value, 1.0) - (1.0 - 1.0 / place)) * place, 0.0, 1.0)
		if displayed == float(target) or reduced_motion:
			offset = 0.0
		var at := Vector2(x + index * cell, baseline - offset * size.y)
		draw_string(font, at + Vector2(0.0, 1.0 * u), str(digit), HORIZONTAL_ALIGNMENT_LEFT, cell, pixels, Color(1.0, 0.99, 0.92, 0.72))
		draw_string(font, at, str(digit), HORIZONTAL_ALIGNMENT_LEFT, cell, pixels, ink_col)
		if offset > 0.0:
			draw_string(font, at + Vector2(0, size.y), str((digit + 1) % 10), HORIZONTAL_ALIGNMENT_LEFT, cell, pixels, ink_col)
