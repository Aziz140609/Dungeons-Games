extends CharacterBody2D


signal health_changed(current_health: int, max_health: int)
signal died

const SPEED = 150.0
const DAMAGE_SPRITE_POSITION = Vector2(0.0, -3.0)
const DAMAGE_SPRITE_SCALE = Vector2(0.075, 0.087)

@export var max_health: int = 100
@export var attack_damage: int = 20

@onready var animated_sprite: AnimatedSprite2D = get_node_or_null("PlayerAnimate") if has_node("PlayerAnimate") else get_node_or_null("AnimatedSprite2D")
@onready var attack_area_side: Area2D = get_node_or_null("AttackAreaSide") if has_node("AttackAreaSide") else get_node_or_null("AttackArea")
@onready var attack_shape_side: CollisionShape2D = attack_area_side.get_node_or_null("CollisionShape2D") as CollisionShape2D if attack_area_side else null
@onready var attack_area_left: Area2D = get_node_or_null("AttackAreaLeft")
@onready var attack_shape_left: CollisionShape2D = get_node_or_null("AttackAreaLeft/CollisionShape2D")
@onready var attack_area_right: Area2D = get_node_or_null("AttackAreaRight")
@onready var attack_shape_right: CollisionShape2D = get_node_or_null("AttackAreaRight/CollisionShape2D")
@onready var attack_area_up: Area2D = get_node_or_null("AttackAreaUp")
@onready var attack_shape_up: CollisionShape2D = get_node_or_null("AttackAreaUp/CollisionShape2D")
@onready var attack_area_down: Area2D = get_node_or_null("AttackAreaDown")
@onready var attack_shape_down: CollisionShape2D = get_node_or_null("AttackAreaDown/CollisionShape2D")

var current_health: int = max_health
var health: int:
	get:
		return current_health
	set(value):
		current_health = value
var is_dead: bool = false
var is_attacking: bool = false
var hurt_timer: float = 0.0
var last_facing: String = "down"
var default_sprite_position: Vector2 = Vector2.ZERO
var default_sprite_scale: Vector2 = Vector2.ONE


func _ready() -> void:
	add_to_group("player")
	motion_mode = MOTION_MODE_FLOATING
	current_health = max_health
	call_deferred("_sync_hud_health")
	if animated_sprite:
		default_sprite_position = animated_sprite.position
		default_sprite_scale = animated_sprite.scale
		if not animated_sprite.animation_changed.is_connected(_on_animated_sprite_animation_changed):
			animated_sprite.animation_changed.connect(_on_animated_sprite_animation_changed)
		_on_animated_sprite_animation_changed()
	_disable_all_attack_shapes()
	for area in [attack_area_side, attack_area_left, attack_area_right, attack_area_up, attack_area_down]:
		if area and not area.body_entered.is_connected(_on_attack_area_body_entered):
			area.body_entered.connect(_on_attack_area_body_entered)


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

	if is_attacking:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	# Get the input direction and handle the 8-directional top-down movement.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if direction != Vector2.ZERO:
		velocity = direction * SPEED
		if animated_sprite:
			animated_sprite.flip_h = false
		if absf(direction.x) >= absf(direction.y):
			if direction.x < 0.0:
				last_facing = "left"
				if attack_area_side:
					attack_area_side.scale.x = -1.0
				if hurt_timer <= 0.0 and not is_attacking:
					_play_animation("WalkLeft", "WalkSide")
			else:
				last_facing = "right"
				if attack_area_side:
					attack_area_side.scale.x = 1.0
				if hurt_timer <= 0.0 and not is_attacking:
					_play_animation("WalkRight", "WalkSide")
		elif direction.y < 0.0:
			last_facing = "up"
			if hurt_timer <= 0.0 and not is_attacking:
				_play_animation("WalkUp", "WalkDown")
		else:
			last_facing = "down"
			if hurt_timer <= 0.0 and not is_attacking:
				_play_animation("WalkDown", "WalkUp")
	else:
		velocity = velocity.move_toward(Vector2.ZERO, SPEED)
		if hurt_timer <= 0.0 and not is_attacking:
			_play_directional_animation("Idle", "IdleDown")

	move_and_slide()


func attack() -> void:
	if is_dead or is_attacking:
		return
	is_attacking = true
	_disable_all_attack_shapes()

	match last_facing:
		"up":
			if attack_area_up:
				attack_area_up.scale.y = 1.0
			if attack_shape_up:
				attack_shape_up.disabled = false
			_play_animation("Attack1Up", "Attack1Down")
		"down":
			if attack_shape_down:
				attack_shape_down.disabled = false
			elif attack_area_up and attack_shape_up:
				attack_area_up.scale.y = -1.0
				attack_shape_up.disabled = false
			_play_animation("Attack1Down", "Attack1Up")
		"left":
			if attack_shape_left:
				attack_shape_left.disabled = false
			elif attack_area_side and attack_shape_side:
				attack_area_side.scale.x = -1.0
				attack_shape_side.disabled = false
			_play_animation("Attack1Left", "Attack1Side")
		_:
			if attack_shape_right:
				attack_shape_right.disabled = false
			elif attack_area_side and attack_shape_side:
				attack_area_side.scale.x = 1.0
				attack_shape_side.disabled = false
			_play_animation("Attack1Right", "Attack1Side")

	if animated_sprite and animated_sprite.is_playing():
		await animated_sprite.animation_finished
	else:
		await get_tree().create_timer(0.5).timeout

	_disable_all_attack_shapes()
	if attack_area_up:
		attack_area_up.scale.y = 1.0
	is_attacking = false


func _disable_all_attack_shapes() -> void:
	for shape in [attack_shape_side, attack_shape_left, attack_shape_right, attack_shape_up, attack_shape_down]:
		if shape:
			shape.disabled = true


func _on_attack_area_body_entered(body: Node2D) -> void:
	if body != self and body.has_method("take_damage"):
		body.take_damage(attack_damage)


func _on_animated_sprite_animation_changed() -> void:
	if not animated_sprite:
		return
	var anim_key := String(animated_sprite.animation).to_lower().replace(" ", "")
	if anim_key.begins_with("damage"):
		animated_sprite.position = DAMAGE_SPRITE_POSITION
		animated_sprite.scale = DAMAGE_SPRITE_SCALE
	else:
		animated_sprite.position = default_sprite_position
		animated_sprite.scale = default_sprite_scale


func _play_directional_animation(base_name: String, fallback: String) -> void:
	var suffix := "Down"
	match last_facing:
		"up":
			suffix = "Up"
		"left":
			suffix = "Left"
		"right":
			suffix = "Right"
	_play_animation(base_name + suffix, fallback)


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
		_play_directional_animation("Death", "Death")
		died.emit()
	else:
		hurt_timer = 0.35
		_play_directional_animation("Damage", "Damage")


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
