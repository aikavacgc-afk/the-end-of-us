extends Area2D

@export var chain_height: float = 220.0
@export var link_spacing: float = 8.0

var _time: float = 0.0
var _angles: PackedFloat32Array = PackedFloat32Array()
var _ang_vels: PackedFloat32Array = PackedFloat32Array()
var _positions: PackedVector2Array = PackedVector2Array()
var _num_links: int = 0

func _ready() -> void:
	# Hide static Sprite2D if present; we draw every link with real physics
	var spr := get_node_or_null("Sprite2D")
	if spr:
		spr.visible = false
	_num_links = maxi(4, int(round(chain_height / link_spacing)))
	_angles.resize(_num_links)
	_ang_vels.resize(_num_links)
	_positions.resize(_num_links + 1)
	for i in range(_num_links):
		_angles[i] = 0.0
		_ang_vels[i] = 0.0
	_update_positions()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func trigger_grab_shudder(dir: float = 1.0, world_y: float = 0.0) -> void:
	var top_y: float = get_top_y()
	var idx: int = clampi(int((world_y - top_y) / link_spacing), 1, _num_links - 1)
	# Heavy iron chain impulse localized around grabbed link and propagating
	for i in range(_num_links):
		var dist: float = absf(float(i - idx))
		var falloff: float = exp(-dist * 0.25)
		_ang_vels[i] += dir * 0.95 * falloff

func get_top_y() -> float:
	return global_position.y - chain_height * 0.5

func get_sway_offset_at(world_y: float) -> float:
	var top_y: float = get_top_y()
	var idx: int = clampi(int((world_y - top_y) / link_spacing), 0, _num_links)
	return _positions[idx].x

func _update_positions() -> void:
	var cur := Vector2(0.0, -chain_height * 0.5)
	_positions[0] = cur
	for i in range(_num_links):
		var a: float = _angles[i]
		cur += Vector2(sin(a), cos(a)) * link_spacing
		_positions[i + 1] = cur

func _physics_process(delta: float) -> void:
	_time += delta
	var dt: float = minf(delta, 0.033)
	# Coupled heavy-chain physics: high gravity restoring force + neighbor coupling + heavy damping
	var draft: float = sin(_time * 1.15) * 0.018 + sin(_time * 2.4) * 0.007
	for i in range(_num_links):
		var grav_restore: float = -22.0 * sin(_angles[i])
		var couple: float = 0.0
		if i > 0:
			couple += (_angles[i - 1] - _angles[i]) * 18.0
		if i < _num_links - 1:
			couple += (_angles[i + 1] - _angles[i]) * 12.0
		var wind: float = draft * (0.3 + 0.7 * (float(i) / maxf(float(_num_links), 1.0)))
		var acc: float = grav_restore + couple + wind * 8.0 - _ang_vels[i] * 2.8
		_ang_vels[i] += acc * dt
	for i in range(_num_links):
		_angles[i] = clampf(_angles[i] + _ang_vels[i] * dt, -0.55, 0.55)

	_update_positions()
	queue_redraw()

func _draw() -> void:
	var col_out := Color(0.07, 0.08, 0.10, 1.0)
	var col_hi := Color(0.54, 0.60, 0.65, 1.0)
	var col_mid := Color(0.32, 0.37, 0.42, 1.0)
	var col_dk := Color(0.18, 0.21, 0.25, 1.0)
	var col_rust := Color(0.56, 0.30, 0.16, 1.0)

	for i in range(_num_links):
		var p0: Vector2 = _positions[i].round()
		var p1: Vector2 = _positions[i + 1].round()
		var mid: Vector2 = ((p0 + p1) * 0.5).round()
		if i % 2 == 0:
			# Front-facing interlocking oval iron link
			draw_rect(Rect2(mid + Vector2(-3, -4), Vector2(6, 9)), col_out)
			draw_rect(Rect2(mid + Vector2(-2, -3), Vector2(4, 7)), col_mid)
			draw_rect(Rect2(mid + Vector2(-2, -3), Vector2(1, 6)), col_hi)
			draw_rect(Rect2(mid + Vector2(1, -2), Vector2(1, 5)), col_dk)
			if i % 3 == 0:
				draw_rect(Rect2(mid + Vector2(-2, 0), Vector2(2, 2)), col_rust)
			# Hollow center of link
			draw_rect(Rect2(mid + Vector2(-1, -2), Vector2(2, 5)), Color(0, 0, 0, 0))
			draw_rect(Rect2(mid + Vector2(-1, -1), Vector2(2, 3)), Color(0.04, 0.05, 0.06, 0.85))
		else:
			# Edge-on narrow connecting link
			draw_rect(Rect2(mid + Vector2(-2, -4), Vector2(4, 9)), col_out)
			draw_rect(Rect2(mid + Vector2(-1, -3), Vector2(1, 7)), col_rust if i % 5 == 1 else col_hi)
			draw_rect(Rect2(mid + Vector2(0, -3), Vector2(1, 7)), col_dk)

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("enter_vine"):
		body.enter_vine(self)
		if body is CharacterBody2D:
			var dir: float = signf(body.velocity.x) if absf(body.velocity.x) > 10.0 else 1.0
			trigger_grab_shudder(dir, body.global_position.y)

func _on_body_exited(body: Node2D) -> void:
	if body.has_method("exit_vine"):
		body.exit_vine(self)
