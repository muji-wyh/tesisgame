shader_type canvas_item;
render_mode unshaded;

#include "res://scripts/jelly_optics.gdshaderinc"

uniform sampler2D shape_sdf : filter_linear, repeat_disable;
uniform vec2 surface_size = vec2(100.0);

uniform float bend = 0.0;
uniform float beat = 0.0;
uniform vec2 wobble_shear = vec2(0.0);
uniform float glaze_shift = 0.0;
uniform float merge_tier = 0.0;
uniform float pressure_glow = 0.0;
uniform float preview_pressure = 0.0;
uniform float preview_sway = 0.0;
uniform float preview_pull = 0.0;
uniform vec4 rim_color : source_color = vec4(0.21, 0.49, 0.44, 1.0);
uniform float rim_strength = 0.0;
uniform float rim_width = 1.0;
uniform float rim_uv = 0.025;
uniform vec2 contact_direction = vec2(0.0);
uniform float contact_strength = 0.0;
uniform bool contact_match = false;
uniform float palette_hue = -1.0;
uniform float completion_strength = 0.0;
uniform float completion_glint = -2.0;
uniform float impact_flash = 0.0;
uniform vec3 impact_tint : source_color = vec3(1.0, 0.995, 0.94);
varying vec4 gel_modulate;

vec3 palette(vec3 paint) {
	return jelly_candy_palette(paint, palette_hue);
}

float skin_depth(vec2 at) {
	vec2 bounded = clamp(at, vec2(0.0), vec2(1.0));
	// Continue the distance beyond the texture margin so light cannot end in a box.
	return (0.5 - texture(shape_sdf, bounded).a) * 0.4 - length(at - bounded);
}

void vertex() {
	// Pad only the matching light; inverse UV mapping keeps the painted body fixed.
	float glow = smoothstep(0.35, 0.7, completion_strength);
	VERTEX = (VERTEX - surface_size * 0.5) * (1.0 + glow * 0.32) + surface_size * 0.5;
	// Extend the skin mesh, not its UV bounds, so the hanging belly cannot clip.
	// The learning face and input rectangle are separate, stationary controls.
	VERTEX.y *= 1.0 + preview_pull;
	gel_modulate = COLOR;
}

void fragment() {
	float glow = smoothstep(0.35, 0.7, completion_strength);
	vec2 skin_uv = (UV - vec2(0.5)) * (1.0 + glow * 0.32) + vec2(0.5);
	vec2 sample_uv = skin_uv;
	// Foot-planted top-heavy pudding shear: base stays anchored while the crown whips elastically.
	if (wobble_shear.x != 0.0 || wobble_shear.y != 0.0) {
		float h = clamp((0.890625 - skin_uv.y) / 0.784375, 0.0, 1.0);
		float h2 = h * h;
		sample_uv.x -= wobble_shear.x * h2;
		// Subtle volume-preserving waist counter-bulge during vertical bounce ripple.
		float waist = sin(h * 3.14159265);
		sample_uv.x = 0.5 + (sample_uv.x - 0.5) / (1.0 + wobble_shear.y * waist * 0.55);
		sample_uv.y += wobble_shear.y * waist * 0.024;
	}
	// Uniform zero-strength effects leave the acquired paint unchanged.
	if (bend != 0.0) {
		float h_b = clamp((0.890625 - skin_uv.y) / 0.784375, 0.0, 1.0);
		sample_uv.x += sin(h_b * 3.14159265) * sin(beat + h_b * 3.14159265) * bend * (0.45 + 0.75 * h_b);
		sample_uv.y += sin(skin_uv.x * 3.14159265) * cos(beat + skin_uv.x * 3.14159265) * bend * 0.50;
	}
	if (preview_pressure != 0.0 || preview_sway != 0.0 || preview_pull != 0.0) {
		// The crown resists while gravity stretches the acquired lower lobe.
		// A pinched shoulder preserves volume as the skin extends downwards.
		float height = clamp((0.890625 - skin_uv.y) / 0.784375, 0.0, 1.0);
		// Keep lateral pressure inside the acquired texture's transparent margin.
		float bulge = sin(height * 3.14159265) * preview_pressure * 0.28;
		sample_uv.x = 0.5 + (sample_uv.x - 0.5) / (1.0 + bulge - preview_pull * smoothstep(0.15, 0.9, height) * 0.42);
		sample_uv.x -= preview_sway * height * height;
		sample_uv.y -= preview_pressure * 0.784375 * pow(height, 1.35);
	}
	vec2 local = skin_uv - vec2(0.5);
	if (contact_strength != 0.0) {
		float perp = dot(local, vec2(-contact_direction.y, contact_direction.x));
		float along = dot(local, contact_direction);
		float pressure = exp(-pow(perp * 3.6, 2.0));
		// On valid match, form a soft liquid-meniscus kiss bulge toward the partner edge.
		float kiss_face = contact_match ? smoothstep(-0.08, 0.36, along) : 1.0;
		sample_uv -= contact_direction * pressure * kiss_face * contact_strength * (contact_match ? 0.044 : -0.024);
	}
	vec4 gel = texture(TEXTURE, clamp(sample_uv, vec2(0.0), vec2(1.0)));
	gel.rgb = palette(gel.rgb);
	float live_glaze = glaze_shift + wobble_shear.x * 4.2 + sin(beat) * bend * 4.0;
	gel.rgb = jelly_source_light_ex(gel.rgb, shape_sdf, sample_uv, surface_size, live_glaze, merge_tier, pressure_glow);
	if (completion_strength != 0.0) {
		// A soft sweep lights the acquired paint without moving the learning label.
		float sweep = 1.0 - smoothstep(0.02, 0.18, abs(sample_uv.x * 0.7 + sample_uv.y * 0.3 - completion_glint));
		float illumination = mix(0.12 + sweep * 0.42, 0.025 + sweep * 0.52, glow);
		vec3 sheen_color = mix(vec3(1.0, 0.995, 0.89), vec3(0.98, 1.0, 1.0), glow);
		gel.rgb = mix(gel.rgb, sheen_color, completion_strength * illumination);
	}
	float light_alpha = 0.0;
	vec3 light_color = vec3(0.0);
	if (glow > 0.0) {
		// Light enters the wet crown and passes through the colored lower shoulder.
		float depth = skin_depth(sample_uv);
		vec2 step_uv = vec2(0.009375);
		vec2 gradient = vec2(
			skin_depth(sample_uv - vec2(step_uv.x, 0.0)) - skin_depth(sample_uv + vec2(step_uv.x, 0.0)),
			skin_depth(sample_uv - vec2(0.0, step_uv.y)) - skin_depth(sample_uv + vec2(0.0, step_uv.y))
		) / max(surface_size, vec2(1.0));
		vec2 normal = gradient / max(length(gradient), 0.000001);
		float crown = pow(max(0.0, dot(normal, normalize(vec2(-0.55, -0.85)))), 1.6);
		float shoulder = pow(max(0.0, dot(normal, normalize(vec2(0.40, 0.92)))), 1.4);
		float wet_edge = 1.0 - smoothstep(0.004, 0.052, max(depth, 0.0));
		float transmission = smoothstep(0.0, 0.018, depth) * (1.0 - smoothstep(0.028, 0.105, depth));
		gel.rgb = mix(gel.rgb, vec3(0.98, 1.0, 1.0), glow * (wet_edge * crown * 0.78 + transmission * shoulder * 0.4));
		vec3 tint = palette(texture(TEXTURE, vec2(0.5, 0.62)).rgb);
		light_color = mix(tint, vec3(0.94, 1.0, 1.0), 0.25 + crown * 0.4);
		float distance = max(0.0, -depth);
		// Uneven, directional spill avoids a uniform frame around the jelly.
		light_alpha = exp(-pow(distance / 0.08, 2.0)) * (1.0 - smoothstep(0.1, 0.15, distance))
			* (crown * 0.95 + shoulder * 0.62) * glow * 0.42;
	}
	if (contact_strength != 0.0) {
		// Gather a glossy highlight bead toward the contacting seam on match.
		vec2 gleam_center = contact_match ? (contact_direction * 0.22) : vec2(-0.22, -0.14);
		float gleam = exp(-pow((local.x - gleam_center.x) * 11.0, 2.0) - pow((local.y - gleam_center.y) * 5.5, 2.0));
		gel.rgb = mix(gel.rgb, vec3(1.0, 0.995, 0.94), gleam * contact_strength * (contact_match ? 0.42 : 0.28));
	}
	if (rim_strength > 0.0) {
		// Both edges follow the acquired artwork and deform with its gel surface.
		float outer = 0.0;
		float keyline = 0.0;
		for (int i = 0; i < 8; i++) {
			float angle = float(i) * 0.78539816;
			vec2 offset = vec2(cos(angle), sin(angle)) * rim_uv * rim_width;
			outer = max(outer, texture(TEXTURE, sample_uv + offset).a);
			keyline = max(keyline, texture(TEXTURE, sample_uv + offset * 0.36).a);
		}
		float rim = max(0.0, outer - gel.a) * rim_strength;
		float light = max(0.0, keyline - gel.a) * rim_strength;
		float alpha = gel.a + rim;
		vec3 ink = mix(rim_color.rgb, vec3(1.0, 0.99, 0.94), clamp(light / max(rim, 0.001), 0.0, 1.0));
		gel = vec4((gel.rgb * gel.a + ink * rim) / max(alpha, 0.001), alpha);
	}
	if (glow > 0.0) {
		float bloom = light_alpha * (1.0 - gel.a);
		float alpha = gel.a + bloom;
		gel = vec4((gel.rgb * gel.a + light_color * bloom) / max(alpha, 0.001), alpha);
	}
	if (impact_flash > 0.0) {
		float f = clamp(impact_flash, 0.0, 1.0);
		// Crisp Nintendo hit-frame: near-pure white/gold silhouette at f=1.0 with
		// a luminous core lift so impacts pop immediately on every hue.
		gel.rgb = mix(gel.rgb, impact_tint, pow(f, 0.72) * 0.92);
	}
	COLOR = gel * gel_modulate;
}
