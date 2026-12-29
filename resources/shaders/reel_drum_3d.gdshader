shader_type canvas_item;

// 2.5D Cylindrical Slot Drum Shader: adds authentic curved drum shading,
// top/bottom inner recessed shadow, and a subtle warm payline highlight
// while preserving crisp nearest-neighbor pixel art.
uniform float shadow_strength : hint_range(0.0, 1.0) = 0.62;
uniform float payline_glow : hint_range(0.0, 1.0) = 0.14;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	// Distance from vertical center (0.0 at payline, 1.0 at top/bottom drum lip)
	float dy = abs(UV.y - 0.5) * 2.0;
	// Cylindrical cosine falloff for 3D curved parchment drum
	float cyl = cos(dy * 1.32);
	float shade = mix(1.0 - shadow_strength, 1.0 + payline_glow, clamp(cyl, 0.0, 1.0));
	// Subtle recessed side vignette near the vertical brass dividers
	float dx = abs(UV.x - 0.5) * 2.0;
	float edge_shade = mix(1.0, 0.80, smoothstep(0.76, 1.0, dx));
	vec3 warm_tint = mix(vec3(0.72, 0.64, 0.56), vec3(1.04, 1.0, 0.92), clamp(cyl, 0.0, 1.0));
	COLOR = vec4(base.rgb * warm_tint * shade * edge_shade, base.a);
}
