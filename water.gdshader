shader_type canvas_item;

uniform float flow_speed : hint_range(0.0, 2.0) = 0.25;
uniform vec4 top_color : source_color = vec4(0.14, 0.56, 0.48, 0.90);
uniform vec4 bottom_color : source_color = vec4(0.05, 0.24, 0.23, 0.96);
uniform vec4 foam_color : source_color = vec4(0.72, 0.96, 0.88, 0.92);

// До 4 активных импульсов ряби: (u_pos, start_time) и их сила в ripple_strengths
uniform vec2 ripple_1 = vec2(-10.0, -100.0);
uniform vec2 ripple_2 = vec2(-10.0, -100.0);
uniform vec2 ripple_3 = vec2(-10.0, -100.0);
uniform vec2 ripple_4 = vec2(-10.0, -100.0);
uniform vec4 ripple_strengths = vec4(1.0, 1.0, 1.0, 1.0);
uniform float current_time = 0.0;

float eval_ripple(vec2 rip, float strength, float u, float v) {
	float age = current_time - rip.y;
	if (age < 0.0 || age > 1.4) {
		return 0.0;
	}
	float dist = abs(u - rip.x);
	float radius = age * (0.20 + 0.04 * strength);
	float ring = exp(-abs(dist - radius) * 40.0) * sin((dist - radius) * 52.0);
	float fade = (1.0 - age / 1.4) * smoothstep(0.45, 0.0, v);
	return ring * fade * strength;
}

void fragment() {
	vec2 grid = vec2(380.0, 74.0);
	vec2 uv = floor(UV * grid) / grid;

	float rip = 0.0;
	rip += eval_ripple(ripple_1, ripple_strengths.x, uv.x, uv.y);
	rip += eval_ripple(ripple_2, ripple_strengths.y, uv.x, uv.y);
	rip += eval_ripple(ripple_3, ripple_strengths.z, uv.x, uv.y);
	rip += eval_ripple(ripple_4, ripple_strengths.w, uv.x, uv.y);

	float wave = sin(uv.x * 26.0 - TIME * flow_speed * 5.0) * 0.014
	           + sin(uv.x * 49.0 + TIME * flow_speed * 3.0) * 0.008
	           + rip * 0.035;

	float surface_y = uv.y + wave;
	if (surface_y < 0.08) {
		discard;
	}

	float depth = floor(clamp((surface_y - 0.08) / 0.92, 0.0, 1.0) * 6.0) / 6.0;
	vec4 col = mix(top_color, bottom_color, depth);

	float ray_a = sin(uv.x * 17.0 - uv.y * 5.0 + TIME * 1.15);
	float ray_b = sin(uv.x * 29.0 + uv.y * 7.0 - TIME * 0.85 + 1.4);
	float ray_c = sin(uv.x * 43.0 - uv.y * 4.0 + TIME * 0.55 + 2.7);
	float caustic = clamp((ray_a * 0.45 + ray_b * 0.35 + ray_c * 0.20), 0.0, 1.0);
	float caustic_mask = smoothstep(0.42, 0.88, caustic) * (1.0 - depth * 0.75);
	caustic_mask = floor(caustic_mask * 3.0) / 3.0;
	col.rgb += vec3(0.14, 0.26, 0.20) * caustic_mask;

	if (surface_y < 0.11) {
		col = foam_color;
	}
	col.rgb += max(0.0, rip) * vec3(0.18, 0.32, 0.28);

	COLOR = col;
}
