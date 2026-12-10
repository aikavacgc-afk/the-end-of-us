shader_type canvas_item;

uniform float sway_speed : hint_range(0.2, 5.0) = 2.1;
uniform float sway_strength : hint_range(0.0, 5.0) = 2.2;
uniform float phase_offset : hint_range(0.0, 6.28) = 0.0;
uniform vec2 pixel_size = vec2(12.0, 52.0);

void fragment() {
	float weight = UV.y * UV.y;
	// Для широких слоёв с несколькими лозами задаём разную фазу по X, чтобы каждая лоза качалась в свою сторону
	float spatial_phase = (pixel_size.x > 64.0) ? floor(UV.x * pixel_size.x / 24.0) * 2.37 : 0.0;
	float ph = phase_offset + spatial_phase;
	float draft = sin(TIME * sway_speed + ph + UV.y * 2.6) * 0.72
	            + sin(TIME * sway_speed * 2.15 + ph * 1.6) * 0.28;
	vec2 offset = vec2(draft * sway_strength * weight / max(pixel_size.x, 1.0), 0.0);
	vec2 uv = floor((UV + offset) * pixel_size) / pixel_size;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		discard;
	}
	COLOR = texture(TEXTURE, uv);
}
