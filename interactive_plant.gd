extends Area2D

@export var sway_phase: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D

var _bend: float = 0.0
var _bend_vel: float = 0.0
var _squash: float = 0.0
var _overlapping_player: CharacterBody2D = null
var _mat: ShaderMaterial = null

func _ready() -> void:
	if sprite and sprite.material is ShaderMaterial:
		_mat = sprite.material.duplicate() as ShaderMaterial
		sprite.material = _mat
		_mat.set_shader_parameter("sway_phase", sway_phase)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		_overlapping_player = body
		var dir: float = signf(body.velocity.x)
		if dir == 0.0:
			dir = signf(global_position.x - body.global_position.x)
		if dir == 0.0:
			dir = 1.0
		_bend_vel += dir * 42.0
		if absf(body.velocity.y) > 35.0:
			_squash = 0.35
			_bend_vel += (1.0 if randf() > 0.5 else -1.0) * 28.0

func _on_body_exited(body: Node2D) -> void:
	if body == _overlapping_player:
		_overlapping_player = null

func _physics_process(delta: float) -> void:
	if _overlapping_player:
		var vx: float = _overlapping_player.velocity.x
		var vy: float = _overlapping_player.velocity.y
		if absf(vx) > 5.0:
			_bend_vel += signf(vx) * 240.0 * delta
		if absf(vy) > 40.0:
			_squash = maxf(_squash, 0.32)
			_bend_vel += signf(global_position.x - _overlapping_player.global_position.x) * 180.0 * delta

	# Пружина возврата травы
	var force: float = -120.0 * _bend - 9.5 * _bend_vel
	_bend_vel += force * delta
	_bend = clampf(_bend + _bend_vel * delta, -7.0, 7.0)
	_squash = move_toward(_squash, 0.0, delta * 1.8)

	if _mat:
		_mat.set_shader_parameter("bend", _bend)
		_mat.set_shader_parameter("squash", _squash)
