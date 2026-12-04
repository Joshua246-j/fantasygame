shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

uniform sampler2D streak_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_tex : source_color, repeat_enable, filter_linear_mipmap;

uniform vec4 deep_cascade_color : source_color = vec4(0.14, 0.58, 0.66, 1.0);
uniform vec4 mid_cascade_color : source_color = vec4(0.46, 0.84, 0.90, 1.0);
uniform vec4 foam_color : source_color = vec4(0.97, 0.99, 1.0, 1.0);

uniform float fall_speed = 1.85;
uniform float edge_softness = 0.26;
uniform float opacity_scale = 0.94;
uniform float whitewater_bias = 0.68;

void fragment() {
	float t = TIME * fall_speed;

	vec2 uv_main = vec2(UV.x * 1.85, UV.y * 2.2 - t);
	vec2 uv_fast = vec2(UV.x * 3.1 + 0.19, UV.y * 3.6 - t * 1.48);

	float s1 = texture(streak_tex, uv_main).r;
	float s2 = texture(streak_tex, uv_fast).r;
	float fm = texture(foam_tex, vec2(UV.x * 2.4, UV.y * 1.9 - t * 0.95)).r;

	float streaks = clamp(s1 * 0.58 + s2 * 0.42, 0.0, 1.0);
	float flow_rib = 0.5 + 0.5 * sin(UV.x * 39.0 + sin(UV.y * 8.0 - t * 0.55) * 1.4 - t * 0.22);
	float crest_breakup = smoothstep(0.18, 0.92, fm * 0.68 + flow_rib * 0.32);
	// Soft natural crest arch: center pours first while edges feather smoothly so no rectangle cut appears
	float edge_x = sin(clamp(UV.x, 0.0, 1.0) * 3.14159);
	float arch_top = smoothstep(0.0, 0.16 + (1.0 - edge_x) * 0.18, UV.y);
	float plunge_bottom = 1.0 - smoothstep(0.86, 1.0, UV.y);
	float crest_foam = (1.0 - smoothstep(0.035, 0.25, UV.y)) * crest_breakup * 0.48;
	float base_foam = smoothstep(0.58, 0.98, UV.y) * smoothstep(0.20, 0.92, fm) * 0.62;
	float white = clamp(smoothstep(0.30, 0.86, streaks * 0.68 + fm * 0.40 + flow_rib * 0.12) * whitewater_bias + crest_foam + base_foam, 0.0, 1.0);

	vec3 col = mix(deep_cascade_color.rgb, mid_cascade_color.rgb, smoothstep(0.18, 0.68, streaks + 0.15));
	col = mix(col, foam_color.rgb, white);

	float side_fade = smoothstep(0.0, edge_softness + (1.0 - s1) * 0.14, UV.x) *
					  smoothstep(0.0, edge_softness + (1.0 - s2) * 0.14, 1.0 - UV.x);
	float body_alpha = clamp(side_fade * arch_top * mix(0.38, 0.94, clamp(streaks * 0.66 + white * 0.60 + flow_rib * 0.08, 0.0, 1.0)), 0.0, 1.0);

	ALBEDO = col;
	EMISSION = foam_color.rgb * (white * 0.07 + crest_foam * 0.025);
	ROUGHNESS = mix(0.18, 0.60, white);
	SPECULAR = 0.65;
	ALPHA = clamp(body_alpha * mix(1.0, plunge_bottom * 0.88 + 0.12, smoothstep(0.88, 1.0, UV.y)) * opacity_scale, 0.0, 0.98);
}
