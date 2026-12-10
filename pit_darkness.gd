extends CanvasModulate

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam:
		var cy: float = cam.get_screen_center_position().y
		var t: float = clampf((cy - 60.0) / 160.0, 0.0, 1.0)
		t = t * t * (3.0 - 2.0 * t)
		color = Color(1.0, 1.0, 1.0, 1.0).lerp(Color(0.10, 0.11, 0.14, 1.0), t)
