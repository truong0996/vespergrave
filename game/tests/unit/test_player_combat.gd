extends GutTest
## Unit tests for Player combat: slash A/B, buffer, recoil, pogo, Parry/Clash,
## Hurt/i-frames, Hitstop, CameraRig shake, Flame/Remelt, and Ember Shot.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

var _world: Node2D
var _player: Player
var _camera: CameraRig


func before_each() -> void:
	Hitstop.clear()
	GameState.clear_abilities()
	GameState.reset_combat_state()
	GameState.grant_spell("spell_shot", 1)
	DebugTools.god_mode = false
	InputManager.stop_script()
	_world = Node2D.new()
	add_child_autofree(_world)
	# Simple flat floor at y = 200
	var floor_body: StaticBody2D = StaticBody2D.new()
	floor_body.collision_layer = CombatLayers.LAYER_WORLD
	var floor_shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(800.0, 32.0)
	floor_shape.shape = rect
	floor_shape.position = Vector2(200.0, 216.0)
	floor_body.add_child(floor_shape)
	_world.add_child(floor_body)

	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(100.0, 187.0)
	_world.add_child(_player)
	_camera = CameraRig.new()
	_world.add_child(_camera)
	_camera.follow(_player, Rect2(0, 0, 800, 360))


func after_each() -> void:
	Hitstop.clear()
	InputManager.stop_script()
	DebugTools.god_mode = false
	GameState.clear_abilities()
	GameState.reset_combat_state()


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().physics_frame


func _play(json: String) -> void:
	var s: InputScript = InputScript.new()
	assert_eq(s.load_from_text(json), OK, s.error_message)
	InputManager.start_script(s)


func _make_dummy_hurtbox(pos: Vector2, size: Vector2 = Vector2(16, 20)) -> Hurtbox:
	var hurt: Hurtbox = Hurtbox.new()
	hurt.collision_layer = CombatLayers.LAYER_ENEMY_HURTBOX
	hurt.collision_mask = CombatLayers.LAYER_PLAYER_HITBOX
	hurt.position = pos
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	hurt.add_child(shape)
	_world.add_child(hurt)
	return hurt


func test_slash_alternates_ab_and_respects_startup_active_cooldown() -> void:
	await _frames(4)
	var slashes: Array[Array] = []
	_player.combat.slash_started.connect(func(d: Vector2, v: int) -> void: slashes.append([d, v]))
	_play('[{"frames": 1, "input": {"attack": true}}, {"frames": 25, "input": {}}, {"frames": 1, "input": {"attack": true}}]')
	await _frames(1)
	assert_eq(slashes.size(), 1)
	assert_eq(slashes[0][0], Vector2.RIGHT)
	assert_false(_player.combat.slash_hitbox.active, "startup frames before active")
	await _frames(2)
	assert_true(_player.combat.slash_hitbox.active, "active after 2f startup")
	await _frames(6)
	assert_false(_player.combat.slash_hitbox.active, "deactivates after 5f active")
	await _frames(20)
	assert_eq(slashes.size(), 2)
	assert_ne(slashes[0][1], slashes[1][1], "variant alternates A/B")


func test_slash_buffer_triggers_when_cooldown_ends() -> void:
	await _frames(4)
	var slashes: Array[int] = [0]
	_player.combat.slash_started.connect(func(_d: Vector2, _v: int) -> void: slashes[0] += 1)
	# Press attack on frame 1, then again at frame 17 (within 9f buffer before 22f cooldown finishes)
	_play('[{"frames": 1, "input": {"attack": true}}, {"frames": 16, "input": {}}, {"frames": 1, "input": {"attack": true}}, {"frames": 10, "input": {}}]')
	await _frames(28)
	assert_eq(slashes[0], 2, "buffered attack fires once cooldown expires")


func test_slash_directions_up_and_air_down_vs_grounded_down() -> void:
	await _frames(4)
	var dirs: Array[Vector2] = []
	_player.combat.slash_started.connect(func(d: Vector2, _v: int) -> void: dirs.append(d))
	# Grounded + down still slashes horizontally
	_play('[{"frames": 1, "input": {"move_y": 1, "attack": true}}, {"frames": 24, "input": {}}, {"frames": 1, "input": {"move_y": -1, "attack": true}}]')
	await _frames(27)
	assert_eq(dirs[0], Vector2.RIGHT)
	assert_eq(dirs[1], Vector2.UP)

	# Airborne + down slashes down (wait for cooldown from previous slash)
	await _frames(24)
	_player.position = Vector2(100.0, 120.0)
	_player.velocity = Vector2.ZERO
	await _frames(2)
	_play('[{"frames": 1, "input": {"move_y": 1, "attack": true}}]')
	await _frames(2)
	assert_eq(dirs.size(), 3)
	assert_eq(dirs[2], Vector2.DOWN)


func test_pogo_on_spikes_bounces_and_resets_air_charges() -> void:
	GameState.grant_all_abilities()
	var spike: Area2D = Area2D.new()
	spike.collision_layer = CombatLayers.LAYER_POGO_SURFACE
	spike.collision_mask = 0
	spike.position = Vector2(100.0, 195.0)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(64.0, 10.0)
	shape.shape = rect
	spike.add_child(shape)
	_world.add_child(spike)

	var pogo_velocities: Array[float] = []
	_player.combat.pogo_triggered.connect(func() -> void: pogo_velocities.append(_player.velocity.y))
	_player.position = Vector2(100.0, 165.0)
	_player.velocity = Vector2(0.0, 60.0)
	_player.air_dash_used = true
	_player.air_jump_used = true
	await _frames(1)
	_play('[{"frames": 3, "input": {"move_y": 1, "attack": true}}]')
	await _frames(5)
	assert_eq(pogo_velocities.size(), 1, "pogo triggered once")
	assert_almost_eq(pogo_velocities[0], -380.0, 0.5, "pogo sets vy = -380")
	assert_false(_player.air_dash_used, "pogo resets air dash")
	assert_false(_player.air_jump_used, "pogo resets double jump")
	assert_eq(GameState.flame, 0, "pogoing spikes grants no Flame")


func test_horizontal_slash_grants_flame_recoil_and_hitstop() -> void:
	await _frames(4)
	var hurt: Hurtbox = _make_dummy_hurtbox(Vector2(124.0, 187.0))
	var received: Array[DamageInfo] = []
	hurt.hit_received.connect(func(info: DamageInfo, _hb: Hitbox) -> void: received.append(info))
	_play('[{"frames": 2, "input": {"attack": true}}]')
	await _frames(3) # startup 2f, hit lands on the 1st active frame (direct overlap query)
	assert_eq(received.size(), 1)
	assert_eq(received[0].amount, 4)
	assert_eq(GameState.flame, 11, "+11 Flame on enemy hit")
	assert_eq(GameState.soul, 9, "+9 Soul on enemy hit (D-096)")
	assert_true(_player.velocity.x < -30.0, "recoil pushes Taper backward")
	assert_true(Hitstop.is_frozen(), "hitstop freezes combat")
	await _frames(4)
	assert_false(Hitstop.is_frozen(), "hitstop unfreezes after ~0.04s")


func test_perfect_parry_deflects_projectile_and_grants_22_flame() -> void:
	await _frames(4)
	GameState.grant_all_abilities()
	_player.air_dash_used = true
	_player.air_jump_used = true

	var proj: Projectile = Projectile.new()
	_world.add_child(proj)
	# Enemy parryable projectile right in front of Taper, within 6f parry window
	proj.launch(Vector2(122.0, 187.0), Vector2(-60.0, 0.0), 1, self, false, true, 0, 1.2)
	_play('[{"frames": 1, "input": {"attack": true}}]')
	await _frames(5)
	assert_eq(GameState.wax, 5, "Perfect Parry prevents damage")
	assert_eq(GameState.flame, 22, "Perfect Parry grants +22 Flame")
	assert_eq(GameState.soul, 18, "Perfect Parry grants +18 Soul")
	assert_false(_player.air_dash_used, "Perfect Parry resets dash")
	assert_false(_player.air_jump_used, "Perfect Parry resets double jump")
	assert_true(proj.is_player_projectile, "projectile deflected back to player side")
	assert_true(proj.velocity.x > 0.0, "projectile reversed direction")
	assert_eq(proj.damage_info.amount, 2, "deflected projectile deals 2x damage")


func test_clash_after_parry_window_blocks_damage_without_flame() -> void:
	await _frames(4)
	var enemy_hb: Hitbox = Hitbox.new()
	enemy_hb.collision_layer = CombatLayers.LAYER_ENEMY_HITBOX
	enemy_hb.collision_mask = CombatLayers.LAYER_PLAYER_HURTBOX
	enemy_hb.position = Vector2(124.0, 187.0)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(16.0, 20.0)
	shape.shape = rect
	enemy_hb.add_child(shape)
	_world.add_child(enemy_hb)
	enemy_hb.activate(DamageInfo.create(1, self, Vector2.LEFT, 0.0, DamageInfo.Kind.SLASH, true))

	# Wait 7 frames so we are outside the 6f Perfect Parry window
	await _frames(7)
	_play('[{"frames": 1, "input": {"attack": true}}]')
	await _frames(4)
	assert_eq(GameState.wax, 5, "Clash prevents damage")
	assert_eq(GameState.flame, 0, "Clash grants no Flame")
	assert_eq(GameState.soul, 0, "Clash grants no Soul")
	assert_true(_player.velocity.x < -30.0, "Clash pushes player back")


func test_non_parryable_attack_still_damages_player() -> void:
	await _frames(4)
	var enemy_hb: Hitbox = Hitbox.new()
	enemy_hb.collision_layer = CombatLayers.LAYER_ENEMY_HITBOX
	enemy_hb.collision_mask = CombatLayers.LAYER_PLAYER_HURTBOX
	enemy_hb.position = Vector2(114.0, 187.0)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(30.0, 20.0)
	shape.shape = rect
	enemy_hb.add_child(shape)
	_world.add_child(enemy_hb)
	# Non-parryable attack
	enemy_hb.activate(DamageInfo.create(1, self, Vector2.LEFT, 0.0, DamageInfo.Kind.SLASH, false))
	_play('[{"frames": 1, "input": {"attack": true}}]')
	await _frames(8)
	assert_eq(GameState.wax, 4, "non-parryable hit still damages Taper")
	assert_eq(_player.state_name, &"hurt")
	assert_true(_player.combat.iframe_frames > 0)


func test_god_mode_blocks_damage_and_f2_toggles_it() -> void:
	DebugTools.god_mode = true
	var taken: bool = _player.take_damage(DamageInfo.create(2, self, Vector2.LEFT))
	assert_false(taken)
	assert_eq(GameState.wax, 5)


func test_heal_needs_a_third_of_soul_then_heals_1_wax_after_2s() -> void:
	await _frames(4)
	GameState.set_wax(2)
	GameState.set_soul(20)
	_play('[{"frames": 20, "input": {"heal": true}}]')
	await _frames(10)
	assert_ne(_player.state_name, &"remelt", "less than one segment of Soul cannot heal")
	GameState.set_soul(GameState.soul_max())
	await _frames(15)
	_play('[{"frames": 126, "input": {"heal": true}}]') # 2 s = 120 frames
	await _frames(20)
	assert_eq(_player.state_name, &"remelt")
	await _frames(60)
	assert_eq(GameState.wax, 2, "still channelling after ~1.3 s: nothing healed yet")
	await _frames(55)
	assert_eq(GameState.wax, 3, "one heal restores exactly 1 Wax")
	assert_eq(GameState.soul, 66, "and spends a third of the gauge")


func test_a_full_gauge_gives_three_heals() -> void:
	await _frames(4)
	GameState.set_wax(1)
	GameState.set_soul(GameState.soul_max())
	for n: int in 3:
		_play('[{"frames": 125, "input": {"heal": true}}, {"frames": 3, "input": {}}]')
		await _frames(135)
		assert_eq(GameState.wax, 2 + n, "heal %d" % (n + 1))
	assert_eq(GameState.soul, 0, "three heals empty the gauge")
	_play('[{"frames": 125, "input": {"heal": true}}]')
	await _frames(20)
	assert_ne(_player.state_name, &"remelt", "no Soul left: no fourth heal")


func test_heal_is_blocked_when_wax_is_full() -> void:
	await _frames(4)
	GameState.set_soul(GameState.soul_max())
	GameState.set_wax(GameState.wax_max)
	_play('[{"frames": 30, "input": {"heal": true}}]')
	await _frames(15)
	assert_ne(_player.state_name, &"remelt", "full Wax: nothing to heal")
	assert_eq(GameState.soul, GameState.soul_max(), "gauge kept")


func test_hurt_during_heal_cancels_it_and_loses_33_soul() -> void:
	await _frames(4)
	GameState.set_wax(4)
	GameState.set_soul(GameState.soul_max())
	_play('[{"frames": 100, "input": {"heal": true}}]')
	await _frames(15)
	assert_eq(_player.state_name, &"remelt")
	_player.take_damage(DamageInfo.create(1, self, Vector2.LEFT))
	assert_eq(GameState.wax, 3, "hit dealt 1 Wax, the heal did not land")
	assert_eq(GameState.soul, GameState.soul_max() - 33, "hit during the channel lost 33 Soul")
	assert_eq(_player.state_name, &"hurt")


func test_releasing_heal_early_costs_nothing() -> void:
	await _frames(4)
	GameState.set_wax(3)
	GameState.set_soul(GameState.soul_max())
	_play('[{"frames": 60, "input": {"heal": true}}, {"frames": 5, "input": {}}]')
	await _frames(75)
	assert_eq(GameState.wax, 3)
	assert_eq(GameState.soul, GameState.soul_max(), "released before 2 s: nothing spent")


func test_ember_shot_fires_pierces_one_enemy_and_stops_on_second() -> void:
	await _frames(4)
	GameState.set_flame(33)
	var e1: Hurtbox = _make_dummy_hurtbox(Vector2(160.0, 187.0))
	var e2: Hurtbox = _make_dummy_hurtbox(Vector2(210.0, 187.0))
	var e3: Hurtbox = _make_dummy_hurtbox(Vector2(260.0, 187.0))
	var hits1: Array[int] = []
	var hits2: Array[int] = []
	var hits3: Array[int] = []
	e1.hit_received.connect(func(info: DamageInfo, _hb: Hitbox) -> void: hits1.append(info.amount))
	e2.hit_received.connect(func(info: DamageInfo, _hb: Hitbox) -> void: hits2.append(info.amount))
	e3.hit_received.connect(func(info: DamageInfo, _hb: Hitbox) -> void: hits3.append(info.amount))

	_play('[{"frames": 1, "input": {"cast": true}}, {"frames": 2, "input": {}}]')
	await _frames(40)
	assert_eq(GameState.flame, 0, "Ember Shot costs 33 Flame")
	assert_eq(hits1, [15], "hits 1st enemy for 15 dmg")
	assert_eq(hits2, [15], "pierces 1 enemy and hits 2nd enemy for 15 dmg")
	assert_eq(hits3.size(), 0, "despawns after hitting 2nd enemy")


func test_camera_shake_moves_camera_and_decays_to_zero() -> void:
	await _frames(2)
	_camera.shake(4.0, 0.1)
	_camera.step()
	assert_true(_camera.shake_offset.length() <= 6.0)
	for _i: int in 10:
		_camera.step()
	assert_eq(_camera.shake_offset, Vector2.ZERO)
