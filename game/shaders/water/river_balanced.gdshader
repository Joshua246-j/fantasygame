shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;

uniform sampler2D normal_map_a : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D normal_map_b : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_map : source_color, repeat_enable, filter_linear_mipmap;

uniform vec4 shallow_color : source_color = vec4(0.18, 0.74, 0.82, 1.0);
uniform vec4 deep_color : source_color = vec4(0.03, 0.28, 0.39, 1.0);
uniform vec4 foam_color : source_color = vec4(0.95, 0.98, 1.0, 1.0);

uniform vec2 flow_dir = vec2(0.0, 1.0);
uniform float flow_speed = 0.30;
uniform float normal_scale_a = 0.08;
uniform float normal_scale_b = 0.15;
uniform float normal_strength = 0.26;
uniform float wave_height = 0.013;
uniform float wave_freq = 1.65;
uniform float depth_absorption = 0.62;
uniform float refraction_strength = 0.016;
uniform float foam_depth = 0.16;
uniform float turbulence_boost = 0.30;

uniform vec4 plunge_a = vec4(0.0, -0.35, -31.5, 7.2);
uniform vec4 plunge_b = vec4(-4.0, -0.35, -32.2, 4.8);
uniform vec4 plunge_c = vec4(4.4, -0.35, -33.2, 4.5);
uniform vec4 rapids_zone = vec4(0.2, -0.35, 2.0, 5.2);

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
	           mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float plunge_turbulence(vec3 wp, vec4 zone, vec2 dir) {
	if (zone.w <= 0.05) {
		return 0.0;
	}
	vec2 delta = wp.xz - zone.xz;
	float down = max(0.0, dot(delta, dir));
	vec2 stretched = delta - dir * min(down * 0.55, zone.w * 0.85);
	float dist = length(stretched);
	float falloff = exp(-pow(dist / max(zone.w * 0.52, 0.2), 1.65));
	float swirl = noise2(wp.xz * 0.75 - dir * TIME * 1.1) * 0.65 + noise2(wp.xz * 1.8 + dir * TIME * 0.7) * 0.35;
	return clamp(falloff * (0.48 + 0.80 * swirl), 0.0, 1.0);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wp.x * wave_freq + wp.z * 1.2 - TIME * 2.4) * wave_height;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 world_uv = UV2;
	vec2 dir = normalize(flow_dir);
	vec3 n_a = texture(normal_map_a, world_uv * normal_scale_a - dir * (TIME * flow_speed)).xyz * 2.0 - 1.0;
	vec3 n_b = texture(normal_map_b, world_uv * normal_scale_b - dir * (TIME * flow_speed * 1.35)).xyz * 2.0 - 1.0;
	vec3 n_ts = normalize(vec3(n_a.xy + n_b.xy, n_a.z * n_b.z));

	float p_turb = max(
		max(plunge_turbulence(v_world_pos, plunge_a, dir), plunge_turbulence(v_world_pos, plunge_b, dir)),
		max(plunge_turbulence(v_world_pos, plunge_c, dir), plunge_turbulence(v_world_pos, rapids_zone, dir) * 0.6)
	);
	n_ts = normalize(mix(vec3(0.0, 0.0, 1.0), n_ts, normal_strength + p_turb * 0.28));
	NORMAL_MAP = n_ts * 0.5 + 0.5;

	float raw_depth = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 view_pos = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV * 2.0 - 1.0, raw_depth), 1.0);
	view_pos.xyz /= max(view_pos.w, 0.0001);
	float water_depth = max(0.0, (-view_pos.z) - (-VERTEX.z));

	vec2 refract_uv = clamp(SCREEN_UV + n_ts.xy * refraction_strength * clamp(water_depth, 0.0, 1.0), vec2(0.002), vec2(0.998));
	float ref_raw = textureLod(depth_tex, refract_uv, 0.0).r;
	vec4 ref_v = INV_PROJECTION_MATRIX * vec4(vec3(refract_uv * 2.0 - 1.0, ref_raw), 1.0);
	ref_v.xyz /= max(ref_v.w, 0.0001);
	if (-ref_v.z < -VERTEX.z) {
		refract_uv = SCREEN_UV;
	}
	vec3 bg_col = textureLod(screen_tex, refract_uv, 0.0).rgb;

	vec3 beer_trans = exp(-water_depth * vec3(1.15, 0.28, 0.22) * depth_absorption);
	float depth_mix = smoothstep(0.10, 2.0, water_depth);
	vec3 body_tint = mix(shallow_color.rgb, deep_color.rgb, depth_mix);
	vec3 underwater_col = mix(bg_col * beer_trans, body_tint * 0.52, clamp(max(depth_mix * 0.48, p_turb * 0.55), 0.0, 0.78));

	float foam_cloud = noise2(world_uv * 0.95 - dir * TIME * 0.65) * 0.65 + texture(foam_map, world_uv * 0.18 - dir * TIME * 0.32).r * 0.35;
	float shore_band = (1.0 - smoothstep(0.015, foam_depth, water_depth)) * smoothstep(0.004, 0.03, water_depth);
	float shore_foam = smoothstep(0.42, 0.72, shore_band * (0.42 + foam_cloud * 0.85));
	float boil_core = smoothstep(0.40, 0.86, p_turb * (0.48 + 0.82 * foam_cloud));
	float foam = clamp(max(shore_foam * 0.85, boil_core), 0.0, 1.0);

	float fresnel = clamp(0.04 + 0.96 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.2), 0.0, 1.0);
	float edge_alpha = smoothstep(0.0, 0.055, water_depth);

	ALBEDO = mix(body_tint * mix(0.14, 0.64, depth_mix), foam_color.rgb, foam);
	EMISSION = clamp(underwater_col, vec3(0.0), vec3(1.05)) * (1.0 - foam) * (1.0 - fresnel * 0.60);
	ROUGHNESS = mix(0.05, 0.55, foam);
	SPECULAR = mix(0.92, 0.16, foam);
	ALPHA = edge_alpha;
}
