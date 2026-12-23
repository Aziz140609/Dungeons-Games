extends CharacterBody2D


signal health_changed(current_health: int, max_health: int)
signal died

const SPEED = 150.0
const DEFAULT_SPRITE_POSITION = Vector2(0.0, 0.0)
const DEFAULT_SPRITE_SCALE = Vector2(1.0, 1.0)
const ANIM_TRANSFORMS := {
	"walkup": {"position": Vector2(0.0, -2.0), "scale": Vector2(0.147, 0.163)},
	"walkdown": {"position": Vector2(0.0, -3.0), "scale": Vector2(0.147, 0.163)},
	"idleup": {"position": Vector2(0.0, 0.0), "scale": Vector2(0.09, 0.1)},
	"idledown": {"position": Vector2(0.0, -2.0), "scale": Vector2(0.09, 0.1)},
	"attack1up": {"position": Vector2(0.0, 0.0), "scale": Vector2(0.18, 0.199)},
	"attack1down": {"position": Vector2(0.0, 0.0), "scale": Vector2(0.18, 0.199)},
}

@export var max_health: int = 100
@export var attack_damage: int = 20

@onready var animated_sprite: AnimatedSprite2D = get_node_or_null("PlayerAnimate") if has_node("PlayerAnimate") else get_node_or_null("AnimatedSprite2D")
@onready var attack_area: Area2D = get_node_or_null("AttackAreaSide") if has_node("AttackAreaSide") else get_node_or_null("AttackArea")
@onready var attack_shape: CollisionShape2D = attack_area.get_node_or_null("CollisionShape2D") as CollisionShape2D if attack_area else null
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
var last_facing: String = "side"


func _ready() -> void:
	add_to_group("player")
	motion_mode = MOTION_MODE_FLOATING
	current_health = max_health
	call_deferred("_sync_hud_health")
	if animated_sprite:
		if not animated_sprite.animation_changed.is_connected(_on_animated_sprite_animation_changed):
			animated_sprite.animation_changed.connect(_on_animated_sprite_animation_changed)
		_on_animated_sprite_animation_changed()
	_disable_all_attack_shapes()
	for area in [attack_area, attack_area_up, attack_area_down]:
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

	# Get the input direction and handle the 8-directional top-down movement.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if direction != Vector2.ZERO:
		velocity = direction * SPEED
		if absf(direction.x) >= absf(direction.y):
			last_facing = "side"
			if animated_sprite:
				animated_sprite.flip_h = direction.x < 0.0
			if attack_area:
				attack_area.scale.x = -1 if direction.x < 0.0 else 1
			if hurt_timer <= 0.0 and not is_attacking:
				_play_animation("WalkSide", "walk")
		elif direction.y < 0.0:
			last_facing = "up"
			if animated_sprite:
				animated_sprite.flip_h = false
			if hurt_timer <= 0.0 and not is_attacking:
				_play_animation("WalkUp", "walk")
		else:
			last_facing = "down"
			if animated_sprite:
				animated_sprite.flip_h = false
			if hurt_timer <= 0.0 and not is_attacking:
				_play_animation("WalkDown", "walk")
	else:
		velocity = velocity.move_toward(Vector2.ZERO, SPEED)
		if hurt_timer <= 0.0 and not is_attacking:
			match last_facing:
				"up":
					_play_animation("IdleUp", "Idle")
				"down":
					_play_animation("IdleDown", "Idle")
				_:
					_play_animation("IdleSide", "Idle")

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
			_play_animation("Attack1Up", "attack1")
		"down":
			if attack_shape_down:
				attack_shape_down.disabled = false
			elif attack_area_up and attack_shape_up:
				attack_area_up.scale.y = -1.0
				attack_shape_up.disabled = false
			_play_animation("Attack1Down", "attack1")
		_:
			if attack_shape:
				attack_shape.disabled = false
			_play_animation("Attack1Side", "attack1")

	await get_tree().create_timer(0.5).timeout
	_disable_all_attack_shapes()
	if attack_area_up:
		attack_area_up.scale.y = 1.0
	is_attacking = false


func _disable_all_attack_shapes() -> void:
	for shape in [attack_shape, attack_shape_up, attack_shape_down]:
		if shape:
			shape.disabled = true


func _on_attack_area_body_entered(body: Node2D) -> void:
	if body != self and body.has_method("take_damage"):
		body.take_damage(attack_damage)


func _on_animated_sprite_animation_changed() -> void:
	if not animated_sprite:
		return
	var anim_key := String(animated_sprite.animation).to_lower().replace(" ", "")
	if ANIM_TRANSFORMS.has(anim_key):
		var config: Dictionary = ANIM_TRANSFORMS[anim_key]
		animated_sprite.position = config["position"]
		animated_sprite.scale = config["scale"]
	else:
		animated_sprite.position = DEFAULT_SPRITE_POSITION
		animated_sprite.scale = DEFAULT_SPRITE_SCALE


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
