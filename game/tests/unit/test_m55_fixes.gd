extends GutTest
## Regression tests for the M5.5 cleanup (bugs found in the M2–M5 review, see session-log 2026-11-29).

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


func test_pilgrim_shield_blocks_upward_slash_from_the_front_but_not_from_behind() -> void:
	var pilgrim: ReliquaryPilgrim = EnemyFactory.create("pilgrim") as ReliquaryPilgrim
	pilgrim.facing = -1
	pilgrim.position = Vector2(100.0, 100.0)
	_world.add_child(pilgrim)
	await _frames(1)
	var front: Vector2 = pilgrim.global_position + Vector2(-16.0, 0.0)
	var behind: Vector2 = pilgrim.global_position + Vector2(16.0, 0.0)
	assert_true(pilgrim.is_attack_shielded(Vector2.UP, front), "06 §2: only from behind/above")
	assert_false(pilgrim.is_attack_shielded(Vector2.UP, behind))
	assert_false(pilgrim.is_attack_shielded(Vector2.DOWN, front), "pogo from above still hits")


func test_hitbox_sees_overlaps_on_its_activation_frame() -> void:
	await _frames(2)
	var target: Hurtbox = Hurtbox.new()
	target.collision_layer = CombatLayers.LAYER_ENEMY_HURTBOX
	var tshape: CollisionShape2D = CollisionShape2D.new()
	var trect: RectangleShape2D = RectangleShape2D.new()
	trect.size = Vector2(10.0, 10.0)
	tshape.shape = trect
	target.add_child(tshape)
	target.position = Vector2(300.0, 100.0)
	_world.add_child(target)
	var hb: Hitbox = Hitbox.new()
	hb.collision_mask = CombatLayers.LAYER_ENEMY_HURTBOX
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(10.0, 10.0)
	shape.shape = rect
	hb.add_child(shape)
	hb.auto_deliver = false
	hb.position = Vector2(304.0, 100.0)
	_world.add_child(hb)
	await _frames(2)
	hb.activate(DamageInfo.create(1, null, Vector2.RIGHT))
	assert_true(hb.current_overlaps().has(target), "03 §3.1: active frame 1 already connects")


func test_ember_shot_projectile_lives_in_the_room() -> void:
	assert_true(RoomManager.start("r0_01"))
	await _frames(4)
	GameState.grant_spell("spell_shot", 1)
	GameState.set_flame(33)
	_play('[{"frames": 1, "input": {"cast": true}}, {"frames": 2, "input": {}}]')
	await _frames(4)
	var shots: Array[Node] = RoomManager.current_room.find_children("*", "Projectile", true, false)
	assert_eq(shots.size(), 1, "spells are parented to the room (freed on room change, frozen by hitstop)")


func test_room_transition_releases_hitstop_so_player_is_not_left_disabled() -> void:
	assert_true(RoomManager.start("r0_01"))
	await _frames(4)
	RoomManager.enter("r0_02", "L")
	await _frames(2)
	# A hit lands mid fade-out: Hitstop records the player's DISABLED mode and would restore it later.
	Hitstop.freeze(0.5, [_player])
	await _frames(40)
	assert_false(Hitstop.is_frozen())
	assert_eq(_player.process_mode, Node.PROCESS_MODE_INHERIT, "transition must win over stale hitstop state")


func test_gravewarden_death_restores_normal_rain() -> void:
	assert_true(RoomManager.start("r1_19", "R"))
	await _frames(4)
	var boss: Gravewarden = get_tree().get_first_node_in_group(&"bosses") as Gravewarden
	assert_not_null(boss)
	var rain: RainZone = RoomManager.current_room.get_node_or_null("RainZone") as RainZone
	assert_not_null(rain)
	assert_almost_eq(rain.base_drain_rate, RoomManager.tuning.rain_drain_rate, 0.001)
	rain.drain_rate = 4.0
	boss._on_died()
	assert_almost_eq(rain.drain_rate, rain.base_drain_rate, 0.001, "heavy rain ends with the boss")


func test_boss_intro_is_not_skippable_on_first_encounter() -> void:
	assert_true(RoomManager.start("r0_07", "L"))
	await _frames(2)
	var boss: BossBase = get_tree().get_first_node_in_group(&"bosses") as BossBase
	assert_not_null(boss)
	assert_false(boss.intro_skippable, "06 §4.8: skip only after the first time")
	var left: int = boss.intro_frames
	_play('[{"frames": 1, "input": {"attack": true, "jump": true}}]')
	await _frames(2)
	assert_gt(boss.intro_frames, 0)
	assert_lt(boss.intro_frames, left)


func test_old_save_without_spells_does_not_grant_ember_shot() -> void:
	var data: Dictionary = SaveSystem.build_save_dict()
	(data["player"] as Dictionary).erase("spells")
	SaveSystem.apply_save_dict(data)
	assert_eq(GameState.get_spell_level("spell_shot"), 0)


func test_saved_at_is_iso_8601() -> void:
	var stamp: String = str(SaveSystem.build_save_dict()["saved_at"])
	assert_eq(stamp.length(), 20, stamp)
	assert_eq(stamp.substr(10, 1), "T", stamp)
	assert_true(stamp.ends_with("Z"), stamp)


func test_wick_thread_bonus_is_capped_and_data_driven() -> void:
	var prog: ProgressionTuning = GameState.progression
	GameState.thread_count = 3
	assert_eq(GameState.effective_flame_cap(), prog.base_flame_cap + prog.flame_per_thread_set)
	GameState.thread_count = 27
	assert_eq(GameState.effective_flame_cap(), prog.base_flame_cap + prog.max_thread_bonus, "03 §5: max +99")
	GameState.remnant = {"room_id": "r0_01", "x": 0.0, "y": 0.0, "obol": 1}
	assert_eq(GameState.effective_flame_cap(), prog.remnant_flame_cap)


func test_menus_focus_a_button_for_keyboard_navigation() -> void:
	var pause: PauseMenu = PauseMenu.new()
	add_child_autofree(pause)
	await _frames(1)
	pause.open()
	await get_tree().process_frame
	assert_not_null(get_viewport().gui_get_focus_owner(), "pause menu grabs focus")
	pause.close()


func test_canal_hatch_blocks_r1_02_floor_until_the_lever_in_r1_12_is_pulled() -> void:
	assert_true(RoomManager.start("r1_02", "L"))
	await _frames(2)
	var hatches: Array[Gate] = []
	for g: Node in RoomManager.current_room.find_children("*", "Gate", true, false):
		if (g as Gate).size == Vector2(64.0, 16.0):
			hatches.append(g as Gate)
	assert_eq(hatches.size(), 1, "D-066: hatch over r1_02 D")
	var hatch: Gate = hatches[0]
	assert_true(hatch.required_flag.begins_with("r1_12/lever_"), hatch.required_flag)
	var door: Door = RoomManager.current_room.get_door("D")
	assert_not_null(door)
	assert_almost_eq(hatch.global_position.x, door.global_position.x, 1.0, "hatch is centred over the D door")
	GameState.set_flag(hatch.required_flag, true)
	await _frames(1)
	assert_false(is_instance_valid(hatch), "pulling the canal lever opens it")
