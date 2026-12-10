extends Node2D

var _time: float = 0.0
var _bunks: Array[Dictionary] = [
	{"pos": Vector2(52, -32), "w": 22.0, "top_y": -58.0, "phase": 0.4},
	{"pos": Vector2(191, -2), "w": 24.0, "top_y": -36.0, "phase": 1.8},
	{"pos": Vector2(350, 0),  "w": 36.0, "top_y": -24.0, "phase": 3.2},
	{"pos": Vector2(577, -2), "w": 24.0, "top_y": -36.0, "phase": 4.6},
]

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var chain_col := Color(0.16, 0.19, 0.22, 0.90)
	var wood_dark := Color(0.14, 0.10, 0.07, 0.95)
	var wood_mid  := Color(0.22, 0.15, 0.10, 0.95)
	var wood_hi   := Color(0.28, 0.20, 0.14, 0.95)
	var cloth_col := Color(0.18, 0.22, 0.24, 0.95)

	for b in _bunks:
		var ph: float = b["phase"]
		# Лёгкое дрожание от сквозняка в камере
		var sway_x: float = sin(_time * 2.1 + ph) * 0.65 + sin(_time * 5.7 + ph * 1.3) * 0.25
		var sway_y: float = cos(_time * 3.4 + ph) * 0.25
		var p: Vector2 = (b["pos"] + Vector2(sway_x, sway_y)).round()
		var hw: float = b["w"] * 0.5
		var top_y: float = b["top_y"]

		# Цепи крепления к потолку камеры
		for cx in [p.x - hw + 2.0, p.x + hw - 3.0]:
			var cy: float = top_y
			while cy < p.y:
				draw_rect(Rect2(Vector2(cx, cy), Vector2(1, 2)), chain_col)
				cy += 3.0

		# Деревянная висячая койка
		draw_rect(Rect2(Vector2(p.x - hw, p.y), Vector2(b["w"], 4)), wood_dark)
		draw_rect(Rect2(Vector2(p.x - hw + 1, p.y + 1), Vector2(b["w"] - 2, 2)), wood_mid)
		draw_rect(Rect2(Vector2(p.x - hw + 1, p.y), Vector2(b["w"] - 2, 1)), wood_hi)
		# Тонкий матрас/тряпка сверху
		draw_rect(Rect2(Vector2(p.x - hw + 3, p.y - 2), Vector2(b["w"] - 6, 2)), cloth_col)
