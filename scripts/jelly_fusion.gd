extends Control
## One continuous, textured gel surface follows the committed model clock.

const Surface = preload("res://scripts/jelly_union.gdshader")
const BeadSurface = preload("res://scripts/jelly_surface.gdshader")
const SHAPE_SDF = preload("res://assets/images/jelly-match/gel-coral-material.png")
const GLOW = preload("res://assets/chests/shared/effects/portal_glow.png")
var stage: String = "contact"
var _paint: ColorRect
var _gel: ShaderMaterial
var _glow: TextureRect
var _beads: Array[TextureRect] = []
var _materials: Array[Texture2D] = []
var _bead_texture: Texture2D

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow = _image()
	_glow.texture = GLOW
	_glow.modulate = Color(0.65, 1.0, 0.80, 0.0)
	_paint = ColorRect.new()
	_paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gel = ShaderMaterial.new()
	_gel.shader = Surface
	_paint.material = _gel
	add_child(_paint)
	hide()
	_glow.hide()


func _ensure_beads() -> void:
	if not _beads.is_empty():
		return
	# Word Jelly hands off the liquid union without a bead release. Other game
	# modes acquire these materials only when their first release actually starts.
	for index in range(5):
		var bead := _image()
		bead.texture = _bead_texture
		var skin := ShaderMaterial.new()
		skin.shader = BeadSurface
		skin.set_shader_parameter("shape_sdf", SHAPE_SDF)
		bead.material = skin
		_beads.append(bead)

func _image() -> TextureRect:
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(image)
	return image

func configure(colors: Array, a: int, b: int, surface: Texture2D) -> void:
	_bead_texture = surface
	if _materials.is_empty():
		for color: String in colors:
			_materials.append(load("res://assets/images/jelly-match/gel-%s-material.png" % color) as Texture2D)
	_gel.set_shader_parameter("material_a", _materials[posmod(a, _materials.size())])
	_gel.set_shader_parameter("material_b", _materials[posmod(b, _materials.size())])
	for bead: TextureRect in _beads:
		bead.texture = surface

func set_impact_flash(value: float, tint: Color = Color(1.0, 0.995, 0.95)) -> void:
	_gel.set_shader_parameter("impact_flash", clampf(value, 0.0, 1.0))
	_gel.set_shader_parameter("impact_tint", Vector3(tint.r, tint.g, tint.b))

func set_swirl_and_tier(swirl: float, tier: float, hue_a: float = -1.0, hue_b: float = -1.0) -> void:
	_gel.set_shader_parameter("swirl_amount", clampf(swirl, 0.0, 1.0))
	_gel.set_shader_parameter("merge_tier", clampf(tier, 0.0, 9.0))
	if hue_a >= 0.0 and hue_b >= 0.0:
		for index in range(_beads.size()):
			var skin: ShaderMaterial = _beads[index].material as ShaderMaterial
			if skin != null:
				skin.set_shader_parameter("palette_hue", hue_a if index % 2 == 0 else hue_b)

func set_contact(kind: String, direction: Vector2, strength: float, reduced: bool) -> void:
	_gel.set_shader_parameter("contact_kind", 2 if kind == "match" else 1 if kind == "touch" else 0)
	_gel.set_shader_parameter("contact_direction", direction)
	_gel.set_shader_parameter("contact_strength", strength if kind != "none" and not reduced else 0.0)

func pose(a: Vector2, b: Vector2, destination: Vector2, extent_a: Vector2, extent_b: Vector2, unit: float,
		progress: float, compression: float, release: float, opacity: float) -> void:
	stage = "release" if progress >= 2.0 / 3.0 else "compress" if progress >= 0.57 else "hold" if progress >= 0.52 else "union" if progress >= 0.12 else "contact"
	if opacity <= 0.0 and (release <= 0.0 or release >= 1.0):
		# The final learning body already owns input and paint after handover.
		# A zero-alpha union still executes its distance and lighting shader.
		hide()
		return
	var bounds := Rect2(a - extent_a * 0.5, extent_a).merge(Rect2(b - extent_b * 0.5, extent_b)).grow(unit * 0.85)
	position = bounds.position
	size = bounds.size
	_paint.size = size
	_paint.visible = opacity > 0.0
	_gel.set_shader_parameter("canvas_size", size)
	_gel.set_shader_parameter("body_a", Vector4(a.x - position.x, a.y - position.y, extent_a.x, extent_a.y))
	_gel.set_shader_parameter("body_b", Vector4(b.x - position.x, b.y - position.y, extent_b.x, extent_b.y))
	# The thin liquid bridge widens while both lobes remain readable, then the
	# waist relaxes into the final painted body instead of snapping to a sprite.
	var bridge: float = smoothstep(0.0, 0.24, progress) * (1.0 - smoothstep(0.30, 0.52, progress))
	_gel.set_shader_parameter("neck", unit * (0.012 + bridge * 0.26))
	_gel.set_shader_parameter("mixing", smoothstep(0.20, 0.54, progress))
	_gel.set_shader_parameter("flow", progress)
	_gel.set_shader_parameter("charge", compression)
	_gel.set_shader_parameter("opacity", opacity)
	var center: Vector2 = destination - position
	var bloom: float = sin(clampf(release / 0.72, 0.0, 1.0) * PI)
	_glow.size = Vector2.ONE * unit * lerpf(0.92, 2.25, release)
	_glow.position = center - _glow.size * 0.5
	_glow.modulate.a = bloom * 0.62
	_glow.visible = bloom > 0.004
	if release > 0.0 and release < 1.0:
		_ensure_beads()
	for index in range(_beads.size()):
		var bead: TextureRect = _beads[index]
		bead.visible = release > 0.0 and release < 1.0
		var angle: float = -PI * 0.95 + float(index) * PI * 0.235
		var direction := Vector2(cos(angle), sin(angle))
		var travel: float = (1.0 - pow(1.0 - release, 2.0)) * unit * (0.66 + 0.09 * (index % 2))
		var bead_size: float = unit * (0.16 + 0.025 * (index % 3)) * (1.0 - smoothstep(0.48, 1.0, release))
		bead.size = Vector2(bead_size * (1.0 - release * 0.18), bead_size * (1.32 - release * 0.32))
		(bead.material as ShaderMaterial).set_shader_parameter("surface_size", bead.size)
		bead.pivot_offset = bead.size * 0.5
		bead.rotation = angle + PI * 0.5
		bead.position = center + direction * travel + Vector2(0.0, unit * release * release * 0.24) - bead.size * 0.5
		bead.modulate.a = 1.0 - smoothstep(0.7, 1.0, release)
	show()
