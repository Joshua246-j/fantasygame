shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

// World-space triplanar Wet Basalt / Mossy River Stone Shader
// Avoids decimated UV tangent artifacts and renders realistic wet sheen near water & waterfall spray.
uniform sampler2D rock_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

uniform float triplanar_scale = 0.28;
uniform float water_level = -0.35;
uniform float wet_band_height = 0.72;
uniform vec4 spray_zone = vec4(0.0, 0.0, -999.0, 0.0); // xyz = waterfall center, w = splash radius
uniform vec3 rock_tint : source_color = vec3(0.42, 0.43, 0.41);
uniform vec3 moss_tint : source_color = vec3(0.46, 0.64, 0.34);
uniform float moss_amount = 0.65;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

vec3 sample_triplanar_col(sampler2D tex, vec3 wp, vec3 w_blend, float sc) {
	return texture(tex, wp.zy * sc).rgb * w_blend.x
	     + texture(tex, wp.xz * sc).rgb * w_blend.y
	     + texture(tex, wp.xy * sc).rgb * w_blend.z;
}

vec3 sample_triplanar_world_normal(sampler2D ntex, vec3 wp, vec3 wn, vec3 w_blend, float sc, float strength) {
	vec3 tnx = texture(ntex, wp.zy * sc).xyz * 2.0 - 1.0;
	vec3 tny = texture(ntex, wp.xz * sc).xyz * 2.0 - 1.0;
	vec3 tnz = texture(ntex, wp.xy * sc).xyz * 2.0 - 1.0;
	tnx.xy *= strength;
	tny.xy *= strength;
	tnz.xy *= strength;
	vec3 nx = vec3(0.0, tnx.y, tnx.x);
	vec3 ny = vec3(tny.x, 0.0, tny.y);
	vec3 nz = vec3(tnz.x, tnz.y, 0.0);
	return normalize(wn + nx * w_blend.x + ny * w_blend.y + nz * w_blend.z);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = normalize(v_world_normal);
	vec3 w_blend = pow(abs(wn), vec3(4.0));
	w_blend /= max(w_blend.x + w_blend.y + w_blend.z, 0.0001);

	vec3 r_col = sample_triplanar_col(rock_albedo, v_world_pos, w_blend, triplanar_scale) * rock_tint;
	vec3 r_nrm = sample_triplanar_world_normal(rock_normal, v_world_pos, wn, w_blend, triplanar_scale, 0.85);

	vec3 m_col = sample_triplanar_col(moss_albedo, v_world_pos, w_blend, triplanar_scale * 1.45) * moss_tint;
	vec3 m_nrm = sample_triplanar_world_normal(moss_normal, v_world_pos, wn, w_blend, triplanar_scale * 1.45, 0.70);

	// Moss thrives on upper flat/sloped rock faces above waterline
	float above_water = smoothstep(water_level + 0.10, water_level + 0.55, v_world_pos.y);
	float top_mask = smoothstep(0.38, 0.80, wn.y) * moss_amount * above_water;

	vec3 col = mix(r_col, m_col, top_mask);
	vec3 final_wn = normalize(mix(r_nrm, m_nrm, top_mask));

	// Realistic wetness near river water level + waterfall spray zone
	float shore_wet = 1.0 - smoothstep(water_level - 0.15, water_level + wet_band_height, v_world_pos.y);
	float spray_wet = 0.0;
	if (spray_zone.w > 0.1) {
		float d_spray = length(v_world_pos - spray_zone.xyz);
		spray_wet = (1.0 - smoothstep(spray_zone.w * 0.35, spray_zone.w, d_spray)) * 0.92;
		// Damp vertical streaks on waterfall cliff faces
		float trickle = sin(v_world_pos.x * 4.5 + sin(v_world_pos.y * 0.9 - TIME * 2.2)) * 0.5 + 0.5;
		spray_wet = clamp(spray_wet * (0.72 + 0.28 * trickle), 0.0, 1.0);
	}
	float wetness = clamp(max(shore_wet, spray_wet), 0.0, 1.0);

	// Wet stone darkens naturally and gains glossy specular sheen while mossy patches stay softer
	col *= mix(1.0, 0.44, wetness * (1.0 - top_mask * 0.55));

	ALBEDO = col;
	NORMAL = normalize((VIEW_MATRIX * vec4(final_wn, 0.0)).xyz);
	ROUGHNESS = mix(mix(0.88, 0.92, top_mask), 0.14, wetness);
	SPECULAR = mix(0.28, 0.85, wetness);
	METALLIC = 0.02;
}
