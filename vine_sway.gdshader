shader_type canvas_item;

uniform float swing : hint_range(-12.0, 12.0) = 0.0;
uniform float shudder : hint_range(0.0, 1.0) = 0.0;
uniform float sync_time = 0.0;

void vertex() {
	// Верх лианы (UV.y == 0.0) закреплён на краю скалы, низ (UV.y == 1.0) свободно качается
	float weight = clamp(UV.y, 0.0, 1.0);
	float wind = sin(sync_time * 1.9 + UV.y * 4.5) * 1.8;
	float jolt = sin(sync_time * 48.0 + UV.y * 9.0) * 1.6 * shudder;
	VERTEX.x += round((wind + swing * sin(UV.y * 2.2) + jolt) * weight);
}
