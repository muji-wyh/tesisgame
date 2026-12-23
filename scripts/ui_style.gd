extends RefCounted

const INK := Color("#263e38")
const MUTED := Color("#52635b")
const GOOD := Color("#2c5e4a")
const WRONG := Color("#a8493a")
const PAPER := Color("#fbf8f0")
const EDGE := Color("#dce2d7")
const SURFACE := Color("#fffdf7")
const SOFT := Color("#edf2e9")
const AMBER_INK := Color("#854e0b")
const SCHOLAR_INK := Color("#1e6b4e")
const HUNTER_INK := Color("#5c3d94")
const TEMPO_INK := Color("#17627d")
const DISABLED_INK := Color("#45544d")
const DISABLED_SURFACE := Color("#e4e9e0")
const LOCKED_SLATE := Color("#39506b")
const BODY_FONT = preload("res://assets/fonts/body.tres")
const HEADING_FONT = preload("res://assets/fonts/heading.tres")
const DISPLAY_FONT = preload("res://assets/fonts/display.tres")
const PAPER_GRAIN = preload("res://scripts/paper_grain.gdshader")
const TEX_PANEL_PARCHMENT = preload("res://assets/images/ui/chrome/panel-parchment.png")
const TEX_PANEL_CARD = preload("res://assets/images/ui/chrome/panel-card.png")
const TEX_BANNER_CHAPTER = preload("res://assets/images/ui/chrome/banner-chapter.png")
const TEX_BTN_PRIMARY = preload("res://assets/images/ui/chrome/btn-primary.png")
const TEX_BTN_PRIMARY_HOVER = preload("res://assets/images/ui/chrome/btn-primary-hover.png")
const TEX_BTN_PRIMARY_PRESSED = preload("res://assets/images/ui/chrome/btn-primary-pressed.png")
const TEX_BTN_GOLD = preload("res://assets/images/ui/chrome/btn-gold.png")
const TEX_BTN_GOLD_HOVER = preload("res://assets/images/ui/chrome/btn-gold-hover.png")
const TEX_BTN_SECONDARY = preload("res://assets/images/ui/chrome/btn-secondary.png")
const TEX_BTN_SECONDARY_HOVER = preload("res://assets/images/ui/chrome/btn-secondary-hover.png")
const TEX_BTN_SECONDARY_PRESSED = preload("res://assets/images/ui/chrome/btn-secondary-pressed.png")
const TEX_WELL_FRAME = preload("res://assets/images/ui/chrome/well-frame.png")
static var _pixel_ratio_frame: int = -1
static var _pixel_ratio_window := Vector2i.ZERO
static var _pixel_ratio: float = 1.0


static func hint_palette(palette: Dictionary) -> Dictionary:
	var accent: Color = palette.get("accent", GOOD)
	var spark: Color = palette.get("spark", accent.lightened(0.3))
	var light: Color = palette.get("light", accent.lightened(0.7))
	var current := Color.from_hsv(accent.h, clampf(accent.s, 0.6, 0.88), 0.98)
	return {
		"edge": accent.darkened(0.08), "current": current, "core": current.lightened(0.88),
		"spark": Color.from_hsv(spark.h, maxf(spark.s, 0.55), 1.0),
		"fill": Color.WHITE.lerp(light, 0.29), "border": accent.lightened(0.35)
	}


static func draw_match_badge(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	canvas.draw_circle(center, radius, GOOD)
	canvas.draw_arc(center, radius, 0.0, TAU, 28, GOOD.darkened(0.15), 2.0, true)
	canvas.draw_circle(center + Vector2(-radius * 0.32, -radius * 0.32), radius * 0.18, Color(1, 1, 1, 0.35))
	var check := PackedVector2Array([
		center + Vector2(-radius * 0.48, -radius * 0.02),
		center + Vector2(-radius * 0.16, radius * 0.31),
		center + Vector2(radius * 0.50, -radius * 0.36)
	])
	canvas.draw_polyline(check, Color.WHITE, maxf(2.2, radius * 0.2), true)


static func box(fill: Color, border: Color, radius: int = 16, width: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.corner_detail = 12
	style.anti_aliasing = true
	style.anti_aliasing_size = 1.0
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


static func card_box(fill: Color, border: Color, radius: int = 18, width: int = 1, elevation: float = 1.0, scale: float = 1.0) -> StyleBoxFlat:
	var style := box(fill, border, radius, width)
	var u: float = 1.0 / maxf(0.1, scale)
	var lip: int = maxi(width + 1, ceili(clampf(2.4 * elevation, 2.0, 5.0) * u))
	style.border_width_bottom = lip
	style.shadow_color = Color(INK, clampf(0.10 * elevation, 0.0, 0.26))
	style.shadow_size = ceili(clampf(7.0 * elevation, 2.0, 20.0) * u)
	style.shadow_offset = Vector2(0.0, clampf(3.0 * elevation, 1.0, 7.0) * u)
	style.anti_aliasing = true
	return style


static func tactile_pill(fill: Color, border: Color, radius: float, scale: float = 1.0, lip_px: float = 4.0, pressed: bool = false, shadow_tint: Color = INK) -> StyleBoxFlat:
	var u: float = 1.0 / maxf(0.1, scale)
	var r: int = maxi(2, ceili(radius * u))
	var bw: int = maxi(1, roundi(1.8 * u))
	var lip: int = bw if pressed else maxi(bw + 1, ceili(lip_px * u))
	var style := box(fill, border, r, bw)
	style.border_width_bottom = lip
	style.shadow_color = Color(shadow_tint, 0.10 if pressed else 0.19)
	style.shadow_size = ceili((2.0 if pressed else 5.5) * u)
	style.shadow_offset = Vector2(0.0, (1.0 if pressed else 3.0) * u)
	return style


static func recessed_tray(fill: Color, border: Color, radius: float, scale: float = 1.0) -> StyleBoxFlat:
	var u: float = 1.0 / maxf(0.1, scale)
	var bw: int = maxi(1, roundi(1.5 * u))
	var style := box(fill, border, maxi(2, ceili(radius * u)), bw)
	style.border_width_top = maxi(bw + 1, ceili(2.8 * u))
	style.border_width_bottom = bw
	return style


static func nine_slice(texture: Texture2D, margin: float = 24.0, content_h: float = 12.0, content_v: float = 8.0, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = margin
	style.texture_margin_right = margin
	style.texture_margin_top = margin
	style.texture_margin_bottom = margin
	style.content_margin_left = content_h
	style.content_margin_right = content_h
	style.content_margin_top = content_v
	style.content_margin_bottom = content_v
	style.modulate_color = tint
	return style


static func parchment_panel(scale: float = 1.0, pad_h: float = 16.0, pad_v: float = 14.0) -> StyleBoxFlat:
	# Tactile Nintendo storybook plaque: warm cream body, crisp honey-gold bezel, grounded lip,
	# and clean elevation — scales smoothly across every viewport DPR without heavy boxy walls.
	var u: float = 1.0 / maxf(0.1, scale)
	var style := card_box(Color("#fffbf2"), Color("#c9a265"), ceili(24.0 * u), maxi(2, roundi(2.0 * u)), 1.6, scale)
	style.border_width_bottom = ceili(4.8 * u)
	style.shadow_color = Color("#1b2e29", 0.22)
	style.shadow_size = ceili(14.0 * u)
	style.shadow_offset = Vector2(0.0, 5.5 * u)
	style.content_margin_left = pad_h * u
	style.content_margin_right = pad_h * u
	style.content_margin_top = pad_v * u
	style.content_margin_bottom = pad_v * u
	return style


static func chapter_banner_box(scale: float = 1.0) -> StyleBoxFlat:
	var u: float = 1.0 / maxf(0.1, scale)
	var style := card_box(Color("#fffbf0"), Color("#c79b57"), ceili(18.0 * u), maxi(2, roundi(2.2 * u)), 1.2, scale)
	style.border_width_bottom = ceili(4.5 * u)
	style.content_margin_left = 12.0 * u
	style.content_margin_right = 12.0 * u
	style.content_margin_top = 4.0 * u
	style.content_margin_bottom = 4.0 * u
	return style


static func well_frame_box() -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = TEX_WELL_FRAME
	style.texture_margin_left = 22.0
	style.texture_margin_right = 22.0
	style.texture_margin_top = 22.0
	style.texture_margin_bottom = 22.0
	style.draw_center = false
	return style


static func gold_button_box(scale: float = 1.0, hovered: bool = false, pressed: bool = false) -> StyleBoxFlat:
	var u: float = 1.0 / maxf(0.1, scale)
	var fill := Color("#f5c64f") if pressed else Color("#ffeb99") if hovered else Color("#ffdb6b")
	var edge := Color("#9c6318") if pressed else Color("#b8751d") if hovered else Color("#a86919")
	var style := tactile_pill(fill, edge, 15.0, scale, 4.2, pressed, Color("#6e440c"))
	style.content_margin_left = 11.0 * u
	style.content_margin_right = 11.0 * u
	style.content_margin_top = (6.0 if pressed else 4.0) * u
	style.content_margin_bottom = (4.0 if pressed else 6.0) * u
	return style


static func paper_material(tint: Color, top_wash: Color = Color("#e8f2ea"), wash_strength: float = 0.28, grain_strength: float = 0.018) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = PAPER_GRAIN
	material.set_shader_parameter("paper_tint", tint)
	material.set_shader_parameter("top_wash", top_wash)
	material.set_shader_parameter("wash_strength", wash_strength)
	material.set_shader_parameter("grain_strength", grain_strength)
	return material


static func button(control: Button, accent: Color, minimum_width: float = 72.0) -> void:
	control.custom_minimum_size = Vector2(minimum_width, 72)
	control.focus_mode = Control.FOCUS_ALL
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.add_theme_font_size_override("font_size", 20)
	control.add_theme_font_override("font", HEADING_FONT)
	control.add_theme_color_override("font_color", INK)
	control.add_theme_color_override("font_focus_color", INK)
	control.add_theme_color_override("font_hover_color", INK)
	control.add_theme_color_override("font_pressed_color", INK)
	control.add_theme_color_override("font_hover_pressed_color", INK)
	control.add_theme_color_override("font_disabled_color", INK)
	control.add_theme_stylebox_override("normal", box(SURFACE, EDGE, 14, 1))
	control.add_theme_stylebox_override("hover", box(accent.lightened(0.92), accent.lightened(0.35), 14, 1))
	control.add_theme_stylebox_override("pressed", box(accent.lightened(0.8), accent, 14, 1))
	control.add_theme_stylebox_override("disabled", box(SOFT, EDGE, 14, 1))
	control.add_theme_color_override("font_disabled_color", MUTED)
	control.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, accent, 14, 2))


static func quiet_button(control: Button, accent: Color, minimum_width: float = 72.0) -> void:
	button(control, accent, minimum_width)
	control.add_theme_stylebox_override("normal", box(Color.TRANSPARENT, Color.TRANSPARENT, 16, 0))
	control.add_theme_stylebox_override("hover", box(accent.lightened(0.94), Color.TRANSPARENT, 16, 0))
	control.add_theme_stylebox_override("pressed", box(accent.lightened(0.85), Color.TRANSPARENT, 16, 0))
	control.add_theme_stylebox_override("disabled", box(Color.TRANSPARENT, Color.TRANSPARENT, 16, 0))
	control.add_theme_color_override("font_disabled_color", MUTED)
	control.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, accent, 16, 2))


static func action_button(control: Button, accent: Color, primary: bool = false) -> void:
	button(control, accent, 0)
	var scale: float = ui_scale(control)
	var radius: int = ceili(15 / scale)
	var border: int = maxi(1, roundi(1.8 / scale))
	var lip: int = maxi(border + 2, ceili(4.4 / scale))
	var fill: Color = accent.darkened(0.06).lerp(Color("#1f875e"), 0.28) if primary else Color("#fffdf8")
	var edge: Color = fill.darkened(0.30) if primary else accent.lerp(Color("#9bb0a6"), 0.56)
	# Crisp, DPI-aware Nintendo tactile keycap pill with chunky 3D bottom lip & grounded drop shadow.
	# Collapses cleanly on press so the label physically clicks down into the cap without shifting layout rect.
	var normal := box(fill, edge, radius, border)
	normal.border_width_bottom = lip
	normal.shadow_color = Color(fill.darkened(0.45) if primary else INK, 0.24 if primary else 0.12)
	normal.shadow_size = ceili(5.5 / scale)
	normal.shadow_offset = Vector2(0.0, 2.5 / scale)
	var hover := box(fill.lightened(0.06) if primary else Color("#ffffff"), fill.darkened(0.24) if primary else accent.lerp(Color("#6b8c7c"), 0.32), radius, border)
	hover.border_width_bottom = maxi(lip, ceili(4.8 / scale))
	hover.shadow_color = Color(fill.darkened(0.42) if primary else INK, 0.28 if primary else 0.16)
	hover.shadow_size = ceili(6.5 / scale)
	hover.shadow_offset = Vector2(0.0, 3.0 / scale)
	var pressed := box(fill.darkened(0.14) if primary else accent.lightened(0.86), fill.darkened(0.36) if primary else accent.darkened(0.08), radius, border)
	pressed.border_width_bottom = border
	pressed.shadow_color = Color(fill.darkened(0.45) if primary else INK, 0.10)
	pressed.shadow_size = ceili(2.0 / scale)
	pressed.shadow_offset = Vector2(0.0, 1.0 / scale)
	var disabled := box(DISABLED_SURFACE, Color("#c0cabd"), radius, border)
	disabled.border_width_bottom = maxi(border, ceili(2.0 / scale))
	control.add_theme_stylebox_override("normal", normal)
	control.add_theme_stylebox_override("hover", hover)
	control.add_theme_stylebox_override("pressed", pressed)
	control.add_theme_stylebox_override("disabled", disabled)
	control.add_theme_color_override("font_disabled_color", DISABLED_INK)
	var focus_box := box(Color.TRANSPARENT, Color("#f2b749") if primary else accent, radius + maxi(1, roundi(2.0 / scale)), maxi(2, roundi(2.5 / scale)))
	focus_box.set_expand_margin_all(2.0 / scale)
	control.add_theme_stylebox_override("focus", focus_box)
	var press_shift: float = maxf(1.5, float(lip - border) * 0.72)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var surface: StyleBox = control.get_theme_stylebox(state)
		surface.content_margin_left = 12 / scale
		surface.content_margin_right = 12 / scale
		surface.content_margin_top = (6 / scale) + (press_shift if state == "pressed" else 0.0)
		surface.content_margin_bottom = maxf(2.0 / scale, (6 / scale) - (press_shift if state == "pressed" else 0.0))
	control.custom_minimum_size = Vector2(0, ceilf(48 / scale))
	control.add_theme_font_size_override("font_size", ceili(15 / scale))
	control.autowrap_mode = TextServer.AUTOWRAP_OFF
	control.add_theme_constant_override("outline_size", 0)
	if primary:
		for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			control.add_theme_color_override(state, Color.WHITE)
		control.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.24))
		control.add_theme_constant_override("shadow_offset_x", 0)
		control.add_theme_constant_override("shadow_offset_y", maxi(1, roundi(1.2 / scale)))
		control.add_theme_constant_override("shadow_outline_size", 0)
	else:
		control.remove_theme_color_override("font_shadow_color")
		control.remove_theme_constant_override("shadow_offset_x")
		control.remove_theme_constant_override("shadow_offset_y")
		control.remove_theme_constant_override("shadow_outline_size")


static func ui_scale(control: Control) -> float:
	if not control.is_inside_tree():
		return 1.0
	var value: float = float(control.get_window().size.x) / control.get_viewport().get_visible_rect().size.x
	if OS.has_feature("web"):
		var frame: int = Engine.get_process_frames()
		var window_size: Vector2i = control.get_window().size
		if frame != _pixel_ratio_frame or window_size != _pixel_ratio_window:
			_pixel_ratio_frame = frame
			_pixel_ratio_window = window_size
			_pixel_ratio = float(JavaScriptBridge.get_interface("window").devicePixelRatio)
		value /= _pixel_ratio
	return maxf(value, 2.0 / 3.0)


static func word_board_columns(area: Vector2, scale: float, gaps: Vector2) -> int:
	var wide_card_width: float = (area.x - 4 * gaps.x) / 5
	var tall_card_height: float = (area.y - 4 * gaps.y) / 5
	# Square and narrow playfields need wide cards for complete vocabulary words.
	# A short landscape board still needs two rows to preserve touch targets.
	if tall_card_height * scale >= 44 and (area.x < area.y or wide_card_width * scale < 112):
		return 2
	return 5


static func square_icon_button(control: Button, accent: Color) -> void:
	var focus: int = control.focus_mode
	quiet_button(control, accent, 0)
	control.focus_mode = focus
	var scale: float = ui_scale(control)
	var radius: int = maxi(2, roundi(14.0 / scale))
	var border: int = maxi(1, roundi(1.6 / scale))
	var lip: int = maxi(border + 1, ceili(3.2 / scale))
	control.custom_minimum_size = Vector2.ONE * ceilf(44 / scale)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	control.size_flags_horizontal = Control.SIZE_SHRINK_END
	control.add_theme_font_size_override("font_size", ceili(14 / scale))
	var normal := box(Color("#fffdf6"), accent.lerp(Color("#9bb0a6"), 0.56), radius, border)
	normal.border_width_bottom = lip
	normal.shadow_color = Color(INK, 0.11)
	normal.shadow_size = ceili(4.0 / scale)
	normal.shadow_offset = Vector2(0.0, 2.0 / scale)
	var hover := box(Color("#ffffff"), accent.lerp(Color("#6b8c7c"), 0.35), radius, border)
	hover.border_width_bottom = lip
	hover.shadow_color = Color(INK, 0.15)
	hover.shadow_size = ceili(5.0 / scale)
	hover.shadow_offset = Vector2(0.0, 2.5 / scale)
	var pressed := box(accent.lightened(0.88), accent, radius, border)
	pressed.border_width_bottom = border
	var disabled := box(Color("#eef2ec"), Color("#cbd3ca"), radius, border)
	var focus_box := box(Color.TRANSPARENT, accent, radius + maxi(1, roundi(2.0 / scale)), maxi(2, roundi(2.5 / scale)))
	focus_box.set_expand_margin_all(2.0 / scale)
	control.add_theme_stylebox_override("normal", normal)
	control.add_theme_stylebox_override("hover", hover)
	control.add_theme_stylebox_override("pressed", pressed)
	control.add_theme_stylebox_override("disabled", disabled)
	control.add_theme_stylebox_override("focus", focus_box)


static func label(text: String, font_size: int = 24) -> Label:
	var control := Label.new()
	control.text = text
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.add_theme_font_size_override("font_size", font_size)
	control.add_theme_font_override("font", HEADING_FONT if font_size >= 19 else BODY_FONT)
	control.add_theme_color_override("font_color", INK)
	control.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return control


static func heading(text: String, font_size: int = 24) -> Label:
	var control := label(text, font_size)
	control.add_theme_font_override("font", HEADING_FONT)
	return control


static func display_heading(text: String, font_size: int = 32) -> Label:
	var control := label(text, font_size)
	control.add_theme_font_override("font", DISPLAY_FONT)
	return control


static func text_field(control: LineEdit, scale: float = 1.0, keyboard_focus: bool = true) -> void:
	control.custom_minimum_size.y = 48.0 / scale
	control.add_theme_font_override("font", BODY_FONT)
	control.add_theme_font_size_override("font_size", ceili(15 / scale))
	control.add_theme_color_override("font_color", INK)
	control.add_theme_color_override("font_placeholder_color", MUTED)
	control.add_theme_color_override("caret_color", GOOD)
	for state in ["normal", "read_only"]:
		var surface := box(SURFACE if state == "normal" else SOFT, EDGE, ceili(12 / scale), maxi(1, roundi(1 / scale)))
		surface.content_margin_left = 14 / scale
		surface.content_margin_right = 14 / scale
		control.add_theme_stylebox_override(state, surface)
	control.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, GOOD, ceili(12 / scale), maxi(2, roundi(2 / scale))) if keyboard_focus else StyleBoxEmpty.new())
