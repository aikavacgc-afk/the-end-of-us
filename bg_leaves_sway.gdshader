shader_type canvas_item;

uniform float sway_speed : hint_range(0.1, 5.0) = 1.4;
uniform float sway_strength : hint_range(0.0, 5.0) = 1.5;
uniform float phase_offset : hint_range(0.0, 10.0) = 0.0;

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	float wave = sin(TIME * sway_speed + UV.y * 12.0 + UV.x * 6.0 + phase_offset);
	float offset_x = round(wave * sway_strength) * px.x;
	vec2 sample_uv = vec2(fract(UV.x + offset_x), UV.y);
	COLOR = texture(TEXTURE, sample_uv);
}
