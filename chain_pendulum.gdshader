shader_type canvas_item;

uniform float sway_strength : hint_range(-12.0, 12.0) = 0.0;
uniform vec2 pixel_size = vec2(12.0, 200.0);

void fragment() {
	float weight = UV.y * UV.y;
	vec2 offset = vec2(-sway_strength * weight / max(pixel_size.x, 1.0), 0.0);
	vec2 uv = vec2(UV.x + offset.x, UV.y);
	if (uv.x < 0.0 || uv.x > 1.0) {
		discard;
	}
	COLOR = texture(TEXTURE, uv);
}
