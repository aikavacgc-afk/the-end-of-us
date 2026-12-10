extends Sprite2D

@export var fly_speed: float = 28.0
@export var perch_points: Array[Vector2] = [
	Vector2(100, 50),
	Vector2(165, 32),
	Vector2(250, 4),
	Vector2(315, 38),
	Vector2(410, 6)
]

enum State { FLY, TO_PERCH, PERCHED }

var _state: State = State.FLY
var _target: Vector2 = Vector2.ZERO
var _vel: Vector2 = Vector2.ZERO
var _timer: float = 0.0
var _perch_cooldown: float = 0.0
var _flap_phase: float = 0.0
var _bob_phase: float = 0.0

func _ready() -> void:
	_flap_phase = randf() * TAU
	_bob_phase = randf() * TAU
	_perch_cooldown = randf_range(3.5, 9.0)
	_pick_air_target()

func _pick_air_target() -> void:
	_target = Vector2(randf_range(24.0, 456.0), randf_range(8.0, 68.0))
	_timer = randf_range(1.6, 3.4)

func _pick_perch() -> void:
	if perch_points.is_empty():
		_pick_air_target()
		return
	_target = perch_points[randi() % perch_points.size()]
	_state = State.TO_PERCH

func _process(delta: float) -> void:
	_flap_phase += delta
	_bob_phase += delta

	match _state:
		State.PERCHED:
			_timer -= delta
			frame = 1 if fmod(_flap_phase, 4.2) < 0.18 else 0
			if fmod(_flap_phase, 5.5) < 0.03:
				flip_h = not flip_h
			if _timer <= 0.0:
				_state = State.FLY
				_perch_cooldown = randf_range(5.0, 12.0)
				_pick_air_target()
			return
		State.TO_PERCH:
			if position.distance_to(_target) < 3.0:
				position = _target
				_vel = Vector2.ZERO
				_state = State.PERCHED
				_timer = randf_range(2.5, 5.5)
				frame = 0
				return
		State.FLY:
			_timer -= delta
			_perch_cooldown -= delta
			if _perch_cooldown <= 0.0 and randf() < 0.35:
				_pick_perch()
			elif _timer <= 0.0 or position.distance_to(_target) < 6.0:
				_pick_air_target()

	var spd: float = fly_speed * (0.85 if _state == State.TO_PERCH else 1.0)
	var desired: Vector2 = (_target - position).normalized() * spd
	_vel = _vel.lerp(desired, clampf(delta * 2.6, 0.0, 1.0))

	position += _vel * delta
	if _state == State.FLY:
		position.y += sin(_bob_phase * 3.2) * 5.0 * delta

	if absf(_vel.x) > 1.5:
		flip_h = _vel.x < 0.0

	frame = 1 if sin(_flap_phase * 16.0) > 0.0 else 0
