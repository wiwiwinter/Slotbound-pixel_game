shader_type canvas_item;

// Unified combatant feedback shader:
// - Hit flash (white or red for pale sprites)
// - Pixel-grid death dissolve via FRAGCOORD (safe with AtlasTexture frames)
// - Boss Phase 2 crimson-gold shift
// - Elite affix 1px colored outline

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float phase2_tint : hint_range(0.0, 1.0) = 0.0;
uniform vec4 outline_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);

float pixel_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec4 col = tex * COLOR;

	// 1px colored affix outline on transparent edge pixels adjacent to opaque sprite pixels
	if (outline_color.a > 0.01 && tex.a < 0.1) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float neighbor_a = max(
			max(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
			max(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a)
		);
		if (neighbor_a > 0.25) {
			col = outline_color;
		}
	}

	// Boss Phase 2 crimson-gold shift
	if (phase2_tint > 0.01 && col.a > 0.05) {
		vec3 shifted = vec3(
			min(1.0, col.r * 1.28 + 0.10),
			col.g * 0.78,
			col.b * 0.72
		);
		col.rgb = mix(col.rgb, shifted, phase2_tint * 0.75);
	}

	// Hit flash
	if (flash > 0.001 && col.a > 0.05) {
		col.rgb = mix(col.rgb, flash_color.rgb, flash);
	}

	// Pixel-art death dissolve (uses FRAGCOORD so AtlasTexture frames never offset)
	if (dissolve > 0.001 && col.a > 0.05) {
		float n = pixel_hash(floor(FRAGCOORD.xy * 0.5));
		if (n < dissolve) {
			col.a = 0.0;
		} else if (n < dissolve + 0.08) {
			col.rgb = mix(col.rgb, vec3(1.0, 0.78, 0.35), 0.75);
		}
	}

	COLOR = col;
}
