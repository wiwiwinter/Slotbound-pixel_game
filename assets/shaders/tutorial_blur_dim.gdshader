shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float blur_radius : hint_range(0.0, 6.0) = 2.2;
uniform float dim_amount : hint_range(0.0, 0.9) = 0.62;
uniform vec3 dim_color : source_color = vec3(0.04, 0.03, 0.08);
uniform float vignette_strength : hint_range(0.0, 0.6) = 0.28;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * blur_radius;
	vec3 col = texture(screen_texture, SCREEN_UV).rgb * 0.24;
	col += texture(screen_texture, SCREEN_UV + vec2(px.x, 0.0)).rgb * 0.11;
	col += texture(screen_texture, SCREEN_UV - vec2(px.x, 0.0)).rgb * 0.11;
	col += texture(screen_texture, SCREEN_UV + vec2(0.0, px.y)).rgb * 0.11;
	col += texture(screen_texture, SCREEN_UV - vec2(0.0, px.y)).rgb * 0.11;
	col += texture(screen_texture, SCREEN_UV + vec2(px.x, px.y)).rgb * 0.08;
	col += texture(screen_texture, SCREEN_UV + vec2(-px.x, px.y)).rgb * 0.08;
	col += texture(screen_texture, SCREEN_UV + vec2(px.x, -px.y)).rgb * 0.08;
	col += texture(screen_texture, SCREEN_UV + vec2(-px.x, -px.y)).rgb * 0.08;

	vec2 centered = SCREEN_UV - vec2(0.5);
	float vig = clamp(dot(centered, centered) * 2.4 * vignette_strength, 0.0, 0.45);
	float dark = clamp(dim_amount + vig, 0.0, 0.92);
	vec3 final_col = mix(col, dim_color, dark);
	COLOR = vec4(final_col, COLOR.a);
}
