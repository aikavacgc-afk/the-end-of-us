extends Camera2D

@export var level_left_limit: int = -160
@export var level_bottom_limit: int = 92

func _ready() -> void:
	limit_left = level_left_limit
	var cur := get_tree().current_scene
	if cur and cur.name == "Dungeon":
		limit_top = -440
		limit_right = 1120
		limit_bottom = 92
		return
	var p := get_parent() as Node2D
	if p and p.global_position.y > 150.0:
		limit_bottom = 480
		position = Vector2(42, -16)
		reset_smoothing()
	else:
		limit_bottom = level_bottom_limit
