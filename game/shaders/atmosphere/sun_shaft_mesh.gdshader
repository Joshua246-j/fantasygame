shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 beam_color : source_color = vec4(1.0, 0.86, 0.54, 1.0);
uniform float intensity = 0.16;
uniform float fade_power = 2.2;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float v_fade = smoothstep(0.0, 0.20, UV.y) * smoothstep(1.0, 0.30, UV.y);
	float edge = abs(UV.x * 2.0 - 1.0);
	float u_fade = pow(max(0.0, 1.0 - edge * edge), 2.15);
	float view_fres = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.35);
	float drift = value_noise(vec2(UV.x * 5.0 + TIME * 0.035, UV.y * 3.5 - TIME * 0.025));
	float streak = 0.78 + 0.16 * sin(UV.x * 15.0 + TIME * 0.32 + drift * 1.8);
	float a = pow(v_fade * u_fade, fade_power * 0.70) * view_fres * intensity * streak * mix(0.84, 1.0, drift);
	ALBEDO = beam_color.rgb * (0.82 + drift * 0.18) * a;
	ALPHA = a;
}
