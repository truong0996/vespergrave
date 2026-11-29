extends GutTest
## Tests for M4-11 Map (sketch vs owned region maps, visited rooms, player tracking, pins).

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

var _world: Node2D
var _player: Player
var _camera: CameraRig


func before_each() -> void:
	TranslationServer.set_locale("en")
	Hitstop.clear()
	GameState.reset_new_game(1)
	_world = Node2D.new()
	add_child_autofree(_world)
	_player = PLAYER_SCENE.instantiate() as Player
	_camera = CameraRig.new()
	_world.add_child(_player)
	_world.add_child(_camera)
	RoomManager.setup(_world, _player, _camera)


func after_each() -> void:
	get_tree().paused = false
	RoomManager.teardown()
	Hitstop.clear()
	GameState.reset_new_game(1)


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().physics_frame


func test_map_layout_covers_all_28_rooms_uniquely() -> void:
	assert_eq(MapLayout.CELLS.size(), 28, "MapLayout covers all 28 R0+R1 rooms")
	var seen_pos: Dictionary = {}
	var rects: Array[Rect2] = []
	for room_id: String in MapLayout.CELLS.keys():
		var pos: Vector2i = MapLayout.CELLS[room_id]["pos"] as Vector2i
		assert_false(seen_pos.has(pos), "duplicate map grid pos for %s" % room_id)
		seen_pos[pos] = room_id
		var rect: Rect2 = MapLayout.CELLS[room_id]["rect"] as Rect2
		for other: Rect2 in rects:
			assert_false(rect.intersects(other), "proportional map rect overlaps for %s" % room_id)
		rects.append(rect)


func test_map_visited_auto_reveals_bought_regions_and_pins() -> void:
	assert_true(RoomManager.start("r0_01", ""))
	await _frames(3)
	assert_true(GameState.has_room_visited("r0_01"), "entering room marks it visited automatically")
	assert_true(MapLayout.is_room_visible("r0_01"))
	assert_true(MapLayout.is_room_sketch_only("r0_01"), "unowned region shows rough sketch only")
	assert_false(MapLayout.is_room_visible("r0_05"), "unvisited hub hidden before buying R0 map")

	GameState.grant_region_map("r0")
	assert_false(MapLayout.is_room_sketch_only("r0_01"), "buying R0 map upgrades to full chart")
	assert_true(MapLayout.is_room_visible("r0_05"), "buying R0 map reveals R0 room network")
	assert_false(MapLayout.is_room_visible("r1_01"), "buying R0 map does not reveal R1")

	assert_false(GameState.toggle_pin("r0_01"), "cannot place pin before buying Graphite Pins")
	GameState.set_flag("pins_owned", true)
	assert_true(GameState.toggle_pin("r0_01"), "places custom pin after unlocking Graphite Pins")
	assert_true(GameState.has_pin("r0_01"))
	assert_false(GameState.toggle_pin("r0_01"), "toggles pin back off")
	assert_false(GameState.has_pin("r0_01"))

	var overlay: MapOverlay = MapOverlay.new()
	_world.add_child(overlay)
	overlay.open_map()
	assert_true(overlay.visible)
	assert_true(get_tree().paused)
	overlay.close()
	assert_false(get_tree().paused)


func test_map_geometry_matches_real_doors() -> void:
	# D-067: L/R neighbours are drawn west->east, U/D neighbours share the door column (or a tunnel).
	var asciis: Dictionary = {}
	for region: String in ["r0", "r1"]:
		for f: String in AsciiRoomImporter.list_ascii_files("res://rooms/ascii/%s" % region):
			var a: AsciiRoom = AsciiRoom.parse(FileAccess.get_file_as_string(f))
			asciis[a.room_id] = a
	var tunnel_ends: Dictionary = {}
	for tunnel: Dictionary in MapLayout.TUNNELS:
		var pts: Array = tunnel["points"]
		var ends: Array = tunnel["rooms"]
		tunnel_ends["%s>%s" % [ends[0], ends[1]]] = [pts[0], pts[pts.size() - 1]]
	for room_id: String in asciis.keys():
		var ascii: AsciiRoom = asciis[room_id]
		var rect: Rect2 = MapLayout.CELLS[room_id]["rect"] as Rect2
		for letter: String in ascii.doors.keys():
			var target: Dictionary = ascii.doors[letter] as Dictionary
			var other: Rect2 = MapLayout.CELLS[str(target["room"])]["rect"] as Rect2
			assert_true((MapLayout.CELLS[room_id]["links"] as Array).has(letter), "%s link %s" % [room_id, letter])
			match letter:
				"R":
					assert_lte(rect.end.x, other.position.x, "%s R -> %s is east" % [room_id, target["room"]])
				"L":
					assert_gte(rect.position.x, other.end.x, "%s L -> %s is west" % [room_id, target["room"]])
				"U", "D":
					var cells: Array[Vector2i] = ascii.door_cells(letter)
					var col: float = (cells[0].x + cells[cells.size() - 1].x + 1) * 0.5
					var door_x: float = rect.position.x + rect.size.x * col / float(ascii.width)
					var key: String = "%s>%s" % [room_id, target["room"]]
					var rkey: String = "%s>%s" % [target["room"], room_id]
					if tunnel_ends.has(key):
						assert_almost_eq((tunnel_ends[key][0] as Vector2).x, door_x, 0.3, "tunnel start at %s %s" % [room_id, letter])
					elif tunnel_ends.has(rkey):
						assert_almost_eq((tunnel_ends[rkey][1] as Vector2).x, door_x, 0.3, "tunnel end at %s %s" % [room_id, letter])
					else:
						var is_above: bool = letter == "U"
						assert_true(other.position.x <= door_x and door_x <= other.end.x, "%s %s door is over/under %s" % [room_id, letter, target["room"]])
						assert_true(other.end.y <= rect.position.y if is_above else other.position.y >= rect.end.y, "%s %s vertical order" % [room_id, letter])
