extends Node2D

@export var span_length: float = 432.0
@export var plank_count: int = 33
@export var sag_amount: float = 24.0

var _planks: Array[Dictionary] = []
var _falling_debris: Array[Dictionary] = []
var _time: float = 0.0
var _post_tex: Texture2D = preload("res://assets/environment/bridge_post.png")
var _plank_texs: Array[Texture2D] = [
	preload("res://assets/environment/bridge_plank_1.png"),
	preload("res://assets/environment/bridge_plank_2.png"),
	preload("res://assets/environment/bridge_plank_3.png"),
	preload("res://assets/environment/bridge_plank_4.png"),
	preload("res://assets/environment/bridge_plank_5.png"),
]

func _ready() -> void:
	add_to_group("bridge")

	var left_post := Sprite2D.new()
	left_post.texture = _post_tex
	left_post.position = Vector2(0, -11)
	left_post.rotation = -0.05
	add_child(left_post)

	var right_post := Sprite2D.new()
	right_post.texture = _post_tex
	right_post.position = Vector2(span_length, -11)
	right_post.flip_h = true
	right_post.rotation = 0.05
	add_child(right_post)

	for i in range(plank_count):
		var t: float = float(i) / float(plank_count - 1)
		var px: float = t * span_length
		var sag: float = sin(t * PI) * sag_amount
		var jitter_y: float = randf_range(-1.2, 1.2) if (i > 0 and i < plank_count - 1) else 0.0
		var py: float = sag + jitter_y

		var body := StaticBody2D.new()
		body.position = Vector2(px, py)
		add_child(body)

		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(14, 5)
		col.shape = shape
		col.position = Vector2(0, 1)
		body.add_child(col)

		var spr := Sprite2D.new()
		spr.texture = _plank_texs[i % _plank_texs.size()]
		spr.rotation = randf_range(-0.10, 0.10) if (i > 1 and i < plank_count - 2) else 0.0
		body.add_child(spr)

		var sensor := Area2D.new()
		var s_col := CollisionShape2D.new()
		var s_shape := RectangleShape2D.new()
		s_shape.size = Vector2(12, 5)
		s_col.shape = s_shape
		s_col.position = Vector2(0, -3)
		sensor.add_child(s_col)
		body.add_child(sensor)

		var p_data := {
			"index": i,
			"t": t,
			"body": body,
			"col": col,
			"sprite": spr,
			"base_x": px,
			"base_y": py,
			"base_rot": spr.rotation,
			"offset_y": 0.0,
			"vel_y": 0.0,
			"state": "INTACT", # INTACT, CRACKING, BROKEN
			"crack_timer": 0.0,
			"has_vine": (i % 3 == 1),
			"vine_len": randf_range(10.0, 22.0),
			"tex": _plank_texs[i % _plank_texs.size()]
		}
		_planks.append(p_data)
		sensor.body_entered.connect(_on_plank_entered.bind(i))

func reset_bridge() -> void:
	for p in _planks:
		p["state"] = "INTACT"
		p["crack_timer"] = 0.0
		p["offset_y"] = 0.0
		p["vel_y"] = 0.0
		p["col"].set_deferred("disabled", false)
		p["sprite"].visible = true
		p["sprite"].position = Vector2.ZERO
		p["sprite"].rotation = p["base_rot"]
	for d in _falling_debris:
		if is_instance_valid(d["node"]):
			d["node"].queue_free()
	_falling_debris.clear()

func _on_plank_entered(collider: Node2D, idx: int) -> void:
	if not (collider is CharacterBody2D):
		return
	var p: Dictionary = _planks[idx]
	if p["state"] != "INTACT":
		return

	# Прогибаем доску и соседние доски под весом игрока
	p["vel_y"] += 55.0
	for n_idx in [idx - 1, idx + 1]:
		if n_idx >= 0 and n_idx < _planks.size() and _planks[n_idx]["state"] == "INTACT":
			_planks[n_idx]["vel_y"] += 26.0

	# Слева от середины (t < 0.5) доски ломаются ТОЛЬКО от прыжка/приземления;
	# Справа от середины (t >= 0.5) доски ломаются сразу при наступлении (вместе с соседними), не давая перейти мост
	var is_jump_impact: bool = collider.velocity.y > 70.0
	var is_right_of_mid: bool = (p["t"] >= 0.5)
	if is_jump_impact:
		p["state"] = "CRACKING"
		p["crack_timer"] = 0.06
		p["vel_y"] = 85.0
	elif is_right_of_mid:
		p["state"] = "CRACKING"
		p["crack_timer"] = 0.03
		p["vel_y"] = 90.0
		# Соседние правые доски тоже обрушиваются следом
		for step in [1, 2]:
			var ni: int = idx + step
			if ni < _planks.size() - 1 and _planks[ni]["state"] == "INTACT":
				_planks[ni]["state"] = "CRACKING"
				_planks[ni]["crack_timer"] = 0.06 + step * 0.05
				_planks[ni]["vel_y"] = 70.0

func _spawn_break_effects(p: Dictionary) -> void:
	var world_pos: Vector2 = p["body"].global_position

	# 1. Падающие частицы щепок и пыли дерева
	var particles := CPUParticles2D.new()
	particles.global_position = world_pos
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.amount = 14
	particles.lifetime = 0.85
	particles.direction = Vector2(0, 1)
	particles.spread = 65.0
	particles.initial_velocity_min = 25.0
	particles.initial_velocity_max = 75.0
	particles.gravity = Vector2(0, 320.0)
	particles.scale_amount_min = 1.6
	particles.scale_amount_max = 2.6
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	grad.colors = PackedColorArray([
		Color(0.58, 0.40, 0.22, 1.0),
		Color(0.42, 0.28, 0.14, 0.9),
		Color(0.28, 0.18, 0.08, 0.0)
	])
	particles.color_ramp = grad
	get_tree().current_scene.add_child(particles)
	get_tree().create_timer(1.0).timeout.connect(func():
		if is_instance_valid(particles):
			particles.queue_free()
	)

	# 2. Две падающие половинки сломанной доски
	for side in [-1.0, 1.0]:
		var half := Sprite2D.new()
		half.texture = p["tex"]
		half.region_enabled = true
		half.region_rect = Rect2(0 if side < 0 else 8, 0, 8, 7)
		half.global_position = world_pos + Vector2(side * 4.0, 0.0)
		get_tree().current_scene.add_child(half)
		_falling_debris.append({
			"node": half,
			"vel": Vector2(side * randf_range(16.0, 32.0), randf_range(-18.0, 12.0)),
			"rot_vel": side * randf_range(3.5, 6.5),
			"life": 1.6
		})

func _physics_process(delta: float) -> void:
	_time += delta

	for p in _planks:
		if p["state"] == "CRACKING":
			p["crack_timer"] -= delta
			p["sprite"].position.x = randf_range(-1.5, 1.5)
			if p["crack_timer"] <= 0.0:
				p["state"] = "BROKEN"
				p["col"].set_deferred("disabled", true)
				p["sprite"].visible = false
				_spawn_break_effects(p)
				continue

		if p["state"] != "BROKEN":
			var force: float = -150.0 * p["offset_y"] - 9.0 * p["vel_y"]
			p["vel_y"] += force * delta
			p["offset_y"] = clampf(p["offset_y"] + p["vel_y"] * delta, -4.0, 10.0)

			var t: float = p["t"]
			var env: float = sin(t * PI)
			var sway_y: float = sin(_time * 2.1 + t * 5.0) * 1.6 * env
			var sway_rot: float = cos(_time * 1.7 + t * 6.0) * 0.055 * env
			p["body"].position.y = p["base_y"] + p["offset_y"] + sway_y
			p["sprite"].rotation = p["base_rot"] + sway_rot

	# Анимация падения обломков доски вниз
	for i in range(_falling_debris.size() - 1, -1, -1):
		var d: Dictionary = _falling_debris[i]
		d["life"] -= delta
		if d["life"] <= 0.0 or not is_instance_valid(d["node"]):
			if is_instance_valid(d["node"]):
				d["node"].queue_free()
			_falling_debris.remove_at(i)
		else:
			d["vel"].y += 340.0 * delta
			d["node"].global_position += d["vel"] * delta
			d["node"].rotation += d["rot_vel"] * delta
			d["node"].modulate.a = clampf(d["life"] / 0.5, 0.0, 1.0)

	queue_redraw()

func _draw() -> void:
	var rope_dark := Color(0.28, 0.19, 0.10, 1.0)
	var rope_mid := Color(0.46, 0.34, 0.19, 1.0)
	var rope_light := Color(0.62, 0.48, 0.28, 1.0)
	var vine_col := Color(0.26, 0.52, 0.22, 0.92)

	var prev_top := Vector2(0, -18)
	var prev_mid := Vector2(0, -10)
	var prev_deck := Vector2(0, 0)

	for i in range(_planks.size()):
		var p: Dictionary = _planks[i]
		var t: float = p["t"]
		var env: float = sin(t * PI)
		var deck_pt := Vector2(p["base_x"], p["body"].position.y)
		var wind: float = sin(_time * 2.1 + t * 5.0) * 1.1 * env
		var top_pt := Vector2(p["base_x"], -18.0 + sin(t * PI) * (sag_amount + 5.0) + wind)
		var mid_pt := Vector2(p["base_x"], -10.0 + sin(t * PI) * (sag_amount + 2.5) + wind)

		if i > 0:
			# Верхний двойной плетёный поручень и средняя верёвка
			draw_line(prev_top, top_pt, rope_dark, 1.0)
			draw_line(prev_top + Vector2(0, -1), top_pt + Vector2(0, -1), rope_light, 1.0)
			draw_line(prev_mid, mid_pt, rope_mid, 1.0)
			# Нижние несущие тросы (не рвутся, если доска сломана, но провисают)
			draw_line(prev_deck + Vector2(0, 2), deck_pt + Vector2(0, 2), rope_dark, 1.0)

		if i % 2 == 0:
			draw_line(top_pt, deck_pt, rope_light, 1.0)
			# Узелок в месте крепления к поручню
			draw_rect(Rect2(top_pt - Vector2(1, 1), Vector2(2, 2)), rope_dark)

		if p["has_vine"] and p["state"] != "BROKEN":
			var v_sway: float = sin(_time * 2.5 + t * 8.0) * 2.5
			var v_end := deck_pt + Vector2(v_sway, p["vine_len"])
			draw_line(deck_pt + Vector2(0, 2), v_end, vine_col, 1.0)

		prev_top = top_pt
		prev_mid = mid_pt
		prev_deck = deck_pt
