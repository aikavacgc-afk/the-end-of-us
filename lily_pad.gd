extends AnimatableBody2D

@export var water_pool_path: NodePath
@export var spring_stiffness: float = 140.0
@export var spring_damping: float = 8.5
@export var jump_impulse: float = 65.0
@export var bob_phase: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var sensor: Area2D = $Sensor

var _base_pos: Vector2 = Vector2.ZERO
var _offset_y: float = 0.0
var _vel_y: float = 0.0
var _bounce_cooldown: float = 0.0
var _time: float = 0.0
var _ambient_ripple_timer: float = 0.0
var _pending_waves: Array[Dictionary] = []
var _water_pool: Node = null

func _ready() -> void:
	add_to_group("lily_pads")
	_base_pos = position
	if bob_phase == 0.0:
		bob_phase = randf() * TAU
	_ambient_ripple_timer = randf_range(1.2, 3.2)
	if not water_pool_path.is_empty():
		_water_pool = get_node_or_null(water_pool_path)
	if sensor:
		sensor.body_entered.connect(_on_body_entered)

func receive_wave_impulse(delay: float, strength: float) -> void:
	_pending_waves.append({"timer": delay, "strength": strength})

func _physics_process(delta: float) -> void:
	_time += delta
	if _bounce_cooldown > 0.0:
		_bounce_cooldown -= delta

	# Отложенные волны от соседних кувшинок (сначала поднимает вверх, затем пружина опускает)
	for i in range(_pending_waves.size() - 1, -1, -1):
		_pending_waves[i]["timer"] -= delta
		if _pending_waves[i]["timer"] <= 0.0:
			_vel_y -= 36.0 * _pending_waves[i]["strength"]
			_pending_waves.remove_at(i)

	# Лёгкая фоновая рябь от покачивания кувшинки на воде
	_ambient_ripple_timer -= delta
	if _ambient_ripple_timer <= 0.0:
		_ambient_ripple_timer = randf_range(2.4, 4.0)
		if _water_pool and _water_pool.has_method("trigger_ripple"):
			_water_pool.trigger_ripple(global_position.x, 0.28)

	var force: float = -spring_stiffness * _offset_y - spring_damping * _vel_y
	_vel_y += force * delta
	_offset_y = clampf(_offset_y + _vel_y * delta, -4.5, 8.0)

	# Плавное покачивание на поверхности воды по X и Y
	var bob_y: float = sin(_time * 2.0 + bob_phase) * 1.1
	var drift_x: float = sin(_time * 1.15 + bob_phase * 0.7) * 2.2
	position = Vector2(_base_pos.x + drift_x, _base_pos.y + _offset_y + bob_y)

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and _bounce_cooldown <= 0.0 and body.velocity.y >= -10.0:
		_bounce_cooldown = 0.28
		_vel_y = jump_impulse
		if _water_pool and _water_pool.has_method("trigger_ripple"):
			_water_pool.trigger_ripple(global_position.x, 1.1)
		# Передаём волну соседним кувшинкам
		for pad in get_tree().get_nodes_in_group("lily_pads"):
			if pad != self and pad is Node2D and pad.has_method("receive_wave_impulse"):
				var dist: float = absf(pad.global_position.x - global_position.x)
				if dist < 135.0:
					var atten: float = clampf(1.0 - dist / 135.0, 0.25, 1.0)
					pad.receive_wave_impulse(dist / 120.0, atten)
