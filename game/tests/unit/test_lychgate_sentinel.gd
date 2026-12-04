extends GutTest
## Tests for BossBase framework and LychgateSentinel (06 §4, §5.1).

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


func test_sentinel_arena_locks_hp_bar_shows_and_never_repeats_over_twice() -> void:
	assert_true(RoomManager.start("r0_07", "L"))
	await _frames(4)
	var boss: LychgateSentinel = get_tree().get_first_node_in_group(&"bosses") as LychgateSentinel
	assert_not_null(boss)
	assert_true(boss.arena_locked, "boss arena locks on entry")
	assert_eq(boss.health.max_hp, 60)
	assert_not_null(boss._hp_bar, "BossHpBar visible")

	var history: Array[StringName] = []
	for _i: int in 30:
		history.append(boss.pick_weighted_attack({&"a": 100.0, &"b": 0.01}))
	var max_run: int = 1
	var run: int = 1
	for i: int in range(1, history.size()):
		if history[i] == history[i - 1]:
			run += 1
			max_run = maxi(max_run, run)
		else:
			run = 1
	assert_lte(max_run, 2, "weighted attack picker never repeats > 2 times")


func test_sentinel_stagger_parry_phase2_shockwaves_and_defeat_opens_gate() -> void:
	assert_true(RoomManager.start("r0_07", "L"))
	await _frames(4)
	var boss: LychgateSentinel = get_tree().get_first_node_in_group(&"bosses") as LychgateSentinel
	var gate_count: int = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is Gate).size()
	assert_eq(gate_count, 1, "exit gate sealed before Sentinel defeated")

	# Perfect Parry adds +25 stagger -> immediately staggers Sentinel (threshold 20)
	boss.intro_frames = 0
	boss.on_parried(1.0, Vector2.RIGHT)
	assert_gt(boss.boss_stagger_frames, 0, "Perfect Parry (+25) staggers Sentinel")

	# Drop HP below 50% -> Phase 2 triggers and Mace Slam spawns shockwaves
	boss.boss_stagger_frames = 0
	boss.hurtbox.receive_hit(null, DamageInfo.create(32, _player, Vector2.RIGHT))
	assert_eq(boss.phase, 2, "Phase 2 entered at <= 50% HP")
	boss.current_attack = &"mace_slam"
	boss._begin_active(_player)
	await _frames(2)
	var waves: Array[Node] = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is Projectile)
	assert_eq(waves.size(), 2, "Phase 2 Mace Slam spawns 2 floor shockwaves")
	assert_false((waves[0] as Projectile).parryable, "shockwaves are unparryable")

	# Defeat Sentinel -> opens exit gate, drops 100 Obol total, sets persist_id flag
	var pid: String = boss.persist_id
	boss.hurtbox.receive_hit(null, DamageInfo.create(40, _player, Vector2.RIGHT))
	await _frames(6)
	assert_false(is_instance_valid(boss), "Sentinel freed after defeat")
	gate_count = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is Gate).size()
	assert_eq(gate_count, 0, "exit gate opens when Sentinel dies")
	assert_true(GameState.has_flag(pid))
	var obol_sum: int = 0
	for c: Node in RoomManager.current_room.get_children():
		if c is ObolDrop:
			obol_sum += (c as ObolDrop).value
	assert_eq(obol_sum, 100, "Sentinel drops 100 Obol")


func test_phase2_shockwaves_travel_along_the_floor_instead_of_dying_on_spawn() -> void:
	# Regression: the wave's bottom edge used to sit exactly on the floor top (offset_y 12 + half height 8
	# = boss half height 20), so it hit the tiles right after spawning and vanished in some runs.
	assert_true(RoomManager.start("r0_07", "L"))
	await _frames(4)
	var boss: LychgateSentinel = get_tree().get_first_node_in_group(&"bosses") as LychgateSentinel
	boss.intro_frames = 0
	boss.hurtbox.receive_hit(null, DamageInfo.create(32, _player, Vector2.RIGHT))
	boss.current_attack = &"mace_slam"
	boss._begin_active(_player)
	var origin_x: float = boss.global_position.x
	await _frames(20)
	var waves: Array[Node] = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is Projectile)
	assert_eq(waves.size(), 2, "both waves still alive after 20 frames")
	for w: Node in waves:
		assert_gt(absf((w as Node2D).global_position.x - origin_x), 30.0, "wave moved away from the boss")
