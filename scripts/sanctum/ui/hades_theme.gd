extends RefCounted
## Hades II Dark-Mythic UI Theme System (Obsidian, Burnished Bronze, Witch-Moon Jade, Molten Gold, Blood Crimson).
## Disciplined surface elevation & border restraint: reserve bold bronze/gold borders for primary CTAs & active states.

const BG_OBSIDIAN := Color("#0b0a14")
const BG_PANEL := Color("#141122")
const BG_CARD := Color("#1b1730")
const BG_CARD_HI := Color("#262042")
const BORDER_BRONZE := Color("#b88d4b")
const BORDER_DIM := Color("#362e52")
const INK_IVORY := Color("#f5eedc")
const INK_MUTED := Color("#a89ec0")
const CRIMSON := Color("#e63946")
const JADE := Color("#2dd4bf")
const GOLD := Color("#f5b83d")
const VIOLET := Color("#a855f7")
const AZURE := Color("#38bdf8")

const BODY_FONT := preload("res://assets/sanctum/fonts/SanctumSC-Body.ttf")
const HEADING_FONT := preload("res://assets/sanctum/fonts/SanctumSC-Heading.ttf")
const DISPLAY_FONT := preload("res://assets/sanctum/fonts/SanctumSC-Display.ttf")


static func panel_box(fill: Color = BG_PANEL, border: Color = BORDER_DIM, radius: int = 10, border_w: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(border_w)
	if border_w >= 2:
		s.border_width_bottom = border_w + 1
	s.set_corner_radius_all(radius)
	if border_w >= 2 or radius >= 12:
		s.shadow_color = Color("#040308", 0.42)
		s.shadow_size = 8
		s.shadow_offset = Vector2(0, 3)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


static func quiet_bar(fill: Color = Color("#120f1f", 0.94), border_bottom: Color = BORDER_DIM) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border_bottom
	s.border_width_bottom = 1
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


static func pill_box(fill: Color, border: Color = Color.TRANSPARENT, radius: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(1 if border.a > 0.01 else 0)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	return s


static func style_button(btn: Button, accent: Color = GOLD, primary: bool = false, compact: bool = false) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", HEADING_FONT)
	btn.add_theme_font_size_override("font_size", 13 if compact else 15)
	var fill := accent.darkened(0.28) if primary else BG_CARD
	var fill_hover := accent.darkened(0.12) if primary else BG_CARD_HI
	var fill_press := accent.darkened(0.42) if primary else BG_PANEL
	var edge := accent.lightened(0.22) if primary else accent.lerp(BORDER_DIM, 0.62)
	var fg := Color("#fffdf5") if primary else INK_IVORY
	var rad := 8 if compact else 10
	var bw := 2 if primary else 1
	var normal := panel_box(fill, edge, rad, bw)
	var hover := panel_box(fill_hover, accent.lightened(0.35), rad, bw)
	var pressed := panel_box(fill_press, accent, rad, bw)
	if compact:
		for sb: StyleBoxFlat in [normal, hover, pressed]:
			sb.content_margin_left = 8
			sb.content_margin_right = 8
			sb.content_margin_top = 4
			sb.content_margin_bottom = 4
	var disabled := panel_box(Color("#171426"), Color("#2c2642"), rad, 1)
	var focus := panel_box(Color.TRANSPARENT, GOLD, rad + 1, 2)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", focus)
	for st in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		btn.add_theme_color_override(st, fg)
	btn.add_theme_color_override("font_disabled_color", Color("#6a6285"))


static func make_label(text: String, px: int = 15, color: Color = INK_IVORY, display: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", DISPLAY_FONT if display else (HEADING_FONT if px >= 16 else BODY_FONT))
	lbl.add_theme_font_size_override("font_size", px)
	lbl.add_theme_color_override("font_color", color)
	return lbl
