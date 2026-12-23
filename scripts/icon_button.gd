extends Button

const Style = preload("res://scripts/ui_style.gd")
enum Symbol { MORE, BACK, NEXT, HOME }
const ART := {
	Symbol.MORE: preload("res://assets/images/ui/controls/menu.svg"),
	Symbol.BACK: preload("res://assets/images/ui/controls/chevron-left.svg"),
	Symbol.NEXT: preload("res://assets/images/ui/controls/chevron-right.svg"),
	Symbol.HOME: preload("res://assets/images/ui/controls/home.svg")
}

var symbol: Symbol = Symbol.MORE:
	set(value):
		symbol = value
		queue_redraw()
var engaged: bool = false:
	set(value):
		engaged = value
		queue_redraw()
var count: int = -1:
	set(value):
		count = value
		queue_redraw()
var count_anchor := Vector2(0.78, 0.78)


func _icon_color() -> Color:
	return get_theme_color("font_disabled_color" if disabled else "font_pressed_color" if button_pressed else "font_color")


func _icon_texture() -> Texture2D:
	return ART.get(symbol, ART[Symbol.MORE])


func _draw() -> void:
	var center := size * 0.5
	var side: float = minf(size.x, size.y) * 0.64
	var ink: Color = _icon_color()
	draw_texture_rect(_icon_texture(), Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, ink)
	if count >= 0:
		var badge := size * count_anchor
		draw_circle(badge, minf(size.x, size.y) * 0.17, Color.WHITE)
		var font: Font = get_theme_font("font")
		var font_size: int = maxi(1, roundi(size.y * 0.27))
		var width: float = font.get_string_size(str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(font, badge + Vector2(-width * 0.5, font_size * 0.35), str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
