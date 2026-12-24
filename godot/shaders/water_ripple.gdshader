shader_type canvas_item;

uniform vec4 shallow_color : source_color = vec4(0.42, 0.72, 0.70, 0.88);
uniform vec4 deep_color : source_color = vec4(0.27, 0.56, 0.60, 0.92);
uniform vec4 foam_color : source_color = vec4(0.98, 0.96, 0.90, 0.62);
uniform float flow_speed : hint_range(0.1, 3.0) = 0.65;

void fragment() {
	vec2 uv = UV;
	float w1 = sin(uv.y * 28.0 - TIME * flow_speed * 4.5 + sin(uv.x * 12.0)) * 0.5 + 0.5;
	float w2 = sin(uv.y * 46.0 - TIME * flow_speed * 6.2 + uv.x * 16.0) * 0.5 + 0.5;
	float ripple = smoothstep(0.76, 0.96, w1 * 0.6 + w2 * 0.4);

	vec4 base_col = mix(shallow_color, deep_color, uv.x * 0.6 + uv.y * 0.4);
	vec4 final_col = mix(base_col, foam_color, ripple * 0.55);

	// Soft feathered left bank edge
	float edge_alpha = smoothstep(0.0, 0.16, uv.x);
	COLOR = vec4(final_col.rgb, final_col.a * edge_alpha);
}
