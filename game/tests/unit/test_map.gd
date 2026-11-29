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
