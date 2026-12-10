extends Area2D

@export var target_scene: String = "res://dungeon.tscn"
@export var fade_overlay_path: NodePath

@onready var prompt_label: Label = $PromptLabel

var _player_inside: bool = false
var _transitioning: bool = false

func _ready() -> void:
	if prompt_label:
		prompt_label.visible = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		_player_inside = true
		if prompt_label and not _transitioning:
			prompt_label.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		_player_inside = false
		if prompt_label:
			prompt_label.visible = false

func _process(_delta: float) -> void:
	if _player_inside and not _transitioning and Input.is_action_just_pressed("interact"):
		_enter_cave()

func _enter_cave() -> void:
	_transitioning = true
	if prompt_label:
		prompt_label.visible = false

	var fade_rect := get_node_or_null(fade_overlay_path) as ColorRect
	if fade_rect:
		var tw := create_tween()
		tw.tween_property(fade_rect, "modulate:a", 1.0, 1.1)
		await tw.finished
		await get_tree().create_timer(0.9).timeout

	get_tree().change_scene_to_file(target_scene)
