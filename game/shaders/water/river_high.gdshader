shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

uniform sampler2D normal_map_a : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D normal_map_b : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D caustic_map : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_map : source_color, repeat_enable, filter_linear_mipmap;

uniform vec4 shallow_color : source_color = vec4(0.16, 0.56, 0.58, 1.0);
uniform vec4 mid_color : source_color = vec4(0.06, 0.36, 0.44, 1.0);
uniform vec4 deep_color : source_color = vec4(0.015, 0.13, 0.19, 1.0);
uniform vec4 foam_color : source_color = vec4(0.95, 0.98, 1.0, 1.0);
uniform vec4 caustic_color : source_color = vec4(0.36, 0.78, 0.80, 1.0);

uniform vec2 flow_dir = vec2(0.0, 1.0);
uniform float flow_speed = 0.30;
uniform float normal_scale_a = 0.075;
uniform float normal_scale_b = 0.145;
uniform float normal_strength = 0.26;
uniform float wave_height = 0.014;
uniform float wave_freq = 1.65;
uniform float depth_absorption = 0.72;
uniform float refraction_strength = 0.016;
uniform float foam_depth = 0.16;
uniform float caustic_strength = 0.22;
uniform float roughness_base = 0.04;
uniform float turbulence_boost = 0.32;

uniform vec4 plunge_a = vec4(0.0, -0.35, -31.5, 7.2);
uniform vec4 plunge_b = vec4(-4.0, -0.35, -32.2, 4.8);
uniform vec4 plunge_c = vec4(4.4, -0.35, -33.2, 4.5);
uniform vec4 rapids_zone = vec4(0.2, -0.35, 2.0, 5.2);

varying vec3 v_world_pos;

float zone_weight(vec3 wp, vec4 zdata) {
	float d = length(wp.xz - zdata.xz);
	return 1.0 - smoothstep(0.0, max(zdata.w, 0.01), d);
}

float plunge_energy(vec3 wp) {
	return clamp(
		zone_weight(wp, plunge_a) * 1.15 +
		zone_weight(wp, plunge_b) * 0.85 +
		zone_weight(wp, plunge_c) * 0.80 +
		zone_weight(wp, rapids_zone) * 0.48,
		0.0, 1.35
	);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME;
	float w1 = sin(wp.x * wave_freq + wp.z * 0.9 - t * 2.1);
	float w2 = cos(wp.z * (wave_freq * 1.35) - wp.x * 0.7 + t * 1.65);
	float pe = plunge_energy(wp);
	float amp = wave_height * (1.0 + pe * 0.85);
	VERTEX.y += (w1 * 0.6 + w2 * 0.4) * amp;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 fdir = normalize(flow_dir + vec2(0.0001));
	float t = TIME * flow_speed;

	vec2 uv_a = v_world_pos.xz * normal_scale_a + fdir * t;
	vec2 uv_b = v_world_pos.xz * normal_scale_b + vec2(fdir.y * 0.45, fdir.x * -0.45 + fdir.y) * (t * 1.32);

	vec3 n_a = texture(normal_map_a, uv_a).rgb * 2.0 - 1.0;
	vec3 n_b = texture(normal_map_b, uv_b).rgb * 2.0 - 1.0;
	vec3 flow_n = normalize(vec3((n_a.xy + n_b.xy) * 0.55, 1.0));

	float pe = plunge_energy(v_world_pos);
	NORMAL_MAP = clamp(flow_n * 0.5 + 0.5, vec3(0.0), vec3(1.0));
	NORMAL_MAP_DEPTH = normal_strength * (1.0 + pe * turbulence_boost);

	// Reconstruct true vertical scene depth in world space
	float raw_depth = texture(depth_tex, SCREEN_UV).x;
	vec4 upos = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw_depth, 1.0);
	vec3 scene_view = upos.xyz / max(upos.w, 0.0001);
	vec3 scene_world = (INV_VIEW_MATRIX * vec4(scene_view, 1.0)).xyz;
	float water_depth = max(v_world_pos.y - scene_world.y, 0.0);

	// Foreground occlusion guard: never let underwater refraction bleed foreground legs/boulders!
	vec2 refr_offset = flow_n.xy * refraction_strength * clamp(water_depth * 1.35, 0.0, 1.0) * (1.0 + pe * 0.35);
	vec2 refr_uv = clamp(SCREEN_UV + refr_offset, vec2(0.002), vec2(0.998));
	float refr_raw = texture(depth_tex, refr_uv).x;
	vec4 refr_upos = INV_PROJECTION_MATRIX * vec4(refr_uv * 2.0 - 1.0, refr_raw, 1.0);
	vec3 refr_scene_world = (INV_VIEW_MATRIX * vec4(refr_upos.xyz / max(refr_upos.w, 0.0001), 1.0)).xyz;
	float valid_refr = step(refr_scene_world.y, v_world_pos.y + 0.02);
	vec3 under_col = texture(screen_tex, mix(SCREEN_UV, refr_uv, valid_refr)).rgb;

	// Natural Beer-Lambert absorption: crystal clear pebble bed in shallows -> turquoise mid -> deep forest teal
	float absorb = 1.0 - exp(-water_depth * depth_absorption);
	vec3 body_col = mix(shallow_color.rgb, mid_color.rgb, smoothstep(0.0, 0.85, water_depth));
	body_col = mix(body_col, deep_color.rgb, smoothstep(0.55, 2.20, water_depth));

	// Sunlight caustics strongest in sunlit shallow pools and waterfall gorge clarity
	float c1 = texture(caustic_map, v_world_pos.xz * 0.24 + fdir * (t * 0.85) + flow_n.xy * 0.14).r;
	float c2 = texture(caustic_map, v_world_pos.xz * 0.31 - vec2(0.3, 0.8) * (t * 0.65) - flow_n.xy * 0.10).r;
	float caustic = smoothstep(0.30, 0.88, min(c1, c2) * 1.55) * (1.0 - smoothstep(0.20, 1.95, water_depth));
	vec3 refracted = under_col * mix(vec3(1.0), body_col * 1.35, clamp(absorb * 0.78, 0.10, 0.90));
	refracted += caustic_color.rgb * caustic * caustic_strength * (0.65 + pe * 0.55);

	// Soft feather at exact shoreline 0..0.035m so there is zero hard white polygon trim against dry shore
	float shore_feather = smoothstep(0.005, 0.045, water_depth);

	// Organic wispy foam in contact zones and plunge turbulence (broken by FBM foam_map)
	float foam_tex_a = texture(foam_map, v_world_pos.xz * 0.36 + fdir * (t * 1.15) + flow_n.xy * 0.08).r;
	float foam_tex_b = texture(foam_map, v_world_pos.xz * 0.68 - fdir * (t * 0.82)).r;
	float foam_noise = foam_tex_a * 0.65 + foam_tex_b * 0.35;

	float shore_band = (1.0 - smoothstep(0.01, max(foam_depth, 0.06), water_depth)) * smoothstep(0.005, 0.035, water_depth);
	float foam_ridge = smoothstep(0.42, 0.78, foam_noise + shore_band * 0.34);
	float shore_foam = foam_ridge * smoothstep(0.015, 0.075, water_depth) * (1.0 - smoothstep(foam_depth * 0.72, foam_depth, water_depth));
	float plunge_foam = smoothstep(0.34, 0.82, foam_noise * (0.56 + pe * 0.82)) * smoothstep(0.20, 0.88, pe);
	float foam_flicker = 0.94 + 0.06 * sin(TIME * 2.4 + v_world_pos.x * 1.7 + v_world_pos.z * 1.2);
	float total_foam = clamp((shore_foam * 0.82 + plunge_foam * 0.90) * foam_flicker, 0.0, 1.0);

	// Crisp Schlick Fresnel reflection & natural specular
	vec3 view_dir = normalize(VIEW);
	float ndotv = clamp(dot(normalize(NORMAL), view_dir), 0.0, 1.0);
	float fresnel = clamp(0.02 + 0.92 * pow(1.0 - ndotv, 4.5), 0.0, 0.95);
	float sun_glint = smoothstep(0.72, 0.96, foam_noise) * pow(fresnel, 2.2) * (1.0 - total_foam) * 0.12;

	ALBEDO = mix(refracted, body_col * 0.85, clamp(absorb * 0.52 + fresnel * 0.25, 0.0, 0.85));
	ALBEDO += vec3(0.72, 0.86, 0.82) * sun_glint;
	ALBEDO = mix(ALBEDO, foam_color.rgb, total_foam);
	SPECULAR = mix(0.92, 0.22, total_foam);
	ROUGHNESS = mix(clamp(roughness_base + pe * 0.055 - sun_glint * 0.10, 0.025, 0.24), 0.62, total_foam);
	METALLIC = 0.0;
	ALPHA = clamp(mix(shore_feather * mix(0.76, 0.98, clamp(absorb + fresnel * 0.5, 0.0, 1.0)), 0.99, total_foam), 0.0, 1.0);
}
