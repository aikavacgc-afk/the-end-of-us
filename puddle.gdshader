shader_type canvas_item;

uniform vec2 pixel_size = vec2(32.0, 6.0);
uniform vec4 top_color : source_color = vec4(0.14, 0.56, 0.48, 0.68);
uniform vec4 bottom_color : source_color = vec4(0.05, 0.24, 0.23, 0.78);
uniform vec4 foam_color : source_color = vec4(0.72, 0.96, 0.88, 0.75);

uniform vec2 ripple_1 = vec2(-10.0, -100.0);
uniform vec2 ripple_2 = vec2(-10.0, -100.0);
uniform vec2 ripple_strengths = vec2(1.0, 1.0);
uniform float current_time = 0.0;

float eval_ripple(vec2 rip, float strength, float u) {
	float age = current_time - rip.y;
	if (age < 0.0 || age > 1.2) {
		return 0.0;
	}
	float dist = abs(u - rip.x);
	float radius = age * (0.38 + 0.08 * strength);
	float ring = exp(-abs(dist - radius) * 26.0) * sin((dist - radius) * 34.0);
	float fade = (1.0 - age / 1.2);
	return ring * fade * strength;
}

void fragment() {
	vec2 uv = floor(UV * pixel_size) / pixel_size;

	// Овальная форма лужи с пиксельными краями
	vec2 centered = (uv - vec2(0.5, 0.55)) * vec2(2.0, 2.2);
	float oval = dot(centered, centered);
	if (oval > 0.92) {
		discard;
	}

	float rip = eval_ripple(ripple_1, ripple_strengths.x, uv.x)
	          + eval_ripple(ripple_2, ripple_strengths.y, uv.x);

	float wave = sin(uv.x * 22.0 + TIME * 2.2) * 0.06 + rip * 0.28;
	float depth = clamp(uv.y + wave * 0.25, 0.0, 1.0);
	vec4 col = mix(top_color, bottom_color, floor(depth * 3.0) / 3.0);

	// Лёгкий блик на поверхности и от ряби
	if (uv.y < 0.22 || oval > 0.76) {
		col = mix(col, foam_color, 0.42);
	}
	col.rgb += max(0.0, rip) * vec3(0.24, 0.40, 0.36);

	COLOR = col;
}
