@tool
class_name GenMapRoom
extends Area2D
## Sala generada por GenMap. Cada mapa crea una por sala en [code]GenMapEntities/Rooms[/code]
## (Room1, Room2...), con su forma de colisión y una marca [code]DoorN[/code] por cada entrada.
##
## Detecta al jugador (cualquier cuerpo del grupo [member player_group]) sin escribir física:
## [codeblock]
## for room in GenMap.get_rooms($Ground):
##     room.player_entered.connect(func(_player): print("Has entrado en ", room.room_type))
## [/codeblock]
## Cada puerta es un [Marker2D] con los metadatos [code]direction[/code] ([Vector2i] hacia fuera
## de la sala) y [code]cells[/code] (celdas del hueco, por si es más ancho que un tile).

## El jugador ha entrado en la sala.
signal player_entered(player: Node2D)
## El jugador ha salido de la sala.
signal player_exited(player: Node2D)

## Índice de la sala en [code]room_info[/code] (0 = la primera; Room1 tiene índice 0).
@export var index := 0
## [code]"start"[/code], [code]"boss"[/code], [code]"treasure"[/code] o [code]"normal"[/code].
@export var room_type := "normal"
## Rectángulo de suelo de la sala, en celdas del TileMapLayer.
@export var cells := Rect2i()
## Pasos desde la entrada caminando, o -1 si no es alcanzable.
@export var distance := -1
## Grupo que identifica al jugador.
@export var player_group: StringName = &"player"

var _players := 0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


## [code]true[/code] mientras el jugador está dentro.
func has_player() -> bool:
	return _players > 0


## Las marcas de puerta de la sala (Door1, Door2...).
func get_doors() -> Array[Marker2D]:
	var doors: Array[Marker2D] = []
	for child in get_children():
		if child is Marker2D and child.name.begins_with("Door"):
			doors.append(child)
	return doors


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(player_group):
		_players += 1
		player_entered.emit(body)


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group(player_group):
		_players = maxi(_players - 1, 0)
		player_exited.emit(body)
