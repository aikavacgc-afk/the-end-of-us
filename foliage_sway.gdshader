shader_type canvas_item;

uniform float sway_speed : hint_range(0.1, 6.0) = 1.8;
uniform float sway_strength : hint_range(0.0, 6.0) = 1.6;
uniform float phase_offset : hint_range(0.0, 10.0) = 0.0;

void vertex() {
	// Верхняя часть кроны (UV.y ближе к 0) колышется сильнее, основание почти неподвижно
	float weight = clamp(1.0 - UV.y, 0.0, 1.0);
	float wave = sin(TIME * sway_speed + phase_offset + UV.y * 3.0);
	// Лёгкое пошаговое смещение в духе пиксель-арта
	VERTEX.x += round(wave * sway_strength * weight);
}
