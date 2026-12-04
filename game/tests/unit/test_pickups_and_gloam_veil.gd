extends GutTest
## Tests for M4-7 Pickups (Flicker/dash, Ignite + GloamVeil, Ember Shot in secret crypt).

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


func test_flicker_drops_after_snuffer_retreat_and_grants_dash() -> void:
	assert_true(RoomManager.start("r1_07", "L"))
	await _frames(4)
	var snuffer: Snuffer = get_tree().get_first_node_in_group(&"bosses") as Snuffer
	var dash_pickup: Pickup = null
	for child: Node in RoomManager.current_room.get_children():
		if child is Pickup and (child as Pickup).pickup_id == "dash":
			dash_pickup = child as Pickup
			break
	assert_not_null(dash_pickup, "Flicker pickup exists in r1_07")
	assert_false(dash_pickup.visible, "Flicker pickup waits until Snuffer #1 resolves")

	snuffer.intro_frames = 0
	snuffer.hurtbox.receive_hit(null, DamageInfo.create(24, _player, Vector2.RIGHT))
	await _frames(4)
	assert_true(dash_pickup.visible, "Snuffer #1 retreating reveals Flicker pickup")

	_player.global_position = dash_pickup.global_position
	await _frames(4)
	assert_true(GameState.has_ability(Ability.DASH), "collecting Flicker grants dash ability")
	assert_false(is_instance_valid(dash_pickup), "collected pickup frees itself")


func test_ember_shot_gated_behind_r1_11_secret_pickup() -> void:
	assert_eq(GameState.get_spell_level("spell_shot"), 0, "Ember Shot starts locked on New Game")
	assert_true(RoomManager.start("r1_11", "L"))
	await _frames(4)
	GameState.set_flame(66)
	_play('[{"frames": 1, "input": {"cast": true}}]')
	await _frames(8)
	assert_eq(GameState.flame, 66, "cannot spend Flame on Ember Shot before unlocking it")

	var shot_pickup: Pickup = null
	for child: Node in RoomManager.current_room.get_children():
		if child is Pickup and (child as Pickup).pickup_id == "spell_shot":
			shot_pickup = child as Pickup
			break
	assert_not_null(shot_pickup, "Ember Shot pickup sits in Forgotten Crypt r1_11")
	_player.global_position = shot_pickup.global_position
	await _frames(4)
	assert_eq(GameState.get_spell_level("spell_shot"), 1, "picking up Ember Shot unlocks spell_shot lv1")

	_play('[{"frames": 1, "input": {"cast": true}}]')
	await _frames(8)
	assert_eq(GameState.flame, 33, "Ember Shot casts after unlock and costs 33 Flame")


func test_ignite_pickup_enables_burning_gloam_veils_persistently() -> void:
	assert_true(RoomManager.start("r1_20", "R"))
	await _frames(4)
	var veils: Array = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is GloamVeil)
	assert_eq(veils.size(), 2, "r1_20 has 2 stacked GloamVeil blocks")

	# Slashing GloamVeil BEFORE Ignite does not burn it
	var target_veil: GloamVeil = veils[1] as GloamVeil
	_player.global_position = target_veil.global_position + Vector2(-18.0, 0.0)
	_player.facing = 1
	_play('[{"frames": 1, "input": {"attack": true}}]')
	await _frames(26)
	var veils_before: Array = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is GloamVeil)
	assert_eq(veils_before.size(), 2, "GloamVeil resists attacks without Ignite")

	# Collect Bell Shard & Ignite in r1_20
	for child: Node in RoomManager.current_room.get_children():
		if child is Pickup and (child as Pickup).pickup_id in ["bell_shard_1", "ignite"]:
			(child as Pickup).collect()
	assert_true(GameState.has_flag("bell_shard_1"))
	assert_true(GameState.has_ability(Ability.IGNITE))

	# Slashing one GloamVeil burns the entire connected column and persists across room reload
	_player.global_position = target_veil.global_position + Vector2(-18.0, 0.0)
	_player.facing = 1
	_play('[{"frames": 1, "input": {"attack": true}}]')
	await _frames(10)
	var veils_after: Array = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is GloamVeil)
	assert_eq(veils_after.size(), 0, "Ignite slash burns connected GloamVeil column")

	assert_true(RoomManager.start("r1_20", "R"))
	await _frames(4)
	var veils_reloaded: Array = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is GloamVeil)
	assert_eq(veils_reloaded.size(), 0, "burned GloamVeils stay gone across reloads")


func test_hot_wax_pickup_in_veiled_shortcut_grants_wall_cling_once() -> void:
	assert_false(GameState.has_ability(Ability.WALL_CLING))
	assert_true(RoomManager.start("r1_21", "R"))
	await _frames(4)
	var wax: Pickup = null
	for child: Node in RoomManager.current_room.get_children():
		if child is Pickup and (child as Pickup).pickup_id == "wall_cling":
			wax = child as Pickup
	assert_not_null(wax, "r1_21 holds the Hot Wax pickup (D-077)")
	wax.collect()
	assert_true(GameState.has_ability(Ability.WALL_CLING))
	assert_true(RoomManager.start("r1_21", "R"))
	await _frames(4)
	var again: Array = RoomManager.current_room.get_children().filter(
			func(n: Node) -> bool: return n is Pickup and (n as Pickup).pickup_id == "wall_cling")
	assert_eq(again.size(), 0, "collected Hot Wax does not respawn")
	assert_ne(UiText.t("PICKUP_WALL_CLING_TITLE"), "PICKUP_WALL_CLING_TITLE", "banner string exists")
