extends CharacterBody2D

const SPEED: float = 130.0
const JUMP_VELOCITY: float = -335.0
const CLIMB_SPEED: float = 95.0

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity") * 1.2
var is_facing_left: bool = false
var is_climbing: bool = false
var is_mantling: bool = false
var _mantle_timer: float = 0.0
var _mantle_cooldown: float = 0.0
var _mantle_start: Vector2 = Vector2.ZERO
var _mantle_target: Vector2 = Vector2.ZERO
var is_dead: bool = false
var death_timer: float = 0.0
var overlapping_vines: int = 0
var active_vine: Node2D = null
var spawn_position: Vector2 = Vector2.ZERO
var flash_timer: float = 0.0
var _respawn_lock: float = 0.0
var _was_on_floor: bool = true
var _last_air_vy: float = 0.0
var _mushroom_pulse: float = 0.0
static var carried_mushrooms: int = 0

@onready var sprite: AnimatedSprite2D = %AnimatedSprite2D
@onready var camera: Camera2D = %Camera2D
@onready var walk_dust: CPUParticles2D = %WalkDust
@onready var jump_dust: CPUParticles2D = %JumpDust
@onready var held_mushroom: Sprite2D = get_node_or_null("HeldMushroom")
@onready var held_mushroom_light: PointLight2D = get_node_or_null("HeldMushroomLight")


func _ready() -> void:
	spawn_position = global_position
	_update_held_mushroom_visual()


func collect_glowing_mushroom() -> void:
	carried_mushrooms += 1
	_update_held_mushroom_visual()


func _update_held_mushroom_visual() -> void:
	var has_mush: bool = carried_mushrooms > 0 and not is_dead
	if held_mushroom:
		held_mushroom.visible = has_mush
	if held_mushroom_light:
		held_mushroom_light.enabled = has_mush


func try_ledge_grab(stand_y: float) -> void:
	if is_dead or is_climbing or is_mantling or is_on_floor() or _mantle_cooldown > 0.0:
		return
	# Срабатывает, когда Джон в прыжке дотягивается до края платформы (не при быстром падении вниз)
	if velocity.y < 140.0 and global_position.y > stand_y - 6.0 and global_position.y <= stand_y + 18.0:
		is_mantling = true
		_mantle_timer = 0.0
		_mantle_start = global_position
		_mantle_target = Vector2(global_position.x, stand_y - 16.0)
		velocity = Vector2.ZERO
		set_collision_mask_value(1, false)
		sprite.play("climb")


func enter_vine(vine_node: Node2D = null) -> void:
	overlapping_vines += 1
	if vine_node:
		active_vine = vine_node


func exit_vine(vine_node: Node2D = null) -> void:
	overlapping_vines = maxi(0, overlapping_vines - 1)
	if overlapping_vines == 0:
		is_climbing = false
		if vine_node == active_vine:
			active_vine = null


func respawn_with_flash() -> void:
	if is_dead or _respawn_lock > 0.0:
		return
	is_dead = true
	death_timer = 3.0
	velocity = Vector2.ZERO
	is_climbing = false
	overlapping_vines = 0
	active_vine = null
	sprite.visible = true
	sprite.modulate.a = 1.0
	if walk_dust:
		walk_dust.emitting = false


func _restore_camera_drag() -> void:
	if camera:
		camera.drag_horizontal_enabled = true
		camera.drag_vertical_enabled = true


func _finish_respawn() -> void:
	is_dead = false
	_respawn_lock = 0.35
	global_position = spawn_position
	velocity = Vector2.ZERO
	_was_on_floor = false
	_last_air_vy = 0.0
	sprite.visible = true
	sprite.modulate.a = 1.0
	if camera:
		camera.drag_horizontal_enabled = false
		camera.drag_vertical_enabled = false
		camera.force_update_scroll()
		camera.reset_smoothing()
		call_deferred("_restore_camera_drag")
	get_tree().call_group("bridge", "reset_bridge")
	flash_timer = 2.0


func _physics_process(delta: float) -> void:
	if _respawn_lock > 0.0:
		_respawn_lock = maxf(0.0, _respawn_lock - delta)
	if _mantle_cooldown > 0.0:
		_mantle_cooldown = maxf(0.0, _mantle_cooldown - delta)

	# Камера 3 секунды остаётся на месте смерти, а игрок быстро и плавно исчезает
	if is_dead:
		death_timer -= delta
		if sprite.modulate.a > 0.0:
			sprite.modulate.a = maxf(0.0, sprite.modulate.a - delta * 2.4)
			if sprite.modulate.a <= 0.0:
				sprite.visible = false
		if death_timer <= 0.0:
			_finish_respawn()
		return

	# Эффект белого мигания и бликов после телепортации
	if flash_timer > 0.0:
		flash_timer = maxf(0.0, flash_timer - delta)
		if sprite.material is ShaderMaterial:
			if flash_timer <= 0.0:
				sprite.material.set_shader_parameter("flash_amount", 0.0)
				sprite.material.set_shader_parameter("glint_active", 0.0)
			else:
				var blink: float = 0.9 if sin(flash_timer * 34.0) > 0.0 else 0.1
				sprite.material.set_shader_parameter("flash_amount", blink)
				sprite.material.set_shader_parameter("glint_active", 1.0)

	if is_mantling:
		_mantle_timer += delta
		var t: float = clampf(_mantle_timer / 0.20, 0.0, 1.0)
		var ease_t: float = t * (2.0 - t)
		global_position = _mantle_start.lerp(_mantle_target, ease_t)
		sprite.play("climb")
		if t >= 1.0:
			is_mantling = false
			_mantle_cooldown = 0.35
			set_collision_mask_value(1, true)
			velocity = Vector2.ZERO
			_was_on_floor = true
		return

	var horiz: float = Input.get_axis("move_left", "move_right")
	var climb_up: bool = Input.is_action_pressed("jump")
	var climb_down: bool = Input.is_action_pressed("climb_down")

	# Вход в режим лазания по лиане
	if not is_climbing and overlapping_vines > 0 and (climb_up or climb_down):
		is_climbing = true
		if active_vine and active_vine.has_method("trigger_grab_shudder"):
			active_vine.trigger_grab_shudder(1.0 if is_facing_left else -1.0)

	if is_climbing:
		if walk_dust:
			walk_dust.emitting = false
		var climb_dir: float = 0.0
		if climb_up:
			climb_dir -= 1.0
		if climb_down:
			climb_dir += 1.0

		set_collision_mask_value(1, global_position.y > -50.0)

		if climb_up and active_vine and active_vine.has_method("get_top_y"):
			if global_position.y <= active_vine.get_top_y() + 4.0:
				is_climbing = false
				set_collision_mask_value(1, true)
				velocity.y = -225.0
				velocity.x = 125.0
				move_and_slide()
				_was_on_floor = is_on_floor()
				sprite.play("jump")
				return

		if absf(horiz) < 0.1 and active_vine:
			var target_x: float = active_vine.global_position.x
			if active_vine.has_method("get_sway_offset_at"):
				target_x += active_vine.get_sway_offset_at(global_position.y)
			global_position.x = move_toward(global_position.x, target_x, 180.0 * delta)
			velocity.x = 0.0
		else:
			velocity.x = horiz * (SPEED * 0.45)

		velocity.y = climb_dir * CLIMB_SPEED
		move_and_slide()
		_was_on_floor = false

		if global_position.x < camera.limit_left + 8.0:
			global_position.x = camera.limit_left + 8.0

		sprite.flip_h = false
		if absf(climb_dir) > 0.01:
			sprite.play("climb")
		else:
			sprite.animation = "climb"
			sprite.pause()
		return

	# Обычная физика платформера
	set_collision_mask_value(1, true)
	if not is_on_floor():
		velocity.y += gravity * delta
		_last_air_vy = velocity.y

	if is_on_floor() and Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY

	velocity.x = horiz * SPEED
	if velocity.x != 0:
		is_facing_left = velocity.x < 0
	sprite.flip_h = is_facing_left
	move_and_slide()

	if global_position.x < camera.limit_left + 8.0:
		global_position.x = camera.limit_left + 8.0

	# Проверяем, стоит ли игрок на кувшинке (чтобы не сыпать землю на кувшинках)
	var on_lily: bool = false
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider and collider.is_in_group("lily_pads"):
			on_lily = true
			break

	# Частицы земли только при приземлении на землю/скалу (не на кувшинки и не при старте прыжка)
	if not _was_on_floor and is_on_floor() and not on_lily and _last_air_vy > 60.0:
		if jump_dust:
			jump_dust.restart()
			jump_dust.emitting = true
	if is_on_floor():
		_last_air_vy = 0.0
	_was_on_floor = is_on_floor()

	# Частицы земли под ногами при ходьбе по земле
	if walk_dust:
		walk_dust.emitting = is_on_floor() and not on_lily and absf(velocity.x) > 10.0
		if velocity.x != 0:
			walk_dust.direction.x = -signf(velocity.x)

	# Светящийся гриб в руке
	if carried_mushrooms > 0 and not is_dead:
		_mushroom_pulse += delta
		if held_mushroom:
			held_mushroom.visible = true
			held_mushroom.position = Vector2(-6.0 if is_facing_left else 6.0, 2.0)
			held_mushroom.flip_h = is_facing_left
		if held_mushroom_light:
			var flicker: float = sin(_mushroom_pulse * 2.4) * 0.12 + sin(_mushroom_pulse * 7.3) * 0.07 + sin(_mushroom_pulse * 14.1) * 0.03
			held_mushroom_light.enabled = true
			held_mushroom_light.position = held_mushroom.position if held_mushroom else Vector2(6.0, 2.0)
			held_mushroom_light.energy = 1.12 + flicker
			held_mushroom_light.texture_scale = 4.8 + sin(_mushroom_pulse * 3.8) * 0.10

	# Анимации
	if not is_on_floor():
		sprite.play("jump")
	elif velocity.x != 0:
		sprite.play("run")
	else:
		sprite.play("idle")
