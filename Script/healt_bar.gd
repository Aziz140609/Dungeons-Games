extends CanvasLayer


@onready var health_bar: ProgressBar = _get_health_bar()
@onready var backpack_button: BaseButton = get_node_or_null("BackPack") as BaseButton
@onready var inventory_panel: Control = get_node_or_null("InventoryPanel") as Control
@onready var slot_grid: GridContainer = get_node_or_null("InventoryPanel/MarginContainer/SlotGrid") as GridContainer

# Menyimpan data tiap slot: { "item": ItemData, "jumlah": int } atau {} jika kosong
var slot_data: Array[Dictionary] = []
var slot_buttons: Array[BaseButton] = []


func _ready() -> void:
	add_to_group("hud")

	if inventory_panel:
		inventory_panel.visible = false

	if backpack_button and not backpack_button.pressed.is_connected(_on_backpack_pressed):
		backpack_button.pressed.connect(_on_backpack_pressed)

	_inisialisasi_slot()
	call_deferred("_sinkronkan_player_awal")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB or event.keycode == KEY_I:
			_on_backpack_pressed()
			get_viewport().set_input_as_handled()


func _inisialisasi_slot() -> void:
	slot_buttons.clear()
	slot_data.clear()
	if not slot_grid:
		return

	for child in slot_grid.get_children():
		if child is BaseButton:
			var index := slot_buttons.size()
			slot_buttons.append(child)
			slot_data.append({})
			if not child.pressed.is_connected(_on_slot_pressed.bind(index)):
				child.pressed.connect(_on_slot_pressed.bind(index))
			_perbarui_ui_slot(index)


func _sinkronkan_player_awal() -> void:
	var player := _find_player()
	if player:
		if player.has_signal("health_changed") and not player.health_changed.is_connected(update_health):
			player.health_changed.connect(update_health)
		if "max_health" in player and "current_health" in player:
			update_health(player.current_health, player.max_health)
		elif "max_health" in player and "health" in player:
			update_health(player.health, player.max_health)


func update_health(current: int, max_hp: int) -> void:
	if not health_bar:
		health_bar = _get_health_bar()
	if health_bar:
		health_bar.max_value = max_hp
		health_bar.value = current


func tambah_item(item_baru: ItemData, jumlah: int = 1) -> bool:
	if not item_baru or jumlah <= 0:
		return false

	# 1. Coba tumpuk ke slot yang sudah berisi item yang sama
	if item_baru.bisa_ditumpuk:
		for i in range(slot_data.size()):
			var data := slot_data[i]
			if not data.is_empty():
				var item_slot := data["item"] as ItemData
				if item_slot == item_baru or (item_slot and item_baru.nama != "" and item_slot.nama == item_baru.nama):
					data["jumlah"] += jumlah
					_perbarui_ui_slot(i)
					return true

	# 2. Cari slot kosong pertama
	for i in range(slot_data.size()):
		if slot_data[i].is_empty():
			slot_data[i] = {
				"item": item_baru,
				"jumlah": jumlah,
			}
			_perbarui_ui_slot(i)
			return true

	# Inventory penuh
	return false


func _on_backpack_pressed() -> void:
	if inventory_panel:
		inventory_panel.visible = not inventory_panel.visible


func _on_slot_pressed(index: int) -> void:
	if index < 0 or index >= slot_data.size():
		return
	var data := slot_data[index]
	if data.is_empty():
		return

	var item := data["item"] as ItemData
	if not item or item.nilai_heal <= 0:
		return

	var player := _find_player()
	if not player:
		return
	if "is_dead" in player and player.is_dead:
		return

	var cur_hp: int = player.current_health if "current_health" in player else player.health
	if cur_hp >= player.max_health:
		return

	if player.has_method("heal"):
		player.heal(item.nilai_heal)

	data["jumlah"] -= 1
	if data["jumlah"] <= 0:
		slot_data[index] = {}

	_perbarui_ui_slot(index)


func _perbarui_ui_slot(index: int) -> void:
	if index < 0 or index >= slot_buttons.size():
		return

	var slot := slot_buttons[index]
	var icon_node := _get_slot_icon(slot)
	var amount_label := slot.get_node_or_null("AmountLabel") as Label
	var data := slot_data[index]

	if data.is_empty():
		if icon_node:
			icon_node.texture = null
		if amount_label:
			amount_label.text = ""
			amount_label.visible = false
	else:
		var item := data["item"] as ItemData
		var jumlah: int = data["jumlah"]
		if icon_node:
			icon_node.texture = item.ikon if item else null
		if amount_label:
			if jumlah > 1:
				amount_label.text = str(jumlah)
				amount_label.visible = true
			else:
				amount_label.text = ""
				amount_label.visible = false


func _get_health_bar() -> ProgressBar:
	for path in ["Healt bar", "HealthBar/ProgressBar", "ProgressBar"]:
		var node := get_node_or_null(path) as ProgressBar
		if node:
			return node
	return null


func _get_slot_icon(slot: Node) -> TextureRect:
	for path in ["MarginContainer/ItemIcon", "MarginContainer/Item Icon", "ItemIcon", "Item Icon"]:
		var node := slot.get_node_or_null(path) as TextureRect
		if node:
			return node
	return null


func _find_player() -> Node:
	var player_in_group := get_tree().get_first_node_in_group("player")
	if player_in_group:
		return player_in_group
	if get_tree().current_scene:
		var by_name := get_tree().current_scene.find_child("Player", true, false)
		if by_name:
			return by_name
		return get_tree().current_scene.find_child("CharacterBody2D", true, false)
	return null
