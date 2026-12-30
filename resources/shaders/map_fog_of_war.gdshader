shader_type canvas_item;

// Warcraft-style 3-state 2D Pixel-Art Circular Fog of War:
//   TEXTURE.r = Active circular vision around Hero & reachable NEXT rooms (0..1)
//   TEXTURE.g = Explored memory around previously visited rooms (0..1)
// Uses 4x4 Bayer ordered pixel dithering on 2x2 pixel blocks + rotated quintic FBM
// for 100% seamless billowing mist with zero grid/axis seams!

uniform vec2 map_pixel_size = vec2(640.0, 640.0);
uniform float reduced_motion = 0.0;
uniform vec4 shroud_deep : source_color = vec4(0.051, 0.035, 0.082, 1.0);
uniform vec4 shroud_mid : source_color = vec4(0.086, 0.063, 0.137, 1.0);
uniform vec4 shroud_wisp : source_color = vec4(0.125, 0.094, 0.196, 1.0);
uniform vec4 explored_tint : source_color = vec4(0.06, 0.055, 0.14, 0.54);

float bayer4(ivec2 p) {
	int idx = (p.y & 3) * 4 + (p.x & 3);
	const float m[16] = float[16](
		 0.0,  8.0,  2.0, 10.0,
		12.0,  4.0, 14.0,  6.0,
		 3.0, 11.0,  1.0,  9.0,
		15.0,  7.0, 13.0,  5.0
	);
	return (m[idx] + 0.5) / 16.0;
}

// High-precision seamless hash (avoids Forward Mobile fract() stripe artifacts)
float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Quintic-smoothed value noise (C2 continuous, zero grid creases)
float qnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Domain-rotated 3-octave FBM (eliminates horizontal & vertical alignment seams)
float fbm_seamless(vec2 p) {
	const mat2 rot1 = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	const mat2 rot2 = mat2(vec2(0.60, 0.80), vec2(-0.80, 0.60));
	float v = 0.0;
	v += 0.55 * qnoise(p);
	p = rot1 * (p * 1.93 + vec2(17.1, 31.7));
	v += 0.30 * qnoise(p);
	p = rot2 * (p * 2.07 + vec2(43.3, 11.9));
	v += 0.15 * qnoise(p);
	return v;
}

void fragment() {
	// Quantize fragment to crisp 2x2 pixel-art cells
	vec2 cell = floor(UV * map_pixel_size * 0.5);
	vec2 q_uv = (cell + 0.5) / (map_pixel_size * 0.5);

	vec4 mask = texture(TEXTURE, q_uv);
	float drift = (reduced_motion < 0.5) ? TIME * 0.10 : 0.0;

	// Subtle organic edge wobble so vision circles feel hand-crafted & alive
	float edge_n = (fbm_seamless(cell * 0.075 + vec2(drift * 0.2, 0.0)) - 0.5) * 0.28;
	float vis = clamp(mask.r + edge_n * step(0.02, mask.r) * step(mask.r, 0.98), 0.0, 1.0);
	float exp_v = clamp(max(vis, mask.g + edge_n * step(0.02, mask.g) * step(mask.g, 0.98)), 0.0, 1.0);

	float thresh = bayer4(ivec2(cell));

	if (vis > thresh) {
		discard;
	} else if (exp_v > thresh) {
		COLOR = explored_tint;
	} else {
		// Seamless 3-tone Bayer-dithered billowing midnight shroud
		float cloud = fbm_seamless(cell * 0.042 + vec2(drift, -drift * 0.45));
		float t_mid = smoothstep(0.36, 0.62, cloud);
		float t_wisp = smoothstep(0.58, 0.80, cloud);
		if (t_wisp > thresh) {
			COLOR = shroud_wisp;
		} else if (t_mid > thresh) {
			COLOR = shroud_mid;
		} else {
			COLOR = shroud_deep;
		}
	}
}
