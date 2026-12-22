# Dungeon Crawler — Levels 2–6

Five Godot scene files generated from the uploaded `level_1.tscn`.

## Files
- `level_2.tscn` — 11 enemy instances
- `level_3.tscn` — 17 enemy instances
- `level_4.tscn` — 24 enemy instances
- `level_5.tscn` — 29 enemy instances
- `level_6.tscn` — 35 enemy instances

## Install
1. Extract the ZIP into your Godot project folder.
2. Put the `.tscn` files in the same folder as `level_1.tscn` (or update paths if you use another folder).
3. Keep the original project dependencies at these paths:
   - `res://Assets/Dungeon Crawler Assets/Environment/Crawler_Tilemap.png`
   - `res://Script/dinding.gd`
   - `res://Scene/Character.tscn`
   - `res://Scene/org.tscn`
   - `res://Scene/healt bar.tscn`
4. Open each scene in Godot and run it.

## Important scope note
The uploaded Level 1 scene contains a single baked TileMap layout. These variants preserve that exact TileMap, TileSet, player instance, wall script, and health bar wiring. Progression is currently implemented through increasingly dense and differently distributed enemy placements. The ZIP does not invent new tile geometry or alter collision topology, so these are combat-difficulty variants rather than five completely redesigned floorplans.
