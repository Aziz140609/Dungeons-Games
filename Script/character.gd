extends CharacterBody2D


signal health_changed(current_health: int, max_health: int)
signal died

const SPEED = 150.0

@export var max_health: int = 100
@export var attack_damage: int = 20

@onready var animated_sprite: AnimatedSprite2D = get_node_or_null("PlayerAnimate") if has_node("PlayerAnimate") else get_node_or_null("AnimatedSprite2D")
@onready var attack_area: Area2D = get_node_or_null("AttackArea")
@onready var attack_shape: CollisionShape2D = get_node_or_null("AttackArea/CollisionShape2D")

var current_health: int = max_health
var health: int:
	get:
		return current_health
	set(value):
		current_health = value
var is_dead: bool = false
var is_attacking: bool = false
var hurt_timer: float = 0.0


func _ready() -> void:
	add_to_group("player")
	motion_mode = MOTION_MODE_FLOATING
	current_health = max_health
	call_deferred("_sync_hud_health")
	if attack_shape:
		attack_shape.disabled = true
	if attack_area and not attack_area.body_entered.is_connected(_on_attack_area_body_entered):
		attack_area.body_entered.connect(_on_attack_area_body_entered)


func _unhandled_input(event: InputEvent) -> void:
	if is_dead or is_attacking:
		return
	if event.is_action_pressed("ui_accept"):
		attack()


func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector2.ZERO
		return

	if hurt_timer > 0.0:
		hurt_timer -= delta

	# Get the input direction and handle the 8-directional top-down movement.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if direction != Vector2.ZERO:
		velocity = direction * SPEED
		if direction.x < 0.0:
			if animated_sprite:
				animated_sprite.flip_h = true
			if attack_area:
				attack_area.scale.x = -1
		elif direction.x > 0.0:
			if animated_sprite:
				animated_sprite.flip_h = false
			if attack_area:
				attack_area.scale.x = 1
		if hurt_timer <= 0.0 and not is_attacking:
			_play_animation("walk", "Walk")
	else:
		velocity = velocity.move_toward(Vector2.ZERO, SPEED)
		if hurt_timer <= 0.0 and not is_attacking:
			_play_animation("Idle", "idle")

	move_and_slide()


func attack() -> void:
	if is_dead or is_attacking:
		return
	is_attacking = true
	if attack_shape:
		attack_shape.disabled = false

	_play_animation("attack1", "attack")

	await get_tree().create_timer(0.5).timeout
	if attack_shape:
		attack_shape.disabled = true
	is_attacking = false


func _on_attack_area_body_entered(body: Node2D) -> void:
	if body != self and body.has_method("take_damage"):
		body.take_damage(attack_damage)


func _play_animation(primary: String, fallback: String) -> void:
	if not animated_sprite or not animated_sprite.sprite_frames:
		return
	if animated_sprite.sprite_frames.has_animation(primary):
		animated_sprite.play(primary)
	elif animated_sprite.sprite_frames.has_animation(fallback):
		animated_sprite.play(fallback)


func take_damage(amount: int) -> void:
	if is_dead:
		return

	current_health = clampi(current_health - amount, 0, max_health)
	_sync_hud_health()
	if current_health <= 0:
		is_dead = true
		velocity = Vector2.ZERO
		hurt_timer = 0.0
		set_process_input(false)
		set_process_unhandled_input(false)
		_play_animation("death", "Death")
		died.emit()
	else:
		hurt_timer = 0.35
		_play_animation("damage", "Damage")


func heal(amount: int) -> void:
	if is_dead:
		return
	current_health = clampi(current_health + amount, 0, max_health)
	_sync_hud_health()


func _sync_hud_health() -> void:
	health_changed.emit(current_health, max_health)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("update_health"):
		hud.update_health(current_health, max_health)
