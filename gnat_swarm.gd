extends Node2D

@export var swarm_count: int = 16
@export var swarm_radius: Vector2 = Vector2(44.0, 10.0)
@export var avoid_radius: float = 68.0
@export var max_local_y: float = 6.0 # Не опускаться ниже поверхности воды

var _gnats: Array[Dictionary] = []
var _swarm_center: Vector2 = Vector2.ZERO
var _player: Node2D = null

func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as Node2D
	for i in range(swarm_count):
		var home: Vector2 = Vector2(randf_range(-swarm_radius.x, swarm_radius.x), randf_range(-swarm_radius.y - 6.0, 2.0))
		_gnats.append({
			"home": home,
			"pos": home,
			"vel": Vector2(randf_range(-20.0, 20.0), randf_range(-15.0, 15.0)),
			"phase": randf() * TAU,
			"speed": randf_range(5.5, 9.5)
		})

func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node2D

	# Вычисляем безопасный центр роя: если игрок рядом — рой смещается подальше и выше,
	# пока игрок стоит на месте; когда игрок уходит — центр плавно возвращается обратно
	var target_center: Vector2 = Vector2.ZERO
	if _player:
		var player_local: Vector2 = to_local(_player.global_position)
		var dist: float = player_local.length()
		if dist < avoid_radius:
			var t: float = clampf(1.0 - dist / avoid_radius, 0.0, 1.0)
			var away_x: float = -signf(player_local.x)
			if absf(player_local.x) < 4.0:
				away_x = 1.0
			target_center = Vector2(away_x * (28.0 + t * 34.0), -12.0 - t * 14.0)

	_swarm_center = _swarm_center.lerp(target_center, clampf(delta * 3.5, 0.0, 1.0))

	for g in _gnats:
		g["phase"] += delta * g["speed"]
		var pos: Vector2 = g["pos"]
		var anchor: Vector2 = _swarm_center + g["home"]
		var to_anchor: Vector2 = anchor - pos
		var desired: Vector2 = to_anchor * 2.6 + Vector2(cos(g["phase"]) * 26.0, sin(g["phase"] * 1.7) * 14.0)

		g["vel"] = g["vel"].lerp(desired, clampf(delta * 7.0, 0.0, 1.0))
		g["pos"] += g["vel"] * delta
		if g["pos"].y > max_local_y:
			g["pos"].y = max_local_y
			if g["vel"].y > 0.0:
				g["vel"].y = -absf(g["vel"].y) * 0.4

	queue_redraw()

func _draw() -> void:
	for g in _gnats:
		var p: Vector2 = g["pos"].round()
		draw_rect(Rect2(p, Vector2(1, 1)), Color(0.16, 0.22, 0.14, 0.72))
