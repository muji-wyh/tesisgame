extends Button
## Authored gel artwork with a separate, undistorted learning label.

signal idle_paint_changed
signal idle_pose_changed

const Style = preload("res://scripts/ui_style.gd")
const WordArt = preload("res://scripts/word_art.gd")
const Surface = preload("res://scripts/jelly_surface.gdshader")
const Motion = preload("res://scripts/jelly_motion.gd")
const IdleBodyCache = preload("res://scripts/jelly_idle_body_cache.gd")
const CONTACT_SHADOW = preload("res://assets/images/jelly-match/contact-shadow.png")
const SHAPE_SDF = preload("res://assets/images/jelly-match/gel-coral-material.png")

static var _contact_outlines: Dictionary = {}

var tile_id: int = -1
var word: Dictionary = {}
var kind: String = "word"
var highlighted: bool = false
var selected: bool = false
var combined: bool = false
var _visual: Control
var _shadow: TextureRect
var _surface: TextureRect
var _picture: TextureRect
var _label: Label
var _badge: TextureRect
var _gel: ShaderMaterial
var _accent := Color("#357d70")
var _feedback_enabled: bool = true
var _reduced_motion: bool = false
var _mark: int = 0
var _lift: Tween
var _projection: bool = false
var _contact_kind: String = "none"
var _base_stretch := Vector2.ONE
var _ripple_offset := Vector2.ZERO
var _ripple_stretch := Vector2.ONE
var _ripple_rotation: float = 0.0
var _board_recoil := Vector2.ZERO
var _visual_lift_y: float = 0.0
var _impact_flash: float = 0.0
var _impact_tint := Color(1.0, 0.995, 0.94)
var _wobble_shear := Vector2.ZERO
var _glaze_shift: float = 0.0
var _pressure_glow: float = 0.0
var _shadow_tint := Color.WHITE
var _content_offset := Vector2.ZERO
var _contact_outline := PackedVector2Array()
var _surface_parameters: Dictionary = {}
var _support_size := Vector2(-1.0, -1.0)
var _support_lift: float = NAN
var _support_compression: float = NAN
var _support_drop: float = NAN
var _support_visible: bool = false
var _idle_cache_requested: bool = false
var _idle_cache_key: String = ""
var _idle_cache_pool: WeakRef
var _idle_source_texture: Texture2D
var _idle_source_stretch_mode: int = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
var _idle_raster_size := Vector2i.ZERO
var _idle_cache_fallback: String = "disabled"
var _motion_cache_requested: bool = false

func _init() -> void:
	text = ""
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_shadow = TextureRect.new()
	_shadow.texture = CONTACT_SHADOW
	_shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shadow.stretch_mode = TextureRect.STRETCH_SCALE
	_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shadow.z_index = -1
	add_child(_shadow)
	_visual = Control.new()
	_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_visual)
	_surface = _texture()
	_gel = ShaderMaterial.new()
	_gel.shader = Surface
	_gel.set_shader_parameter("shape_sdf", SHAPE_SDF)
	_surface.material = _gel
	_picture = _texture()
	_label = Style.label("", 20)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_label.clip_text = true
	_label.add_theme_color_override("font_color", Color("#243f49"))
	_label.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.65))
	_label.add_theme_constant_override("outline_size", 2)
	_visual.add_child(_label)
	_badge = _texture()
	resized.connect(_layout)
	focus_entered.connect(_refresh_feedback)
	focus_exited.connect(_refresh_feedback)

func _texture() -> TextureRect:
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(image)
	return image

func configure(cell: Dictionary, surface: Texture2D, picture: Texture2D, chest: Texture2D, accent: Color, show_both: bool = false) -> void:
	_invalidate_idle_cache()
	tile_id = int(cell.id)
	word = cell.word
	kind = str(cell.kind)
	combined = show_both
	_surface.texture = surface
	if not _contact_outlines.has(surface):
		# Trace the acquired skin once, excluding its transparent padding and shadow.
		var mask := BitMap.new()
		mask.create_from_image_alpha(surface.get_image(), 0.5)
		var outlines: Array[PackedVector2Array] = mask.opaque_to_polygons(Rect2i(Vector2i.ZERO, mask.get_size()), 0.5)
		var outline: PackedVector2Array = outlines[0]
		for index in range(outline.size()):
			outline[index] /= Vector2(mask.get_size())
		_contact_outlines[surface] = outline
	_contact_outline = _contact_outlines[surface]
	_picture.texture = picture
	WordArt.bind(picture, _picture)
	_badge.texture = chest
	_badge.visible = bool(cell.get("chest", false)) and not combined and not _projection
	_accent = accent
	_refresh_feedback()
	_label.text = str(word.text)
	set("accessibility_name", "%s %s%s. Press to hear the word. Drag onto its matching partner." % [
		"Picture of" if kind == "picture" else "Word", str(word.text), ". Treasure jelly" if _badge.visible else ""])
	_layout()

func set_marked(value: bool, picked: bool = false, enabled: bool = true, reduced: bool = false) -> void:
	if highlighted == value and selected == picked and _feedback_enabled == enabled and _reduced_motion == reduced:
		return
	highlighted = value
	selected = picked
	_feedback_enabled = enabled
	var motion_changed: bool = _reduced_motion != reduced
	_reduced_motion = reduced
	_refresh_feedback(motion_changed)

func _refresh_feedback(reset_motion: bool = false) -> void:
	_invalidate_idle_cache(false)
	# Pointer selection, drop contact and keyboard focus have separate weights.
	var mark: int = (3 if highlighted else 2 if selected else 1 if has_focus() else 0) if _feedback_enabled else 0
	_gel.set_shader_parameter("rim_color", Color("#507968") if _projection else Color("#ae702b") if mark == 3 else _accent)
	_gel.set_shader_parameter("rim_strength", 0.8 if _projection else 1.0 if mark >= 2 else 0.85 if mark == 1 else 0.0)
	_gel.set_shader_parameter("rim_width", 1.0 if _projection or mark >= 2 else 0.8)
	if mark == _mark and not reset_motion:
		return
	_mark = mark
	if _lift != null:
		_lift.kill()
	_visual_lift_y = 0.0
	_apply_visual_offset()
	if mark == 2 and not _reduced_motion and is_inside_tree():
		var rise: float = minf(size.y * 0.035, 3.0 / Style.ui_scale(self))
		_lift = create_tween()
		_lift.tween_method(_set_visual_lift_y, 0.0, -rise * 1.2, 0.09).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_lift.tween_method(_set_visual_lift_y, -rise * 1.2, -rise, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _set_visual_lift_y(value: float) -> void:
	_visual_lift_y = value
	_apply_visual_offset()


func _apply_visual_offset() -> void:
	var target_pos := Vector2(_board_recoil.x, _visual_lift_y + _board_recoil.y)
	if _visual.position != target_pos:
		_visual.position = target_pos


func set_board_recoil(offset: Vector2, reduced: bool = false) -> void:
	var next: Vector2 = Vector2.ZERO if reduced else offset
	if _board_recoil.is_equal_approx(next):
		return
	_board_recoil = next
	# Board-wide recoil shifts the visual subtree and shadow without moving the
	# Control hit rectangle or invalidating settled body caches.
	_apply_visual_offset()
	_update_support(_support_lift if is_finite(_support_lift) else 0.0,
		_support_compression if is_finite(_support_compression) else 0.0,
		_support_visible, _support_drop if is_finite(_support_drop) else 0.0)

func set_chest_texture(texture: Texture2D) -> void:
	_badge.texture = texture

func contact_outline(stretch: Vector2 = Vector2.ONE) -> PackedVector2Array:
	var outline := PackedVector2Array()
	var body_size: Vector2 = size
	var foot: Vector2 = body_size * Vector2(0.5, Motion.FOOT_Y)
	var origin: Vector2 = position + _visual.position + foot
	for point: Vector2 in _contact_outline:
		outline.append(origin + (point * body_size - foot) * stretch)
	# Contact squash and pull are feedback, so they cannot change their own hit
	# test and repeatedly disconnect/reconnect a pair at the same pointer position.
	return outline

func contact_bounds() -> Rect2:
	# The acquired contour is normalized inside this unstretched face rectangle.
	return Rect2(position + _visual.position, size)

func set_projection(value: bool) -> void:
	if _projection == value:
		return
	_projection = value
	_layout()
	_refresh_feedback()
	if value:
		_badge.hide()

func _set_surface_parameter(parameter: StringName, value: Variant) -> void:
	# Only tile-owned parameters are cached. Placement and contact can override
	# the rim directly, so their feedback parameters stay outside this cache.
	if _surface_parameters.has(parameter) and _surface_parameters[parameter] == value:
		return
	var transient: bool = parameter in [&"bend", &"beat", &"wobble_shear", &"glaze_shift", &"pressure_glow", &"preview_pressure", &"preview_sway", &"preview_pull", &"contact_strength", &"impact_flash", &"impact_tint"]
	_invalidate_idle_cache(not transient)
	_surface_parameters[parameter] = value
	_gel.set_shader_parameter(parameter, value)

func set_wobble_shear(shear: Vector2, glaze: float = 0.0, reduced: bool = false) -> void:
	var next_shear: Vector2 = Vector2.ZERO if reduced else Vector2(clampf(shear.x, -0.075, 0.075), clampf(shear.y, -0.14, 0.14))
	var next_glaze: float = 0.0 if reduced else clampf(glaze, -1.0, 1.0)
	if _wobble_shear.is_equal_approx(next_shear) and is_equal_approx(_glaze_shift, next_glaze):
		return
	_wobble_shear = next_shear
	_glaze_shift = next_glaze
	if not next_shear.is_zero_approx() or not is_zero_approx(next_glaze):
		_invalidate_idle_cache(false)
	_set_surface_parameter(&"wobble_shear", next_shear)
	_set_surface_parameter(&"glaze_shift", next_glaze)

func set_pressure_glow(strength: float, reduced: bool = false) -> void:
	var next: float = 0.0 if reduced else clampf(strength, 0.0, 1.0)
	if is_equal_approx(_pressure_glow, next):
		return
	_pressure_glow = next
	if next > 0.001:
		_invalidate_idle_cache(false)
	_set_surface_parameter(&"pressure_glow", next)

func set_shadow_tint(tint: Color) -> void:
	var next := Color(tint.r, tint.g, tint.b, 1.0)
	if _shadow_tint.is_equal_approx(next):
		return
	_shadow_tint = next
	var alpha: float = _shadow.modulate.a
	_shadow.modulate = Color(next.r, next.g, next.b, alpha)

func set_impact_flash(strength: float, reduced: bool = false, tint: Color = Color(1.0, 0.995, 0.94)) -> void:
	var next: float = 0.0 if reduced else clampf(strength, 0.0, 1.0)
	if is_equal_approx(_impact_flash, next) and _impact_tint.is_equal_approx(tint):
		return
	_impact_flash = next
	_impact_tint = tint
	if next > 0.001:
		_invalidate_idle_cache(false)
	_set_surface_parameter(&"impact_flash", next)
	_set_surface_parameter(&"impact_tint", Vector3(tint.r, tint.g, tint.b))

func set_board_ripple(offset: Vector2, stretch: Vector2 = Vector2.ONE, reduced: bool = false, tilt: float = 0.0, shear: Vector2 = Vector2.ZERO) -> void:
	var next_offset: Vector2 = Vector2.ZERO if reduced else offset
	var next_stretch: Vector2 = Vector2.ONE if reduced else stretch
	var next_rot: float = 0.0 if reduced else tilt
	var next_shear: Vector2 = Vector2.ZERO if reduced else Vector2(clampf(shear.x, -0.075, 0.075), clampf(shear.y, -0.14, 0.14))
	if _ripple_offset.is_equal_approx(next_offset) and _ripple_stretch.is_equal_approx(next_stretch) and is_equal_approx(_ripple_rotation, next_rot) and _wobble_shear.is_equal_approx(next_shear):
		return
	_ripple_offset = next_offset
	_ripple_stretch = next_stretch
	_ripple_rotation = next_rot
	if _contact_kind == "none":
		var pivot: Vector2 = size * Vector2(0.5, Motion.FOOT_Y)
		if _surface.pivot_offset != pivot:
			_surface.pivot_offset = pivot
		_surface.position = _ripple_offset
		_surface.scale = _base_stretch * _ripple_stretch
		_surface.rotation = _ripple_rotation
	set_wobble_shear(next_shear, next_shear.x * 8.0, reduced)
	if not _ripple_offset.is_zero_approx() or not _ripple_stretch.is_equal_approx(Vector2.ONE) or not is_zero_approx(_ripple_rotation) or not next_shear.is_zero_approx():
		_invalidate_idle_cache(false)

func deform(amount: float, beat: float, stretch: Vector2 = Vector2.ONE) -> void:
	if amount != 0.0:
		_invalidate_idle_cache(false)
	_set_surface_parameter(&"bend", amount)
	_set_surface_parameter(&"beat", 0.0 if is_zero_approx(amount) else beat)
	var pivot: Vector2 = size * Vector2(0.5, Motion.FOOT_Y)
	if _surface.pivot_offset != pivot:
		_surface.pivot_offset = pivot
	_base_stretch = stretch * (Vector2(1.025, 0.97) if _mark == 3 and not _reduced_motion else Vector2.ONE)
	var target_scale: Vector2 = _base_stretch * _ripple_stretch
	if _surface.scale != target_scale:
		_invalidate_idle_cache(false)
		_surface.scale = target_scale
		idle_pose_changed.emit()

func set_preview_pressure(pressure: float, sway: float, pull: float = 0.0, update_support: bool = true) -> void:
	_set_surface_parameter(&"preview_pressure", pressure)
	_set_surface_parameter(&"preview_sway", sway)
	_set_surface_parameter(&"preview_pull", pull)
	if update_support:
		_update_support(0.0, clampf(pressure / 0.20 + pull, 0.0, 1.0), true, size.y * Motion.FOOT_Y * pull)

func set_contact(kind_value: String, direction: Vector2 = Vector2.ZERO, strength: float = 0.0, reduced: bool = false) -> void:
	if kind_value == "none" and _contact_kind == "none":
		return
	_invalidate_idle_cache(false)
	_contact_kind = kind_value
	# Both learning faces stay above the overlapping skins during contact.
	_picture.z_index = 45 if kind_value != "none" else 0
	_label.z_index = 45 if kind_value != "none" else 0
	_picture.position -= _content_offset
	_label.position -= _content_offset
	_content_offset = Vector2.ZERO
	_surface.position = Vector2.ZERO
	_surface.scale = _base_stretch
	_gel.set_shader_parameter("contact_direction", direction)
	_gel.set_shader_parameter("contact_strength", 0.0 if reduced else strength)
	_gel.set_shader_parameter("contact_match", kind_value == "match")
	if kind_value == "none":
		_refresh_feedback()
		return
	var rim: Color = Color("#fff4d4") if kind_value == "touch" else Color("#24856a") if kind_value == "match" else Color("#b54649")
	_gel.set_shader_parameter("rim_color", rim)
	_gel.set_shader_parameter("rim_strength", 0.7 if kind_value == "touch" else 1.0)
	_gel.set_shader_parameter("rim_width", 1.0)
	if reduced:
		_surface.scale = Vector2.ONE
		_surface.rotation = 0.0
		if _lift != null:
			_lift.kill()
		_visual_lift_y = 0.0
		_board_recoil = Vector2.ZERO
		_visual.position = Vector2.ZERO
		return
	# A match leans eagerly toward its partner while staying tightly attached to the pointer; only neutral/rejected contact recoils.
	var pull: float = strength * (0.04 if kind_value == "match" else -0.16)
	_surface.position = direction * size * pull
	_content_offset = _surface.position
	_picture.position += _content_offset
	_label.position += _content_offset
	# Pressure changes the gel skin, never the word, picture or hit rectangle.
	var along := Vector2(absf(direction.x), absf(direction.y))
	_surface.scale = _base_stretch * (Vector2.ONE + (along * 2.0 - Vector2.ONE) * strength * (0.14 if kind_value == "match" else -0.11))


func set_support(lift: float = 0.0, compression: float = 0.0, visible_shadow: bool = true) -> void:
	_update_support(lift, compression, visible_shadow)

func _update_support(lift: float, compression: float, visible_shadow: bool, drop: float = 0.0) -> void:
	if size == _support_size and lift == _support_lift and compression == _support_compression \
		and drop == _support_drop and visible_shadow == _support_visible:
		return
	_support_size = size
	_support_lift = lift
	_support_compression = compression
	_support_drop = drop
	_support_visible = visible_shadow
	# The source-painted shadow stays on the support while the body descends.
	var distance: float = clampf(lift / maxf(1.0, size.y * 2.0), 0.0, 1.0)
	var extent := size * Vector2(lerpf(0.64, 0.94, distance) + compression * 0.07, lerpf(0.082, 0.19, distance))
	var origin := Vector2((size.x - extent.x) * 0.5, size.y * Motion.FOOT_Y + lift - extent.y * 0.6 + drop) + _board_recoil
	var alpha: float = lerpf(1.0, 0.16, distance)
	if _shadow.visible != visible_shadow:
		_shadow.visible = visible_shadow
	if _shadow.size != extent:
		_shadow.size = extent
	if _shadow.position != origin:
		_shadow.position = origin
	var next_mod := Color(_shadow_tint.r, _shadow_tint.g, _shadow_tint.b, alpha)
	if _shadow.modulate != next_mod:
		_shadow.modulate = next_mod

func _layout() -> void:
	if _visual == null:
		return
	_layout_surface_geometry()
	_layout_learning_face()
	set_support(0.0, 0.0, not _projection)


func _layout_surface_geometry() -> void:
	_invalidate_idle_cache()
	_visual.size = size
	_content_offset = Vector2.ZERO
	_surface.size = size
	_set_surface_parameter(&"surface_size", size)
	# Stay within the artwork's transparent margin, including tiny landscape tiles.
	_set_surface_parameter(&"rim_uv", clampf(2.8 / maxf(1.0, size.x * Style.ui_scale(self)), 0.014, 0.03))


func _layout_learning_face() -> void:
	_picture.visible = not _projection and (kind == "picture" or combined)
	_label.visible = not _projection and (kind == "word" or combined)
	_layout_picture_geometry()
	_label.position = size * Vector2(0.13, 0.60 if combined else 0.35)
	_label.size = size * Vector2(0.74, 0.20 if combined else 0.30)
	var scale_factor: float = Style.ui_scale(self)
	var minimum_font_size: int = maxi(1, ceili(9.0 / scale_factor))
	var font_size: int = maxi(ceili(10.0 / scale_factor), int(size.x * (0.15 if combined else 0.21)))
	var available: float = _label.size.x - 2.0
	# The preview is measured in canvas units; its reading floor is in display pixels.
	while font_size > minimum_font_size and Style.HEADING_FONT.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > available:
		font_size -= 1
	_label.add_theme_font_size_override("font_size", font_size)
	_badge.position = size * Vector2(0.69, 0.70)
	_badge.size = size * 0.30


func _layout_picture_geometry() -> void:
	_picture.position = size * (Vector2(0.26, 0.18) if combined else Vector2(0.18, 0.20))
	_picture.size = size * (Vector2(0.48, 0.42) if combined else Vector2(0.64, 0.58))


func set_idle_cached(enabled: bool) -> void:
	# Board presentation opts in only for settled paint outside live animation.
	# Other modes keep their existing live shader until explicitly opted in.
	if not enabled:
		_motion_cache_requested = false
		_invalidate_idle_cache(false)
		return
	# Returning from motion at a neutral pose reuses its original raster. A
	# genuinely enlarged static hint keeps the existing exact-resolution policy.
	if _motion_cache_requested and not _surface.scale.is_equal_approx(Vector2.ONE):
		_motion_cache_requested = false
		_invalidate_idle_cache(false)
	else:
		_motion_cache_requested = false
	_request_idle_cache()


func set_motion_cached(enabled: bool) -> void:
	_motion_cache_requested = enabled
	if not enabled:
		_invalidate_idle_cache(false)
		return
	_request_idle_cache()


func _request_idle_cache() -> void:
	if _idle_cache_requested and _idle_pixel_extent() != _idle_raster_size:
		_invalidate_idle_cache()
	if _idle_cache_requested and not _idle_cache_key.is_empty():
		return
	if not _idle_cache_eligible():
		_idle_cache_fallback = "active_feedback"
		return
	var pool = IdleBodyCache.obtain(get_viewport())
	if pool == null:
		_idle_cache_fallback = "renderer_unavailable"
		return
	var extent: Vector2i = _idle_pixel_extent()
	var request: Dictionary = pool.request(self, _surface.texture, _gel, extent, _surface.stretch_mode)
	if request.is_empty():
		_idle_cache_fallback = "capacity_or_resolution"
		return
	_idle_cache_requested = true
	_idle_cache_key = request.key
	_idle_cache_pool = weakref(pool)
	_idle_source_texture = _surface.texture
	_idle_source_stretch_mode = _surface.stretch_mode
	_idle_raster_size = extent
	_idle_cache_fallback = "warming"
	set_notify_transform(true)
	if request.texture != null:
		_idle_cache_ready(request.key, request.texture, request.material)

func _idle_cache_eligible() -> bool:
	if not is_inside_tree() or _surface.texture == null or _gel.shader != Surface \
		or _projection or _mark != 0 or _contact_kind != "none" \
		or (_motion_cache_requested and not _surface.scale.is_equal_approx(Vector2.ONE)):
		return false
	for parameter: StringName in [&"bend", &"glaze_shift", &"pressure_glow", &"preview_pressure", &"preview_sway", &"preview_pull", &"contact_strength", &"impact_flash"]:
		var value: Variant = _gel.get_shader_parameter(parameter)
		if value != null and not is_zero_approx(float(value)):
			return false
	if not _wobble_shear.is_zero_approx() or not _ripple_offset.is_zero_approx() or not _ripple_stretch.is_equal_approx(Vector2.ONE) or not is_zero_approx(_ripple_rotation):
		return false
	var completion_value: Variant = _gel.get_shader_parameter("completion_strength")
	var completion: float = 0.0 if completion_value == null else float(completion_value)
	var glint_value: Variant = _gel.get_shader_parameter("completion_glint")
	var glint: float = -2.0 if glint_value == null else float(glint_value)
	# Static full-strength hints capture their entire expanded light. Intermediate
	# entry brightness and moving sweeps retain the original live shader.
	return (completion <= 0.35 or completion >= 0.7) and (is_zero_approx(completion) or glint <= -1.0)

func _idle_pixel_extent() -> Vector2i:
	# Viewport coordinates include content stretch even for embedded windows.
	var raster: Transform2D = _surface.get_viewport_transform() * _surface.get_global_transform()
	var pixels: Vector2 = raster.get_scale().abs() * size
	return Vector2i(ceili(pixels.x), ceili(pixels.y))

func _idle_cache_ready(key: String, texture: Texture2D, material: ShaderMaterial = null) -> void:
	if not _idle_cache_requested or key != _idle_cache_key:
		return
	if not _idle_cache_eligible() or _idle_pixel_extent() != _idle_raster_size:
		_invalidate_idle_cache()
		return
	_surface.texture = texture
	_surface.stretch_mode = TextureRect.STRETCH_SCALE
	_surface.material = material if material != null else IdleBodyCache.display_material()
	_idle_cache_fallback = ""
	idle_pose_changed.emit()

func _invalidate_idle_cache(paint_changed: bool = true) -> void:
	if not _idle_cache_requested:
		if paint_changed:
			idle_paint_changed.emit()
		return
	_idle_cache_requested = false
	set_notify_transform(false)
	if _idle_source_texture != null:
		_surface.texture = _idle_source_texture
		_surface.stretch_mode = _idle_source_stretch_mode
		_surface.material = _gel
	_idle_source_texture = null
	_idle_cache_key = ""
	_idle_cache_fallback = "disabled"
	if _idle_cache_pool != null:
		var pool: Node = _idle_cache_pool.get_ref()
		if is_instance_valid(pool) and not pool.is_queued_for_deletion():
			pool.release(self)
	_idle_cache_pool = null
	if paint_changed:
		idle_paint_changed.emit()
	else:
		idle_pose_changed.emit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and _idle_cache_requested:
		if _idle_pixel_extent() != _idle_raster_size:
			_invalidate_idle_cache()
		else:
			idle_pose_changed.emit()

func _exit_tree() -> void:
	_invalidate_idle_cache()

func idle_cache_snapshot() -> Dictionary:
	var pool: Node = _idle_cache_pool.get_ref() if _idle_cache_pool != null else null
	return {"requested": _idle_cache_requested,
		"cached": _idle_cache_requested and _surface.material != _gel,
		"raster_size": [_idle_raster_size.x, _idle_raster_size.y],
		"fallback": _idle_cache_fallback,
		"atlas": pool.snapshot() if is_instance_valid(pool) else {}}
