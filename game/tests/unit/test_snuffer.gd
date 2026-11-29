extends GutTest
## Tests for The Snuffer #1 mini-boss (06 §6, 05 §5, 03 §3.2).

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


func _play(json: String) -> void:
	var s: InputScript = InputScript.new()
	assert_eq(s.load_from_text(json), OK, s.error_message)
	InputManager.start_script(s)


func test_snuffer_parry_stance_parries_player_slash_and_counters() -> void:
	assert_true(RoomManager.start("r1_07", "L"))
	await _frames(4)
	var snuffer: Snuffer = get_tree().get_first_node_in_group(&"bosses") as Snuffer
	assert_not_null(snuffer)
	snuffer.intro_frames = 0
	snuffer.ai_state = Snuffer.State.PARRY_STANCE
	snuffer._state_frames = 30
	snuffer.facing = -1
	_player.global_position = snuffer.global_position + Vector2(-24.0, 0.0)
	_player.facing = 1
	await _frames(2)

	_play('[{"frames": 1, "input": {"attack": true}}]')
	await _frames(6)
	assert_eq(snuffer.health.current_hp, snuffer.health.max_hp, "Snuffer parries Taper's slash during parry_stance")
	assert_eq(snuffer.current_attack, &"riposte", "Snuffer immediately counters with riposte")


func test_snuffer_grab_drains_all_flame_and_retreat_at_half_hp_opens_gate() -> void:
	assert_true(RoomManager.start("r1_07", "L"))
	await _frames(4)
	var snuffer: Snuffer = get_tree().get_first_node_in_group(&"bosses") as Snuffer
	snuffer.intro_frames = 0
	GameState.set_flame(66)

	# Snuff grab is unparryable and drains all Flame
	snuffer.global_position = _player.global_position + Vector2(14.0, 0.0)
	snuffer.facing = -1
	snuffer.current_attack = &"snuff_grab"
	snuffer._begin_active(_player)
	assert_false(snuffer.attack_hitbox.parryable, "snuff_grab is unparryable")
	await _frames(4)
	assert_eq(GameState.flame, 0, "snuff_grab drains all of Taper's Flame")
	assert_lt(GameState.wax, GameState.wax_max, "snuff_grab deals Wax damage")

	# Reducing Snuffer #1 to <= 50% HP causes retreat and opens exit gate
	var pid: String = snuffer.persist_id
	snuffer.hurtbox.receive_hit(null, DamageInfo.create(24, _player, Vector2.RIGHT))
	await _frames(4)
	assert_false(is_instance_valid(snuffer), "Snuffer #1 retreats at <= 50% HP")
	var gate_count: int = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is Gate).size()
	assert_eq(gate_count, 0, "exit gate opens when Snuffer #1 retreats")
	assert_true(GameState.has_flag(pid))


func test_snuffer_1_marks_resolved_when_player_dies() -> void:
	assert_true(RoomManager.start("r1_07", "L"))
	await _frames(4)
	var snuffer: Snuffer = get_tree().get_first_node_in_group(&"bosses") as Snuffer
	assert_not_null(snuffer, "Snuffer #1 spawns before resolution")
	var pid: String = snuffer.persist_id
	EventBus.player_died.emit()
	assert_true(GameState.has_flag(pid), "losing to Snuffer #1 still resolves encounter")
