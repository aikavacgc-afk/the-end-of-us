extends ParallaxLayer

@export var drift_speed: float = 8.0

func _process(delta: float) -> void:
	motion_offset.x -= drift_speed * delta
