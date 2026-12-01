shader_type canvas_item;
render_mode unshaded;

#include "res://scripts/jelly_optics.gdshaderinc"

// RGB is the acquired painted surface with edge bleed. Alpha stores the
// signed distance to that artwork's silhouette, not a replacement shape.
uniform sampler2D material_a : source_color, filter_linear, repeat_disable;
uniform sampler2D material_b : source_color, filter_linear, repeat_disable;
uniform vec2 canvas_size = vec2(200.0);
uniform vec4 body_a = vec4(70.0, 100.0, 100.0, 100.0);
uniform vec4 body_b = vec4(130.0, 100.0, 100.0, 100.0);
uniform float neck = 10.0;
uniform float flow = 0.0;
uniform float mixing = 0.0;
uniform float charge = 0.0;
uniform float swirl_amount = 0.0;
uniform float merge_tier = 0.0;
uniform float impact_flash = 0.0;
uniform vec3 impact_tint : source_color = vec3(1.0, 0.995, 0.95);
uniform float opacity = 1.0;
uniform float palette_hue_a = -1.0;
uniform float palette_hue_b = -1.0;
uniform int contact_kind = 0;
uniform vec2 contact_direction = vec2(0.0);
uniform float contact_strength = 0.0;

vec3 palette(vec3 paint, float hue_value) {
	return jelly_candy_palette(paint, hue_value);
}

vec2 body_uv(vec2 point, vec4 body) {
	bool matching = contact_kind == 2;
	vec2 pull = contact_direction * body.zw * contact_strength * (matching ? 0.035 : -0.16);
	vec2 stretch = vec2(1.0) + (abs(contact_direction) * 2.0 - vec2(1.0)) * contact_strength * (matching ? 0.08 : -0.10);
	vec2 uv = (point - body.xy - pull) / (body.zw * stretch) + vec2(0.5);
	// A traveling pressure ripple bends the painted contour and highlights.
	uv.x += sin(uv.y * 6.28318 + flow * 6.2) * sin(flow * 3.14159) * 0.018;
	return uv;
}

float body_distance(sampler2D image, vec2 point, vec4 body) {
	vec2 uv = body_uv(point, body);
	vec2 bounded = clamp(uv, vec2(0.0), vec2(1.0));
	float distance = (texture(image, bounded).a - 0.5) * 0.4 * min(body.z, body.w);
	return distance + length((uv - bounded) * body.zw);
}

vec2 union_distance(vec2 point) {
	float a = body_distance(material_a, point, body_a);
	float b = body_distance(material_b, point, body_b);
	float h = clamp(0.5 + 0.5 * (b - a) / max(neck, 0.01), 0.0, 1.0);
	return vec2(mix(b, a, h) - neck * h * (1.0 - h), h);
}

void fragment() {
	vec2 point = UV * canvas_size;
	vec2 field = union_distance(point);
	float aa = max(fwidth(field.x), 0.65);
	float alpha = 1.0 - smoothstep(-aa, aa, field.x);
	if (alpha <= 0.0) {
		discard;
	}
	vec3 a = texture(material_a, clamp(body_uv(point, body_a), vec2(0.0), vec2(1.0))).rgb;
	vec3 b = texture(material_b, clamp(body_uv(point, body_b), vec2(0.0), vec2(1.0))).rgb;
	a = palette(a, palette_hue_a);
	b = palette(b, palette_hue_b);
	float unit = min(body_b.z, body_b.w);
	vec2 mid = mix(body_a.xy, body_b.xy, 0.5);
	vec2 local = (point - mid) / max(body_b.zw, vec2(1.0));
	// Nintendo syrup swirl marble mixing across the liquid bridge before settling cleanly.
	float r = length(local);
	float theta = atan(local.y, local.x);
	float ribbon = sin(theta * 2.0 + r * 7.5 - flow * 12.5) * 0.5 + 0.5;
	float swirl_mask = smoothstep(0.0, 0.45, swirl_amount) * (1.0 - smoothstep(0.55, 1.0, mixing));
	float mix_weight = clamp(field.y * (1.0 - mixing) + (ribbon - 0.5) * swirl_mask * 0.48, 0.0, 1.0);
	vec3 paint = mix(b, a, mix_weight);
	float epsilon = max(0.8, unit * 0.012);
	vec2 normal = vec2(
		union_distance(point + vec2(epsilon, 0.0)).x - union_distance(point - vec2(epsilon, 0.0)).x,
		union_distance(point + vec2(0.0, epsilon)).x - union_distance(point - vec2(0.0, epsilon)).x
	) / (epsilon * 2.0);
	float depth_norm = -field.x / max(unit, 1.0);
	paint = jelly_light_ex(paint, depth_norm, normal, local, sin(flow * 6.28318) * 0.45, merge_tier, charge * 0.28);
	// Luminous syrup-bridge highlight right along the stretched neck seam.
	float neck_bridge = 4.0 * field.y * (1.0 - field.y);
	float bridge_glow = neck_bridge * smoothstep(0.02, 0.16, neck / max(unit, 1.0)) * (1.0 - mixing);
	paint = mix(paint, vec3(1.0, 0.992, 0.92), bridge_glow * 0.34);
	float edge = 1.0 - smoothstep(0.0, unit * 0.105, -field.x);
	if (contact_kind > 0) {
		vec3 rim = contact_kind == 2 ? vec3(0.14, 0.52, 0.42) : vec3(1.0, 0.957, 0.831);
		paint = mix(paint, rim, edge * (contact_kind == 2 ? 0.85 : 0.6));
	}
	float sheen = exp(-pow((local.x + 0.23 - flow * 0.14) / 0.075, 2.0)
		- pow((local.y + 0.18) / 0.18, 2.0));
	paint = mix(paint, vec3(1.0, 0.995, 0.94), sheen * charge * 0.42);
	paint += vec3(0.06, 0.10, 0.07) * charge * (1.0 - edge);
	if (impact_flash > 0.0) {
		float f = clamp(impact_flash, 0.0, 1.0);
		paint = mix(paint, impact_tint, pow(f, 0.68) * (0.86 + edge * 0.14));
	}
	COLOR = vec4(paint, alpha * opacity);
}
