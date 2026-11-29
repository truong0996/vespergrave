extends GutTest
## Integration tests for M3 Soulslike loop:
## Votive Altar, BreakableWall, Lever/Gate, unique vs normal enemy persistence,
## Death -> Altar + Guttered Remnant (normal, hazard safe point, boss door),
## Flame cap 66 -> 99 on Remnant recovery, Obol magnet, and F7 flag reset.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
const TEST_SAVE_DIR: String = "user://test_saves_m3_loop/"

var _world: Node2D
var _player: Player
var _camera: CameraRig


func before_each() -> void:
	SaveSystem.save_dir = TEST_SAVE_DIR
	for s: int in range(1, SaveSystem.SLOT_COUNT + 1):
		SaveSystem.delete_slot(s)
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
	for s: int in range(1, SaveSystem.SLOT_COUNT + 1):
		SaveSystem.delete_slot(s)
	SaveSystem.save_dir = "user://"
	GameState.reset_new_game(1)


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().physics_frame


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


func _find_altar(room: Room) -> VotiveAltar:
	for c: Node in room.get_children():
		if c is VotiveAltar:
			return c as VotiveAltar
	return null


func test_votive_altar_lights_heals_wax_keeps_flame_saves_and_respawns_normal_only() -> void:
	assert_true(RoomManager.start("t_soulslike"))
	await _frames(3)
	var altar: VotiveAltar = _find_altar(RoomManager.current_room)
	assert_not_null(altar)
	assert_false(altar.is_lit)

	# Simulate damaged Taper with some Flame, killed 1 normal Gutterling and 1 unique Pilgrim
	GameState.set_wax(2)
	GameState.set_flame(44)
	var enemies: Array[Node] = get_tree().get_nodes_in_group(&"enemies")
	var normal_pid: String = ""
	var unique_pid: String = ""
	for n: Node in enemies:
		if n is EnemyBase:
			var e: EnemyBase = n as EnemyBase
			if e.is_unique:
				unique_pid = e.persist_id
				GameState.set_flag(unique_pid, true)
			else:
				normal_pid = e.persist_id
				GameState.session_kills[normal_pid] = true
			e.queue_free()
	assert_ne(normal_pid, "")
	assert_ne(unique_pid, "")

	# Light and rest at Altar
	_player.global_position = altar.get_respawn_position()
	await _frames(2)
	altar.interact(_player)
	assert_true(altar.is_lit)
	assert_eq(GameState.wax, GameState.wax_max, "Altar restores Wax")
	assert_eq(GameState.flame, 44, "Altar does NOT heal or clear Flame (03 §5)")
	assert_true(GameState.session_kills.is_empty(), "Altar clears normal enemy kills")
	assert_true(GameState.has_flag(unique_pid), "unique enemy flag stays set")
	assert_eq(GameState.respawn["room_id"], "t_soulslike")
	assert_true(SaveSystem.has_save(1), "resting at Altar saves to disk")

	# Reload room: normal Gutterling respawns, unique Pilgrim stays dead
	RoomManager.start("t_soulslike")
	await _frames(3)
	var respawned: Array[Node] = get_tree().get_nodes_in_group(&"enemies")
	var has_normal: bool = false
	var has_unique: bool = false
	for n: Node in respawned:
		if n is EnemyBase:
			if (n as EnemyBase).is_unique:
				has_unique = true
			else:
				has_normal = true
	assert_true(has_normal, "normal enemy respawns after Altar rest")
	assert_false(has_unique, "unique enemy stays permanently dead")


func test_breakable_wall_lever_and_gate_persist_across_reload_and_f7_resets() -> void:
	assert_true(RoomManager.start("t_soulslike"))
	await _frames(3)
	var wall: BreakableWall = null
	var lever: Lever = null
	var gate: Gate = null
	for c: Node in RoomManager.current_room.get_children():
		if c is BreakableWall and wall == null:
			wall = c as BreakableWall
		elif c is Lever:
			lever = c as Lever
		elif c is Gate:
			gate = c as Gate
	assert_not_null(wall)
	assert_not_null(lever)
	assert_not_null(gate)

	# Break wall with Pricket slash
	_player.global_position = wall.global_position - Vector2(20.0, 0.0)
	_player.facing = 1
	await _frames(2)
	_play('[{"frames": 1, "input": {"attack": true}}]')
	await _frames(6)
	assert_false(is_instance_valid(wall), "BreakableWall destroyed by slash")
	assert_eq(GameState.flame, 0, "breaking wall grants no Flame")

	# Pull lever -> Gate opens
	lever.activate()
	await _frames(2)
	assert_false(is_instance_valid(gate), "Gate opens when Lever activates")

	# Reload room -> wall & gate stay gone
	RoomManager.start("t_soulslike")
	await _frames(3)
	var gate_count: int = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is Gate).size()
	assert_eq(gate_count, 0, "Gate remains open on reload")

	# F7 resets flags for current room and reloads it -> Gate comes back
	DebugTools.reset_current_room_flags()
	await _frames(3)
	gate_count = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is Gate).size()
	assert_eq(gate_count, 1, "F7 resets room flags and restores Gate")


func test_death_spawns_remnant_caps_flame_at_66_and_touching_recovers_obols() -> void:
	assert_true(RoomManager.start("t_soulslike"))
	await _frames(3)
	var altar: VotiveAltar = _find_altar(RoomManager.current_room)
	altar.interact(_player)

	GameState.set_obol(120)
	GameState.set_flame(90)
	GameState.set_wax(1)
	var altar_pos: Vector2 = altar.get_respawn_position()
	var death_pos: Vector2 = Vector2(360.0, altar_pos.y)
	_player.global_position = death_pos
	await _frames(2)

	# Fatal hit -> Dead state -> respawn at Altar with Remnant at death_pos
	_player.take_damage(DamageInfo.create(1, null, Vector2.LEFT))
	assert_eq(_player.state_name, &"dead")
	assert_true(await _until(func() -> bool: return _player.state_name != &"dead" and not RoomManager.transitioning, 180))

	assert_eq(GameState.deaths, 1)
	assert_eq(GameState.obol, 0, "all Obols lost on death")
	assert_eq(GameState.wax, GameState.wax_max, "respawns with full Wax")
	assert_eq(GameState.flame, 0, "respawns with 0 Flame")
	assert_eq(GameState.flame_cap, 66, "Flame cap is 66 while Remnant exists")
	GameState.set_flame(99)
	assert_eq(GameState.flame, 66, "cannot gain Flame above 66 while Remnant exists")
	assert_almost_eq(_player.global_position, altar_pos, Vector2(4.0, 4.0))

	var remnant: GutteredRemnant = get_tree().get_first_node_in_group(&"guttered_remnant") as GutteredRemnant
	assert_not_null(remnant, "GutteredRemnant spawned in room")
	if remnant == null:
		return
	assert_almost_eq(remnant.global_position, death_pos, Vector2(2.0, 2.0))

	# Second death before recovering overwrites old Remnant (old 120 Obols lost forever)
	GameState.set_obol(15)
	GameState.set_wax(1)
	var death_pos_2: Vector2 = Vector2(420.0, altar_pos.y)
	_player.global_position = death_pos_2
	_player.take_damage(DamageInfo.create(1, null, Vector2.LEFT))
	assert_eq(_player.state_name, &"dead")
	assert_true(await _until(func() -> bool: return _player.state_name != &"dead" and not RoomManager.transitioning, 180))
	var remnants: Array[Node] = get_tree().get_nodes_in_group(&"guttered_remnant")
	assert_eq(remnants.size(), 1, "at most 1 Remnant exists")
	assert_eq((remnants[0] as GutteredRemnant).obol_amount, 15, "old 120 Obol Remnant overwritten")

	# Touch Remnant -> recovers 15 Obols and lifts Flame cap back to 99
	_player.global_position = (remnants[0] as GutteredRemnant).global_position
	await _frames(6)
	assert_eq(GameState.obol, 15, "touching Remnant recovers Obols")
	assert_eq(GameState.flame_cap, 99, "Flame cap restored to 99")
	assert_true(GameState.remnant.is_empty())


func test_hazard_death_places_remnant_at_nearest_safe_point() -> void:
	assert_true(RoomManager.start("t_soulslike"))
	await _frames(3)
	var altar: VotiveAltar = _find_altar(RoomManager.current_room)
	altar.interact(_player)

	# Touch S1 safe point in t_soulslike
	var safe_node: SafePoint = get_tree().get_first_node_in_group(&"safe_point") as SafePoint
	assert_not_null(safe_node)
	var s1_pos: Vector2 = safe_node.global_position
	_player.global_position = s1_pos
	await _frames(3)
	assert_eq(RoomManager.touched_safe_points.size(), 1)

	# Die on spikes (col 46, row 21)
	GameState.set_obol(50)
	GameState.set_wax(1)
	_player.global_position = Vector2(46 * 16.0 + 8.0, 21 * 16.0)
	assert_true(await _until(func() -> bool: return _player.state_name == &"dead", 30))
	assert_true(await _until(func() -> bool: return _player.state_name != &"dead" and not RoomManager.transitioning, 180))
	assert_false(GameState.remnant.is_empty(), "Remnant created on hazard death")
	if GameState.remnant.is_empty():
		return
	assert_almost_eq(Vector2(GameState.remnant["x"], GameState.remnant["y"]), s1_pos, Vector2(2.0, 2.0), "hazard death places Remnant at nearest safe point")


func test_boss_room_death_places_remnant_outside_boss_door() -> void:
	assert_true(RoomManager.start("t_soulslike"))
	await _frames(3)
	var altar: VotiveAltar = _find_altar(RoomManager.current_room)
	altar.interact(_player)
	var expected_outside: Vector2 = RoomManager.current_room.to_global(RoomManager.current_room.get_door("R").spawn_position)

	RoomManager.enter("t_soulslike_boss", "L")
	assert_true(await _until(func() -> bool: return not RoomManager.transitioning and RoomManager.current_room.room_id == "t_soulslike_boss"))
	GameState.set_obol(80)
	GameState.set_wax(1)
	_player.take_damage(DamageInfo.create(1, null, Vector2.LEFT))
	assert_eq(_player.state_name, &"dead")
	assert_true(await _until(func() -> bool: return _player.state_name != &"dead" and not RoomManager.transitioning, 180))

	assert_eq(RoomManager.current_room.room_id, "t_soulslike", "respawned at Altar room")
	assert_eq(GameState.remnant["room_id"], "t_soulslike", "boss death places Remnant outside boss room")
	assert_almost_eq(Vector2(GameState.remnant["x"], GameState.remnant["y"]), expected_outside, Vector2(2.0, 2.0))


func test_obol_drop_magnet_pulls_toward_player() -> void:
	assert_true(RoomManager.start("t_soulslike"))
	await _frames(3)
	var coin: ObolDrop = ObolDrop.new()
	coin.value = 3
	coin.global_position = _player.global_position + Vector2(48.0, 0.0)
	RoomManager.current_room.add_child(coin)
	await _frames(35)
	assert_eq(GameState.obol, 3, "ObolDrop magnetizes to player within 72 px and gets collected")
