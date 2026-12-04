shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.36;
uniform float wind_strength = 0.075;
uniform float wind_speed = 1.85;
uniform float height_anchor = 0.0;
uniform float height_scale = 0.6;
uniform bool use_uv_height = false;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h_fac = use_uv_height
		? clamp(1.0 - UV.y, 0.0, 1.0)
		: clamp((VERTEX.y - height_anchor) / max(height_scale, 0.01), 0.0, 1.0);
	float phase = wp.x * 0.72 + wp.z * 0.62;
	float sway = sin(TIME * wind_speed + phase) * wind_strength * h_fac * h_fac;
	float flutter = cos(TIME * (wind_speed * 2.4) + wp.y * 2.4 + wp.x * 1.3) * (wind_strength * 0.35) * h_fac;
	VERTEX.x += sway + flutter;
	VERTEX.z += sway * 0.65;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor;

	// Subtle per-clump sunlit olive-to-emerald hue variation so fields never look uniform
	float patch_var = sin(v_world_pos.x * 0.14) * cos(v_world_pos.z * 0.14) * 0.5 + 0.5;
	vec3 warm_shift = mix(vec3(0.86, 0.94, 0.80), vec3(1.06, 1.00, 0.78), patch_var);

	ALBEDO = tex.rgb * tint_color.rgb * warm_shift;
	NORMAL_MAP = texture(normal_tex, UV).xyz;
	ROUGHNESS = 0.74;
	SPECULAR = 0.25;
	BACKLIGHT = tex.rgb * tint_color.rgb * 0.42;
}
