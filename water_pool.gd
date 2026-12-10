extends Area2D

@onready var visual: ColorRect = $WaterVisual
var _time: float = 0.0
var _ripples: Array[Vector2] = [
	Vector2(-10.0, -100.0),
	Vector2(-10.0, -100.0),
	Vector2(-10.0, -100.0),
	Vector2(-10.0, -100.0)
]
var _strengths: Array[float] = [1.0, 1.0, 1.0, 1.0]
var _next_idx: int = 0
var _splash_particles: CPUParticles2D = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_splash_particles = CPUParticles2D.new()
	_splash_particles.emitting = false
	_splash_particles.one_shot = true
	_splash_particles.explosiveness = 0.92
	_splash_particles.amount = 18
	_splash_particles.lifetime = 0.55
	_splash_particles.direction = Vector2(0, -1)
	_splash_particles.spread = 65.0
	_splash_particles.initial_velocity_min = 65.0
	_splash_particles.initial_velocity_max = 125.0
	_splash_particles.gravity = Vector2(0, 320.0)
	_splash_particles.scale_amount_min = 1.5
	_splash_particles.scale_amount_max = 2.5
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	grad.colors = PackedColorArray([
		Color(0.75, 0.96, 1.0, 1.0),
		Color(0.24, 0.72, 0.92, 0.95),
		Color(0.12, 0.45, 0.75, 0.0)
	])
	_splash_particles.color_ramp = grad
	add_child(_splash_particles)

func _process(delta: float) -> void:
	_time += delta
	if visual and visual.material is ShaderMaterial:
		visual.material.set_shader_parameter("current_time", _time)

func trigger_ripple(world_x: float, strength: float = 1.0) -> void:
	if not visual or not (visual.material is ShaderMaterial):
		return
	var local_x: float = to_local(Vector2(world_x, 0.0)).x - visual.position.x
	var u: float = clampf(local_x / maxf(visual.size.x, 1.0), 0.0, 1.0)
	_ripples[_next_idx] = Vector2(u, _time)
	_strengths[_next_idx] = strength
	visual.material.set_shader_parameter("ripple_%d" % (_next_idx + 1), _ripples[_next_idx])
	visual.material.set_shader_parameter("ripple_strengths", Vector4(_strengths[0], _strengths[1], _strengths[2], _strengths[3]))
	_next_idx = (_next_idx + 1) % 4

func _spawn_splash(world_x: float) -> void:
	if _splash_particles:
		_splash_particles.global_position = Vector2(world_x, 16.0)
		_splash_particles.restart()
		_splash_particles.emitting = true

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("respawn_with_flash"):
		trigger_ripple(body.global_position.x, 2.5)
		_spawn_splash(body.global_position.x)
		body.call_deferred("respawn_with_flash")
