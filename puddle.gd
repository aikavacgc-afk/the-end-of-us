extends Area2D

@onready var visual: ColorRect = $PuddleVisual

var _time: float = 0.0
var _ripples: Array[Vector2] = [Vector2(-10.0, -100.0), Vector2(-10.0, -100.0)]
var _strengths: Array[float] = [1.0, 1.0]
var _next_idx: int = 0
var _player_inside: CharacterBody2D = null
var _walk_cooldown: float = 0.0
var _was_on_floor: bool = true
var _splash_particles: CPUParticles2D = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_splash_particles = CPUParticles2D.new()
	_splash_particles.emitting = false
	_splash_particles.one_shot = true
	_splash_particles.explosiveness = 0.9
	_splash_particles.amount = 8
	_splash_particles.lifetime = 0.35
	_splash_particles.direction = Vector2(0, -1)
	_splash_particles.spread = 55.0
	_splash_particles.initial_velocity_min = 24.0
	_splash_particles.initial_velocity_max = 52.0
	_splash_particles.gravity = Vector2(0, 220.0)
	_splash_particles.scale_amount_min = 1.0
	_splash_particles.scale_amount_max = 1.8
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	grad.colors = PackedColorArray([
		Color(0.72, 0.96, 0.88, 0.95),
		Color(0.14, 0.56, 0.48, 0.85),
		Color(0.05, 0.24, 0.23, 0.0)
	])
	_splash_particles.color_ramp = grad
	add_child(_splash_particles)

func _process(delta: float) -> void:
	_time += delta
	if visual and visual.material is ShaderMaterial:
		visual.material.set_shader_parameter("current_time", _time)

	if _walk_cooldown > 0.0:
		_walk_cooldown -= delta

	if _player_inside:
		var on_floor: bool = _player_inside.is_on_floor()
		if not _was_on_floor and on_floor:
			trigger_ripple(_player_inside.global_position.x, 1.6)
			_spawn_splash(_player_inside.global_position.x)
		elif on_floor and absf(_player_inside.velocity.x) > 15.0 and _walk_cooldown <= 0.0:
			trigger_ripple(_player_inside.global_position.x, 0.85)
			_walk_cooldown = 0.24
		_was_on_floor = on_floor

func trigger_ripple(world_x: float, strength: float = 1.0) -> void:
	if not visual or not (visual.material is ShaderMaterial):
		return
	var local_x: float = to_local(Vector2(world_x, 0.0)).x - visual.position.x
	var u: float = clampf(local_x / maxf(visual.size.x, 1.0), 0.0, 1.0)
	_ripples[_next_idx] = Vector2(u, _time)
	_strengths[_next_idx] = strength
	visual.material.set_shader_parameter("ripple_%d" % (_next_idx + 1), _ripples[_next_idx])
	visual.material.set_shader_parameter("ripple_strengths", Vector2(_strengths[0], _strengths[1]))
	_next_idx = (_next_idx + 1) % 2

func _spawn_splash(world_x: float) -> void:
	if _splash_particles:
		_splash_particles.global_position = Vector2(world_x, global_position.y)
		_splash_particles.restart()
		_splash_particles.emitting = true

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		_player_inside = body
		_was_on_floor = body.is_on_floor()
		var strength: float = 1.6 if absf(body.velocity.y) > 40.0 else 0.9
		trigger_ripple(body.global_position.x, strength)
		if absf(body.velocity.y) > 40.0:
			_spawn_splash(body.global_position.x)

func _on_body_exited(body: Node2D) -> void:
	if body == _player_inside:
		_player_inside = null
