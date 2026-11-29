extends GutTest
## Tests for M4-12 Funeral Barge (`R1 <-> hub` fast travel, 04 §6, 05 §5).

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

var _world: Node2D
var _player: Player
var _camera: CameraRig


func before_each() -> void:
	Hitstop.clear()
	GameState.reset_new_game(96)
	_world = Node2D.new()
	add_child_autofree(_world)
	_player = PLAYER_SCENE.instantiate() as Player
	_camera = CameraRig.new()
	_world.add_child(_player)
	_world.add_child(_camera)
	RoomManager.setup(_world, _player, _camera)


func after_each() -> void:
	SaveSystem.delete_slot(96)
	RoomManager.teardown()
	Hitstop.clear()
	GameState.reset_new_game(1)


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().physics_frame


func test_barge_locked_in_hub_until_lit_in_r1_12_then_travels_both_ways() -> void:
	assert_true(RoomManager.start("r0_05", "L"))
	await _frames(3)
	var hub_barge: FuneralBarge = get_tree().get_first_node_in_group(&"funeral_barge") as FuneralBarge
	assert_not_null(hub_barge, "Lychgate hub has FuneralBarge dock")
	assert_false(hub_barge.is_lit())
	assert_false(hub_barge.interact(true), "hub dock cannot initiate travel before lighting R1 barge")
	assert_eq(RoomManager.current_room.room_id, "r0_05")

	# Light barge in Canal Steps (r1_12)
	assert_true(RoomManager.start("r1_12", "U"))
	await _frames(3)
	var r1_barge: FuneralBarge = get_tree().get_first_node_in_group(&"funeral_barge") as FuneralBarge
	assert_not_null(r1_barge, "Canal Steps (r1_12) has FuneralBarge dock")
	assert_true(r1_barge.interact(true), "lighting r1_12 barge activates route")
	assert_true(r1_barge.is_lit())
	assert_eq(RoomManager.current_room.room_id, "r1_12", "first interact lights lantern before sailing")

	# Sail from r1_12 -> r0_05
	assert_true(r1_barge.interact(true))
	await _frames(2)
	assert_eq(RoomManager.current_room.room_id, "r0_05", "barge travels from R1 to hub")
	var arrived_hub_barge: FuneralBarge = get_tree().get_first_node_in_group(&"funeral_barge") as FuneralBarge
	assert_almost_eq(_player.global_position.x, arrived_hub_barge.global_position.x, 4.0)

	# Sail back r0_05 -> r1_12
	assert_true(arrived_hub_barge.interact(true))
	await _frames(2)
	assert_eq(RoomManager.current_room.room_id, "r1_12", "barge returns from hub to R1")
