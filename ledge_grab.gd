extends Area2D

@export var stand_y: float = -33.0
var _body: Node2D = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _physics_process(_delta: float) -> void:
	if _body and _body.has_method("try_ledge_grab"):
		_body.try_ledge_grab(stand_y)

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("try_ledge_grab"):
		_body = body

func _on_body_exited(body: Node2D) -> void:
	if body == _body:
		_body = null
