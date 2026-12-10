shader_type canvas_item;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float glint_active : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.01) {
		discard;
	}

	vec3 col = mix(tex.rgb, vec3(1.0, 1.0, 1.0), flash_amount);

	// Лёгкие белые/голубоватые блики во время мигания после телепортации
	if (glint_active > 0.5) {
		float diag = sin((UV.x + UV.y) * 26.0 - TIME * 14.0);
		float sparkle = smoothstep(0.86, 1.0, diag);
		col = mix(col, vec3(0.95, 1.0, 1.0), sparkle * 0.75);
		col += sparkle * vec3(0.25, 0.35, 0.4);
	}

	COLOR = vec4(col, tex.a);
}
