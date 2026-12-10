extends Sprite2D

@export var fly_speed: float = 24.0
@export var loop_width: float = 480.0

var _time: float = 0.0
var _base_y: float = 0.0
var _phase: float = 0.0

func _ready() -> void:
	_base_y = position.y
	_phase = randf_range(0.0, TAU)

func _process(delta: float) -> void:
	_time += delta
	position.x += fly_speed * delta
	position.y = _base_y + sin(_time * 3.2 + _phase) * 5.0
	if position.x > loop_width + 16.0:
		position.x = -16.0
	elif position.x < -16.0:
		position.x = loop_width + 16.0
	flip_h = fly_speed < 0.0
	frame = int(_time * 9.0) % 2
