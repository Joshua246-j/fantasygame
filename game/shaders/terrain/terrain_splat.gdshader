shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

// 5-Layer Anti-Tiled Slope/Height/Noise Woodland Terrain PBR Shader
uniform sampler2D grass_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D trail_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D trail_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cliff_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cliff_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D autumn_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D autumn_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

uniform sampler2D trail_rough : repeat_enable, filter_linear_mipmap_anisotropic;

uniform float tile_scale = 0.42;
uniform float cliff_triplanar_scale = 0.20;
uniform float wet_shore_height = 0.42;
uniform float water_level = -0.35;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec4 v_splat; // R=trail, G=autumn, B=moss/ruin, A=wet_riverbed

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

vec4 sample_antitiled(sampler2D tex, vec2 wp_xz, float scale) {
	vec2 uv1 = wp_xz * scale;
	vec2 uv2 = wp_xz * (scale * 0.41) + vec2(0.37, 0.61);
	float blend = noise2(wp_xz * 0.065);
	return mix(texture(tex, uv1), texture(tex, uv2), blend * 0.48);
}

vec3 sample_triplanar(sampler2D tex, vec3 wp, vec3 n_abs, float scale) {
	vec3 w = pow(n_abs, vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	return texture(tex, wp.zy * scale).rgb * w.x
	     + texture(tex, wp.xz * scale).rgb * w.y
	     + texture(tex, wp.xy * scale).rgb * w.z;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_splat = COLOR;
}

void fragment() {
	vec3 wn = normalize(v_world_normal);
	float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
	float cliff_mask = smoothstep(0.20, 0.46, slope);
	float macro_var = noise2(v_world_pos.xz * 0.05);
	float micro_var = noise2(v_world_pos.xz * 0.32);

	vec3 c_grass = sample_antitiled(grass_albedo, v_world_pos.xz, tile_scale).rgb
		* mix(vec3(0.36, 0.48, 0.26), vec3(0.52, 0.64, 0.34), macro_var * 0.7 + micro_var * 0.3);
	vec3 n_grass = sample_antitiled(grass_normal, v_world_pos.xz, tile_scale).xyz;

	vec3 c_trail = sample_antitiled(trail_albedo, v_world_pos.xz, tile_scale * 1.15).rgb * mix(0.72, 0.96, micro_var);
	vec3 n_trail = sample_antitiled(trail_normal, v_world_pos.xz, tile_scale * 1.15).xyz;

	vec3 c_autumn = sample_antitiled(autumn_albedo, v_world_pos.xz, tile_scale * 1.05).rgb * mix(0.75, 1.0, macro_var);
	vec3 n_autumn = sample_antitiled(autumn_normal, v_world_pos.xz, tile_scale * 1.05).xyz;

	vec3 c_moss = sample_antitiled(moss_albedo, v_world_pos.xz, tile_scale * 1.25).rgb * vec3(0.72, 0.85, 0.64);
	vec3 n_moss = sample_antitiled(moss_normal, v_world_pos.xz, tile_scale * 1.25).xyz;

	vec3 n_abs = abs(wn);
	vec3 c_cliff = sample_triplanar(cliff_albedo, v_world_pos, n_abs, cliff_triplanar_scale) * mix(0.74, 0.96, micro_var);
	vec3 n_cliff = sample_triplanar(cliff_normal, v_world_pos, n_abs, cliff_triplanar_scale);

	float w_trail = clamp(v_splat.r * (1.0 - cliff_mask * 0.75), 0.0, 1.0);
	float w_autumn = clamp(v_splat.g * (1.0 - cliff_mask * 0.70), 0.0, 1.0);
	float w_moss = clamp((v_splat.b + smoothstep(0.10, 0.28, slope) * (1.0 - cliff_mask) * 0.55) * (1.0 - w_trail * 0.7), 0.0, 1.0);

	vec3 col = mix(c_grass, c_autumn, w_autumn);
	vec3 nrm = mix(n_grass, n_autumn, w_autumn);
	col = mix(col, c_moss, w_moss);
	nrm = mix(nrm, n_moss, w_moss);
	col = mix(col, c_trail, w_trail);
	nrm = mix(nrm, n_trail, w_trail);
	col = mix(col, c_cliff, cliff_mask);
	nrm = mix(nrm, n_cliff, cliff_mask);

	// Wet shoreline darkening & smooth specular sheen along riverbanks, plus sunlit pale pebble riverbed underwater
	float shore_band = smoothstep(water_level - 0.18, water_level + 0.06, v_world_pos.y) * (1.0 - smoothstep(water_level + 0.06, water_level + wet_shore_height, v_world_pos.y));
	float submerged = 1.0 - smoothstep(water_level - 0.35, water_level - 0.04, v_world_pos.y);
	float wetness = clamp(max(v_splat.a, shore_band), 0.0, 1.0);
	// Sunlit shallow river pebbles/sand reflect bright turquoise light back through clear water!
	vec3 river_bed = mix(c_cliff * vec3(1.18, 1.24, 1.18), vec3(0.42, 0.46, 0.44), 0.35);
	col = mix(col * mix(1.0, 0.46, wetness), river_bed, submerged * 0.82);

	ALBEDO = col;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = mix(0.48, 0.72, cliff_mask);
	float dry_roughness = mix(0.94, texture(trail_rough, v_world_pos.xz * tile_scale * 1.15).r, w_trail);
	ROUGHNESS = mix(dry_roughness, 0.24, max(wetness, submerged));
	SPECULAR = mix(0.06, 0.56, max(wetness, submerged));
}
