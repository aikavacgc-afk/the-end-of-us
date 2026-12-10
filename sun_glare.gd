extends ColorRect

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam and material is ShaderMaterial:
		var pos: Vector2 = cam.get_screen_center_position()
		material.set_shader_parameter("camera_x", pos.x)
		material.set_shader_parameter("camera_y", pos.y)
