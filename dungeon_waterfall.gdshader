shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 grid = vec2(480.0, 180.0);
	vec2 p_uv = floor(UV * grid) / grid;
	vec4 col = texture(TEXTURE, UV);

	bool in_wf1 = (p_uv.x > 0.281 && p_uv.x < 0.315 && p_uv.y > 0.665 && p_uv.y < 0.990);
	bool in_wf2 = (p_uv.x > 0.798 && p_uv.x < 0.831 && p_uv.y > 0.510 && p_uv.y < 0.990);

	if ((in_wf1 || in_wf2) && col.a > 0.1) {
		float col_idx = floor(p_uv.x * 480.0);
		float row_idx = floor(p_uv.y * 180.0);
		float t_step = floor(TIME * 10.0);
		float streak = fract(sin(col_idx * 12.9898) * 43758.5453);
		float fall = mod(row_idx - t_step * (1.0 + floor(streak * 2.0)) + floor(streak * 14.0), 10.0);
		if (fall < 3.0) {
			col.rgb += vec3(0.14, 0.20, 0.22);
		} else if (fall > 7.5) {
			col.rgb -= vec3(0.06, 0.04, 0.02);
		}
	}

	COLOR = col;
}
