extends Node2D

var _time: float = 0.0
var _spores: Array[Dictionary] = []
var _torches: Array[Sprite2D] = []

func _floor_y_at(x: float) -> float:
	if x <= -124.0:
		return -14.0
	elif x < 10.0:
		var t: float = (x + 124.0) / 134.0
		var s: float = t * t * (3.0 - 2.0 * t)
		return -12.0 + s * 36.0
	return 24.0

func _ready() -> void:
	for child in get_children():
		if child is Sprite2D and child.name.begins_with("Torch"):
			_torches.append(child)

	for i in range(48):
		var sx: float = randf_range(-140.0, 620.0)
		var max_y: float = _floor_y_at(sx) - 7.0
		var sy: float = randf_range(-64.0, maxf(-60.0, max_y))
		_spores.append({
			"pos": Vector2(sx, sy),
			"vel": Vector2(randf_range(-4.5, 4.5), randf_range(-2.6, 1.2)),
			"phase": randf_range(0.0, TAU),
			"warm": i % 2 == 0
		})

func _process(delta: float) -> void:
	_time += delta

	var frame_idx: int = int(_time * 8.0) % 3
	for i in range(_torches.size()):
		var t: Sprite2D = _torches[i]
		t.frame = (frame_idx + i) % 3
		var l := t.get_node_or_null("Light") as PointLight2D
		if l:
			l.energy = 0.85 + sin(_time * 9.1 + float(i) * 1.3) * 0.09 + sin(_time * 16.7 + float(i)) * 0.04

	for s in _spores:
		s["pos"] += s["vel"] * delta
		s["pos"].y += sin(_time * 1.4 + s["phase"]) * 1.8 * delta
		var floor_limit: float = _floor_y_at(s["pos"].x) - 6.0
		if s["pos"].y > floor_limit:
			s["pos"].y = floor_limit
			s["vel"].y = -absf(s["vel"].y) - 0.5
		elif s["pos"].y < -66.0:
			s["pos"].y = -66.0
			s["vel"].y = absf(s["vel"].y) + 0.3
		if s["pos"].x < -145.0:
			s["pos"].x = 620.0
		elif s["pos"].x > 625.0:
			s["pos"].x = -140.0

	queue_redraw()

func _draw() -> void:
	for s in _spores:
		var a: float = 0.10 + 0.16 * (0.5 + 0.5 * sin(_time * 2.4 + s["phase"]))
		var c := Color(0.95, 0.78, 0.52, a) if s["warm"] else Color(0.55, 0.82, 0.68, a)
		draw_rect(Rect2(s["pos"].round(), Vector2(1, 1)), c)
