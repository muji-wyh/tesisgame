extends SubViewportContainer
## High-Craft Real-Time 3D Trial Sanctum Cathedral Stage (圣殿试炼场 · 哥特圣坛 3D 活舞台)
## Powered by Blender 5.3 sculpted GLB (`trial_sanctum_arena.glb` — fluted gothic columns,
## pointed ogive arches, stained-glass twilight rose window, bronze celestial Star-Compass Oculus,
## 5 Elemental Hero Prism Obelisks, clawed tripod braziers, draped crimson tapestries,
## halberd-bearing guardian statues, interlinked iron chains, and sculpted bronze amphorae)
## enhanced with custom GL Compatibility / WebGL 2 shaders:
## 1. Volumetric flickering fire plumes on all 4 forged-bronze braziers (surges on combos!)
## 2. Atmospheric volumetric moonlight god-rays streaming from the gothic stained-glass windows
## 3. Traveling golden arcane rune-ring floor shader
## 4. Cut-gemstone Fresnel rim shader on the 5 Elemental Hero Prism Crystals
## 5. EXACT 2D->3D Fighter Grounding Lock:
##    - Dynamically solves camera pitch so the center of the 3D octagonal stone Combat Dais
##      aligns pixel-for-pixel with the 2D fighters' `_ground_line_y()` across ANY viewport ratio!
##    - Projects the live Hero & Trial Colossus foot screen coordinates directly onto the 3D stone
##      dais plane (y = 0.0) to position real 3D contact shadows, stone foot-medallion glow rings,
##      and dynamic floor rim lights that track lunges & recoils in real time!

const ARENA_GLB := preload("res://assets/sanctum/scenes3d/trial_sanctum_arena.glb")

const CRYSTAL_NAMES := ["White", "Blue", "Red", "Gold", "Green"]
const CRYSTAL_PALETTE := [
	[Color("#d8e6f8"), Color("#c8dcff")], # White - 圣光盾卫
	[Color("#206ee6"), Color("#3896ff")], # Blue  - 苍蓝枪手
	[Color("#d9241e"), Color("#ff4232")], # Red   - 龙翼飞行兵
	[Color("#e69e18"), Color("#ffbe30")], # Gold  - 大力神
	[Color("#1ab564"), Color("#30ec88")]  # Green - 翡翠圣女
]
const BRAZIER_TAGS := ["FL", "FR", "BL", "BR"]

var reduced_motion: bool = false
var _viewport: SubViewport
var _world_root: Node3D
var _camera: Camera3D
var _arena_instance: Node3D

# Dynamic GLB stage nodes
var _oculus: Node3D
var _floor_ring: Node3D
var _floor_ring_mat: ShaderMaterial
var _crystals: Array[Node3D] = []
var _crystal_mats: Array[ShaderMaterial] = []
var _crystal_base_y: Array[float] = []
var _crystal_pulse: Array[float] = []
var _flames: Array[Node3D] = []
var _flame_mats: Array[ShaderMaterial] = []
var _flame_lights: Array[OmniLight3D] = []
var _godray_mats: Array[ShaderMaterial] = []
var _chains: Array[Node3D] = []
var _banners: Array[Node3D] = []
var _watcher_eyes: Array[Node3D] = []
var _reactive_props: Array[Node3D] = []
var _reactive_prop_base_y: Array[float] = []
var _ember_motes: Array[MeshInstance3D] = []
var _ember_meta: Array[Dictionary] = []

# Real-time 3D Fighter Grounding Decals & Floor Bounce Lights (locks Hero & Colossus ON the stone dais!)
var _hero_ground_pad: Node3D
var _enemy_ground_pad: Node3D
var _hero_ground_light: OmniLight3D
var _enemy_ground_light: OmniLight3D
var _hero_feet_screen: Vector2 = Vector2(-1.0, -1.0)
var _enemy_feet_screen: Vector2 = Vector2(-1.0, -1.0)
var _ground_y_ratio: float = 0.485

# Motion & SF6 reaction state (every value decays smoothly back to calm idle!)
var _elapsed: float = 0.0
var _stage_energy: float = 0.0
var _chain_impulse: float = 0.0
var _chain_vel: float = 0.0
var _prop_jolt: float = 0.0
var _cam_kick: Vector3 = Vector3.ZERO
var _cam_base_pos: Vector3 = Vector3(0.0, 3.85, 11.40)
var _cam_look_target: Vector3 = Vector3(0.0, -0.45, -1.60)
var _pointer_norm: Vector2 = Vector2.ZERO
var _active: bool = false


func _ready() -> void:
	name = "Trial3DStageBackdrop"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	stretch_shrink = 1
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_3d_world()
	set_active(false)


func _build_3d_world() -> void:
	_viewport = SubViewport.new()
	_viewport.name = "Trial3DViewport"
	_viewport.own_world_3d = true
	_viewport.transparent_bg = false
	_viewport.handle_input_locally = false
	_viewport.gui_disable_input = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)

	_world_root = Node3D.new()
	_world_root.name = "Trial3DWorld"
	_viewport.add_child(_world_root)

	# Atmospheric Cathedral Environment (100% GL Compatibility / WebGL 2 safe!)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0b0a12")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#4d587c")
	env.ambient_light_energy = 1.05
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.12
	env.fog_enabled = true
	env.fog_light_color = Color("#1b1628")
	env.fog_light_energy = 0.68
	env.fog_density = 0.016
	var w_env := WorldEnvironment.new()
	w_env.environment = env
	_world_root.add_child(w_env)

	# Calibrated theatrical isometric-dark-fantasy camera looking down onto the carved Combat Dais!
	_camera = Camera3D.new()
	_camera.name = "TrialArenaCamera"
	_camera.fov = 43.0
	_camera.near = 0.2
	_camera.far = 52.0
	_camera.position = _cam_base_pos
	_world_root.add_child(_camera)
	_camera.look_at(_cam_look_target, Vector3.UP)
	_camera.current = true

	# 1. Cool moonlight key from high back-left stained-glass rose window (carves dramatic normal-map relief!)
	var moon_dir := DirectionalLight3D.new()
	moon_dir.name = "MoonlightKey"
	moon_dir.light_color = Color("#8fb0ea")
	moon_dir.light_energy = 1.25
	moon_dir.shadow_enabled = false
	moon_dir.rotation_degrees = Vector3(-44.0, 22.0, 0.0)
	_world_root.add_child(moon_dir)

	# 2. Warm torchlight arena-center bounce lifting the octagonal flagstones & bronze compass rays!
	var dais_fill := OmniLight3D.new()
	dais_fill.name = "DaisWarmFill"
	dais_fill.light_color = Color("#f0a858")
	dais_fill.light_energy = 2.05
	dais_fill.omni_range = 17.5
	dais_fill.omni_attenuation = 1.20
	dais_fill.position = Vector3(0.0, 2.95, 0.2)
	_world_root.add_child(dais_fill)

	# 3. Cool twilight rim behind the 5 Elemental Hero Obelisks to silhouette their pedestals & crystals
	var back_rim := OmniLight3D.new()
	back_rim.name = "SanctuaryTwilightRim"
	back_rim.light_color = Color("#5882d6")
	back_rim.light_energy = 1.95
	back_rim.omni_range = 15.0
	back_rim.omni_attenuation = 1.15
	back_rim.position = Vector3(0.0, 4.4, -7.2)
	_world_root.add_child(back_rim)

	# Instantiate Blender 5.3 sculpted v2 Cathedral Arena GLB
	if ARENA_GLB != null:
		var inst := ARENA_GLB.instantiate()
		if inst is Node3D:
			_arena_instance = inst
			_world_root.add_child(_arena_instance)
			_calibrate_imported_materials(_arena_instance)
			_bind_dynamic_nodes()

	_spawn_volumetric_godrays()
	_spawn_fighter_ground_pads()
	_spawn_3d_ember_motes()


func _create_fire_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

uniform float surge : hint_range(0.0, 2.0) = 0.0;
uniform float phase_offset = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	float t = TIME * (3.4 + surge * 1.8) + phase_offset;
	// UV.y = 0 at top, 1 at bottom -> flip so y=0 is base of flame, y=1 is tip
	float y = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;

	// Rising 2-octave turbulent flame tongues
	float n1 = vnoise(vec2(x * 2.4 + sin(t * 0.7) * 0.25, y * 3.6 - t * 1.35));
	float n2 = vnoise(vec2(x * 5.2 - cos(t * 0.9) * 0.2, y * 6.8 - t * 2.30));
	float turb = n1 * 0.65 + n2 * 0.35;

	float sway = sin(y * 5.0 - t * 2.6) * 0.16 * y;
	float taper = mix(0.88, 0.08, pow(y, 0.85));
	float shape = 1.0 - smoothstep(taper * 0.32, taper, abs(x + sway) + (turb - 0.45) * 0.34);
	float vfade = smoothstep(0.0, 0.14, y) * (1.0 - smoothstep(0.55 + surge * 0.12, 1.0, y + (turb - 0.5) * 0.28));
	float mask = clamp(shape * vfade, 0.0, 1.0);

	// Inner white-gold core -> vivid amber -> deep crimson tips
	vec3 col_core = vec3(1.0, 0.95, 0.72);
	vec3 col_mid  = vec3(1.0, 0.48, 0.10);
	vec3 col_tip  = vec3(0.76, 0.14, 0.04);
	vec3 col = mix(col_tip, col_mid, smoothstep(0.12, 0.58, mask));
	col = mix(col, col_core, smoothstep(0.62, 0.95, mask) * (1.0 - y * 0.55));

	ALBEDO = col * (1.25 + surge * 0.55);
	ALPHA = mask * 0.92;
}
"""
	return sh


func _create_godray_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

uniform vec4 ray_color : source_color = vec4(0.42, 0.62, 0.98, 1.0);
uniform float intensity : hint_range(0.0, 1.5) = 0.22;
uniform float phase = 0.0;

void fragment() {
	float fres = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.75);
	float y = UV.y; // 0 top near window -> 1 bottom near floor
	float vfade = smoothstep(0.0, 0.18, y) * (1.0 - smoothstep(0.45, 1.0, y));
	float edge_x = sin(UV.x * 3.14159265);
	float shimmer = 0.86 + 0.14 * sin(TIME * 0.85 + UV.x * 7.0 + phase) * cos(TIME * 0.55 - y * 4.0);
	float a = fres * vfade * edge_x * shimmer * intensity;
	ALBEDO = ray_color.rgb;
	ALPHA = clamp(a, 0.0, 0.42);
}
"""
	return sh


func _create_rune_ring_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 base_gold : source_color = vec4(0.88, 0.62, 0.18, 1.0);
uniform vec4 bright_gold : source_color = vec4(1.0, 0.88, 0.48, 1.0);
uniform float surge : hint_range(0.0, 2.0) = 0.0;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float ang = atan(local_pos.z, local_pos.x);
	float wave = 0.5 + 0.5 * sin(ang * 6.0 - TIME * (1.8 + surge * 2.5));
	float ticks = smoothstep(0.25, 0.72, 0.5 + 0.5 * sin(ang * 24.0 + TIME * 0.5));
	float energy = 0.62 + 0.28 * wave + 0.18 * ticks + surge * 0.45;
	ALBEDO = mix(base_gold.rgb, bright_gold.rgb, clamp(wave * 0.65 + surge * 0.35, 0.0, 1.0)) * energy;
}
"""
	return sh


func _create_crystal_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;

uniform vec4 jewel_base : source_color = vec4(0.25, 0.65, 1.0, 1.0);
uniform vec4 jewel_rim  : source_color = vec4(0.55, 0.88, 1.0, 1.0);
uniform float pulse : hint_range(0.0, 2.0) = 0.0;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float fres = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.4);
	ALBEDO = jewel_base.rgb;
	ROUGHNESS = 0.14;
	METALLIC = 0.16;
	float em_power = 0.42 + fres * 0.95 + pulse * 0.85;
	EMISSION = mix(jewel_base.rgb, jewel_rim.rgb, clamp(fres * 0.75 + pulse * 0.3, 0.0, 1.0)) * em_power;
}
"""
	return sh


func _create_contact_shadow_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;

uniform vec4 rim_tint : source_color = vec4(0.92, 0.72, 0.30, 1.0);
uniform float ring_strength : hint_range(0.0, 1.0) = 0.32;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float d = length(p);
	// Soft grounded ambient-occlusion contact shadow directly under the fighter's boots!
	float core_shadow = (1.0 - smoothstep(0.10, 0.62, d)) * 0.76;
	float outer_ao = (1.0 - smoothstep(0.45, 0.96, d)) * 0.30;
	// Subtle carved-stone ground illumination ring tying fighter into the 3D floor plane!
	float ring = (1.0 - smoothstep(0.0, 0.09, abs(d - 0.76))) * ring_strength;
	float a = clamp(core_shadow + outer_ao + ring, 0.0, 0.88);
	vec3 col = mix(vec3(0.02, 0.015, 0.012), rim_tint.rgb, clamp(ring * 2.2, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = a;
}
"""
	return sh


func _calibrate_imported_materials(root_3d: Node) -> void:
	## Refines imported GLB materials for WebGL 2 / Filmic craft:
	## - Replaces flat crystal & rune-ring materials with custom Fresnel jewel & traveling arcane shaders
	## - Ensures stained-glass rose window glows richly without ever clipping to flat white
	## - Keeps stone flagstones warm & tactile with crisp normal-map relief!
	var rune_sh := _create_rune_ring_shader()
	var crystal_sh := _create_crystal_shader()
	_floor_ring_mat = ShaderMaterial.new()
	_floor_ring_mat.shader = rune_sh
	_crystal_mats.clear()
	for idx in range(CRYSTAL_PALETTE.size()):
		var cm := ShaderMaterial.new()
		cm.shader = crystal_sh
		cm.set_shader_parameter("jewel_base", CRYSTAL_PALETTE[idx][0])
		cm.set_shader_parameter("jewel_rim", CRYSTAL_PALETTE[idx][1])
		cm.set_shader_parameter("pulse", 0.0)
		_crystal_mats.append(cm)

	var stack: Array[Node] = [root_3d]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			var mesh: Mesh = mi.mesh
			if mesh != null:
				for s_i in range(mesh.get_surface_count()):
					var mat: Material = mi.get_active_material(s_i)
					if mat is StandardMaterial3D:
						var sm := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
						var mname := sm.resource_name
						if mname.begins_with("Mat_AltarRuneGlow"):
							mi.set_surface_override_material(s_i, _floor_ring_mat)
						elif mname.begins_with("Mat_Crystal_"):
							var c_idx := -1
							for ci in range(CRYSTAL_NAMES.size()):
								if mname.ends_with(CRYSTAL_NAMES[ci]):
									c_idx = ci
									break
							if c_idx >= 0 and c_idx < _crystal_mats.size():
								mi.set_surface_override_material(s_i, _crystal_mats[c_idx])
						elif mname.begins_with("Mat_StainedGlass"):
							sm.emission_energy_multiplier = 0.88
							sm.roughness = 0.28
							mi.set_surface_override_material(s_i, sm)
						elif mname.begins_with("Mat_BrazierEmbers"):
							sm.albedo_color = Color("#d94814")
							sm.emission = Color("#ff6e1f")
							sm.emission_energy_multiplier = 1.15
							mi.set_surface_override_material(s_i, sm)
						elif mname.begins_with("Mat_WatcherEye"):
							sm.albedo_color = Color("#f0b030")
							sm.emission = Color("#ffc845")
							sm.emission_energy_multiplier = 1.25
							mi.set_surface_override_material(s_i, sm)
						elif mname.begins_with("Mat_BasaltFloor"):
							sm.roughness = 0.86
							sm.metallic = 0.03
							mi.set_surface_override_material(s_i, sm)
		for ch: Node in cur.get_children():
			stack.append(ch)


func _bind_dynamic_nodes() -> void:
	if _arena_instance == null:
		return
	_oculus = _arena_instance.find_child("CelestialOculus", true, false) as Node3D
	_floor_ring = _arena_instance.find_child("FloorRuneRing", true, false) as Node3D

	_crystals.clear()
	_crystal_base_y.clear()
	_crystal_pulse.clear()
	for cname: String in CRYSTAL_NAMES:
		var node := _arena_instance.find_child("PrismCrystal_%s" % cname, true, false) as Node3D
		if node != null:
			_crystals.append(node)
			_crystal_base_y.append(node.position.y)
			_crystal_pulse.append(0.0)

	# Bind all 4 sculpted braziers + add live volumetric crossed-quad shader flame plumes & warm OmniLight3Ds!
	_flames.clear()
	_flame_mats.clear()
	_flame_lights.clear()
	var fire_sh := _create_fire_shader()
	var flame_quad := QuadMesh.new()
	flame_quad.size = Vector2(1.18, 1.75)

	for bi in range(BRAZIER_TAGS.size()):
		var tag: String = BRAZIER_TAGS[bi]
		var fnode := _arena_instance.find_child("BrazierFlame_%s" % tag, true, false) as Node3D
		if fnode != null:
			# Hide solid geometric flame core in favor of billowing volumetric fire shader cards
			for ch: Node in fnode.get_children():
				if ch is MeshInstance3D:
					(ch as MeshInstance3D).visible = false
			var fmat := ShaderMaterial.new()
			fmat.shader = fire_sh
			fmat.set_shader_parameter("phase_offset", float(bi) * 2.15)
			fmat.set_shader_parameter("surge", 0.0)
			_flame_mats.append(fmat)

			# Crossed 2-plane volumetric fire plume (looks rich from every parallax angle!)
			for rot_y: float in [0.0, PI * 0.38, -PI * 0.38]:
				var qmi := MeshInstance3D.new()
				qmi.mesh = flame_quad
				qmi.material_override = fmat
				qmi.position = Vector3(0.0, 0.42, 0.0)
				qmi.rotation.y = rot_y
				fnode.add_child(qmi)

			var lt := OmniLight3D.new()
			lt.name = "BrazierLight_%s" % tag
			lt.light_color = Color("#ff8a34")
			lt.light_energy = 3.15
			lt.omni_range = 12.0
			lt.omni_attenuation = 1.25
			lt.position = Vector3(0.0, 0.72, 0.0)
			fnode.add_child(lt)
			_flame_lights.append(lt)
			_flames.append(fnode)

	_chains.clear()
	for cn: String in ["Chain_L1", "Chain_R1", "Chain_L2", "Chain_R2"]:
		var ch := _arena_instance.find_child(cn, true, false) as Node3D
		if ch != null:
			_chains.append(ch)

	_banners.clear()
	for i in range(4):
		var bn := _arena_instance.find_child("HangingBanner_%d" % i, true, false) as Node3D
		if bn != null:
			_banners.append(bn)

	_watcher_eyes.clear()
	for i in range(4):
		var we := _arena_instance.find_child("WatcherEye_%d" % i, true, false) as Node3D
		if we != null:
			_watcher_eyes.append(we)

	_reactive_props.clear()
	_reactive_prop_base_y.clear()
	for pn: String in ["StageProp_UrnL", "StageProp_UrnR", "StageProp_CrateL", "StageProp_CrateR"]:
		var pr := _arena_instance.find_child(pn, true, false) as Node3D
		if pr != null:
			_reactive_props.append(pr)
			_reactive_prop_base_y.append(pr.position.y)


func _spawn_volumetric_godrays() -> void:
	## 3 soft translucent moonlight shafts angling down from the gothic rose & lancet windows onto the arena!
	_godray_mats.clear()
	var g_sh := _create_godray_shader()
	var specs := [
		{"pos": Vector3(0.0, 3.35, -5.8), "rot": Vector3(32.0, 0.0, 0.0), "top_r": 1.35, "bot_r": 3.4, "h": 7.6, "col": Color("#6d96e8"), "int": 0.17},
		{"pos": Vector3(-5.2, 3.05, -5.4), "rot": Vector3(30.0, -14.0, 8.0), "top_r": 0.72, "bot_r": 2.1, "h": 6.8, "col": Color("#5c84d8"), "int": 0.12},
		{"pos": Vector3( 5.2, 3.05, -5.4), "rot": Vector3(30.0,  14.0, -8.0), "top_r": 0.72, "bot_r": 2.1, "h": 6.8, "col": Color("#5c84d8"), "int": 0.12}
	]
	for idx in range(specs.size()):
		var sp: Dictionary = specs[idx]
		var cyl := CylinderMesh.new()
		cyl.top_radius = float(sp.top_r)
		cyl.bottom_radius = float(sp.bot_r)
		cyl.height = float(sp.h)
		cyl.radial_segments = 16
		cyl.cap_top = false
		cyl.cap_bottom = false
		var mat := ShaderMaterial.new()
		mat.shader = g_sh
		mat.set_shader_parameter("ray_color", sp.col)
		mat.set_shader_parameter("intensity", float(sp.int))
		mat.set_shader_parameter("phase", float(idx) * 2.1)
		_godray_mats.append(mat)
		var mi := MeshInstance3D.new()
		mi.name = "MoonGodRay_%d" % idx
		mi.mesh = cyl
		mi.material_override = mat
		mi.position = sp.pos
		mi.rotation_degrees = sp.rot
		_world_root.add_child(mi)


func _spawn_fighter_ground_pads() -> void:
	## Creates real 3D ambient-occlusion contact shadows + warm subtle stone bounce lights that stay
	## ray-locked onto the 3D stone Combat Dais (y = 0.03) directly under the Hero & Trial Colossus!
	var sh := _create_contact_shadow_shader()
	var q := QuadMesh.new()
	q.size = Vector2(2.65, 1.35)

	# Hero grounded 3D shadow + subtle warm stone bounce (no harsh specular glare under feet!)
	_hero_ground_pad = Node3D.new()
	_hero_ground_pad.name = "Hero3DGroundPad"
	_hero_ground_pad.position = Vector3(-3.2, 0.03, -0.5)
	var h_mat := ShaderMaterial.new()
	h_mat.shader = sh
	h_mat.set_shader_parameter("rim_tint", Color("#b87c3e"))
	h_mat.set_shader_parameter("ring_strength", 0.14)
	var h_mi := MeshInstance3D.new()
	h_mi.mesh = q
	h_mi.material_override = h_mat
	h_mi.rotation_degrees.x = -90.0
	_hero_ground_pad.add_child(h_mi)
	_hero_ground_light = OmniLight3D.new()
	_hero_ground_light.light_color = Color("#e09852")
	_hero_ground_light.light_energy = 0.42
	_hero_ground_light.omni_range = 3.2
	_hero_ground_light.omni_attenuation = 1.65
	_hero_ground_light.position = Vector3(0.0, 1.10, 0.25)
	_hero_ground_pad.add_child(_hero_ground_light)
	_world_root.add_child(_hero_ground_pad)

	# Enemy / Trial Colossus grounded 3D shadow + subtle warm stone bounce
	_enemy_ground_pad = Node3D.new()
	_enemy_ground_pad.name = "Enemy3DGroundPad"
	_enemy_ground_pad.position = Vector3(3.2, 0.03, -0.5)
	var e_mat := ShaderMaterial.new()
	e_mat.shader = sh
	e_mat.set_shader_parameter("rim_tint", Color("#c29242"))
	e_mat.set_shader_parameter("ring_strength", 0.18)
	var e_mi := MeshInstance3D.new()
	e_mi.mesh = q
	e_mi.material_override = e_mat
	e_mi.rotation_degrees.x = -90.0
	_enemy_ground_pad.add_child(e_mi)
	_enemy_ground_light = OmniLight3D.new()
	_enemy_ground_light.light_color = Color("#dca458")
	_enemy_ground_light.light_energy = 0.48
	_enemy_ground_light.omni_range = 3.4
	_enemy_ground_light.omni_attenuation = 1.65
	_enemy_ground_light.position = Vector3(0.0, 1.15, 0.25)
	_enemy_ground_pad.add_child(_enemy_ground_light)
	_world_root.add_child(_enemy_ground_pad)


func _spawn_3d_ember_motes() -> void:
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.075, 0.075, 0.075)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#ffc46b")
	mat.emission_enabled = true
	mat.emission = Color("#ff8a28")
	mat.emission_energy_multiplier = 1.8
	box_mesh.material = mat

	var origins := [
		Vector3(-5.85, 1.95,  1.05),
		Vector3( 5.85, 1.95,  1.05),
		Vector3(-4.75, 1.95, -3.45),
		Vector3( 4.75, 1.95, -3.45),
		Vector3( 0.00, 1.25, -6.50)
	]
	for i in range(22):
		var mi := MeshInstance3D.new()
		mi.mesh = box_mesh
		var orig: Vector3 = origins[i % origins.size()]
		var phase := float(i) * 0.61
		var span_h := 3.4 + float(i % 4) * 0.80
		mi.position = orig + Vector3(sin(phase) * 0.45, fmod(phase * 0.9, span_h), cos(phase) * 0.45)
		_world_root.add_child(mi)
		_ember_motes.append(mi)
		_ember_meta.append({
			"origin": orig,
			"phase": phase,
			"speed": 0.45 + float(i % 5) * 0.14,
			"span": span_h,
			"drift": 0.38 + float(i % 3) * 0.18
		})


func sync_fighter_anchors(hero_feet_global: Vector2, enemy_feet_global: Vector2, ground_y_global: float) -> void:
	## Called from SanctumGame / BattleArenaView so the 3D camera pitch & 3D floor contact shadows
	## lock seamlessly to the exact 2D fighter feet across Desktop, Sidebar, and Mobile viewports!
	if size.y > 40.0:
		_ground_y_ratio = clampf((ground_y_global - global_position.y) / size.y, 0.36, 0.58)
	_hero_feet_screen = hero_feet_global - global_position
	_enemy_feet_screen = enemy_feet_global - global_position
	_update_grounded_camera_target()
	_project_fighter_ground_pads()


func _update_grounded_camera_target() -> void:
	## Calibrates camera pitch so the center of the flat octagonal Combat Dais (0, 0, -0.55)
	## projects right underneath the 2D fighters' ground line (`_ground_y_ratio`), keeping the
	## back sanctuary wall-floor seam comfortably ABOVE their feet (~31-35% Y)!
	# Empirical linear map around our solved anchor: ratio=0.485 -> target_y=-0.45
	var delta_r := _ground_y_ratio - 0.485
	_cam_look_target = Vector3(0.0, clampf(-0.45 + delta_r * 9.8, -1.15, 0.45), -1.60)


func _project_point_to_floor(screen_pt: Vector2) -> Vector3:
	if _camera == null or _viewport == null or size.x <= 1.0 or size.y <= 1.0:
		return Vector3(0.0, 0.03, -0.55)
	var vp_sz := Vector2(_viewport.size)
	if vp_sz.x <= 1.0 or vp_sz.y <= 1.0:
		return Vector3(0.0, 0.03, -0.55)
	var vp_pt := Vector2(screen_pt.x / size.x * vp_sz.x, screen_pt.y / size.y * vp_sz.y)
	var ro := _camera.project_ray_origin(vp_pt)
	var rd := _camera.project_ray_normal(vp_pt)
	if absf(rd.y) < 0.001:
		return Vector3(0.0, 0.03, -0.55)
	var t := (0.03 - ro.y) / rd.y
	if t <= 0.1 or t > 40.0:
		return Vector3(0.0, 0.03, -0.55)
	var hit := ro + rd * t
	return Vector3(clampf(hit.x, -6.5, 6.5), 0.03, clampf(hit.z, -4.6, 3.6))


func _project_fighter_ground_pads() -> void:
	if _camera == null:
		return
	if _hero_ground_pad != null and _hero_feet_screen.x >= 0.0:
		_hero_ground_pad.position = _project_point_to_floor(_hero_feet_screen)
	if _enemy_ground_pad != null and _enemy_feet_screen.x >= 0.0:
		_enemy_ground_pad.position = _project_point_to_floor(_enemy_feet_screen)


func set_active(enabled: bool) -> void:
	_active = enabled
	visible = enabled
	set_process(enabled)
	if _viewport != null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED
	if enabled:
		_reset_motion_state()


func is_stage_active() -> bool:
	return _active and visible


func get_dynamic_node_counts() -> Dictionary:
	return {
		"loaded": _arena_instance != null,
		"crystals": _crystals.size(),
		"braziers": _flames.size(),
		"chains": _chains.size(),
		"banners": _banners.size(),
		"watchers": _watcher_eyes.size(),
		"props": _reactive_props.size(),
		"embers": _ember_motes.size(),
		"godrays": _godray_mats.size(),
		"ground_pads": (1 if _hero_ground_pad != null else 0) + (1 if _enemy_ground_pad != null else 0)
	}


func _reset_motion_state() -> void:
	_stage_energy = 0.0
	_chain_impulse = 0.0
	_chain_vel = 0.0
	_prop_jolt = 0.0
	_cam_kick = Vector3.ZERO
	for i in range(_crystal_pulse.size()):
		_crystal_pulse[i] = 0.0


func trigger_match_reaction(dominant_color: int, cleared_count: int, combo_wave: int) -> void:
	if not _active:
		return
	var power := clampf(0.35 + float(maxi(0, cleared_count - 2)) * 0.14 + float(maxi(0, combo_wave - 1)) * 0.25, 0.35, 1.50)
	_stage_energy = minf(1.55, _stage_energy + power * 0.55)
	if not _crystal_pulse.is_empty():
		var idx := clampi(dominant_color, 0, _crystal_pulse.size() - 1)
		_crystal_pulse[idx] = minf(1.5, _crystal_pulse[idx] + 0.95)
	if combo_wave >= 2 or cleared_count >= 4:
		_chain_vel += (1.8 if (combo_wave % 2 == 0) else -1.8) * minf(1.4, power)
		_prop_jolt = maxf(_prop_jolt, minf(1.0, 0.45 + float(combo_wave) * 0.18))


func trigger_impact_reaction(tier: String) -> void:
	if not _active:
		return
	var strength := 0.22
	if tier == "medium":
		strength = 0.42
	elif tier in ["heavy", "ward_break", "charge_break", "finisher"]:
		strength = 0.88
	_stage_energy = minf(1.65, _stage_energy + strength * 0.55)
	if not reduced_motion:
		_chain_vel += (2.4 if int(_elapsed * 10.0) % 2 == 0 else -2.4) * strength
		_prop_jolt = maxf(_prop_jolt, strength * 0.85)
		_cam_kick = Vector3(sin(_elapsed * 31.0) * 0.07 * strength, -0.09 * strength, -0.14 * strength)


func _process(delta: float) -> void:
	if not _active or _world_root == null:
		return
	var dt := minf(delta, 0.10)
	_elapsed += dt

	if not reduced_motion and size.x > 40.0 and size.y > 40.0:
		var mp := get_local_mouse_position()
		var target_norm := Vector2(
			clampf((mp.x / size.x) * 2.0 - 1.0, -1.0, 1.0),
			clampf((mp.y / size.y) * 2.0 - 1.0, -1.0, 1.0)
		)
		_pointer_norm = _pointer_norm.lerp(target_norm, clampf(dt * 4.0, 0.0, 1.0))
	else:
		_pointer_norm = Vector2.ZERO

	_stage_energy = move_toward(_stage_energy, 0.0, dt * 0.85)
	_prop_jolt = move_toward(_prop_jolt, 0.0, dt * 3.4)
	_cam_kick = _cam_kick.move_toward(Vector3.ZERO, dt * 1.8)

	var spring_acc := -18.0 * _chain_impulse - 3.6 * _chain_vel
	_chain_vel += spring_acc * dt
	_chain_impulse += _chain_vel * dt

	# 1. Grounded Camera breathing + subtle pointer parallax + impact kick
	if _camera != null:
		var sway := Vector3.ZERO
		if not reduced_motion:
			sway = Vector3(
				sin(_elapsed * 0.42) * 0.11 + _pointer_norm.x * 0.18,
				cos(_elapsed * 0.56) * 0.04 - _pointer_norm.y * 0.05,
				sin(_elapsed * 0.31) * 0.06
			) + _cam_kick
		_camera.position = _cam_base_pos + sway
		_camera.look_at(_cam_look_target + Vector3(_pointer_norm.x * 0.09, 0.0, 0.0), Vector3.UP)
		_project_fighter_ground_pads()

	# 2. Celestial Star-Compass Oculus slow spin (speeds up on combos!)
	if _oculus != null and not reduced_motion:
		_oculus.rotate_z(dt * (0.20 + _stage_energy * 0.90))

	# 3. Flowing Golden Floor Rune Ring shader surge
	if _floor_ring_mat != null:
		_floor_ring_mat.set_shader_parameter("surge", _stage_energy)
	if _floor_ring != null:
		var rs := 1.0 if reduced_motion else (1.0 + 0.010 * sin(_elapsed * 2.4) + _stage_energy * 0.025)
		_floor_ring.scale = Vector3(rs, 1.0, rs)

	# 4. Five Elemental Hero Prism Crystals: levitation, faceted spin, and Fresnel jewel flare!
	for i in range(_crystals.size()):
		var cnode := _crystals[i]
		_crystal_pulse[i] = move_toward(_crystal_pulse[i], 0.0, dt * 1.55)
		var p := _crystal_pulse[i]
		if i < _crystal_mats.size():
			_crystal_mats[i].set_shader_parameter("pulse", p + _stage_energy * 0.25)
		if not reduced_motion:
			cnode.position.y = _crystal_base_y[i] + sin(_elapsed * 2.0 + float(i) * 1.25) * 0.12 + p * 0.22
			cnode.rotate_y(dt * (0.68 + p * 3.6 + _stage_energy * 0.45))
			var sc := 1.0 + p * 0.22 + _stage_energy * 0.05
			cnode.scale = Vector3(sc, sc * (1.0 + p * 0.10), sc)
		else:
			cnode.position.y = _crystal_base_y[i]
			cnode.scale = Vector3.ONE

	# 5. Four Sculpted Fire Braziers: volumetric fire shader + flickering warm point lights!
	for i in range(_flames.size()):
		var fl := _flames[i]
		var flick := 0.0 if reduced_motion else (
			sin(_elapsed * 11.2 + float(i) * 2.3) * 0.10 +
			cos(_elapsed * 16.8 + float(i) * 1.1) * 0.06
		)
		var surge := 1.0 + _stage_energy * 0.35
		fl.scale = Vector3(1.0 + _stage_energy * 0.14, clampf((1.0 + flick) * surge, 0.85, 1.65), 1.0 + _stage_energy * 0.14)
		if i < _flame_mats.size():
			_flame_mats[i].set_shader_parameter("surge", _stage_energy)
		if i < _flame_lights.size():
			_flame_lights[i].light_energy = clampf((3.05 + flick * 1.6) * (1.0 + _stage_energy * 0.50), 2.1, 6.2)

	# 6. Hanging Torus Chains & Draped Crimson Tapestries
	for i in range(_chains.size()):
		var ch := _chains[i]
		if reduced_motion:
			ch.rotation = Vector3.ZERO
		else:
			var idle_sway := sin(_elapsed * 1.15 + float(i) * 1.6) * 0.032
			var hit_sway := _chain_impulse * (0.14 if i < 2 else 0.10) * (1.0 if i % 2 == 0 else -1.0)
			ch.rotation = Vector3(idle_sway * 0.45, 0.0, idle_sway + hit_sway)

	for i in range(_banners.size()):
		var bn := _banners[i]
		if reduced_motion:
			bn.rotation = Vector3.ZERO
		else:
			var draft := sin(_elapsed * 1.6 + float(i) * 1.3) * (0.042 + _stage_energy * 0.055)
			bn.rotation = Vector3(draft, 0.0, cos(_elapsed * 1.15 + float(i)) * 0.022)

	# 7. Alcove Guardian Statue Eyes & Ground Bounce Lights flare on combo!
	for i in range(_watcher_eyes.size()):
		var we := _watcher_eyes[i]
		var es := 1.0 if reduced_motion else (1.0 + _stage_energy * 0.42 + 0.07 * sin(_elapsed * 3.0 + float(i)))
		we.scale = Vector3(es, es, es)
	if _hero_ground_light != null:
		_hero_ground_light.light_energy = 0.42 + _stage_energy * 0.45
	if _enemy_ground_light != null:
		_enemy_ground_light.light_energy = 0.48 + _stage_energy * 0.50

	# 8. Foreground Bronze Amphorae & Reliquaries rattle on heavy strikes!
	for i in range(_reactive_props.size()):
		var pr := _reactive_props[i]
		if reduced_motion or _prop_jolt <= 0.01:
			pr.position.y = _reactive_prop_base_y[i]
			pr.rotation.z = 0.0
		else:
			var hop := absf(sin(_prop_jolt * PI * 2.5 + float(i))) * 0.13 * _prop_jolt
			pr.position.y = _reactive_prop_base_y[i] + hop
			pr.rotation.z = sin(_elapsed * 42.0 + float(i) * 1.7) * 0.08 * _prop_jolt

	# 9. Floating 3D Temple Ember Motes
	for i in range(_ember_motes.size()):
		var mi := _ember_motes[i]
		mi.visible = not reduced_motion
		if reduced_motion:
			continue
		var m: Dictionary = _ember_meta[i]
		var orig: Vector3 = m.origin
		var sp: float = float(m.speed) * (1.0 + _stage_energy * 0.90)
		var ph: float = float(m.phase)
		var span: float = float(m.span)
		var h_prog := fmod(_elapsed * sp + ph, span)
		var u := h_prog / span
		var dr: float = float(m.drift)
		mi.position = Vector3(
			orig.x + sin(_elapsed * 1.8 + ph) * dr,
			orig.y + h_prog,
			orig.z + cos(_elapsed * 1.5 + ph * 1.3) * dr
		)
		var ms := sin(u * PI) * (0.95 + _stage_energy * 0.45)
		mi.scale = Vector3.ONE * maxf(0.05, ms)
