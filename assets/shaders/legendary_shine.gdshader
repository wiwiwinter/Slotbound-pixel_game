shader_type canvas_item;

// Subtle 4-step diagonal pixel shine for Legendary item & relic icons.
uniform float shine_speed : hint_range(0.0, 4.0) = 1.2;
uniform float shine_strength : hint_range(0.0, 1.0) = 0.42;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec4 col = tex * COLOR;
	if (col.a > 0.1 && shine_strength > 0.01) {
		float phase = fract(TIME * shine_speed * 0.35);
		// Quantize to 4 crisp steps so the gleam feels pixel-art rather than smooth vector
		float qphase = floor(phase * 8.0) / 8.0;
		float diag = (UV.x + UV.y) * 0.5;
		float band = abs(diag - qphase * 1.4 + 0.2);
		if (band < 0.09) {
			col.rgb = mix(col.rgb, vec3(1.0, 0.94, 0.68), shine_strength);
		}
	}
	COLOR = col;
}
