extends Area2D


@export var data_item: ItemData
@export var jumlah: int = 1


func _ready() -> void:
	if data_item and data_item.ikon:
		var sprite := get_node_or_null("Sprite2D") as Sprite2D
		if sprite:
			sprite.texture = data_item.ikon

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player") or not data_item:
		return

	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("tambah_item"):
		if hud.tambah_item(data_item, jumlah):
			queue_free()
