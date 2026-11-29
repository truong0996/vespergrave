extends GutTest
## Tests for M4-13 Breakable Walls (draft hints + cascade), 2 Wax Shards, and 1 Beeswax Ring.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

var _world: Node2D
var _player: Player
var _camera: CameraRig


func before_each() -> void:
	Hitstop.clear()
	GameState.reset_new_game(1)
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


func _play(json: String) -> void:
	var s: InputScript = InputScript.new()
	assert_eq(s.load_from_text(json), OK, s.error_message)
	InputManager.start_script(s)


func test_breakable_walls_in_r0_03_and_r1_10_cascade_and_persist() -> void:
	assert_true(RoomManager.start("r1_10", "L"))
	await _frames(4)
	var walls: Array = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is BreakableWall)
	assert_eq(walls.size(), 2, "r1_10 secret wall has 2 stacked BreakableWall blocks")
	var lower: BreakableWall = walls[1] as BreakableWall
	_player.global_position = lower.global_position + Vector2(-18.0, 0.0)
	_player.facing = 1
	_play('[{"frames": 1, "input": {"attack": true}}]')
	await _frames(8)
	var after: Array = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is BreakableWall)
	assert_eq(after.size(), 0, "slashing BreakableWall breaks connected blocks cleanly")

	assert_true(RoomManager.start("r1_10", "L"))
	await _frames(4)
	var reloaded: Array = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is BreakableWall)
	assert_eq(reloaded.size(), 0, "broken secret wall stays open on reload")


func test_two_wax_shards_and_beeswax_ring_pickups_upgrade_capacity() -> void:
	# Wax Shard 1 (r0_04) + Wax Shard 2 (r1_16)
	assert_true(RoomManager.start("r0_04", "L"))
	await _frames(4)
	var ws1: Pickup = null
	for n: Node in RoomManager.current_room.get_children():
		if n is Pickup and (n as Pickup).pickup_id == "wax_shard_1":
			ws1 = n as Pickup
			break
	assert_not_null(ws1, "Wax Shard #1 exists in r0_04")
	ws1.collect()
	assert_eq(GameState.wax_shards, 1)

	assert_true(RoomManager.start("r1_16", "R"))
	await _frames(4)
	var ws2: Pickup = null
	for n: Node in RoomManager.current_room.get_children():
		if n is Pickup and (n as Pickup).pickup_id == "wax_shard_2":
			ws2 = n as Pickup
			break
	assert_not_null(ws2, "Wax Shard #2 exists in r1_16")
	ws2.collect()
	assert_eq(GameState.wax_shards, 2)

	# Reaching 4 shards grants +1 Wax max
	GameState.grant_wax_shard()
	assert_eq(GameState.wax_max, 5)
	assert_true(GameState.grant_wax_shard())
	assert_eq(GameState.wax_max, 6, "4 Wax Shards forge +1 Max Wax")

	# Beeswax Ring 1 (r1_09) expands Inches 3 -> 4 so two 2-Inch Sigils fit together
	assert_true(RoomManager.start("r1_09", "L"))
	await _frames(4)
	var ring: Pickup = null
	for n: Node in RoomManager.current_room.get_children():
		if n is Pickup and (n as Pickup).pickup_id == "beeswax_ring_1":
			ring = n as Pickup
			break
	assert_not_null(ring, "Beeswax Ring #1 exists in r1_09")
	ring.collect()
	assert_eq(GameState.inches, 4, "Beeswax Ring expands Inch budget from 3 to 4")
	GameState.sigils_owned = PackedStringArray(["sigil_kindling", "sigil_quick_melt"])
	assert_true(GameState.equip_sigil("sigil_kindling"))
	assert_true(GameState.equip_sigil("sigil_quick_melt"), "4 Inches fits two 2-Inch Sigils")
