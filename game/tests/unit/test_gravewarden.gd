extends GutTest
## Tests for The Gravewarden R1 boss (06 §5.2, 05 §5).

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


func test_gravewarden_phases_and_attacks() -> void:
	assert_true(RoomManager.start("r1_19", "L"))
	await _frames(4)
	var boss: Gravewarden = get_tree().get_first_node_in_group(&"bosses") as Gravewarden
	assert_not_null(boss, "Gravewarden spawns in r1_19")
	assert_eq(boss.health.max_hp, 140)
	assert_eq(boss.phase, 1)
	boss.intro_frames = 0

	# P1 Shovel Sweep is parryable and Murder of Crows spawns 3 one-hit crows
	boss.start_attack(&"shovel_sweep", _player)
	boss._begin_active(_player)
	assert_true(boss.attack_hitbox.parryable, "Shovel Sweep is parryable")
	boss.attack_hitbox.deactivate()

	boss.start_attack(&"murder_of_crows", _player)
	boss._begin_active(_player)
	await _frames(60)
	var crows: Array = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is GloamCrow)
	assert_eq(crows.size(), 3, "P1 Murder of Crows summons 3 crows")
	(crows[0] as EnemyBase).hurtbox.receive_hit(null, DamageInfo.create(1, _player, Vector2.RIGHT))
	await _frames(2)
	assert_false(is_instance_valid(crows[0]), "summoned crow dies in 1 hit")

	# Phase 2 at <= 60% HP unlocks tombstone in Grave Toss + Dig Under
	boss.hurtbox.receive_hit(null, DamageInfo.create(60, _player, Vector2.RIGHT))
	assert_eq(boss.phase, 2, "Phase 2 starts at <= 60% HP")
	boss._fire_grave_toss(_player)
	var projs: Array = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is Projectile)
	assert_eq(projs.size(), 3, "P2 Grave Toss launches 2 clods + 1 tombstone")
	var unparryable_count: int = projs.filter(func(p: Projectile) -> bool: return not p.damage_info.parryable).size()
	assert_eq(unparryable_count, 1, "P2 Grave Toss includes 1 unparryable tombstone")

	boss.start_attack(&"dig_under", _player)
	assert_eq(boss.ai_state, Gravewarden.State.DIG_MOUND)
	await _frames(45)
	assert_false(boss.attack_hitbox.parryable, "Dig Under emergence is unparryable")


func test_gravewarden_p3_open_graves_rain_and_defeat_opens_gate() -> void:
	assert_true(RoomManager.start("r1_19", "L"))
	await _frames(4)
	var boss: Gravewarden = get_tree().get_first_node_in_group(&"bosses") as Gravewarden
	boss.intro_frames = 0
	GameState.set_flame(50)

	# Drop below 25% HP (without triggering stagger on the transition hit) -> enters Phase 3 & Open the Graves
	boss.health.current_hp = 38
	boss.stagger_damage = 0
	boss.hurtbox.receive_hit(null, DamageInfo.create(6, _player, Vector2.RIGHT))
	assert_eq(boss.phase, 3, "Phase 3 starts below 25% HP")
	assert_eq(boss.ai_state, Gravewarden.State.OPEN_GRAVES)
	await _frames(66)
	assert_true(boss.heavy_rain_active, "Open the Graves activates P3 heavy rain")
	var gutterlings: Array = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is Gutterling)
	assert_eq(gutterlings.size(), 3, "Open the Graves spawns 3 Gutterlings")

	# Move player out in the open (left door arrival has open sky) -> heavy rain drains Flame
	_player.global_position = RoomManager.current_room.to_global(RoomManager.current_room.get_door("L").spawn_position)
	var flame_before: int = GameState.flame
	await _frames(35)
	assert_lt(GameState.flame, flame_before, "P3 heavy rain drains Flame outside shelter")

	# Defeating Gravewarden clears summons, drops obols, and opens r1_19 exit gate
	boss.hurtbox.receive_hit(null, DamageInfo.create(40, _player, Vector2.RIGHT))
	await _frames(4)
	assert_false(is_instance_valid(boss), "Gravewarden is defeated")
	var gate_count: int = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is Gate).size()
	assert_eq(gate_count, 0, "defeating Gravewarden opens exit gate to r1_20")
	var remaining_gutterlings: Array = RoomManager.current_room.get_children().filter(func(n: Node) -> bool: return n is Gutterling)
	assert_eq(remaining_gutterlings.size(), 0, "summoned minions are cleared on boss death")
