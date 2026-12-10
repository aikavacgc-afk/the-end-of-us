shader_type canvas_item;

// Захватываем изображение экрана под этим слоем
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

// --- Геометрия ЭЛТ (старый телевизор) ---
uniform float curvature : hint_range(0.0, 12.0) = 6.5; // Искривление экрана
uniform float vignette_intensity : hint_range(0.0, 2.0) = 0.25; // Затемнение по краям
uniform float black_lift : hint_range(0.0, 0.08) = 0.015; // Лёгкое свечение тёмных участков (люминофор)

// --- Динамическое свечение изображения (лёгкий ЭЛТ-блум) ---
uniform float bloom_intensity : hint_range(0.0, 0.8) = 0.22; // Сила мягкого свечения светлых участков
uniform float bloom_threshold : hint_range(0.0, 0.9) = 0.35; // Порог яркости для свечения

// --- Резкость и красно-синие полосы по краям объектов (VHS / NTSC) ---
uniform float chroma_aberration : hint_range(0.0, 5.0) = 1.4; // Базовый сдвиг красного и синего каналов
uniform float edge_fringe_intensity : hint_range(0.0, 2.0) = 0.85; // Красно-синие полосы на резких краях объектов
uniform float edge_sharpness : hint_range(0.0, 1.5) = 0.35; // Лёгкое «перешарпливание» как на старых камерах

// --- Сканлайны и прозрачные шумовые полоски ---
uniform float scanline_opacity : hint_range(0.0, 1.0) = 0.14; // Прозрачность горизонтальных строк
uniform float scanline_count : hint_range(50.0, 1000.0) = 180.0; // Количество строк (под 180p)
uniform float vhs_streaks_opacity : hint_range(0.0, 0.4) = 0.06; // Очень прозрачные шумовые полоски VHS
uniform float noise_intensity : hint_range(0.0, 0.2) = 0.025; // Мелкий аналоговый шум (зерно)
uniform float jitter_intensity : hint_range(0.0, 3.0) = 0.45; // Лёгкое горизонтальное дрожание строк

// Искривление экрана под выпуклый кинескоп
vec2 curve_uv(vec2 uv) {
	uv = uv * 2.0 - 1.0;
	vec2 offset = abs(uv.yx) / vec2(curvature, curvature);
	uv = uv + uv * offset * offset;
	uv = uv * 0.5 + 0.5;
	return uv;
}

// Быстрый 1D/2D хэш-шум
float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Яркость (luma) для поиска границ объектов
float get_luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	if (curvature > 0.0) {
		uv = curve_uv(uv);
	}

	// Чёрные полосы/рамка за пределами экрана остаются нетронутыми
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		float px = SCREEN_PIXEL_SIZE.x;
		float py = SCREEN_PIXEL_SIZE.y;
		float time_step = floor(TIME * 24.0); // 24 кадра/с для аналогового мерцания

		// 1. Лёгкое дрожание строк (VHS tracking jitter)
		float row_id = floor(uv.y * scanline_count);
		float row_rand = hash11(row_id + time_step * 0.37);
		float jitter = (row_rand - 0.5) * 2.0 * px * jitter_intensity;

		// Едва заметная «плывущая» полоса трекинга
		float tracking_pos = fract(TIME * 0.09);
		float tracking_band = smoothstep(0.06, 0.0, abs(uv.y - tracking_pos));
		jitter += tracking_band * (hash11(row_id + TIME) - 0.5) * px * 2.5 * jitter_intensity;

		vec2 sample_uv = vec2(clamp(uv.x + jitter, 0.001, 0.999), uv.y);

		// 2. Хроматическая аберрация (усиливается к краям экрана)
		float edge_dist = length(uv - vec2(0.5));
		float ca_offset = px * chroma_aberration * (0.65 + edge_dist * 1.1);

		float r_chan = texture(screen_texture, vec2(clamp(sample_uv.x + ca_offset, 0.0, 1.0), sample_uv.y)).r;
		float g_chan = texture(screen_texture, sample_uv).g;
		float b_chan = texture(screen_texture, vec2(clamp(sample_uv.x - ca_offset, 0.0, 1.0), sample_uv.y)).b;
		vec3 color = vec3(r_chan, g_chan, b_chan);

		// 3. Красно-синие полосы от резкости на границах объектов (VHS sharpening / ringing)
		vec3 left_col = texture(screen_texture, vec2(clamp(sample_uv.x - px * 1.5, 0.0, 1.0), sample_uv.y)).rgb;
		vec3 right_col = texture(screen_texture, vec2(clamp(sample_uv.x + px * 1.5, 0.0, 1.0), sample_uv.y)).rgb;
		float luma_c = get_luma(color);
		float luma_l = get_luma(left_col);
		float luma_r = get_luma(right_col);

		float edge_grad = luma_l - luma_r;
		float high_freq = (luma_c * 2.0 - luma_l - luma_r);

		color += high_freq * edge_sharpness * 0.5;
		color.r += max(0.0, edge_grad) * edge_fringe_intensity * 0.65;
		color.b += max(0.0, -edge_grad) * edge_fringe_intensity * 0.70;
		color.g += abs(edge_grad) * edge_fringe_intensity * 0.08;

		// 4. Лёгкое динамическое свечение (мягкий блум светлых областей внутри экрана)
		vec2 b_off = vec2(px * 4.5, py * 4.5);
		vec3 blur_col = (
			textureLod(screen_texture, clamp(sample_uv + vec2(b_off.x, b_off.y), 0.002, 0.998), 2.2).rgb +
			textureLod(screen_texture, clamp(sample_uv + vec2(-b_off.x, b_off.y), 0.002, 0.998), 2.2).rgb +
			textureLod(screen_texture, clamp(sample_uv + vec2(b_off.x, -b_off.y), 0.002, 0.998), 2.2).rgb +
			textureLod(screen_texture, clamp(sample_uv + vec2(-b_off.x, -b_off.y), 0.002, 0.998), 2.2).rgb
		) * 0.25;
		float blur_luma = get_luma(blur_col);
		float glow_mask = smoothstep(bloom_threshold, 1.0, blur_luma);
		float dynamic_pulse = 0.88 + 0.12 * sin(TIME * 3.2 + uv.y * 5.0);
		color += blur_col * glow_mask * bloom_intensity * dynamic_pulse;

		// 5. Горизонтальные строки развёртки (Scanlines)
		float scanline = sin(uv.y * scanline_count * 3.14159265 * 2.0) * 0.5 + 0.5;
		color *= 1.0 - scanline * scanline_opacity;

		// 6. Очень прозрачные горизонтальные шумовые полоски (VHS tape streaks)
		float streak_row = floor(uv.y * scanline_count * 1.5);
		float streak_trigger = hash11(streak_row * 13.7 + time_step * 7.13);
		float streak_mask = smoothstep(0.78, 0.99, streak_trigger);
		float streak_wave = hash12(vec2(floor(uv.x * 90.0) + time_step, streak_row));
		float streak_alpha = streak_mask * (0.35 + 0.65 * streak_wave) * vhs_streaks_opacity;
		vec3 streak_color = mix(vec3(0.85, 0.9, 1.0), vec3(1.0, 0.85, 0.9), hash11(streak_row + time_step));
		color = mix(color, color + streak_color * 0.55, streak_alpha);
		color += tracking_band * (hash12(uv * 200.0 + TIME) - 0.5) * vhs_streaks_opacity * 1.2;

		// 7. Мелкое аналоговое зерно (шум)
		float grain = (hash12(uv * vec2(320.0, 180.0) + fract(TIME * 17.0) * 100.0) - 0.5) * noise_intensity;
		color += grain;

		// 8. Подъём чёрного (свечение люминофора) и виньетка по углам
		color = max(color, vec3(black_lift));
		vec2 vig_uv = uv * (1.0 - uv.yx);
		float vig = clamp(vig_uv.x * vig_uv.y * 16.0, 0.0, 1.0);
		vig = pow(vig, vignette_intensity);
		color *= vig;

		COLOR = vec4(clamp(color, 0.0, 1.0), 1.0);
	}
}
