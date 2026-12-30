shader_type canvas_item;

uniform float fill_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float ghost_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float segments : hint_range(1.0, 20.0) = 10.0;
uniform float is_low : hint_range(0.0, 1.0) = 0.0;
uniform float reduced_motion : hint_range(0.0, 1.0) = 0.0;
uniform vec4 fill_top : source_color = vec4(0.45, 0.90, 0.44, 1.0);
uniform vec4 fill_bot : source_color = vec4(0.14, 0.56, 0.24, 1.0);
uniform vec4 low_top : source_color = vec4(0.95, 0.36, 0.34, 1.0);
uniform vec4 low_bot : source_color = vec4(0.58, 0.12, 0.16, 1.0);
uniform vec4 bg_col : source_color = vec4(0.11, 0.08, 0.14, 1.0);
uniform vec4 ghost_col : source_color = vec4(0.96, 0.86, 0.58, 0.90);

void fragment() {
	vec2 uv = UV;
	// Subtle stepped pixel-crystal segment grid
	float seg_pos = fract(uv.x * segments);
	bool is_divider = (segments > 1.5) && (seg_pos < 0.07 || seg_pos > 0.93);

	vec4 col = bg_col;
	if (uv.x <= fill_ratio) {
		vec4 c_top = mix(fill_top, low_top, is_low);
		vec4 c_bot = mix(fill_bot, low_bot, is_low);
		// Beveled crystal lighting: bright specular top lip, rich mid crystal, deep shaded bottom
		col = mix(c_top, c_bot, smoothstep(0.15, 0.90, uv.y));
		if (uv.y < 0.22) {
			col.rgb += vec3(0.16, 0.18, 0.14);
		} else if (uv.y > 0.80) {
			col.rgb *= 0.72;
		}
		// Living diagonal specular sheen gliding across filled HP every 3.2s
		if (reduced_motion < 0.5) {
			float cycle = mod(TIME * 0.55, 2.8);
			float diag = uv.x + uv.y * 0.18;
			float sheen = smoothstep(0.10, 0.0, abs(diag - cycle));
			col.rgb += vec3(0.24, 0.26, 0.20) * sheen;
			// Gentle crimson heartbeat pulse when low HP
			if (is_low > 0.5) {
				float pulse = 0.5 + 0.5 * sin(TIME * 6.5);
				col.rgb += vec3(0.18, 0.04, 0.04) * pulse;
			}
		}
		if (is_divider) {
			col.rgb *= 0.42;
		}
		// Subtle left-end orb bleed from the inlaid crest gem/orb
		if (uv.x < 0.12) {
			float orb_bleed = smoothstep(0.12, 0.0, uv.x);
			col.rgb += c_top.rgb * 0.30 * orb_bleed;
		}
		// Crisp 1px bright liquid-meniscus glow at the leading edge of the fill
		if (fill_ratio > 0.02 && fill_ratio < 0.995 && abs(uv.x - fill_ratio) < 0.025) {
			float edge_t = 1.0 - (abs(uv.x - fill_ratio) / 0.025);
			vec3 meniscus_tint = mix(vec3(0.46, 0.52, 0.38), vec3(0.56, 0.28, 0.24), is_low);
			col.rgb += meniscus_tint * smoothstep(0.0, 1.0, edge_t);
		}
	} else if (uv.x <= ghost_ratio) {
		col = ghost_col;
		if (is_divider) {
			col.rgb *= 0.65;
		}
	} else if (is_divider) {
		col.rgb *= 0.75;
	}

	// Crisp 1px dark-plum inner rim
	if (uv.y < 0.08 || uv.y > 0.92 || uv.x < 0.012 || uv.x > 0.988) {
		col = vec4(0.08, 0.06, 0.11, 1.0);
	}
	COLOR = col;
}
