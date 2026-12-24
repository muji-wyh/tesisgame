extends RefCounted
## Slay the Spire 2 — Dark-Fantasy Hand-Painted UI Theme System
## Material palette: Warm Charcoal-Iron, Weathered Basalt, Burnished Antique Brass,
## Aged Vellum Parchment, Hearth Amber, Blood Vermilion, and Mossy Viridian.
## Strictly eliminates generic purple SaaS borders in favor of sculpted 9-slice Gothic frames.

# Warm Iron-Stone & Parchment Surface Palette (ZERO cold purple SaaS cast!)
const BG_OBSIDIAN := Color("#120f0d")        # Deep warm charcoal-iron backdrop
const BG_PANEL := Color("#1d1916")           # Weathered crypt stone panel
const BG_CARD := Color("#27211c")            # Hammered iron-slate card surface
const BG_CARD_HI := Color("#352d25")         # Torch-lit warm slate card highlight
const BG_PARCHMENT := Color("#d8c59e")       # Aged vellum scroll parchment
const BG_PARCHMENT_DARK := Color("#b89e72")  # Burned-edge parchment shadow
const BORDER_BRONZE := Color("#c69c56")      # Burnished antique brass trim
const BORDER_DIM := Color("#504437")         # Weathered pewter-bronze hairline
const INK_IVORY := Color("#f2e7d0")          # Warm bone-ivory primary ink
const INK_MUTED := Color("#b4a48b")          # Aged parchment secondary ink
const INK_SEPIA := Color("#2c1e12")          # Dark sepia ink for parchment surfaces
const CRIMSON := Color("#ec6458")            # Blood-wax vermilion danger/strike (AA >= 4.9:1 on dark slate!)
const JADE := Color("#3ea97f")               # Mossy viridian poison/sanctuary
const GOLD := Color("#e5b14c")               # Tarnished sovereign gold
const VIOLET := Color("#b185db")             # Luminous occult amethyst (AA >= 5.1:1 on dark slate!)
const AZURE := Color("#4fa2c9")              # Patinated steel-blue ward/block

# Literary Dark-Fantasy Typography (NotoSerifSC for Heading & Display, crisp Sans for Body)
const BODY_FONT := preload("res://assets/sanctum/fonts/SanctumSC-Body.ttf")
const HEADING_FONT := preload("res://assets/sanctum/fonts/SanctumSC-Heading.ttf")
const DISPLAY_FONT := preload("res://assets/sanctum/fonts/SanctumSC-Display.ttf")

# Sculpted 9-Slice Fantasy UI Textures (Kenney CC0 ornate frames + weathered painterly fills)
const TEX_PANEL_ORNATE := preload("res://assets/sanctum/art/ui/panel_ornate_9slice.webp")
const TEX_PANEL_STONE := preload("res://assets/sanctum/art/ui/panel_stone_9slice.webp")
const TEX_PANEL_PARCHMENT := preload("res://assets/sanctum/art/ui/panel_parchment_9slice.webp")
const TEX_BTN_PRIMARY := preload("res://assets/sanctum/art/ui/btn_primary_9slice.webp")
const TEX_BTN_SECONDARY := preload("res://assets/sanctum/art/ui/btn_secondary_9slice.webp")
const TEX_BTN_GOLD := preload("res://assets/sanctum/art/ui/btn_gold_9slice.webp")
const TEX_DIVIDER_BRASS := preload("res://assets/sanctum/art/ui/divider_brass.webp")
const TEX_PARCHMENT_MAP := preload("res://assets/sanctum/art/ui/parchment_map.webp")
const TEX_BOARD_STONE := preload("res://assets/sanctum/art/ui/board_stone_well.webp")


static func _nine_slice(tex: Texture2D, margin: float = 20.0, pad_h: float = 12.0, pad_v: float = 8.0, modulate: Color = Color.WHITE) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.texture_margin_left = margin
	s.texture_margin_right = margin
	s.texture_margin_top = margin
	s.texture_margin_bottom = margin
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	s.modulate_color = modulate
	return s


static func ornate_panel(pad_h: float = 16.0, pad_v: float = 12.0, tint: Color = Color.WHITE) -> StyleBoxTexture:
	# Matches exact recomposed 28px ornate corner width -> crisp corners, zero overlap!
	return _nine_slice(TEX_PANEL_ORNATE, 28.0, pad_h, pad_v, tint)


static func stone_panel(pad_h: float = 12.0, pad_v: float = 8.0, tint: Color = Color.WHITE) -> StyleBoxTexture:
	# Matches exact recomposed 20px stone corner width (20*2=40px fits cleanly inside compact cards!)
	return _nine_slice(TEX_PANEL_STONE, 20.0, pad_h, pad_v, tint)


static func parchment_panel(pad_h: float = 14.0, pad_v: float = 10.0, tint: Color = Color.WHITE) -> StyleBoxTexture:
	return _nine_slice(TEX_PANEL_PARCHMENT, 26.0, pad_h, pad_v, tint)


static func focus_box(border: Color = GOLD, radius: int = 6) -> StyleBoxFlat:
	# Dedicated zero-shadow focus ring so Godot NEVER renders a 52% black shadow rectangle over focused CTAs!
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0)
	s.border_color = Color(border.r, border.g, border.b, 0.90)
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.shadow_size = 0
	s.draw_center = false
	return s


static func make_divider() -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = TEX_DIVIDER_BRASS
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(0, 14)
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.modulate = Color(1.0, 0.94, 0.80, 0.82)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func panel_box(fill: Color = BG_PANEL, border: Color = BORDER_DIM, radius: int = 6, border_w: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(border_w)
	s.border_width_top = border_w
	s.border_width_bottom = border_w + (2 if border_w >= 2 else 1)
	s.set_corner_radius_all(mini(radius, 8))
	s.shadow_color = Color("#060504", 0.52)
	s.shadow_size = 7 if border_w >= 2 else 4
	s.shadow_offset = Vector2(0, 3 if border_w >= 2 else 2)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


static func quiet_bar(fill: Color = Color("#181411", 0.95), border_bottom: Color = Color("#7d633d", 0.85)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border_bottom
	s.border_width_bottom = 2
	s.shadow_color = Color("#050403", 0.45)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 2)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 4
	s.content_margin_bottom = 5
	return s


static func pill_box(fill: Color, border: Color = Color.TRANSPARENT, radius: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(1 if border.a > 0.01 else 0)
	if border.a > 0.01:
		s.border_width_bottom = 2
	s.set_corner_radius_all(mini(radius, 7))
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
	var fg := Color("#fff8e8") if primary else INK_IVORY
	var ph := 9.0 if compact else 14.0
	var pv := 4.0 if compact else 8.0

	if not compact:
		# Sculpted 9-slice Gothic Fantasy buttons for all major CTAs & actions!
		var base_tex := TEX_BTN_SECONDARY
		var mod := Color.WHITE
		if primary:
			if accent.r > 0.72 and accent.g > 0.55 and accent.b < 0.45:
				base_tex = TEX_BTN_GOLD
			elif accent.r > 0.65 and accent.g < 0.35:
				base_tex = TEX_BTN_PRIMARY
			else:
				base_tex = TEX_BTN_SECONDARY
				mod = accent.lightened(0.18).lerp(Color.WHITE, 0.35)
		else:
			mod = Color.WHITE.lerp(accent.lightened(0.35), 0.16)
		var normal := _nine_slice(base_tex, 18.0, ph, pv, mod)
		var hover := _nine_slice(base_tex, 18.0, ph, pv, mod.lightened(0.16))
		var pressed := _nine_slice(base_tex, 18.0, ph, pv, mod.darkened(0.18))
		var disabled := _nine_slice(TEX_BTN_SECONDARY, 18.0, ph, pv, Color(0.55, 0.52, 0.48, 0.75))
		var focus := focus_box(GOLD, 6)
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", pressed)
		btn.add_theme_stylebox_override("disabled", disabled)
		btn.add_theme_stylebox_override("focus", focus)
	else:
		# Tactile forged-iron / riveted brass plates for compact top-bar & drawer actions
		var fill := accent.darkened(0.42) if primary else BG_CARD
		var fill_hover := accent.darkened(0.24) if primary else BG_CARD_HI
		var fill_press := accent.darkened(0.54) if primary else BG_PANEL
		var edge := accent.lerp(GOLD, 0.30) if primary else accent.lerp(BORDER_BRONZE, 0.55).darkened(0.22)
		var normal := panel_box(fill, edge, 5, 2 if primary else 1)
		var hover := panel_box(fill_hover, accent.lightened(0.28), 5, 2 if primary else 1)
		var pressed := panel_box(fill_press, edge, 5, 2 if primary else 1)
		for sb: StyleBoxFlat in [normal, hover, pressed]:
			sb.content_margin_left = 8
			sb.content_margin_right = 8
			sb.content_margin_top = 4
			sb.content_margin_bottom = 4
		var disabled := panel_box(Color("#1a1613"), Color("#3a3128"), 5, 1)
		var focus := focus_box(GOLD, 5)
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", pressed)
		btn.add_theme_stylebox_override("disabled", disabled)
		btn.add_theme_stylebox_override("focus", focus)

	for st in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		btn.add_theme_color_override(st, fg)
	btn.add_theme_color_override("font_disabled_color", Color("#9a8b77"))
	# Crisp warm sepia drop shadow instead of muddy outline (StS2 engraved typography!)
	btn.add_theme_color_override("font_shadow_color", Color("#0b0806", 0.85))
	btn.add_theme_constant_override("shadow_offset_x", 0)
	btn.add_theme_constant_override("shadow_offset_y", 1)


static func make_label(text: String, px: int = 15, color: Color = INK_IVORY, display: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", DISPLAY_FONT if display else (HEADING_FONT if px >= 15 else BODY_FONT))
	lbl.add_theme_font_size_override("font_size", px)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_shadow_color", Color("#090705", 0.82))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 1 if px < 20 else 2)
	return lbl
