extends CharacterBody2D


@export var speed: float = 20.0
@export var chase_range: float = 100.0 # 0 = selalu mengejar tanpa batas jarak
@export var max_health: int = 100
@export var attack_damage: int = 20
@export var attack_delay: float = 0.1
@export var target: Node2D

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var health_bar: ProgressBar = get_node_or_null("ProgressBar")
@onready var collision_shape: CollisionShape2D = get_node_or_null("CollisionShape2D")

var health: int = max_health
var is_dead: bool = false
var hurt_timer: float = 0.0
var collide_timer: float = 0.0
var is_attacking: bool = false
var has_hit_this_attack: bool = false


func _ready() -> void:
	motion_mode = MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	slide_on_ceiling = true
	health = max_health
	if health_bar:
		health_bar.max_value = max_health
		health_bar.value = health
		health_bar.show_percentage = false
	if animated_sprite:
		animated_sprite.animation_finished.connect(_on_animation_finished)
	if not target:
		target = _find_player()


func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector2.ZERO
		return

	if hurt_timer > 0.0:
		hurt_timer -= delta
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if not is_instance_valid(target):
		target = _find_player()
		if not target:
			_stop_moving()
			move_and_slide()
			return

	if "is_dead" in target and target.is_dead:
		is_attacking = false
		has_hit_this_attack = false
		collide_timer = 0.0
		_stop_moving()
		move_and_slide()
		return

	var to_target := target.global_position - global_position
	var distance := to_target.length()
	var direction := to_target.normalized() if distance > 0.0 else Vector2.ZERO

	if is_attacking:
		velocity = Vector2.ZERO
		if _is_colliding_with_target(direction):
			if not has_hit_this_attack:
				collide_timer += delta
				if collide_timer >= attack_delay:
					has_hit_this_attack = true
					collide_timer = 0.0
					if target.has_method("take_damage"):
						target.take_damage(attack_damage)
		else:
			collide_timer = 0.0
		move_and_slide()
		return

	var in_range := chase_range <= 0.0 or distance <= chase_range
	if not in_range:
		collide_timer = 0.0
		_stop_moving()
		move_and_slide()
		return

	if direction.x != 0.0:
		animated_sprite.flip_h = direction.x < 0.0

	var colliding_now := _is_colliding_with_target(direction)
	if not colliding_now and distance > 0.0:
		velocity = direction * speed
		move_and_slide()
		colliding_now = _did_slide_collide_with_target() or _is_colliding_with_target(direction)
	else:
		velocity = Vector2.ZERO

	if colliding_now:
		velocity = Vector2.ZERO
		collide_timer = 0.0
		has_hit_this_attack = false
		if _play_animation("Attack", "attack"):
			is_attacking = true
	else:
		collide_timer = 0.0
		_play_animation("walk", "Walk")


func _is_colliding_with_target(direction: Vector2) -> bool:
	if direction == Vector2.ZERO:
		return false
	var collision := move_and_collide(direction * 2.0, true)
	return collision != null and collision.get_collider() == target


func _did_slide_collide_with_target() -> bool:
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		if collision and collision.get_collider() == target:
			return true
	return false


func _stop_moving() -> void:
	velocity = velocity.move_toward(Vector2.ZERO, speed)
	_play_animation("idle", "Idle")


func _find_player() -> Node2D:
	var player_in_group := get_tree().get_first_node_in_group("player") as Node2D
	if player_in_group:
		return player_in_group
	if get_tree().current_scene:
		return get_tree().current_scene.find_child("Player", true, false) as Node2D
	return null


func _on_animation_finished() -> void:
	if animated_sprite.animation in ["Attack", "attack"]:
		is_attacking = false
		has_hit_this_attack = false
		collide_timer = 0.0


func _play_animation(primary: String, fallback: String = "") -> bool:
	if not animated_sprite or not animated_sprite.sprite_frames:
		return false
	if animated_sprite.sprite_frames.has_animation(primary):
		if animated_sprite.animation != primary or not animated_sprite.is_playing():
			animated_sprite.play(primary)
		return true
	elif fallback != "" and animated_sprite.sprite_frames.has_animation(fallback):
		if animated_sprite.animation != fallback or not animated_sprite.is_playing():
			animated_sprite.play(fallback)
		return true
	return false


func take_damage(amount: int) -> void:
	if is_dead:
		return

	health = clampi(health - amount, 0, max_health)
	if health_bar:
		health_bar.value = health

	if health <= 0:
		is_dead = true
		is_attacking = false
		has_hit_this_attack = false
		collide_timer = 0.0
		velocity = Vector2.ZERO
		if collision_shape:
			collision_shape.set_deferred("disabled", true)
		if health_bar:
			health_bar.visible = false
		_play_animation("death", "Death")
		_despawn_after_delay()
	else:
		hurt_timer = 0.3
		is_attacking = false
		collide_timer = 0.0
		_play_animation("damage", "Damage")


func _despawn_after_delay() -> void:
	await get_tree().create_timer(3.0).timeout
	if is_inside_tree():
		queue_free()
