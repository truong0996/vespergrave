extends GutTest
## RoomBuilder (AsciiRoom -> Room nodes) and AsciiRoomImporter (file IO, in-place update of `Generated`).

const SAMPLE: String = """# room: t_sample
# region: test
# name: Sample Room
# tags: rain, dark
# doors: L=t_other:R  R=t_third:L
# entities: S1=safe_point E1=gutterling
....................
....................
L..................R
L..................R
...P.....S1...E1....
###==....^^^..mm.###
##wwwwwwwwwwwwwwww##
####################
"""

## Floor row at y=3 (top at 48 px), wall column at x=11, player spawn at x=2.
const PHYSICS_ROOM: String = """# room: t_phys
# region: test
............
...........#
..P........#
############
############
"""

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

var _tmp_dirs: PackedStringArray = PackedStringArray()


func after_each() -> void:
	InputManager.stop_script()
	for dir: String in _tmp_dirs:
		_remove_tree(dir)
	_tmp_dirs.clear()


func _new_tmp_dir() -> String:
	var dir: String = "user://test_rooms_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(dir)
	_tmp_dirs.append(dir)
	return dir


func _remove_tree(dir_path: String) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	for sub: String in dir.get_directories():
		_remove_tree("%s/%s" % [dir_path, sub])
	for file: String in dir.get_files():
		DirAccess.remove_absolute("%s/%s" % [dir_path, file])
	DirAccess.remove_absolute(dir_path)


func _write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _build(text: String) -> Room:
	var ascii: AsciiRoom = AsciiRoom.parse(text)
	assert_true(ascii.is_valid(), "\n".join(ascii.errors))
	var room: Room = RoomBuilder.build(ascii)
	add_child_autofree(room)
	return room


func _tiles(room: Room) -> TileMapLayer:
	return room.get_node("Generated/Tiles") as TileMapLayer


# ---------------------------------------------------------------- builder

func test_room_properties_and_structure() -> void:
	var room: Room = _build(SAMPLE)
	assert_eq(room.room_id, "t_sample")
	assert_eq(room.region_id, "test")
	assert_eq(room.room_name, "Sample Room")
	assert_true(room.has_tag("rain"))
	assert_eq(room.bounds, Rect2(0, 0, 320, 128))
	for child_name: String in ["Tiles", "Hazards", "Doors", "Markers", "Entities"]:
		assert_not_null(room.get_node_or_null("Generated/" + child_name), child_name)


func test_tiles_use_the_graybox_indices() -> void:
	var tiles: TileMapLayer = _tiles(_build(SAMPLE))
	assert_eq(tiles.get_cell_atlas_coords(Vector2i(0, 7)), Vector2i(GrayboxTileSet.SOLID, 0))
	assert_eq(tiles.get_cell_atlas_coords(Vector2i(3, 5)), Vector2i(GrayboxTileSet.ONE_WAY, 0))
	assert_eq(tiles.get_cell_atlas_coords(Vector2i(10, 5)), Vector2i(GrayboxTileSet.SPIKE, 0))
	assert_eq(tiles.get_cell_atlas_coords(Vector2i(5, 6)), Vector2i(GrayboxTileSet.WATER_DEEP, 0))
	assert_eq(tiles.get_cell_atlas_coords(Vector2i(14, 5)), Vector2i(GrayboxTileSet.COVER, 0))
	assert_eq(tiles.get_cell_atlas_coords(Vector2i(5, 0)), Vector2i(-1, -1), "empty cell")
	assert_eq(tiles.get_cell_atlas_coords(Vector2i(0, 2)), Vector2i(-1, -1), "door cell is open space")
	assert_eq(tiles.get_cell_atlas_coords(Vector2i(3, 4)), Vector2i(-1, -1), "player spawn cell is open space")


func test_hazards_merge_runs() -> void:
	var room: Room = _build(SAMPLE)
	var holder: Node = room.get_node("Generated/Hazards")
	assert_eq(holder.get_child_count(), 2, "one spike run + one water run")
	var spike: Hazard = holder.get_node("Hazard_spike_9_5") as Hazard
	assert_eq(spike.kind, Hazard.KIND_SPIKE)
	assert_eq((spike.get_node("CollisionShape2D") as CollisionShape2D).shape.size, Vector2(48, 10))
	assert_eq(spike.position, Vector2(9 * 16 + 24, 5 * 16 + 11), "3 tiles wide, 10 px tall at the bottom of the cell")
	assert_eq(spike.collision_layer, RoomBuilder.LAYER_HAZARD | RoomBuilder.LAYER_POGO_SURFACE, "spikes are hazard + pogo surface")
	var water: Hazard = holder.get_node("Hazard_water_deep_2_6") as Hazard
	assert_eq((water.get_node("CollisionShape2D") as CollisionShape2D).shape.size, Vector2(16 * 16, 16))
	assert_eq(water.collision_layer, RoomBuilder.LAYER_HAZARD)
	assert_eq(water.collision_mask, RoomBuilder.LAYER_PLAYER_BODY)


func test_doors() -> void:
	var room: Room = _build(SAMPLE)
	assert_eq(room.get_doors().size(), 2)
	var left: Door = room.get_door("L")
	assert_eq(left.door_id, "L")
	assert_eq(left.target_room_id, "t_other")
	assert_eq(left.target_door_id, "R")
	assert_eq(left.position, Vector2(8, 48), "centre of the 1x2 tile run")
	assert_eq((left.get_node("CollisionShape2D") as CollisionShape2D).shape.size, Vector2(16, 32))
	assert_eq(left.spawn_position, Vector2(24, 64 - 13), "one tile inside, feet on the bottom of the run")
	assert_eq(left.collision_layer, RoomBuilder.LAYER_INTERACTABLE)
	var right: Door = room.get_door("R")
	assert_eq(right.target_room_id, "t_third")
	assert_eq(right.position, Vector2(312, 48))
	assert_eq(right.spawn_position, Vector2(296, 64 - 13))
	assert_null(room.get_door("U"))


func test_player_spawn_marker() -> void:
	var room: Room = _build(SAMPLE)
	assert_eq(room.get_player_spawn(), Vector2(3 * 16 + 8, 5 * 16 - 13), "feet on the bottom of its cell")
	var none: Room = _build("# room: a\n# region: b\n....\n")
	assert_eq(none.get_player_spawn(), Vector2.INF)


func test_entities() -> void:
	var room: Room = _build(SAMPLE)
	var safe: SafePoint = room.get_node("Generated/Entities/safe_point_9_4") as SafePoint
	assert_not_null(safe)
	assert_eq(safe.position, Vector2(9 * 16 + 8, 5 * 16 - 13))
	assert_true(safe.is_in_group(&"safe_point"))
	var enemy: Marker2D = room.get_node("Generated/Entities/gutterling_14_4") as Marker2D
	assert_eq(enemy.get_meta(&"entity_type"), "gutterling")
	assert_eq(enemy.get_meta(&"ascii_token"), "E1")
	assert_eq(enemy.position, Vector2(14 * 16 + 8, 5 * 16), "feet position")


func test_fixed_type_characters_become_placeholder_markers() -> void:
	var room: Room = _build("# room: a\n# region: b\n.%A.o\n#####\n")
	var holder: Node = room.get_node("Generated/Entities")
	assert_eq(holder.get_child_count(), 3)
	assert_eq(holder.get_node("votive_altar_2_0").get_meta(&"entity_type"), "votive_altar")
	assert_eq(holder.get_node("breakable_wall_1_0").get_meta(&"ascii_token"), "%")


func test_every_generated_node_is_owned_by_the_room() -> void:
	var room: Room = _build(SAMPLE)
	var stack: Array[Node] = [room.get_node("Generated")]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		assert_eq(n.owner, room, "owner of %s" % n.name)
		stack.append_array(n.get_children())


func test_graybox_tileset_collision_setup() -> void:
	var ts: TileSet = GrayboxTileSet.build()
	assert_eq(ts.get_physics_layers_count(), 1)
	assert_eq(ts.get_physics_layer_collision_layer(0), 1, "world layer")
	var atlas: TileSetAtlasSource = ts.get_source(0) as TileSetAtlasSource
	assert_eq(atlas.get_tile_data(Vector2i(GrayboxTileSet.SOLID, 0), 0).get_collision_polygons_count(0), 1)
	assert_true(atlas.get_tile_data(Vector2i(GrayboxTileSet.ONE_WAY, 0), 0).is_collision_polygon_one_way(0, 0))
	assert_false(atlas.get_tile_data(Vector2i(GrayboxTileSet.SOLID, 0), 0).is_collision_polygon_one_way(0, 0))
	assert_eq(atlas.get_tile_data(Vector2i(GrayboxTileSet.SPIKE, 0), 0).get_collision_polygons_count(0), 0, "hazards use Hazard areas")


func test_generated_tiles_really_block_the_player() -> void:
	var room: Room = _build(PHYSICS_ROOM)
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.position = room.get_player_spawn() - Vector2(0, 8)
	add_child_autofree(player)
	for _i: int in 60:
		await get_tree().physics_frame
	assert_eq(player.state_name, &"idle", "landed on the generated floor")
	assert_almost_eq(player.position.y, 3 * 16 - 13.0, 0.6, "standing on the floor row")
	var s: InputScript = InputScript.new()
	assert_eq(s.load_from_text('[{"frames": 120, "input": {"move_x": 1}}]'), OK)
	InputManager.start_script(s)
	for _i: int in 120:
		await get_tree().physics_frame
	assert_almost_eq(player.position.x, 11 * 16 - 6.0, 1.0, "stopped by the wall column (player half width 6)")


# ---------------------------------------------------------------- importer

func test_import_file_writes_a_loadable_scene() -> void:
	var tmp: String = _new_tmp_dir()
	_write_text(tmp + "/src/t_sample.txt", SAMPLE)
	var result: Dictionary = AsciiRoomImporter.import_file(tmp + "/src/t_sample.txt", tmp + "/out")
	assert_eq(result["errors"], PackedStringArray())
	assert_eq(result["path"], tmp + "/out/test/t_sample.tscn")
	var scene: PackedScene = ResourceLoader.load(result["path"], "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var room: Room = scene.instantiate() as Room
	add_child_autofree(room)
	assert_eq(room.room_id, "t_sample")
	assert_eq(room.bounds, Rect2(0, 0, 320, 128))
	assert_eq(_tiles(room).get_cell_atlas_coords(Vector2i(0, 7)), Vector2i(GrayboxTileSet.SOLID, 0))
	assert_eq(room.get_door("L").target_room_id, "t_other")
	assert_eq(room.get_player_spawn(), Vector2(56, 67))
	assert_not_null(room.get_node_or_null("Generated/Entities/safe_point_9_4"))


func test_reimport_is_idempotent() -> void:
	var tmp: String = _new_tmp_dir()
	_write_text(tmp + "/src/t_sample.txt", SAMPLE)
	AsciiRoomImporter.import_file(tmp + "/src/t_sample.txt", tmp + "/out")
	var first: String = _dump(tmp + "/out/test/t_sample.tscn")
	AsciiRoomImporter.import_file(tmp + "/src/t_sample.txt", tmp + "/out")
	assert_eq(_dump(tmp + "/out/test/t_sample.tscn"), first, "same source -> same node tree")
	assert_string_contains(first, "Generated/Doors/Door_L")


## Node paths + positions + tile cells of a saved scene (scene text itself has random ids, so it is not comparable).
func _dump(scene_path: String) -> String:
	var room: Room = (ResourceLoader.load(scene_path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate() as Room
	var lines: PackedStringArray = PackedStringArray()
	var stack: Array[Node] = [room]
	while not stack.is_empty():
		var n: Node = stack.pop_front()
		var line: String = str(room.get_path_to(n))
		if n is Node2D:
			line += " @" + str((n as Node2D).position)
		if n is TileMapLayer:
			var cells: Array[Vector2i] = (n as TileMapLayer).get_used_cells()
			cells.sort()
			line += " " + str(cells)
		lines.append(line)
		stack.append_array(n.get_children())
	room.free()
	return "\n".join(lines)


func test_reimport_keeps_hand_made_nodes_and_replaces_generated() -> void:
	var tmp: String = _new_tmp_dir()
	var src: String = tmp + "/src/t_sample.txt"
	var out: String = tmp + "/out/test/t_sample.tscn"
	_write_text(src, SAMPLE)
	AsciiRoomImporter.import_file(src, tmp + "/out")
	# A level designer adds a node beside Generated.
	var edited: Room = (ResourceLoader.load(out, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate() as Room
	var hand: Marker2D = Marker2D.new()
	hand.name = "HandMade"
	edited.add_child(hand)
	hand.owner = edited
	var packed: PackedScene = PackedScene.new()
	assert_eq(packed.pack(edited), OK)
	assert_eq(ResourceSaver.save(packed, out), OK)
	edited.free()
	# The ASCII changes: the player spawn cell becomes a wall and the room gets renamed.
	_write_text(src, SAMPLE.replace("...P.....S1", "...#.....S1").replace("Sample Room", "Renamed Room"))
	assert_eq(AsciiRoomImporter.import_file(src, tmp + "/out")["errors"], PackedStringArray())
	var room: Room = (ResourceLoader.load(out, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate() as Room
	add_child_autofree(room)
	assert_not_null(room.get_node_or_null("HandMade"), "hand-made node survives")
	assert_eq(room.get_children().filter(func(n: Node) -> bool: return n.name == &"Generated").size(), 1, "exactly one Generated")
	assert_eq(room.room_name, "Renamed Room", "header properties updated")
	assert_eq(_tiles(room).get_cell_atlas_coords(Vector2i(3, 4)), Vector2i(GrayboxTileSet.SOLID, 0), "generated content regenerated")
	assert_eq(room.get_player_spawn(), Vector2.INF, "old spawn marker gone")
	assert_eq(room.get_child(0).name, &"Generated", "Generated stays first (drawn below hand-made art)")


func test_invalid_source_writes_nothing_and_reports() -> void:
	var tmp: String = _new_tmp_dir()
	_write_text(tmp + "/src/bad.txt", "# room: bad\n# region: test\n..X..\n")
	var result: Dictionary = AsciiRoomImporter.import_file(tmp + "/src/bad.txt", tmp + "/out")
	assert_eq(result["path"], "")
	assert_string_contains("\n".join(result["errors"] as PackedStringArray), "unknown character 'X'")
	assert_false(FileAccess.file_exists(tmp + "/out/test/bad.tscn"))


func test_import_dir_recurses_and_collects_errors() -> void:
	var tmp: String = _new_tmp_dir()
	_write_text(tmp + "/src/a/t_sample.txt", SAMPLE)
	_write_text(tmp + "/src/b/deeper/t_phys.txt", PHYSICS_ROOM)
	_write_text(tmp + "/src/b/bad.txt", "# region: test\n....\n")
	var result: Dictionary = AsciiRoomImporter.import_dir(tmp + "/src", tmp + "/out")
	assert_eq((result["written"] as PackedStringArray).size(), 2)
	assert_true(FileAccess.file_exists(tmp + "/out/test/t_sample.tscn"))
	assert_true(FileAccess.file_exists(tmp + "/out/test/t_phys.tscn"))
	assert_eq((result["errors"] as PackedStringArray).size(), 1, "bad.txt: missing room")
	assert_string_contains(str(result["errors"]), "bad.txt")
