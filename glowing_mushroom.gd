extends Area2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var light: PointLight2D = $PointLight2D
@onready var prompt_label: Label = $PromptLabel

var _player_near: CharacterBody2D = null
var _picked_up: bool = false
var _pulse_time: float = 0.0

func _ready() -> void:
	if prompt_label:
		prompt_label.visible = false
	_pulse_time = randf_range(0.0, TAU)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _process(delta: float) -> void:
	if _picked_up:
		return
	_pulse_time += delta
	if light:
		var flicker: float = sin(_pulse_time * 2.4) * 0.11 + sin(_pulse_time * 7.3) * 0.06 + sin(_pulse_time * 14.1) * 0.03
		light.energy = 1.32 + flicker
		light.texture_scale = 3.2 + sin(_pulse_time * 3.8) * 0.08
	if _player_near and Input.is_action_just_pressed("pickup"):
		_collect()

func _on_body_entered(body: Node2D) -> void:
	if not _picked_up and body is CharacterBody2D and body.has_method("collect_glowing_mushroom"):
		_player_near = body
		if prompt_label:
			prompt_label.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body == _player_near:
		_player_near = null
		if prompt_label:
			prompt_label.visible = false

func _collect() -> void:
	_picked_up = true
	if _player_near and _player_near.has_method("collect_glowing_mushroom"):
		_player_near.collect_glowing_mushroom()
	queue_free()
