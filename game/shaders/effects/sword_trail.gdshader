shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 trail_color : source_color = vec4(0.76, 0.94, 1.0, 1.0);
uniform float intensity = 1.6;

void fragment() {
	float edge = sin(clamp(UV.y, 0.0, 1.0) * 3.14159);
	float tail = smoothstep(0.0, 0.85, UV.x) * smoothstep(1.0, 0.82, UV.x);
	float a = edge * tail;
	ALBEDO = trail_color.rgb * intensity;
	ALPHA = a * 0.85;
}
