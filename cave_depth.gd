extends Sprite2D

var _base_x: float = 766.0

func _ready() -> void:
	_base_x = position.x

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam:
		var offset: float = clampf((cam.get_screen_center_position().x - _base_x) * 0.035, -8.0, 8.0)
		position.x = _base_x + offset
