shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D normal_map_a : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_map : source_color, repeat_enable, filter_linear_mipmap;

uniform vec4 shallow_color : source_color = vec4(0.20, 0.76, 0.82, 1.0);
uniform vec4 deep_color : source_color = vec4(0.03, 0.28, 0.38, 1.0);
uniform vec4 foam_color : source_color = vec4(0.92, 0.97, 1.0, 1.0);

uniform vec2 flow_dir = vec2(0.0, 1.0);
uniform float flow_speed = 0.28;
uniform float normal_scale_a = 0.16;
uniform float foam_depth = 0.45;
uniform float turbulence_boost = 0.25;

uniform vec4 plunge_a = vec4(0.0, -0.35, -31.5, 7.2);
uniform vec4 plunge_b = vec4(-4.0, -0.35, -32.2, 4.8);
uniform vec4 plunge_c = vec4(4.4, -0.35, -33.2, 4.5);
uniform vec4 rapids_zone = vec4(0.2, -0.35, 2.0, 5.2);

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 world_uv = UV2;
	vec2 dir = normalize(flow_dir);
	vec3 n_ts = texture(normal_map_a, world_uv * normal_scale_a - dir * (TIME * flow_speed)).xyz * 2.0 - 1.0;
	NORMAL_MAP = normalize(mix(vec3(0.0, 0.0, 1.0), n_ts, 0.52)) * 0.5 + 0.5;

	float raw_depth = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 view_pos = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV * 2.0 - 1.0, raw_depth), 1.0);
	view_pos.xyz /= max(view_pos.w, 0.0001);
	float water_depth = max(0.0, (-view_pos.z) - (-VERTEX.z));

	float absorb = 1.0 - exp(-water_depth * 0.82);
	vec3 water_col = mix(shallow_color.rgb, deep_color.rgb, smoothstep(0.06, 2.0, water_depth));

	float p_turb = max(
		exp(-length(v_world_pos.xz - plunge_a.xz) / max(plunge_a.w * 0.55, 0.5)),
		exp(-length(v_world_pos.xz - rapids_zone.xz) / max(rapids_zone.w * 0.55, 0.5)) * 0.55
	);
	float foam_pat = smoothstep(0.22, 0.72, texture(foam_map, world_uv * 0.40 - dir * TIME * 0.36).r);
	float shore_band = 1.0 - smoothstep(0.02, foam_depth, water_depth);
	float foam = clamp(max(smoothstep(0.32, 0.62, shore_band * (0.55 + foam_pat * 0.85)), smoothstep(0.38, 0.82, p_turb * (0.55 + foam_pat * 0.7))), 0.0, 1.0);

	float fresnel = clamp(0.05 + 0.95 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.6), 0.0, 1.0);
	ALBEDO = mix(water_col, foam_color.rgb, foam);
	ROUGHNESS = mix(0.065, 0.62, foam);
	SPECULAR = 0.84;
	ALPHA = clamp(mix(0.36 + absorb * 0.56 + fresnel * 0.25, 0.96, foam) * smoothstep(0.0, 0.05, water_depth), 0.0, 0.97);
}
