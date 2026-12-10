shader_type canvas_item;

uniform float sway_speed : hint_range(0.2, 5.0) = 1.6;
uniform float sway_strength : hint_range(0.0, 4.0) = 1.1;
uniform float phase_offset : hint_range(0.0, 6.28) = 0.0;

void fragment() {
	vec2 grid = vec2(28.0, 28.0);
	float weight = UV.y * (1.0 - UV.x * 0.4);
	float draft = sin(TIME * sway_speed + phase_offset + UV.y * 3.0) * 0.7
	            + sin(TIME * sway_speed * 2.3 + phase_offset) * 0.3;
	vec2 offset = vec2(draft * sway_strength * weight / grid.x, 0.0);
	vec2 uv = floor((UV + offset) * grid) / grid;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		discard;
	}
	COLOR = texture(TEXTURE, uv);
}
