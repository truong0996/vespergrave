extends GutTest
## Integration tests for all 28 Vertical Slice rooms (R0: r0_01..07 + R1: r1_01..21, 05 §5):
## valid ASCII, scene match, reciprocal door graph, free arrival points, full connectivity, clean load.

const R0_COUNT: int = 7
const R1_COUNT: int = 21

var _ids: PackedStringArray = PackedStringArray()
var _asciis: Dictionary = {}


func before_all() -> void:
	for i: int in range(1, R0_COUNT + 1):
		var id: String = "r0_%02d" % i
		_ids.append(id)
		_asciis[id] = AsciiRoom.parse(FileAccess.get_file_as_string("res://rooms/ascii/r0/%s.txt" % id))
	for i: int in range(1, R1_COUNT + 1):
		var id: String = "r1_%02d" % i
		_ids.append(id)
		_asciis[id] = AsciiRoom.parse(FileAccess.get_file_as_string("res://rooms/ascii/r1/%s.txt" % id))


func test_all_28_rooms_parse_and_have_valid_headers() -> void:
	assert_eq(_ids.size(), 28)
	var total_w: int = 0
	var mega_rooms: int = 0
	for id: String in _ids:
		var ascii: AsciiRoom = _asciis[id]
		assert_eq(ascii.errors, PackedStringArray(), id)
		assert_eq(ascii.room_id, id)
		total_w += ascii.width
		if ascii.width >= 120:
			mega_rooms += 1
	assert_gte(float(total_w) / 28.0, 90.0, "slice rooms average >= 90 tiles wide (multi-screen)")
	assert_gte(mega_rooms, 12, "at least 12 exploration rooms are >= 120 tiles wide (3+ screens)")


func test_door_graph_is_reciprocal_and_reaches_all_28_rooms() -> void:
	for id: String in _ids:
		var ascii: AsciiRoom = _asciis[id]
		for letter: String in ascii.doors:
			var target_room: String = ascii.doors[letter]["room"]
			var target_door: String = ascii.doors[letter]["door"]
			assert_true(_asciis.has(target_room), "%s:%s -> unknown room %s" % [id, letter, target_room])
			var other: AsciiRoom = _asciis[target_room]
			assert_true(other.doors.has(target_door), "%s:%s -> %s missing %s" % [id, letter, target_room, target_door])
			var back: Dictionary = other.doors.get(target_door, {})
			assert_eq(back.get("room", ""), id, "%s:%s reciprocal room" % [id, letter])
			assert_eq(back.get("door", ""), letter, "%s:%s reciprocal door" % [id, letter])

	var visited: Dictionary = {"r0_01": true}
	var queue: Array[String] = ["r0_01"]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		var ascii: AsciiRoom = _asciis[cur]
		for letter: String in ascii.doors:
			var nxt: String = ascii.doors[letter]["room"]
			if not visited.has(nxt):
				visited[nxt] = true
				queue.append(nxt)
	assert_eq(visited.size(), 28, "BFS from r0_01 reaches all 28 slice rooms")


func test_all_28_scenes_load_match_sources_and_have_clear_arrivals() -> void:
	for id: String in _ids:
		var ascii: AsciiRoom = _asciis[id]
		var path: String = "res://rooms/%s/%s.tscn" % [ascii.region_id, id]
		var scene: PackedScene = ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		assert_not_null(scene, path)
		var room: Room = scene.instantiate() as Room
		add_child_autofree(room)
		assert_eq(room.room_id, id)
		assert_eq(room.get_doors().size(), ascii.doors.size(), "%s door count" % id)
		var tiles: TileMapLayer = room.get_node("Generated/Tiles") as TileMapLayer
		for door: Door in room.get_doors():
			var cell: Vector2i = tiles.local_to_map(door.spawn_position)
			var td: TileData = tiles.get_cell_tile_data(cell)
			if td != null:
				assert_true(td.get_collision_polygons_count(0) == 0 or td.is_collision_polygon_one_way(0, 0),
					"%s door %s arrival is not inside solid tile" % [id, door.door_id])
			# Arrival must not overlap the door's own Area2D rect (13 px half-height, 6 px half-width)
			var shape: RectangleShape2D = (door.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
			var door_rect: Rect2 = Rect2(door.position - shape.size * 0.5, shape.size)
			var player_rect: Rect2 = Rect2(door.spawn_position - Vector2(6.0, 13.0), Vector2(12.0, 26.0))
			assert_false(door_rect.intersects(player_rect), "%s door %s arrival does not overlap own trigger" % [id, door.door_id])
