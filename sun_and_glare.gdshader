shader_type canvas_item;
render_mode blend_add;

uniform float camera_x = 0.0;
uniform float camera_y = 0.0;
uniform float sun_rays_intensity : hint_range(0.0, 0.5) = 0.26;
uniform float sun_glare_intensity : hint_range(0.0, 0.5) = 0.10;
uniform float green_glare_intensity : hint_range(0.0, 0.5) = 0.09;

float soft_circle(vec2 uv, vec2 center, float radius, float softness) {
	float d = length(uv - center);
	return smoothstep(radius + softness, radius - softness, d);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 aspect_uv = vec2(uv.x * 1.777, uv.y);

	// 1. Объёмные лучи солнца (god rays) сквозь густую крону джунглей
	float ray_coord = uv.x * 1.05 - uv.y * 0.62 + camera_x * 0.0004;
	float ray1 = pow(max(0.0, sin(ray_coord * 13.0 + sin(TIME * 0.3) * 0.3)), 3.0);
	float ray2 = pow(max(0.0, sin(ray_coord * 22.0 + 1.4 - TIME * 0.18)), 4.0);
	float ray3 = pow(max(0.0, sin(ray_coord * 8.0 + 0.5)), 2.5);
	float ray_fade = smoothstep(0.92, 0.02, uv.y) * smoothstep(0.0, 0.22, uv.x);
	float rays = (ray1 * 0.50 + ray2 * 0.25 + ray3 * 0.25) * ray_fade * sun_rays_intensity;

	vec3 sun_col = vec3(1.0, 0.96, 0.72) * rays;

	// 2. Слабые блики солнца в камеру
	vec2 sun_pos = vec2(0.58 - camera_x * 0.00018, 0.12);
	vec2 center = vec2(0.888, 0.5);
	vec2 sun_a = vec2(sun_pos.x * 1.777, sun_pos.y);
	vec2 dir = center - sun_a;

	float flare1 = soft_circle(aspect_uv, sun_a + dir * 0.35, 0.032, 0.028) * 0.50;
	float flare2 = soft_circle(aspect_uv, sun_a + dir * 0.72, 0.060, 0.048) * 0.32;
	float sun_halo = soft_circle(aspect_uv, sun_a, 0.24, 0.20) * 0.42;
	float pulse = 0.88 + 0.12 * sin(TIME * 1.5 + camera_x * 0.02);

	vec3 flare_col = vec3(1.0, 0.95, 0.78) * (flare1 + flare2 + sun_halo) * sun_glare_intensity * pulse;

	// 3. Лёгкие зелёные блики и световые пятна от листьев
	float g_shift = sin(camera_x * 0.006 + TIME * 0.4) * 0.03;
	float g1 = soft_circle(aspect_uv, vec2(0.42 + g_shift, 0.28), 0.055, 0.045) * 0.60;
	float g2 = soft_circle(aspect_uv, vec2(1.25 - g_shift * 1.3, 0.22), 0.045, 0.04) * 0.50;
	float g3 = soft_circle(aspect_uv, vec2(0.95 + g_shift * 0.8, 0.68), 0.070, 0.06) * 0.35;

	vec3 green_col = vec3(0.45, 0.95, 0.52) * (g1 + g2 + g3) * green_glare_intensity;

	vec3 surface_col = sun_col + flare_col + green_col;

	// В подземной яме убираем привязанные к камере блики и оставляем только лёгкие статичные лучи сверху
	float pit_blend = smoothstep(60.0, 220.0, camera_y);
	float pit_x = camera_x + (uv.x - 0.5) * 320.0 - uv.y * 24.0;
	float s1 = exp(-pow((pit_x - 1205.0) / 34.0, 2.0)) * 0.90;
	float s2 = exp(-pow((pit_x - 1280.0) / 48.0, 2.0)) * 0.85;
	float s3 = exp(-pow((pit_x - 1355.0) / 30.0, 2.0)) * 0.70;
	float pit_shimmer = 0.92 + 0.08 * sin(TIME * 0.7 + pit_x * 0.03);
	float pit_fade = smoothstep(0.86, 0.0, uv.y) * smoothstep(0.0, 0.06, uv.y);
	float pit_rays = (s1 + s2 + s3) * pit_fade * pit_shimmer * 0.11;
	vec3 pit_col = vec3(0.74, 0.86, 0.95) * pit_rays;

	COLOR = vec4(mix(surface_col, pit_col, pit_blend), 1.0);
}
