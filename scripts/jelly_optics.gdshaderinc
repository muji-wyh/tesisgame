// Shared Nintendo-inspired candy-glaze daylight response for acquired jelly paint.
// Distance is measured inward from the real silhouette in units of the smaller body dimension.
// Preserves crisp source alpha coverage and keeps the broad center calm for letters and pictures.
vec3 jelly_hue_color(float hue_value) {
	return clamp(abs(fract(vec3(hue_value) + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

// Kirby-style hue-shifted candy remapping: bright peaks lean warm cream instead of washed-out
// white, while shadows shift along the color wheel into rich juicy tones instead of dull gray.
vec3 jelly_candy_palette(vec3 paint, float hue_value) {
	if (hue_value < 0.0) { return paint; }
	float high = max(max(paint.r, paint.g), paint.b);
	float low = min(min(paint.r, paint.g), paint.b);
	float lum = dot(paint, vec3(0.299, 0.587, 0.114));
	// Warm colors (red/orange/yellow) shift shadows slightly cooler toward berry;
	// cool colors (mint/sky/indigo) deepen slightly toward cobalt/violet.
	float shadow_shift = (hue_value < 0.22 || hue_value > 0.82) ? -0.055 : 0.050;
	float highlight_shift = (hue_value < 0.22 || hue_value > 0.82) ? 0.028 : -0.025;
	float dark_factor = smoothstep(0.68, 0.28, lum);
	float bright_factor = smoothstep(0.72, 0.96, lum);
	float shifted_hue = fract(hue_value + shadow_shift * dark_factor + highlight_shift * bright_factor);
	vec3 base_hue = jelly_hue_color(shifted_hue);
	// Slightly enrich saturation on the shaded perimeter while preserving pale creamy centers.
	float sat_lift = dark_factor * 0.10;
	vec3 juicy_low = mix(vec3(low), base_hue * max(low * 0.88, 0.06), sat_lift);
	vec3 color = mix(juicy_low, vec3(high), base_hue);
	// Subtle warm cream lift on the brightest painted glints.
	color = mix(color, vec3(1.0, 0.992, 0.955), bright_factor * 0.16);
	return color;
}

vec3 jelly_light_ex(vec3 paint, float depth, vec2 gradient, vec2 local_uv, float glaze_shift, float merge_tier, float pressure_glow) {
	vec2 normal = gradient / max(length(gradient), 0.0001);
	float d = max(depth, 0.0);
	float edge = 1.0 - smoothstep(0.0, 0.115, d);
	float rim_band = 1.0 - smoothstep(0.0, 0.036, d);
	float upper = max(0.0, dot(normal, normalize(vec2(-0.52, -0.85))));
	float lower = max(0.0, dot(normal, normalize(vec2(0.36, 0.93))));

	// 1. Thick translucent candy wall: rich saturated jelly edge (never muddy gray).
	vec3 deep_wall = paint * paint * 0.88 + paint * 0.18;
	paint = mix(paint, deep_wall, rim_band * (0.28 + lower * 0.22));
	paint *= 1.0 - lower * edge * 0.12;

	// 2. Subsurface caustic belly: daylight passes through the top crown and pools
	// in a warm luminous crescent along the lower inner shoulder.
	float belly_band = smoothstep(0.012, 0.044, d) * (1.0 - smoothstep(0.056, 0.145, d));
	float caustic = pow(lower, 1.35) * belly_band;
	vec3 caustic_tint = mix(paint * 1.18 + vec3(0.14, 0.11, 0.05), vec3(1.0, 0.985, 0.90), 0.52);
	paint = mix(paint, clamp(caustic_tint, vec3(0.0), vec3(1.0)), caustic * 0.42);

	// 3. Upper wet meniscus rim following the real SDF curvature.
	float meniscus = smoothstep(0.004, 0.016, d) * (1.0 - smoothstep(0.018, 0.052, d));
	paint = mix(paint, vec3(1.0, 0.996, 0.965), pow(upper, 2.2) * meniscus * 0.46);

	// 4. Kirby-style crisp candy glaze specular pill + dew pinpoint (slides smoothly with glaze_shift).
	vec2 shifted = local_uv - vec2(glaze_shift * 0.075, abs(glaze_shift) * 0.025);
	// Angled glossy capsule on the upper-left shoulder, strictly outside the central reading zone.
	vec2 p_pill = shifted - vec2(-0.24, -0.27);
	float c_a = 0.82;
	float s_a = -0.57;
	vec2 r_pill = vec2(p_pill.x * c_a - p_pill.y * s_a, p_pill.x * s_a + p_pill.y * c_a);
	float pill_dist = length(vec2(r_pill.x / 0.105, r_pill.y / 0.044));
	float spec_pill = (1.0 - smoothstep(0.55, 1.08, pill_dist)) * smoothstep(0.006, 0.032, d);
	// Companion dew pinpoint right beside the main candy highlight.
	float dot_dist = length((shifted - vec2(-0.105, -0.325)) / vec2(0.030, 0.026));
	float spec_dot = (1.0 - smoothstep(0.50, 1.05, dot_dist)) * smoothstep(0.006, 0.028, d);
	float glaze_mask = clamp(spec_pill * 0.56 + spec_dot * 0.50, 0.0, 0.68);
	paint = mix(paint, vec3(1.0, 0.998, 0.975), glaze_mask);

	// 5. Merged tier material evolution (Lv1-3 fruit gel -> Lv4-6 iridescent crystal -> Lv7-9 star sugar).
	if (merge_tier >= 3.5) {
		float crystal = clamp((merge_tier - 3.0) / 3.0, 0.0, 1.0);
		float irid_phase = fract(atan(normal.y, normal.x) / 6.2831853 + 0.35 + glaze_shift * 0.35);
		vec3 irid = mix(vec3(1.0, 0.98, 0.92), jelly_hue_color(irid_phase), 0.45);
		float irid_band = smoothstep(0.008, 0.028, d) * (1.0 - smoothstep(0.032, 0.082, d));
		paint = mix(paint, irid, irid_band * crystal * 0.28);
	}
	if (merge_tier >= 6.5) {
		float star_sugar = clamp((merge_tier - 6.0) / 3.0, 0.0, 1.0);
		float gold_rim = smoothstep(0.004, 0.022, d) * (1.0 - smoothstep(0.024, 0.064, d));
		paint = mix(paint, vec3(1.0, 0.96, 0.78), gold_rim * star_sugar * (0.28 + upper * 0.26));
	}

	// 6. Pressurized collection inflation glow: swells warm luminance inside the candy skin right before pop.
	if (pressure_glow > 0.001) {
		float pg = clamp(pressure_glow, 0.0, 1.0);
		float core = smoothstep(0.015, 0.14, d);
		paint = mix(paint, vec3(1.0, 0.99, 0.88), pg * (0.22 + core * 0.36 + glaze_mask * 0.35));
	}
	return paint;
}

vec3 jelly_light(vec3 paint, float depth, vec2 gradient) {
	return jelly_light_ex(paint, depth, gradient, vec2(0.0), 0.0, 0.0, 0.0);
}

vec3 jelly_source_light_ex(vec3 paint, sampler2D shape, vec2 uv, vec2 extent, float glaze_shift, float merge_tier, float pressure_glow) {
	// All four acquired skins have identical alpha. Only the distance channel
	// is read here, after the skin's deformation and gameplay hue remapping.
	float depth = (0.5 - texture(shape, uv).a) * 0.4;
	vec2 step_uv = vec2(0.009375);
	vec2 aspect = max(extent, vec2(1.0));
	vec2 gradient = vec2(
		texture(shape, uv + vec2(step_uv.x, 0.0)).a - texture(shape, uv - vec2(step_uv.x, 0.0)).a,
		texture(shape, uv + vec2(0.0, step_uv.y)).a - texture(shape, uv - vec2(0.0, step_uv.y)).a
	) * min(aspect.x, aspect.y) / aspect;
	return jelly_light_ex(paint, depth, gradient, uv - vec2(0.5), glaze_shift, merge_tier, pressure_glow);
}

vec3 jelly_source_light(vec3 paint, sampler2D shape, vec2 uv, vec2 extent) {
	return jelly_source_light_ex(paint, shape, uv, extent, 0.0, 0.0, 0.0);
}
