extends StaticBody2D


@export var scene_item: PackedScene = preload("res://Scene/healing_item.tscn")
@export var isi_hadiah: ItemData
@export var jumlah_hadiah: int = 1

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var interaction_area: Area2D = get_node_or_null("InteractionArea") if has_node("InteractionArea") else get_node_or_null("Area2D")
@onready var titik_jatuh_item: Marker2D = get_node_or_null("TitikJatuhItem") as Marker2D

var sudah_terbuka: bool = false
var player_di_dalam: bool = false


func _ready() -> void:
	if animated_sprite and animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("closed"):
		animated_sprite.play("closed")

	if interaction_area:
		if not interaction_area.body_entered.is_connected(_on_interaction_area_body_entered):
			interaction_area.body_entered.connect(_on_interaction_area_body_entered)
		if not interaction_area.body_exited.is_connected(_on_interaction_area_body_exited):
			interaction_area.body_exited.connect(_on_interaction_area_body_exited)


func _unhandled_input(event: InputEvent) -> void:
	if sudah_terbuka or not player_di_dalam:
		return

	var tekan_interact := InputMap.has_action("interact") and event.is_action_pressed("interact")
	var tekan_cadangan := event.is_action_pressed("ui_accept")
	if tekan_interact or tekan_cadangan:
		_buka_peti()
		get_viewport().set_input_as_handled()


func _on_interaction_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_di_dalam = true


func _on_interaction_area_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_di_dalam = false


func _buka_peti() -> void:
	if sudah_terbuka:
		return

	sudah_terbuka = true
	if animated_sprite and animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("open"):
		animated_sprite.play("open")

	_keluarkan_hadiah()


func _keluarkan_hadiah() -> void:
	if not scene_item or not get_parent():
		return

	var item_baru := scene_item.instantiate()
	if "data_item" in item_baru and isi_hadiah:
		item_baru.data_item = isi_hadiah
	if "jumlah" in item_baru:
		item_baru.jumlah = jumlah_hadiah

	get_parent().add_child(item_baru)

	if item_baru is Node2D:
		item_baru.global_position = global_position

		if item_baru is Area2D:
			item_baru.set_deferred("monitoring", false)
			get_tree().create_timer(0.3).timeout.connect(func() -> void:
				if is_instance_valid(item_baru):
					item_baru.monitoring = true
			)

		var posisi_akhir: Vector2
		if titik_jatuh_item:
			var variasi := Vector2(randf_range(-4.0, 4.0), randf_range(-4.0, 4.0))
			posisi_akhir = titik_jatuh_item.global_position + variasi
		else:
			var target_offset := Vector2(randf_range(-16.0, 16.0), randf_range(16.0, 24.0))
			posisi_akhir = global_position + target_offset
		var posisi_puncak := global_position.lerp(posisi_akhir, 0.5) + Vector2(0.0, -14.0)

		var tween := item_baru.create_tween()
		tween.tween_property(item_baru, "global_position", posisi_puncak, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(item_baru, "global_position", posisi_akhir, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
