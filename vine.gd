extends Area2D

@export var vine_height: float = 88.0

@onready var sprite: Sprite2D = $Sprite2D

var _swing: float = 0.0
var _swing_vel: float = 0.0
var _shudder: float = 0.0
var _sync_time: float = 0.0
var _climber: CharacterBody2D = null
var _mat: ShaderMaterial = null

func _ready() -> void:
	if sprite and sprite.material is ShaderMaterial:
		_mat = sprite.material.duplicate() as ShaderMaterial
		sprite.material = _mat
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func get_top_y() -> float:
	return global_position.y - vine_height * 0.5

func get_sway_offset_at(world_y: float) -> float:
	var u: float = clampf((world_y - get_top_y()) / maxf(vine_height, 1.0), 0.0, 1.0)
	var wind: float = sin(_sync_time * 1.9 + u * 4.5) * 1.8
	var jolt: float = sin(_sync_time * 48.0 + u * 9.0) * 1.6 * _shudder
	return (wind + _swing * sin(u * 2.2) + jolt) * u

func trigger_grab_shudder(dir: float) -> void:
	_shudder = 1.0
	_swing_vel += dir * 24.0

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("enter_vine"):
		body.enter_vine(self)
		if body is CharacterBody2D:
			_climber = body
			var d: float = signf(body.velocity.x) if absf(body.velocity.x) > 5.0 else 1.0
			trigger_grab_shudder(d)

func _on_body_exited(body: Node2D) -> void:
	if body.has_method("exit_vine"):
		body.exit_vine(self)
		if body == _climber:
			_climber = null

func _physics_process(delta: float) -> void:
	_sync_time += delta
	_shudder = move_toward(_shudder, 0.0, delta * 3.8)

	if _climber and _climber.get("is_climbing"):
		var vy: float = _climber.velocity.y
		var vx: float = _climber.velocity.x
		if absf(vy) > 10.0:
			_swing_vel += sin(_sync_time * 8.0) * 28.0 * delta
		if absf(vx) > 10.0:
			_swing_vel += signf(vx) * 24.0 * delta

	var force: float = -42.0 * _swing - 3.8 * _swing_vel
	_swing_vel += force * delta
	_swing = clampf(_swing + _swing_vel * delta, -6.0, 6.0)

	if _mat:
		_mat.set_shader_parameter("swing", _swing)
		_mat.set_shader_parameter("shudder", _shudder)
		_mat.set_shader_parameter("sync_time", _sync_time)
