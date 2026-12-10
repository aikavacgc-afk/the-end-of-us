extends Node2D

var _motes: Array[Dictionary] = []
var _time: float = 0.0

func _ready() -> void:
	for i in range(42):
		_motes.append({
			"pos": Vector2(randf_range(0.0, 480.0), randf_range(16.0, 165.0)),
			"vx": randf_range(-4.0, 4.0),
			"vy": randf_range(-4.5, -1.0),
			"phase": randf_range(0.0, TAU),
			"lime": i % 2 == 0
		})

func _process(delta: float) -> void:
	_time += delta
	for m in _motes:
		m["pos"].x += (m["vx"] + sin(_time * 1.2 + m["phase"]) * 3.0) * delta
		m["pos"].y += m["vy"] * delta
		if m["pos"].y < 10.0:
			m["pos"].y = 170.0
		if m["pos"].x < 0.0:
			m["pos"].x += 480.0
		elif m["pos"].x > 480.0:
			m["pos"].x -= 480.0
	queue_redraw()

func _draw() -> void:
	for m in _motes:
		var a: float = 0.28 + 0.48 * (0.5 + 0.5 * sin(_time * 2.5 + m["phase"]))
		var col := Color(0.55, 0.98, 0.42, a) if m["lime"] else Color(0.35, 0.94, 0.78, a * 0.85)
		draw_rect(Rect2(m["pos"].round(), Vector2(1, 1)), col)
