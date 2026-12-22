@tool
extends EditorPlugin
## Integra GenMap Lite en el editor: añade el panel y lo conecta con el motor de generación,
## que registra cada mapa en el historial de deshacer.

const GenMapDock := preload("res://addons/genmap/genmap_dock.gd")
const DockScene := preload("res://addons/genmap/genmap_dock.tscn")
const GenMapApi := preload("res://addons/genmap/genmap_api.gd")
const MapGenerator := preload("res://addons/genmap/map_generator.gd")
const NEW_LAYER_NAME := "Dungeon"

var _dock: GenMapDock
var _api: GenMapApi


func _enter_tree() -> void:
	_api = GenMapApi.new()
	_api.name = "GenMapEditorAPI"
	_api.set_editor_undo_redo(get_undo_redo())
	add_child(_api)
	_api.generation_progress.connect(_on_generation_progress)
	_api.generation_finished.connect(_on_generation_finished)
	_api.generation_failed.connect(_on_generation_failed)

	_dock = DockScene.instantiate() as GenMapDock
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, _dock)
	_dock.setup()
	_dock.generate_requested.connect(_on_generate_requested)
	_dock.generate_classic_requested.connect(_on_generate_classic_requested)
	_dock.cancel_requested.connect(_api.cancel)
	_dock.check_ollama_requested.connect(_check_ollama)
	# Solo si el dock está en modo descripción: en modo clásico no se toca la red.
	if _dock.needs_ollama():
		_check_ollama.call_deferred()


func _exit_tree() -> void:
	if is_instance_valid(_dock):
		remove_control_from_docks(_dock)
		_dock.queue_free()
	_dock = null
	if is_instance_valid(_api):
		_api.queue_free()  # su _exit_tree cancela la generación en curso
	_api = null


func _on_generate_classic_requested(params: Dictionary, layer: TileMapLayer, settings: Dictionary) -> void:
	layer = _prepare_layer(layer)
	if layer == null:
		return
	_dock.set_busy(true, "Generando mapa...")
	_api.generate_classic(params, _config(layer, settings, ""))


func _on_generate_requested(prompt: String, model: String, layer: TileMapLayer, settings: Dictionary) -> void:
	layer = _prepare_layer(layer)
	if layer == null:
		return
	_dock.set_busy(true, "Generando con %s... (la primera vez carga el modelo y tarda más)" % model)
	# Sin await: el resultado llega por las señales, que se desconectan solas si el plugin se libera.
	_api.generate_dungeon(prompt, _config(layer, settings, model))


func _check_ollama() -> void:
	var result: Dictionary = await _api.check_ollama()
	if is_instance_valid(_dock):
		_dock.set_ollama_status(result)


func _on_generation_progress(stage: String, progress: float) -> void:
	if is_instance_valid(_dock):
		_dock.set_progress(stage, progress)


func _on_generation_finished(result: Dictionary) -> void:
	if not is_instance_valid(_dock):
		return
	_dock.set_busy(false)
	_dock.set_status(_describe(result), GenMapDock.Status.SUCCESS)


func _on_generation_failed(message: String) -> void:
	if not is_instance_valid(_dock):
		return
	_dock.set_busy(false)
	_dock.set_status(message, GenMapDock.Status.ERROR)


## Cero preparación: sin TileMapLayer seleccionado se crea uno en la escena abierta, y a uno sin
## TileSet se le pone el de ejemplo. Cada cambio es su propia acción de deshacer, antes de la del mapa.
## Devuelve null (con el error ya en el dock) si no hay escena abierta.
func _prepare_layer(layer: TileMapLayer) -> TileMapLayer:
	var undo_redo := get_undo_redo()
	var tile_set := load(MapGenerator.DEFAULT_TILESET_PATH) as TileSet
	if is_instance_valid(layer):
		if layer.tile_set == null:
			undo_redo.create_action("GenMap: TileSet de ejemplo")
			undo_redo.add_do_property(layer, "tile_set", tile_set)
			undo_redo.add_undo_property(layer, "tile_set", null)
			undo_redo.commit_action()
		return layer

	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		_dock.set_status("Abre o crea una escena (Escena > Nueva escena > Escena 2D) y pulsa Generar otra vez.",
				GenMapDock.Status.ERROR)
		return null
	layer = TileMapLayer.new()
	layer.name = NEW_LAYER_NAME
	layer.tile_set = tile_set
	undo_redo.create_action("GenMap: crear TileMapLayer")
	undo_redo.add_do_method(root, "add_child", layer, true)
	undo_redo.add_do_method(layer, "set_owner", root)
	undo_redo.add_do_reference(layer)
	undo_redo.add_undo_method(root, "remove_child", layer)
	undo_redo.commit_action()
	var selection := EditorInterface.get_selection()
	selection.clear()
	selection.add_node(layer)
	return layer


# Los ajustes se copian al pulsar: cambiarlos durante la espera no afecta a esta generación.
static func _config(layer: TileMapLayer, settings: Dictionary, model: String) -> Dictionary:
	var config := settings.duplicate(true)
	if layer.tile_set != null and layer.tile_set.resource_path == MapGenerator.DEFAULT_TILESET_PATH:
		# El TileSet de ejemplo solo encaja con los tiles por defecto, sean cuales sean los ajustes.
		for key in ["use_terrain", "floor_source_id", "floor_atlas_coords", "wall_source_id", "wall_atlas_coords"]:
			if MapGenerator.DEFAULT_SETTINGS.has(key):  # Lite no tiene use_terrain
				config[key] = MapGenerator.DEFAULT_SETTINGS[key]
	config.layer = layer
	if not model.is_empty():
		config.model = model
	return config


static func _describe(result: Dictionary) -> String:
	var parts: PackedStringArray = [
		"Mapa %dx%d: %d habitaciones, %d pasillos, %d suelos, %d paredes" % [
			result.map_size.x, result.map_size.y, result.rooms, result.corridors, result.cells, result.walls,
		],
	]
	if result.get("corridors_added", 0) > 0:
		parts.append("%d pasillos añadidos para conectar salas aisladas" % result.corridors_added)
	if result.get("doors", 0) > 0:
		parts.append("%d puertas (cada sala es un Area2D en GenMapEntities/Rooms, con señal player_entered)" % result.doors)
	if result.rooms_clipped > 0 or result.rooms_discarded > 0:
		parts.append("salas ajustadas al mapa: %d recortadas, %d descartadas" % [result.rooms_clipped, result.rooms_discarded])
	return ". ".join(parts) + ". Ctrl+Z para deshacer."
