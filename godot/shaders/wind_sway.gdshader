shader_type canvas_item;

uniform float sway_speed : hint_range(0.2, 6.0) = 1.8;
uniform float sway_strength : hint_range(0.0, 24.0) = 5.0;
uniform float phase_offset : hint_range(0.0, 6.28) = 0.0;

void vertex() {
	// Anchor base (UV.y == 1.0) and sway upper canopy/stalks smoothly in mountain breeze
	float height_factor = clamp(1.0 - UV.y, 0.0, 1.0);
	float wave = sin(TIME * sway_speed + phase_offset + VERTEX.y * 0.02);
	VERTEX.x += wave * sway_strength * height_factor * height_factor;
}
