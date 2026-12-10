shader_type canvas_item;

void fragment() {
	// Привязка к пиксельной сетке текстуры 480x200 для чётких 16-битных пикселей
	vec2 grid = vec2(480.0, 200.0);
	vec2 p_uv = floor(UV * grid) / grid;
	vec4 col = texture(TEXTURE, UV);

	// Анимируем только область дальнего водопада (x: 0.275..0.380, y: 0.48..0.85)
	if (p_uv.x > 0.275 && p_uv.x < 0.380 && p_uv.y > 0.48 && p_uv.y < 0.85 && col.a > 0.1) {
		float col_idx = floor(p_uv.x * 480.0);
		float row_idx = floor(p_uv.y * 200.0);
		// Вертикальные пиксельные струи, бегущие строго вниз
		float t_step = floor(TIME * 10.0);
		float streak = fract(sin(col_idx * 12.9898) * 43758.5453);
		float fall = mod(row_idx - t_step * (1.0 + floor(streak * 2.0)) + floor(streak * 16.0), 12.0);
		if (fall < 3.0) {
			col.rgb += vec3(0.14, 0.18, 0.18);
		} else if (fall > 9.0) {
			col.rgb -= vec3(0.06, 0.04, 0.02);
		}
	}

	COLOR = col;
}
