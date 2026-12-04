shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

uniform sampler2D foam_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 pool_tint : source_color = vec4(0.22, 0.80, 0.86, 1.0);
uniform vec4 foam_color : source_color = vec4(0.95, 0.99, 1.0, 1.0);
uniform float pulse_speed = 1.4;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered) * 2.0;
	float ang = atan(centered.y, centered.x);

	vec2 radial_uv = vec2(ang * 0.3183 + 0.5, dist * 1.4 - TIME * 0.55);
	float f1 = texture(foam_tex, radial_uv * vec2(2.0, 1.5)).r;
	float f2 = texture(foam_tex, centered * 4.2 + vec2(cos(TIME * 0.4), sin(TIME * 0.4)) * 0.35).r;

	float ripple_ring = sin(dist * 16.0 - TIME * 4.5 + f1 * 2.8) * 0.5 + 0.5;
	float core = smoothstep(0.75, 0.05, dist) * (0.55 + f2 * 0.55);
	float rings = smoothstep(0.35, 0.88, ripple_ring) * smoothstep(1.0, 0.25, dist) * (0.4 + f1 * 0.7);
	float edge = smoothstep(1.0, 0.55, dist);

	float foam_mix = clamp(core * 0.85 + rings * 0.7, 0.0, 1.0);
	vec3 col = mix(pool_tint.rgb * 0.55, foam_color.rgb, foam_mix);
	float alpha_foam = smoothstep(0.18, 0.78, foam_mix) * edge;

	ALBEDO = foam_color.rgb;
	EMISSION = foam_color.rgb * 0.04;
	ROUGHNESS = 0.58;
	SPECULAR = 0.22;
	ALPHA = clamp(alpha_foam * 0.72, 0.0, 0.76);
}
