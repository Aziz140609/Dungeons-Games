# GenMap Lite — 1-click dungeons for Godot 4

**Pick a size and a number of rooms, press Generate, and get a playable dungeon in your scene.** Walls with collisions, every room reachable, each room an `Area2D` with a `player_entered` signal and a marker on every door. `Ctrl+Z` undoes it. No setup: if you don't have a `TileMapLayer`, GenMap creates one with example tiles.

*En español más abajo.*


## Features

- **One click, no setup.** Open any 2D scene and press Generate. No TileMapLayer selected? GenMap creates `Dungeon` with an included TileSet (collision on walls, navigation on floors). Want your own tiles? Select your layer first.
- **Always playable.** Non-overlapping rooms, all connected, closed wall perimeter: the player can never leave the map.
- **Rooms your game understands.** Every room is a `GenMapRoom` (`Area2D`) in `GenMapEntities/Rooms` with `player_entered` / `player_exited` signals, its cells and its distance from the entrance. Every doorway gets a `Marker2D` (`Door1`, `Door2`...) with its direction.
  ```gdscript
  for room in GenMap.get_rooms($Dungeon):
      room.player_entered.connect(func(_player): print("Entered room ", room.index))
  ```
- **Undo** with `Ctrl+Z`, then tweak the map by hand like any other.
- **Doesn't freeze the editor:** work runs on a worker thread and painting is spread across frames, with a progress bar and Cancel.

## Lite vs Pro

| | **Lite** (free, MIT) | **Pro** |
|---|:---:|:---:|
| Editor panel, `Ctrl+Z`, progress and cancel | ✅ | ✅ |
| Zero setup (included TileSet with collision and navigation) | ✅ | ✅ |
| Connected rooms, closed walls | ✅ | ✅ |
| Rooms as `Area2D` with signals, door markers | ✅ | ✅ |
| Max size | 48×48 | 128×128 |
| Boss room (always the farthest), treasure rooms | — | ✅ |
| Player spawn, chests and enemies (your own scenes) | — | ✅ |
| Exit to the next level + generate levels at runtime, with seeds | — | ✅ |
| Terrains (autotiling), JSON export/import, presets | — | ✅ |
| Playable roguelike demo (enemies chase you, stairs to the next level) | — | ✅ |

**[Get GenMap Pro / Consigue GenMap Pro](https://jaime-7997.itch.io/genmap-pro)**

## Install

1. **Asset Library:** in Godot, *AssetLib* tab → search **GenMap Lite** → *Download* → *Install*. Or copy `addons/genmap/` into your project's `addons/` folder.
2. Enable it in **Project > Project Settings > Plugins**. A **GenMap** tab appears on the right.
3. Open a 2D scene, choose width, height and rooms, and press **Generate**.

Requires **Godot 4.3+**. Nothing else.

---

# GenMap Lite (español)

**Elige el tamaño y el número de salas, pulsa Generar y tendrás una mazmorra jugable en tu escena.** Paredes con colisión, todas las salas conectadas, cada sala un `Area2D` con la señal `player_entered` y una marca en cada puerta. `Ctrl+Z` lo deshace. Sin preparar nada: si no tienes un `TileMapLayer`, GenMap crea uno con tiles de ejemplo.

## Qué hace

- **Un clic, sin preparación.** Abre cualquier escena 2D y pulsa Generar. Si no hay un `TileMapLayer` seleccionado, se crea `Dungeon` con un TileSet incluido (colisión en los muros, navegación en el suelo). Para usar tus tiles, selecciona tu capa antes.
- **Mapas siempre jugables:** salas que no se pisan, todas conectadas, y un perímetro de paredes cerrado.
- **Salas que tu juego entiende:** cada sala es un `GenMapRoom` (`Area2D`) en `GenMapEntities/Rooms`, con las señales `player_entered` / `player_exited`, sus celdas y su distancia a la entrada. Cada puerta tiene un `Marker2D` (`Door1`, `Door2`...) con su dirección.
- **`Ctrl+Z`** deshace cada generación. Después puedes retocar el mapa a mano.
- **Sin congelar el editor:** el cálculo va en un hilo aparte y el pintado se reparte entre frames.

## Instalación

1. **Asset Library:** pestaña *AssetLib* → busca **GenMap Lite** → *Descargar* → *Instalar*. O copia `addons/genmap/` en la carpeta `addons/` de tu proyecto.
2. Actívalo en **Proyecto > Configuración del proyecto > Plugins**. Aparece la pestaña **GenMap** a la derecha.
3. Abre una escena 2D, elige ancho, alto y salas, y pulsa **Generar mapa**.

**Tu propio TileSet:** el atlas (source `0`) con el suelo en `(0, 0)` y el muro en `(1, 0)`, o cambia las coordenadas en *Ajustes avanzados*.

Este repositorio también es un proyecto de Godot: ábrelo, selecciona `Ground` en `demo/demo_lite.tscn`, genera, guarda y pulsa **F5** para recorrer el mapa.

## Solución de problemas

| Mensaje | Qué hacer |
|---|---|
| *El atlas no tiene tile de suelo/muro en …* | Ajusta source y coordenadas en *Ajustes avanzados*, o quita el TileSet de la capa para usar el de ejemplo. |
| *Abre o crea una escena* | GenMap necesita una escena abierta donde crear el `TileMapLayer`. |

## Para contribuir

Los tests:

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

## Licencia

GenMap Lite se distribuye bajo la [licencia MIT](LICENSE).
