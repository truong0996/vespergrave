extends GutTest
## Unit & integration tests for Gutterling, GloamCrow, ReliquaryPilgrim,
## continuous spike pogo, CombatHud, and t_combat room spawning.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

var _world: Node2D
var _player: Player
var _camera: CameraRig


func before_each() -> void:
	Hitstop.clear()
	GameState.clear_abilities()
	GameState.session_kills.clear()
	GameState.reset_combat_state()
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
	_world.add_child(floor_body)

	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(100.0, 187.0)
	_world.add_child(_player)
	_camera = CameraRig.new()
	_world.add_child(_camera)
	_camera.follow(_player, Rect2(0, 0, 960, 360))


func after_each() -> void:
	RoomManager.teardown()
	Hitstop.clear()
	InputManager.stop_script()
	GameState.clear_abilities()
	GameState.session_kills.clear()
	GameState.reset_combat_state()


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().physics_frame


func _play(json: String) -> void:
	var s: InputScript = InputScript.new()
	assert_eq(s.load_from_text(json), OK, s.error_message)
	InputManager.start_script(s)


func test_enemy_data_resources_match_doc() -> void:
	var g: EnemyData = load("res://data/enemies/gutterling.tres") as EnemyData
	var c: EnemyData = load("res://data/enemies/gloam_crow.tres") as EnemyData
	var p: EnemyData = load("res://data/enemies/pilgrim.tres") as EnemyData
	assert_eq(g.max_hp, 8)
	assert_eq(g.move_speed, 40.0)
	assert_eq(g.obol_reward, 2)
	assert_eq(c.max_hp, 8)
	assert_eq(c.detect_range, 120.0)
	assert_eq(c.swoop_speed, 260.0)
	assert_eq(c.obol_reward, 3)
	assert_eq(p.max_hp, 12)
	assert_eq(p.obol_reward, 4)


func test_gutterling_patrols_takes_2_hits_and_drops_obols() -> void:
	var g: Gutterling = EnemyFactory.create("gutterling", "test/g1") as Gutterling
	g.position = Vector2(124.0, 193.0)
	g.facing = 1
	_world.add_child(g)
	await _frames(10)
	var start_x: float = g.global_position.x
	await _frames(20)
	assert_true(g.global_position.x > start_x, "Gutterling crawls in facing direction")

	# Place Gutterling in front facing Taper; hit twice (2 * 4 = 8 HP -> dies)
	g.global_position = Vector2(126.0, 193.0)
	g.facing = -1
	_play('[{"frames": 1, "input": {"attack": true}}, {"frames": 24, "input": {}}, {"frames": 1, "input": {"attack": true}}]')
	await _frames(36)
	assert_false(is_instance_valid(g), "Gutterling dies after 2 Pricket hits")
	assert_true(GameState.session_kills.has("test/g1"), "kill recorded in session_kills")
	assert_eq(GameState.flame, 22, "+11 Flame per hit = 22")
	var drops: Array[Node] = _world.get_children().filter(func(n: Node) -> bool: return n is ObolDrop)
	assert_eq(drops.size(), 2, "Gutterling drops 2 Obol coins")


func test_gloam_crow_telegraphs_and_is_parryable_during_swoop() -> void:
	var crow: GloamCrow = EnemyFactory.create("gloam_crow") as GloamCrow
	crow.position = Vector2(170.0, 160.0)
	_world.add_child(crow)
	await _frames(4)
	assert_eq(crow.ai_state, GloamCrow.State.TELEGRAPH, "player within 120 px triggers telegraph")
	# Wait until telegraph enters warm flash window and transitions to SWOOP
	var swoop_started: bool = false
	for _i: int in 36:
		await get_tree().physics_frame
		if crow.ai_state == GloamCrow.State.SWOOP:
			swoop_started = true
			break
	assert_true(swoop_started, "Crow enters SWOOP after 0.5s telegraph")
	assert_true(crow.attack_hitbox.active and crow.attack_hitbox.parryable, "Crow swoop hitbox is parryable")
	assert_true(crow.attack_hitbox.is_in_parry_window(6), "first frame of swoop is inside 6f parry window")

	# Position crow hitbox right in front of Taper and slash -> Perfect Parry!
	crow.global_position = Vector2(124.0, 187.0)
	_play('[{"frames": 1, "input": {"attack": true}}]')
	await _frames(5)
	assert_eq(GameState.flame, 22, "Perfect Parry on Crow swoop grants +22 Flame")
	assert_true(crow.stun_frames > 0, "Crow is stunned after Perfect Parry")


func test_pilgrim_blocks_front_but_takes_damage_from_above_pogo_and_behind() -> void:
	var pilgrim: ReliquaryPilgrim = EnemyFactory.create("pilgrim") as ReliquaryPilgrim
	pilgrim.position = Vector2(130.0, 187.0)
	pilgrim.facing = -1 # facing left toward Taper
	_world.add_child(pilgrim)
	await _frames(4)

	# 1. Frontal horizontal slash -> blocked by shield, 0 damage
	_play('[{"frames": 1, "input": {"attack": true}}]')
	await _frames(6)
	assert_eq(pilgrim.health.current_hp, 12, "frontal shield blocks horizontal slash")
	assert_eq(GameState.flame, 0)

	# 2. Downward pogo slash from above -> deals 4 dmg and bounces Taper!
	await _frames(22)
	_player.position = Vector2(130.0, 154.0)
	_player.velocity = Vector2.ZERO
	await _frames(2) # let FSM leave floor state before airborne down-slash
	_play('[{"frames": 3, "input": {"move_y": 1, "attack": true}}]')
	await _frames(5)
	assert_eq(pilgrim.health.current_hp, 8, "downward slash above Pilgrim bypasses shield")
	assert_true(_player.velocity.y < -300.0, "pogo bounces off Pilgrim")
	assert_eq(GameState.flame, 11)

	# 3. Slash from behind -> deals damage
	await _frames(24)
	_player.position = Vector2(154.0, 187.0)
	_player.facing = -1
	pilgrim.facing = -1
	_play('[{"frames": 1, "input": {"attack": true}}]')
	await _frames(5)
	assert_eq(pilgrim.health.current_hp, 4, "slash from behind hits Pilgrim")


func test_continuous_pogo_chain_across_spikes() -> void:
	# Place a long spike strip at y = 195
	var spike: Area2D = Area2D.new()
	spike.collision_layer = CombatLayers.LAYER_POGO_SURFACE
	spike.collision_mask = 0
	spike.position = Vector2(200.0, 195.0)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(240.0, 10.0)
	shape.shape = rect
	spike.add_child(shape)
	_world.add_child(spike)

	var pogos: Array[int] = [0]
	_player.combat.pogo_triggered.connect(func() -> void: pogos[0] += 1)
	_player.position = Vector2(120.0, 162.0)
	_player.velocity = Vector2.ZERO

	# Perform 3 downward slashes spaced by ~29 frames (matching vy=-380 bounce airtime under D-038 gravity)
	_play('[{"frames": 2, "input": {"move_x": 0.4, "move_y": 1, "attack": true}}, {"frames": 29, "input": {"move_x": 0.4, "move_y": 1}}, {"frames": 2, "input": {"move_x": 0.4, "move_y": 1, "attack": true}}, {"frames": 29, "input": {"move_x": 0.4, "move_y": 1}}, {"frames": 2, "input": {"move_x": 0.4, "move_y": 1, "attack": true}}, {"frames": 10, "input": {}}]')
	await _frames(80)
	assert_eq(pogos[0], 3, "Taper pogos 3 times continuously over spike strip")


func test_combat_hud_updates_from_event_bus() -> void:
	var hud: CombatHud = CombatHud.new()
	_world.add_child(hud)
	await _frames(2)
	GameState.set_wax(3)
	GameState.set_flame(66)
	GameState.add_obol(12)
	assert_eq(hud._wax_display.slot_count(), 5)
	assert_true(hud._wax_display.is_slot_full(2))
	assert_false(hud._wax_display.is_slot_full(3))
	assert_eq(hud._vessel.level, 66)
	assert_eq(hud._vessel.cap, 99)
	assert_eq(hud._flame_label.text, "66/99")
	assert_eq(hud._obol_label.text, UiText.t("HUD_OBOL", {"n": 12}))


func test_combat_room_loads_and_spawns_all_m2_enemies() -> void:
	RoomManager.setup(_world, _player, _camera)
	assert_true(RoomManager.start("t_combat"), "t_combat loads cleanly")
	await _frames(4)
	var enemies: Array[Node] = get_tree().get_nodes_in_group(&"enemies")
	var ids: Array[String] = []
	for e: Node in enemies:
		if e is EnemyBase:
			ids.append((e as EnemyBase).data.enemy_id)
	assert_true(ids.has("gutterling"), "spawned Gutterling")
	assert_true(ids.has("gloam_crow"), "spawned Gloam Crow")
	assert_true(ids.has("pilgrim"), "spawned Reliquary Pilgrim")
	assert_true(ids.has("parry_totem"), "spawned ParryTotem")
