extends Node2D

@export var area_size: Vector2 = Vector2(480.0, 180.0)
@export var firefly_count: int = 18
@export var pollen_count: int = 20

var _fireflies: Array[Dictionary] = []
var _pollen: Array[Dictionary] = []

func _ready() -> void:
	for i in range(firefly_count):
		_fireflies.append({
			"pos": Vector2(randf() * area_size.x, randf_range(35.0, area_size.y - 12.0)),
			"vel": Vector2(randf_range(-9.0, 9.0), randf_range(-6.0, 6.0)),
			"phase": randf() * TAU,
			"speed": randf_range(1.5, 3.2)
		})
	for i in range(pollen_count):
		_pollen.append({
			"pos": Vector2(randf() * area_size.x, randf_range(10.0, area_size.y - 10.0)),
			"vel": Vector2(randf_range(3.0, 8.0), randf_range(2.0, 5.0)),
			"phase": randf() * TAU
		})

func _process(delta: float) -> void:
	for f in _fireflies:
		f["phase"] += delta * f["speed"]
		f["pos"] += f["vel"] * delta + Vector2(sin(f["phase"]) * 4.0, cos(f["phase"] * 1.3) * 3.0) * delta
		f["pos"].x = wrapf(f["pos"].x, 0.0, area_size.x)
		f["pos"].y = clampf(f["pos"].y, 25.0, area_size.y - 10.0)

	for p in _pollen:
		p["phase"] += delta * 1.6
		p["pos"] += p["vel"] * delta + Vector2(sin(p["phase"]) * 2.5, 0.0) * delta
		p["pos"].x = wrapf(p["pos"].x, 0.0, area_size.x)
		p["pos"].y = wrapf(p["pos"].y, 5.0, area_size.y)

	queue_redraw()

func _draw() -> void:
	for f in _fireflies:
		var pulse: float = 0.35 + 0.65 * (sin(f["phase"]) * 0.5 + 0.5)
		var pos: Vector2 = f["pos"].round()
		draw_rect(Rect2(pos - Vector2(1, 1), Vector2(3, 3)), Color(0.55, 0.95, 0.35, 0.22 * pulse))
		draw_rect(Rect2(pos, Vector2(1, 1)), Color(0.85, 1.0, 0.55, 0.90 * pulse))

	for p in _pollen:
		var pos: Vector2 = p["pos"].round()
		draw_rect(Rect2(pos, Vector2(1, 1)), Color(0.95, 0.92, 0.68, 0.38))
