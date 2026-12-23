extends RefCounted
## Hades II Dark-Mythic UI Theme System (Obsidian, Burnished Bronze, Witch-Moon Jade, Molten Gold, Blood Crimson).

const BG_OBSIDIAN := Color("#0b0a14")
const BG_PANEL := Color("#161326")
const BG_CARD := Color("#1e1a33")
const BG_CARD_HI := Color("#2a2447")
const BORDER_BRONZE := Color("#b88d4b")
const BORDER_DIM := Color("#463c68")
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


static func panel_box(fill: Color = BG_PANEL, border: Color = BORDER_BRONZE, radius: int = 12, border_w: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(border_w)
	s.border_width_bottom = border_w + 2
	s.set_corner_radius_all(radius)
	s.shadow_color = Color("#040308", 0.55)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 4)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


static func style_button(btn: Button, accent: Color = GOLD, primary: bool = false) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", HEADING_FONT)
	btn.add_theme_font_size_override("font_size", 15)
	var fill := accent.darkened(0.28) if primary else BG_CARD
	var fill_hover := accent.darkened(0.12) if primary else BG_CARD_HI
	var fill_press := accent.darkened(0.42) if primary else BG_PANEL
	var edge := accent.lightened(0.25) if primary else accent.lerp(BORDER_BRONZE, 0.5)
	var fg := Color("#fffdf5") if primary else INK_IVORY
	var normal := panel_box(fill, edge, 10, 2)
	var hover := panel_box(fill_hover, accent.lightened(0.4), 10, 2)
	var pressed := panel_box(fill_press, accent, 10, 2)
	pressed.border_width_bottom = 2
	var disabled := panel_box(Color("#1a1728"), Color("#342e4d"), 10, 1)
	var focus := panel_box(Color.TRANSPARENT, GOLD, 12, 2)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", focus)
	for st in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		btn.add_theme_color_override(st, fg)
	btn.add_theme_color_override("font_disabled_color", Color("#6a6285"))


static func make_label(text: String, px: int = 16, color: Color = INK_IVORY, display: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", DISPLAY_FONT if display else (HEADING_FONT if px >= 17 else BODY_FONT))
	lbl.add_theme_font_size_override("font_size", px)
	lbl.add_theme_color_override("font_color", color)
	return lbl
