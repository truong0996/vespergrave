extends GutTest
## Unit tests for M4 slice enemies: WeepingStatue, CoffinCrawler, CenserBearer, GloamRat, LychgateGuard.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

var _world: Node2D
var _player: Player


func before_each() -> void:
	Hitstop.clear()
	GameState.reset_new_game(1)
	DebugTools.god_mode = false
	InputManager.stop_script()
	_world = Node2D.new()
	add_child_autofree(_world)
	var floor_body: StaticBody2D = StaticBody2D.new()
	floor_body.collision_layer = CombatLayers.LAYER_WORLD
	var floor_shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(960.0, 32.0)
	floor_shape.shape = rect
	floor_shape.position = Vector2(300.0, 216.0)
	floor_body.add_child(floor_shape)
	# Right wall at x = 350 for CoffinCrawler charge test
	var wall_shape: CollisionShape2D = CollisionShape2D.new()
	var wrect: RectangleShape2D = RectangleShape2D.new()
	wrect.size = Vector2(32.0, 200.0)
	wall_shape.shape = wrect
	wall_shape.position = Vector2(366.0, 120.0)
	floor_body.add_child(wall_shape)
	_world.add_child(floor_body)

	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(60.0, 187.0)
	_world.add_child(_player)


func after_each() -> void:
	Hitstop.clear()
	InputManager.stop_script()
	GameState.reset_new_game(1)


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().physics_frame


func _play(json: String) -> void:
	var s: InputScript = InputScript.new()
	assert_eq(s.load_from_text(json), OK, s.error_message)
	InputManager.start_script(s)


func test_weeping_statue_dormant_until_64px_then_telegraphs_and_swipes() -> void:
	var s: WeepingStatue = EnemyFactory.create("weeping_statue") as WeepingStatue
	s.position = Vector2(180.0, 187.0)
	_world.add_child(s)
	await _frames(10)
	assert_eq(s.ai_state, WeepingStatue.State.DORMANT, "stays dormant beyond 64 px")
	_player.global_position = Vector2(140.0, 187.0)
	await _frames(3)
	assert_eq(s.ai_state, WeepingStatue.State.TELEGRAPH, "awakens within 64 px")
	await _frames(26)
	assert_true(s.ai_state == WeepingStatue.State.SWIPE or s.ai_state == WeepingStatue.State.STALK)


func test_coffin_crawler_charges_and_stuns_on_wall_impact() -> void:
	var c: CoffinCrawler = EnemyFactory.create("coffin_crawler") as CoffinCrawler
	c.position = Vector2(220.0, 192.0)
	_world.add_child(c)
	_player.global_position = Vector2(300.0, 187.0)
	await _frames(4)
	assert_eq(c.ai_state, CoffinCrawler.State.TELEGRAPH)
	var hit_stunned: bool = false
	for _i: int in 75:
		await get_tree().physics_frame
		if c.ai_state == CoffinCrawler.State.STUNNED:
			hit_stunned = true
			break
	assert_true(hit_stunned, "CoffinCrawler enters 0.8s STUNNED punish state after hitting wall")


func test_censer_bearer_throws_parryable_arc_projectile_and_retreats() -> void:
	var cb: CenserBearer = EnemyFactory.create("censer_bearer") as CenserBearer
	cb.position = Vector2(200.0, 188.0)
	_world.add_child(cb)
	_player.global_position = Vector2(110.0, 187.0)
	await _frames(36)
	var projs: Array[Node] = _world.get_children().filter(func(n: Node) -> bool: return n is Projectile)
	assert_eq(projs.size(), 1, "CenserBearer threw arcing ember projectile")
	var p: Projectile = projs[0] as Projectile
	assert_true(p.parryable, "arcing ember is parryable/clashable")
	assert_gt(p.arc_gravity, 0.0, "arcing ember uses gravity")


func test_gloam_rat_dies_in_one_hit_and_r1_11_spawns_swarm_of_4() -> void:
	var rat: GloamRat = EnemyFactory.create("gloam_rat") as GloamRat
	rat.position = Vector2(82.0, 196.0)
	_world.add_child(rat)
	await _frames(4)
	assert_eq(rat.health.max_hp, 4)
	_play('[{"frames": 1, "input": {"attack": true}}]')
	await _frames(6)
	assert_false(is_instance_valid(rat), "GloamRat dies in 1 Pricket hit")

	# Verify r1_11 room spawns 4 GloamRats from E2=gloam_rat
	var scene: PackedScene = load("res://rooms/r1/r1_11.tscn") as PackedScene
	var room: Room = scene.instantiate() as Room
	add_child_autofree(room)
	await _frames(2)
	var rats: int = 0
	for n: Node in room.get_children():
		if n is GloamRat:
			rats += 1
	assert_eq(rats, 4, "r1_11 spawns swarm of 4 GloamRats")


func test_lychgate_guard_blocks_front_turns_after_rear_hit_and_gets_stuck_after_thrust() -> void:
	_player.global_position = Vector2(210.0, 187.0)
	var guard: LychgateGuard = EnemyFactory.create("lychgate_guard") as LychgateGuard
	guard.position = Vector2(180.0, 186.0)
	guard.facing = -1
	_world.add_child(guard)
	await _frames(4)
	assert_eq(guard.health.max_hp, 32)
	assert_true(guard.is_attack_shielded(Vector2.RIGHT, Vector2(150.0, 186.0)), "blocks frontal hit")
	assert_false(guard.is_attack_shielded(Vector2.LEFT, Vector2(210.0, 186.0)), "vulnerable from behind")

	# Hit from behind -> turns toward attacker after ~0.3s (18f)
	guard.hurtbox.receive_hit(null, DamageInfo.create(4, _player, Vector2.LEFT))
	await _frames(5)
	assert_eq(guard.facing, -1, "has not turned immediately")
	await _frames(22)
	assert_eq(guard.facing, 1, "turns toward rear attacker after ~0.3s")

	# Thrust -> STUCK punish window
	_player.global_position = Vector2(240.0, 187.0)
	var stuck_reached: bool = false
	for _i: int in 75:
		await get_tree().physics_frame
		if guard.ai_state == LychgateGuard.State.STUCK:
			stuck_reached = true
			break
	assert_true(stuck_reached, "LychgateGuard enters STUCK punish window after thrust")
	assert_false(guard.is_attack_shielded(Vector2.LEFT, Vector2(240.0, 186.0)), "shield open during STUCK")
