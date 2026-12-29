shader_type canvas_item;

uniform float active : hint_range(0.0, 1.0) = 0.0;
uniform float reduced_motion : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glow_color : source_color = vec4(1.0, 0.92, 0.58, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.05) {
		discard;
	}
	vec4 col = tex;
	if (active > 0.5) {
		float pulse = (reduced_motion > 0.5) ? 0.5 : (0.5 + 0.5 * sin(TIME * 5.2));
		float sweep_pos = mod(TIME * 0.95, 1.9) - 0.35;
		float diag = UV.x * 0.75 + UV.y * 0.35;
		float glint = (reduced_motion > 0.5) ? 0.0 : smoothstep(0.14, 0.0, abs(diag - sweep_pos));
		col.rgb = mix(col.rgb, glow_color.rgb, 0.14 * pulse + 0.55 * glint);
		col.rgb += vec3(0.12, 0.10, 0.04) * pulse;
	}
	COLOR = col * COLOR;
}
