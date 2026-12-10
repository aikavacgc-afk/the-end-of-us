extends Node2D

var _emitters: Array[Dictionary] = [
	{"start": Vector2(656, -65), "floor_y": -8.0, "timer": 0.4},
	{"start": Vector2(678, -69), "floor_y": -8.0, "timer": 1.9},
	{"start": Vector2(731, -88), "floor_y": -66.0, "timer": 1.1},
	{"start": Vector2(789, -24), "floor_y": 2.0, "timer": 0.8},
	{"start": Vector2(811, -32), "floor_y": 2.0, "timer": 2.3},
	{"start": Vector2(906, -42), "floor_y": -13.0, "timer": 1.4},
	{"start": Vector2(928, -36), "floor_y": -13.0, "timer": 2.8},
	{"start": Vector2(834, -97), "floor_y": -74.0, "timer": 0.9},
	{"start": Vector2(918, -94), "floor_y": -68.0, "timer": 2.1},
	{"start": Vector2(983, 209), "floor_y": 243.0, "timer": 0.7},
	{"start": Vector2(886, 285), "floor_y": 311.0, "timer": 1.8},
	{"start": Vector2(1559, 200), "floor_y": 226.0, "timer": 1.2},
	{"start": Vector2(1582, 294), "floor_y": 319.0, "timer": 2.4},
]

var _drops: Array[Dictionary] = []
var _splashes: Array[Dictionary] = []

func _process(delta: float) -> void:
	for e in _emitters:
		e["timer"] -= delta
		if e["timer"] <= 0.0:
			e["timer"] = randf_range(1.6, 3.8)
			_drops.append({
				"pos": e["start"],
				"vy": 12.0,
				"floor_y": e["floor_y"]
			})

	for i in range(_drops.size() - 1, -1, -1):
		var d: Dictionary = _drops[i]
		d["vy"] += 220.0 * delta
		d["pos"].y += d["vy"] * delta
		if d["pos"].y >= d["floor_y"]:
			_splashes.append({"pos": Vector2(d["pos"].x, d["floor_y"]), "life": 0.25})
			_drops.remove_at(i)

	for i in range(_splashes.size() - 1, -1, -1):
		_splashes[i]["life"] -= delta
		if _splashes[i]["life"] <= 0.0:
			_splashes.remove_at(i)

	queue_redraw()

func _draw() -> void:
	for d in _drops:
		var p: Vector2 = d["pos"].round()
		draw_rect(Rect2(p, Vector2(1, 2)), Color(0.55, 0.88, 0.96, 0.85))
		draw_rect(Rect2(p + Vector2(0, 1), Vector2(1, 1)), Color(0.85, 0.98, 1.0, 0.95))

	for s in _splashes:
		var t: float = s["life"] / 0.25
		var spread: float = (1.0 - t) * 4.0
		var p: Vector2 = s["pos"].round()
		draw_rect(Rect2(p + Vector2(-spread, -t * 2.0), Vector2(1, 1)), Color(0.75, 0.95, 1.0, t))
		draw_rect(Rect2(p + Vector2(spread, -t * 2.0), Vector2(1, 1)), Color(0.75, 0.95, 1.0, t))
