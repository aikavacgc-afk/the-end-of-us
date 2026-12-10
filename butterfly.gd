extends Sprite2D

@export var wander_radius: Vector2 = Vector2(36.0, 14.0)
@export var move_speed: float = 24.0
@export var flee_radius: float = 36.0

enum State { WANDER, TO_FLOWER, RESTING, FLEE }

var _state: State = State.WANDER
var _home_pos: Vector2 = Vector2.ZERO
var _target_pos: Vector2 = Vector2.ZERO
var _vel: Vector2 = Vector2.ZERO
var _retarget_timer: float = 0.0
var _flap_timer: float = 0.0
var _flap_step: int = 0
var _bob_phase: float = 0.0
var _flee_timer: float = 0.0
var _rest_timer: float = 0.0
var _flower_cooldown: float = 0.0
var _player: Node2D = null

const FLAP_FRAMES: Array[int] = [0, 1, 2, 1]

func _ready() -> void:
	_home_pos = position
	_bob_phase = randf() * TAU
	_flower_cooldown = randf_range(5.0, 12.0)
	_player = get_tree().get_first_node_in_group("player") as Node2D
	_pick_new_target()

func _pick_new_target() -> void:
	_target_pos = _home_pos + Vector2(
		randf_range(-wander_radius.x, wander_radius.x),
		randf_range(-wander_radius.y, wander_radius.y)
	)
	_retarget_timer = randf_range(1.2, 2.8)

func _try_pick_flower() -> bool:
	var flowers: Array[Node] = get_tree().get_nodes_in_group("flowers")
	var best_pos: Vector2 = Vector2.ZERO
	var best_dist: float = 85.0
	var found: bool = false
	for fl in flowers:
		if fl is Node2D:
			var fl_local: Vector2 = get_parent().to_local(fl.global_position) + Vector2(0.0, -5.0)
			var d: float = _home_pos.distance_to(fl_local)
			if d < best_dist:
				best_dist = d
				best_pos = fl_local
				found = true
	if found:
		_target_pos = best_pos
		_state = State.TO_FLOWER
	return found

func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node2D

	if _flower_cooldown > 0.0:
		_flower_cooldown -= delta

	# Проверка приближения игрока — бабочка пугается и улетает
	if _player:
		var dist: float = global_position.distance_to(_player.global_position)
		if dist < flee_radius:
			_flee_timer = 0.85
			_state = State.FLEE
			var away: Vector2 = (global_position - _player.global_position)
			if away.length_squared() < 0.01:
				away = Vector2(1.0, -1.0)
			away = away.normalized()
			var flee_dir: Vector2 = Vector2(away.x, minf(away.y, -0.55)).normalized()
			_target_pos = position + flee_dir * 42.0

	match _state:
		State.FLEE:
			_flee_timer -= delta
			if _flee_timer <= 0.0:
				_state = State.WANDER
				_pick_new_target()
		State.TO_FLOWER:
			if position.distance_to(_target_pos) < 2.5:
				_state = State.RESTING
				_rest_timer = randf_range(2.0, 3.2)
				_vel = Vector2.ZERO
				frame = 2
				return
		State.RESTING:
			_rest_timer -= delta
			# Сидит на цветке, изредка чуть шевелит крыльями
			frame = 1 if fmod(_rest_timer, 1.1) < 0.14 else 2
			if _rest_timer <= 0.0:
				_state = State.WANDER
				_flower_cooldown = randf_range(10.0, 18.0)
				_pick_new_target()
			return
		State.WANDER:
			_retarget_timer -= delta
			if _flower_cooldown <= 0.0 and randf() < 0.25:
				if not _try_pick_flower():
					_flower_cooldown = randf_range(6.0, 12.0)
			elif _retarget_timer <= 0.0 or position.distance_to(_target_pos) < 3.0:
				_pick_new_target()

	var is_fleeing: bool = (_state == State.FLEE)
	var spd: float = move_speed * (2.15 if is_fleeing else (0.85 if _state == State.TO_FLOWER else 1.0))
	var desired: Vector2 = (_target_pos - position).normalized() * spd
	_vel = _vel.lerp(desired, clampf(delta * (5.5 if is_fleeing else 3.2), 0.0, 1.0))

	_bob_phase += delta * (8.0 if is_fleeing else 5.0)
	position += _vel * delta
	if _state != State.TO_FLOWER:
		position.y += sin(_bob_phase) * 4.5 * delta

	if absf(_vel.x) > 1.5:
		flip_h = _vel.x < 0.0

	var flap_fps: float = 18.0 if is_fleeing else 12.0
	_flap_timer += delta * flap_fps
	if _flap_timer >= 1.0:
		_flap_timer -= 1.0
		_flap_step = (_flap_step + 1) % FLAP_FRAMES.size()
		frame = FLAP_FRAMES[_flap_step]
