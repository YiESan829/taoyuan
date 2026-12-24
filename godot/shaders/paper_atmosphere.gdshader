shader_type canvas_item;

uniform float paper_strength : hint_range(0.0, 0.25) = 0.055;
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.14;
uniform vec4 warm_tint : source_color = vec4(0.99, 0.96, 0.89, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float grain = hash21(floor(uv * vec2(420.0, 240.0))) - 0.5;
	vec2 centered = uv - vec2(0.5);
	float vig = smoothstep(0.32, 0.82, length(centered));

	vec3 col = mix(warm_tint.rgb, vec3(0.24, 0.19, 0.14), vig * 0.5);
	float alpha = paper_strength * (0.5 + grain * 0.7) + vig * vignette_strength;
	COLOR = vec4(col, clamp(alpha, 0.0, 0.35));
}
