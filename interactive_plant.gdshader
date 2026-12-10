shader_type canvas_item;

uniform float bend : hint_range(-12.0, 12.0) = 0.0;
uniform float sway_phase : hint_range(0.0, 10.0) = 0.0;
uniform float squash : hint_range(0.0, 0.4) = 0.0;

void vertex() {
	// Основание растения (UV.y == 1.0) неподвижно, верхушка (UV.y == 0.0) гнётся
	float weight = clamp(1.0 - UV.y, 0.0, 1.0);
	float ambient = sin(TIME * 2.2 + sway_phase) * 0.65;
	VERTEX.x += round((bend + ambient) * weight * weight);
	VERTEX.y += squash * weight * 4.0;
}
