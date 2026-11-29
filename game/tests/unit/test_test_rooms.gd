extends GutTest
## The five graybox test rooms (rooms/ascii/test/*.txt -> rooms/test/*.tscn, M1):
## data integrity (valid source, door graph, free spawn cells, scene up to date) and the level rules
## from 03 §2 played by the real Player (gap 5 passable without abilities, 7 and 9 are not).

const SRC_DIR: String = "res://rooms/ascii/test"
const OUT_ROOT: String = "res://rooms"
const ROOM_IDS: Array[String] = ["t_flat", "t_steps", "t_gaps", "t_wall", "t_hazards"]
const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
## t_gaps: pits start at these columns and are 5 / 7 / 9 tiles wide; ledge top is row 18.
const PIT_START: Array[int] = [7, 17, 29]
const PIT_WIDTH: Array[int] = [5, 7, 9]
const LEDGE_TOP_ROW: int = 18
## First ledge column before each pit (the run-up starts here).
const LEDGE_START: Array[int] = [1, 12, 24]

var _asciis: Dictionary = {} ## room_id -> AsciiRoom


func before_all() -> void:
	for id: String in ROOM_IDS:
		_asciis[id] = AsciiRoom.parse(FileAccess.get_file_as_string("%s/%s.txt" % [SRC_DIR, id]))


func before_each() -> void:
	GameState.clear_abilities()
	InputManager.stop_script()


func after_each() -> void:
	GameState.clear_abilities()
	InputManager.stop_script()


func _load_room(id: String) -> Room:
	var scene: PackedScene = ResourceLoader.load("%s/test/%s.tscn" % [OUT_ROOT, id], "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var room: Room = scene.instantiate() as Room
	add_child_autofree(room)
	return room


# ---------------------------------------------------------------- data integrity

func test_sources_are_valid_and_have_a_spawn() -> void:
	for id: String in ROOM_IDS:
		var ascii: AsciiRoom = _asciis[id]
		assert_eq(ascii.errors, PackedStringArray(), id)
		assert_eq(ascii.room_id, id, "file name matches room id")
		assert_eq(ascii.region_id, "test")
		var spawns: int = 0
		for y: int in ascii.height:
			for x: int in ascii.width:
				if ascii.cell(x, y) == "P":
					spawns += 1
		assert_eq(spawns, 1, "%s has one P" % id)


func test_door_graph_is_closed() -> void:
	for id: String in ROOM_IDS:
		var ascii: AsciiRoom = _asciis[id]
		for letter: String in ascii.doors:
			var target_room: String = ascii.doors[letter]["room"]
			var target_door: String = ascii.doors[letter]["door"]
			assert_true(_asciis.has(target_room), "%s:%s -> unknown room %s" % [id, letter, target_room])
			if _asciis.has(target_room):
				var other: AsciiRoom = _asciis[target_room]
				assert_true(other.doors.has(target_door), "%s:%s -> %s has no door %s" % [id, letter, target_room, target_door])
				var back: Dictionary = other.doors.get(target_door, {})
				assert_eq(back.get("room", ""), id, "%s:%s is reciprocal" % [id, letter])
				assert_eq(back.get("door", ""), letter, "%s:%s is reciprocal" % [id, letter])


func test_imported_scenes_match_the_sources() -> void:
	for id: String in ROOM_IDS:
		var room: Room = _load_room(id)
		var ascii: AsciiRoom = _asciis[id]
		var fresh: Room = RoomBuilder.build(ascii)
		assert_eq(room.bounds, fresh.bounds, "%s bounds (re-run the importer after editing the .txt)" % id)
		var used: Array[Vector2i] = (room.get_node("Generated/Tiles") as TileMapLayer).get_used_cells()
		var expected: Array[Vector2i] = (fresh.get_node("Generated/Tiles") as TileMapLayer).get_used_cells()
		used.sort()
		expected.sort()
		assert_eq(used, expected, "%s tiles (re-run the importer after editing the .txt)" % id)
		assert_eq(room.get_doors().size(), ascii.doors.size(), "%s doors" % id)
		fresh.free()


func test_spawn_and_arrival_points_are_in_free_space() -> void:
	for id: String in ROOM_IDS:
		var room: Room = _load_room(id)
		var tiles: TileMapLayer = room.get_node("Generated/Tiles") as TileMapLayer
		var points: Array[Vector2] = [room.get_player_spawn()]
		for door: Door in room.get_doors():
			points.append(door.spawn_position)
		for p: Vector2 in points:
			assert_ne(p, Vector2.INF, "%s has a spawn" % id)
			# the 12x26 body spans p +/- (6, 13): all four corners must be in empty cells
			for corner: Vector2 in [Vector2(-6, -13), Vector2(5.9, -13), Vector2(-6, 12.9), Vector2(5.9, 12.9)]:
				var cell: Vector2i = Vector2i(((p + corner) / 16.0).floor())
				assert_eq(tiles.get_cell_source_id(cell), -1, "%s: body overlaps a tile at %s (spawn %s)" % [id, cell, p])


func test_every_room_has_a_safe_point() -> void:
	for id: String in ROOM_IDS:
		var room: Room = _load_room(id)
		var found: int = 0
		for entity: Node in room.get_node("Generated/Entities").get_children():
			if entity is SafePoint:
				found += 1
		assert_gt(found, 0, id)


func test_gaps_room_pits_are_5_7_9_wide() -> void:
	var ascii: AsciiRoom = _asciis["t_gaps"]
	for i: int in PIT_START.size():
		assert_eq(ascii.cell(PIT_START[i] - 1, LEDGE_TOP_ROW), "#", "ledge before pit %d" % i)
		assert_eq(ascii.cell(PIT_START[i], LEDGE_TOP_ROW), ".", "pit %d starts" % i)
		assert_eq(ascii.cell(PIT_START[i] + PIT_WIDTH[i] - 1, LEDGE_TOP_ROW), ".", "pit %d ends" % i)
		assert_eq(ascii.cell(PIT_START[i] + PIT_WIDTH[i], LEDGE_TOP_ROW), "#", "ledge after pit %d" % i)
		assert_eq(ascii.cell(PIT_START[i], 20), "w", "deep water below pit %d" % i)


# ---------------------------------------------------------------- level rules played by the Player

## Starts at the left end of the ledge before the pit, runs at it and jumps at its edge; `air_script`
## (JSON segments) is played from the jump frame on. Result = the FIRST touchdown after leaving the ground:
## {"landed": bool (on the far ledge), "x": float, "y": float}.
func _cross_pit(pit: int, air_script: String) -> Dictionary:
	_load_room("t_gaps")
	var edge_x: float = PIT_START[pit] * 16.0
	var far_x: float = (PIT_START[pit] + PIT_WIDTH[pit]) * 16.0
	var stand_y: float = LEDGE_TOP_ROW * 16.0 - 13.0
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.position = Vector2(LEDGE_START[pit] * 16.0 + 8.0, stand_y)
	add_child_autofree(player)
	_play('[{"frames": 600, "input": {"move_x": 1}}]')
	var guard: int = 0
	while player.position.x < edge_x - 2.0 and guard < 400:
		await get_tree().physics_frame
		guard += 1
	_play(air_script)
	var left_ground: bool = false
	for _i: int in 200:
		await get_tree().physics_frame
		if not player.is_on_floor():
			left_ground = true
		elif left_ground:
			break
		if player.position.y > stand_y + 20.0:
			break # fell into the pit
	var landed: bool = player.is_on_floor() and player.position.x > far_x
	gut.p("pit %d tiles: touchdown x=%.1f (far edge %.0f) y=%.1f landed=%s" % [PIT_WIDTH[pit], player.position.x, far_x, player.position.y, landed])
	return {"landed": landed, "x": player.position.x, "y": player.position.y}


func _play(json: String) -> void:
	var s: InputScript = InputScript.new()
	assert_eq(s.load_from_text(json), OK, s.error_message)
	InputManager.start_script(s)


const JUMP_HELD: String = '[{"frames": 150, "input": {"move_x": 1, "jump": true}}]'
const JUMP_THEN_DASH: String = '[{"frames": 9, "input": {"move_x": 1, "jump": true}}, {"frames": 1, "input": {"move_x": 1, "jump": true, "dash": true}}, {"frames": 140, "input": {"move_x": 1, "jump": true}}]'


func test_five_tile_gap_is_crossable_without_abilities() -> void:
	var r: Dictionary = await _cross_pit(0, JUMP_HELD)
	assert_true(r["landed"], "5-tile gap: max-rule for 'no ability' levels (03 §2)")


func test_seven_tile_gap_needs_an_ability() -> void:
	var r: Dictionary = await _cross_pit(1, JUMP_HELD)
	assert_false(r["landed"], "7-tile gap must not be crossable by running jump alone")
	assert_gt(r["y"], LEDGE_TOP_ROW * 16.0, "fell into the pit")


func test_seven_tile_gap_is_crossable_with_dash() -> void:
	GameState.grant_ability(Ability.DASH)
	var r: Dictionary = await _cross_pit(1, JUMP_THEN_DASH)
	assert_true(r["landed"], "7-tile gap with Flicker")


func test_nine_tile_gap_is_not_crossable_without_abilities() -> void:
	var r: Dictionary = await _cross_pit(2, JUMP_HELD)
	assert_false(r["landed"])
