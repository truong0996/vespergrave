extends GutTest
## RoomManager: door transition (fade, kept velocity, arrival at the target door) and hazard respawn
## (safe point / room entry) with the real graybox test rooms and the real Player.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
const FLAT_FLOOR_STAND_Y: float = 20 * 16.0 - 13.0

var _world: Node2D
var _player: Player
var _camera: CameraRig
## [Signal, Callable] pairs connected by the test; RoomManager is an autoload so they must not outlive it.
var _connections: Array[Array] = []


func before_each() -> void:
	GameState.clear_abilities()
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
	for pair: Array in _connections:
		(pair[0] as Signal).disconnect(pair[1] as Callable)
	_connections.clear()
	RoomManager.teardown()


func _on(sig: Signal, handler: Callable) -> void:
	sig.connect(handler)
	_connections.append([sig, handler])


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().physics_frame


## Waits (physics frames) until `condition` is true; false on timeout.
func _until(condition: Callable, max_frames: int = 240) -> bool:
	for _i: int in max_frames:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()


func _play(json: String) -> void:
	var s: InputScript = InputScript.new()
	assert_eq(s.load_from_text(json), OK, s.error_message)
	InputManager.start_script(s)


func test_find_room_path() -> void:
	assert_eq(RoomManager.find_room_path("t_gaps"), "res://rooms/test/t_gaps.tscn")
	assert_eq(RoomManager.find_room_path("nope"), "")
	assert_eq(RoomManager.find_room_path("ascii"), "", "source folder is not scanned")


func test_start_places_player_at_spawn_and_bounds_the_camera() -> void:
	assert_true(RoomManager.start("t_flat"))
	var room: Room = RoomManager.current_room
	assert_eq(room.room_id, "t_flat")
	assert_eq(_player.global_position, room.get_player_spawn())
	assert_eq(_camera.bounds, Rect2(0, 0, 640, 368))
	assert_eq(_camera.target, _player)
	assert_eq(room.get_index(), 0, "room is below the player")


func test_start_at_a_door_faces_into_the_room() -> void:
	assert_true(RoomManager.start("t_steps", "R"))
	var door: Door = RoomManager.current_room.get_door("R")
	assert_eq(_player.global_position, door.spawn_position)
	assert_eq(_player.facing, -1)


func test_enter_swaps_room_places_player_and_keeps_velocity() -> void:
	RoomManager.start("t_flat")
	var old_room: Room = RoomManager.current_room
	_player.velocity = Vector2(150.0, -40.0)
	var seen: Dictionary = {}
	_on(RoomManager.room_entered, func(room: Room, door_id: String) -> void:
		seen["room"] = room.room_id
		seen["door"] = door_id
		seen["position"] = _player.global_position
		seen["velocity"] = _player.velocity
		seen["alpha"] = RoomManager.fade_alpha
		seen["frozen"] = _player.process_mode == Node.PROCESS_MODE_DISABLED
		seen["old_in_tree"] = old_room.is_inside_tree())
	RoomManager.enter("t_steps", "L")
	assert_true(RoomManager.transitioning)
	assert_eq(_player.process_mode, Node.PROCESS_MODE_DISABLED, "player is frozen while fading out")
	assert_true(await _until(func() -> bool: return not seen.is_empty()), "room_entered fired")
	assert_eq(seen["room"], "t_steps")
	assert_eq(seen["door"], "L")
	assert_eq(seen["position"], RoomManager.current_room.get_door("L").spawn_position)
	assert_eq(seen["velocity"], Vector2(150.0, -40.0), "velocity kept (03 §9)")
	assert_eq(seen["alpha"], 1.0, "swap happens on a black screen")
	assert_false(seen["old_in_tree"], "old room left the tree before the new one entered")
	assert_eq(_player.facing, 1)
	assert_eq(_camera.bounds, Rect2(0, 0, 640, 368))
	assert_true(await _until(func() -> bool: return not RoomManager.transitioning), "transition ends")
	assert_eq(RoomManager.fade_alpha, 0.0)
	assert_eq(_player.process_mode, Node.PROCESS_MODE_INHERIT)
	assert_false(is_instance_valid(old_room), "old room freed")


func test_fade_takes_about_a_quarter_second() -> void:
	RoomManager.start("t_flat")
	RoomManager.enter("t_steps", "L")
	var frames: int = 0
	while RoomManager.transitioning and frames < 120:
		await get_tree().physics_frame
		frames += 1
	assert_between(frames, 14, 18, "0.25 s = 15 physics frames (03 §9)")


func test_walking_into_the_right_door_enters_the_next_room() -> void:
	RoomManager.start("t_flat")
	_player.global_position = Vector2(38 * 16.0 - 24.0, FLAT_FLOOR_STAND_Y)
	_play('[{"frames": 300, "input": {"move_x": 1}}]')
	assert_true(await _until(func() -> bool: return RoomManager.current_room.room_id == "t_steps"), "entered t_steps")
	# released at the start of the fade-in, so it has already run a few px
	assert_almost_eq(_player.global_position, RoomManager.current_room.get_door("L").spawn_position, Vector2(10.0, 1.0))
	assert_gt(_player.velocity.x, 100.0, "still running right")
	assert_eq(_player.facing, 1)
	assert_true(await _until(func() -> bool: return not RoomManager.transitioning))
	assert_eq(RoomManager.current_room.room_id, "t_steps", "did not bounce back through the door")


func test_walking_into_the_left_door_goes_back() -> void:
	RoomManager.start("t_steps", "L")
	_player.global_position = Vector2(40.0, FLAT_FLOOR_STAND_Y)
	_play('[{"frames": 300, "input": {"move_x": -1}}]')
	assert_true(await _until(func() -> bool: return RoomManager.current_room.room_id == "t_flat"), "entered t_flat")
	assert_almost_eq(_player.global_position, RoomManager.current_room.get_door("R").spawn_position, Vector2(10.0, 1.0))
	assert_eq(_player.facing, -1)


func test_door_graph_round_trip_visits_all_five_rooms() -> void:
	RoomManager.start("t_flat")
	var order: PackedStringArray = ["t_flat"]
	for _i: int in 5:
		var room: Room = RoomManager.current_room
		var door: Door = room.get_door("R")
		RoomManager.enter(door.target_room_id, door.target_door_id)
		assert_true(await _until(func() -> bool: return not RoomManager.transitioning))
		order.append(RoomManager.current_room.room_id)
	assert_eq(order, PackedStringArray(["t_flat", "t_steps", "t_gaps", "t_wall", "t_hazards", "t_flat"]))


func test_hazard_without_safe_point_returns_to_room_entry() -> void:
	RoomManager.start("t_hazards")
	var entry: Vector2 = RoomManager.entry_position
	var respawned: Array[Vector2] = []
	_on(RoomManager.player_respawned, func(p: Vector2) -> void: respawned.append(p))
	_player.global_position = Vector2(20 * 16.0 + 8.0, 21 * 16.0) # deep water
	_player.velocity = Vector2(120.0, 200.0)
	assert_true(await _until(func() -> bool: return not respawned.is_empty()), "respawned")
	assert_eq(respawned[0], entry)
	assert_eq(_player.global_position, entry)
	assert_eq(_player.velocity, Vector2.ZERO)
	assert_true(await _until(func() -> bool: return not RoomManager.transitioning))
	assert_eq(RoomManager.fade_alpha, 0.0)
	assert_eq(_player.process_mode, Node.PROCESS_MODE_INHERIT)
	await _frames(20)
	assert_eq(_player.state_name, &"idle", "standing again")
	assert_eq(RoomManager.current_room.room_id, "t_hazards", "respawn stays in the room")


func test_hazard_respawns_at_the_nearest_touched_safe_point() -> void:
	RoomManager.start("t_hazards")
	var safe_far: Vector2 = Vector2(34 * 16.0 + 8.0, 20 * 16.0 - 13.0) # S2
	_player.global_position = Vector2(5 * 16.0 + 8.0, 20 * 16.0 - 13.0) # S1
	await _frames(2)
	_player.global_position = safe_far
	await _frames(2)
	assert_eq(RoomManager.touched_safe_points.size(), 2, "both safe points touched")
	var respawned: Array[Vector2] = []
	_on(RoomManager.player_respawned, func(p: Vector2) -> void: respawned.append(p))
	_player.global_position = Vector2(30 * 16.0 + 8.0, 21 * 16.0 + 2.0) # spike pit, close to S2
	assert_true(await _until(func() -> bool: return not respawned.is_empty()), "respawned")
	assert_eq(respawned[0], safe_far, "nearest touched safe point")


func test_untouched_safe_points_are_not_used() -> void:
	RoomManager.start("t_hazards")
	assert_eq(RoomManager.touched_safe_points.size(), 0)
	_player.global_position = Vector2(8 * 16.0 + 8.0, 19 * 16.0) # on the first spike strip
	var respawned: Array[Vector2] = []
	_on(RoomManager.player_respawned, func(p: Vector2) -> void: respawned.append(p))
	assert_true(await _until(func() -> bool: return not respawned.is_empty()))
	assert_eq(respawned[0], RoomManager.entry_position)


func test_hazards_are_ignored_while_transitioning() -> void:
	RoomManager.start("t_hazards")
	var count: Array[int] = [0]
	_on(RoomManager.player_respawned, func(_p: Vector2) -> void: count[0] += 1)
	_player.global_position = Vector2(20 * 16.0 + 8.0, 21 * 16.0)
	await _frames(3)
	RoomManager.respawn_player() # second request while the first is running
	assert_true(await _until(func() -> bool: return not RoomManager.transitioning))
	assert_eq(count[0], 1)


func test_respawn_resets_air_charges() -> void:
	GameState.grant_all_abilities()
	RoomManager.start("t_hazards")
	_player.air_dash_used = true
	_player.air_jump_used = true
	_player.global_position = Vector2(20 * 16.0 + 8.0, 21 * 16.0)
	assert_true(await _until(func() -> bool: return RoomManager.transitioning))
	assert_true(await _until(func() -> bool: return not RoomManager.transitioning))
	assert_false(_player.air_dash_used)
	assert_false(_player.air_jump_used)


func _player_inside_room() -> bool:
	var room: Room = RoomManager.current_room
	var b: Rect2 = Rect2(room.to_global(room.bounds.position), room.bounds.size).grow(8.0)
	return b.has_point(_player.global_position)


## Bug (user report): pushing back into the door right after arriving (door ignored while fading in) used to
## leave the player standing in the wall gap and walking out of the room into the void.
func test_pushing_back_into_the_door_during_fade_in_does_not_leave_the_room() -> void:
	RoomManager.start("t_flat")
	_player.velocity = Vector2.ZERO
	RoomManager.enter("t_steps", "L")
	_play('[{"frames": 400, "input": {"move_x": -1}}]')
	var outside: int = 0
	for _i: int in 300:
		await get_tree().physics_frame
		if RoomManager.current_room != null and not _player_inside_room():
			outside += 1
	assert_eq(outside, 0, "player never left the room bounds")
	assert_ne(RoomManager.current_room.room_id, "t_steps", "walked back out through the door instead")


func test_spamming_left_right_next_to_a_door_never_loses_the_player() -> void:
	RoomManager.start("t_flat")
	_player.global_position = Vector2(38 * 16.0 - 24.0, FLAT_FLOOR_STAND_Y)
	var segs: Array[String] = []
	for i: int in 150:
		segs.append('{"frames": %d, "input": {"move_x": %d}}' % [3 + i % 4, 1 if i % 2 == 0 else -1])
	_play("[%s]" % ",".join(segs))
	var outside: int = 0
	var stuck_frames: int = 0
	for _i: int in 900:
		await get_tree().physics_frame
		if RoomManager.current_room == null:
			continue
		if not _player_inside_room():
			outside += 1
		stuck_frames = stuck_frames + 1 if _player.process_mode == Node.PROCESS_MODE_DISABLED else 0
		assert_lt(stuck_frames, 120, "player is not frozen forever")
	assert_eq(outside, 0, "player never left the room bounds")
