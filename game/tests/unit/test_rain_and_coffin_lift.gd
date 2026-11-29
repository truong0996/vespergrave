extends GutTest
## Tests for RainZone (+ roof shelters, 03 §5) and CoffinLift (05 §1).

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

var _world: Node2D
var _player: Player
var _camera: CameraRig


func before_each() -> void:
	Hitstop.clear()
	GameState.reset_new_game(1)
	DebugTools.god_mode = false
	InputManager.stop_script()
	_world = Node2D.new()
	add_child_autofree(_world)
	_player = PLAYER_SCENE.instantiate() as Player
	_camera = CameraRig.new()
	_world.add_child(_player)
	_world.add_child(_camera)
	RoomManager.setup(_world, _player, _camera)


func after_each() -> void:
	InputManager.stop_script()
	RoomManager.teardown()
	Hitstop.clear()
	GameState.reset_new_game(1)


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().physics_frame


func test_rain_drains_flame_outdoors_and_stops_under_shelter() -> void:
	assert_true(RoomManager.start("r1_01", "L"))
	await _frames(4)
	var rain: RainZone = RoomManager.current_room.get_node_or_null("RainZone") as RainZone
	assert_not_null(rain, "RainZone spawns automatically in rooms tagged 'rain'")
	assert_eq(rain.drain_rate, 2.0)

	# Standing outdoors at left entrance -> drains ~2 Flame/s
	GameState.set_flame(40)
	_player.global_position = RoomManager.current_room.to_global(RoomManager.current_room.get_door("L").spawn_position)
	await _frames(68)
	assert_false(rain.player_sheltered, "open sky area is not sheltered")
	assert_lt(GameState.flame, 40, "rain drains Flame outdoors")
	assert_gt(GameState.flame, 35, "normal rain rate is ~2 Flame/s")

	# Moving under a ground-level `m` roof shelter tile -> sheltered, stops drain
	var tiles: TileMapLayer = RoomManager.current_room.get_node("Generated/Tiles") as TileMapLayer
	var best_cell: Vector2i = Vector2i(-1, -1)
	for cell: Vector2i in tiles.get_used_cells():
		if tiles.get_cell_atlas_coords(cell).x == GrayboxTileSet.COVER:
			var left_c: bool = tiles.get_cell_atlas_coords(cell + Vector2i(-1, 0)).x == GrayboxTileSet.COVER
			var right_c: bool = tiles.get_cell_atlas_coords(cell + Vector2i(1, 0)).x == GrayboxTileSet.COVER
			if left_c and right_c and cell.y > best_cell.y:
				best_cell = cell
	assert_ne(best_cell.x, -1, "r1_01 has ground-level shelter roof tiles")
	var roof_world: Vector2 = RoomManager.current_room.to_global(Vector2((float(best_cell.x) + 0.5) * 16.0, float(best_cell.y + 3) * 16.0))
	var sheltered_flame: int = GameState.flame
	_player.global_position = roof_world
	await _frames(65)
	assert_true(rain.player_sheltered, "roof tile above Taper grants rain shelter")
	assert_eq(GameState.flame, sheltered_flame, "Flame stops draining under shelter")


func test_coffin_lift_oscillates_and_carries_player() -> void:
	assert_true(RoomManager.start("r1_04", "L"))
	await _frames(4)
	var lift: CoffinLift = null
	for child: Node in RoomManager.current_room.get_children():
		if child is CoffinLift:
			lift = child as CoffinLift
			break
	assert_not_null(lift, "CoffinLift spawns in r1_04")

	# Place Taper right on top of the lift platform and let it rise
	_player.global_position = lift.global_position + Vector2(0.0, -24.0)
	_player.velocity = Vector2.ZERO
	await _frames(10)
	var start_y: float = _player.global_position.y
	var start_lift_y: float = lift.global_position.y
	await _frames(60)
	assert_lt(lift.global_position.y, start_lift_y - 20.0, "CoffinLift rises smoothly")
	assert_lt(_player.global_position.y, start_y - 20.0, "CoffinLift carries Taper upward")
