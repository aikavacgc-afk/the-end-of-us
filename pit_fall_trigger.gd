extends Area2D

var _triggered: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if _triggered or not (body is CharacterBody2D):
		return
	_triggered = true

	var cam := body.get_node_or_null("%Camera2D") as Camera2D
	if cam == null:
		return

	# Фиксируем камеру наверху на 1.8 секунды, пока игрок падает в глубину
	var hold_pos: Vector2 = cam.get_screen_center_position()
	cam.top_level = true
	cam.global_position = hold_pos
	cam.limit_bottom = 480

	await get_tree().create_timer(1.8).timeout
	if not is_instance_valid(cam) or not is_instance_valid(body):
		return

	# Плавно опускаем камеру к игроку на дно ямы
	var target_pos: Vector2 = body.global_position + Vector2(42, -16)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(cam, "global_position", target_pos, 1.4)
	await tw.finished

	if is_instance_valid(cam):
		cam.top_level = false
		cam.position = Vector2(42, -16)
		cam.reset_smoothing()
