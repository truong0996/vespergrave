extends GutTest
## Tests for M4-10 Sigil system (4 slice Sigils, 3 Inches no overcharm, Altar SigilMenu, gameplay effects).

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

var _world: Node2D
var _player: Player
var _camera: CameraRig


func before_each() -> void:
	TranslationServer.set_locale("en")
	Hitstop.clear()
	GameState.reset_new_game(97)
	InputManager.stop_script()
	_world = Node2D.new()
	add_child_autofree(_world)
	_player = PLAYER_SCENE.instantiate() as Player
	_camera = CameraRig.new()
	_world.add_child(_player)
	_world.add_child(_camera)
	RoomManager.setup(_world, _player, _camera)


func after_each() -> void:
	get_tree().paused = false
	SaveSystem.delete_slot(97)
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


func test_inch_budget_blocks_overcharm_and_altar_menu_saves() -> void:
	assert_eq(GameState.inches, 3)
	GameState.sigils_owned = PackedStringArray(["sigil_kindling", "sigil_quick_melt", "sigil_long_spike", "sigil_grave_seer"])
	assert_true(GameState.equip_sigil("sigil_kindling")) # 2/3
	assert_true(GameState.equip_sigil("sigil_grave_seer")) # 3/3
	assert_eq(GameState.used_inches(), 3)
	assert_false(GameState.equip_sigil("sigil_quick_melt"), "no overcharm past 3 Inches")

	assert_true(RoomManager.start("r0_05", "L"))
	await _frames(4)
	var altar: VotiveAltar = get_tree().get_first_node_in_group(&"votive_altar") as VotiveAltar
	assert_not_null(altar)
	var menu: SigilMenu = altar.open_sigil_menu()
	assert_true(menu.visible)
	assert_true(get_tree().paused)
	GameState.unequip_sigil("sigil_kindling")
	assert_true(GameState.equip_sigil("sigil_long_spike"))
	menu.close()
	assert_false(get_tree().paused)
	await _frames(2)


func test_sigil_kindling_quick_melt_and_long_spike_effects() -> void:
	assert_true(RoomManager.start("t_combat"))
	await _frames(4)
	GameState.sigils_owned = PackedStringArray(["sigil_kindling", "sigil_quick_melt", "sigil_long_spike"])

	# 1. Kindling grants +4 Flame/hit (11 -> 15)
	GameState.equip_sigil("sigil_kindling")
	var target: EnemyBase = get_tree().get_first_node_in_group(&"enemies") as EnemyBase
	assert_not_null(target)
	target.ai_state = 0
	GameState.set_flame(0)
	_player.global_position = target.global_position + Vector2(-20.0, 0.0)
	_player.facing = 1
	_play('[{"frames": 1, "input": {"attack": true}}]')
	await _frames(8)
	assert_eq(GameState.flame, 15, "Kindling Sigil yields 15 Flame per hit")

	# 2. Long Spike increases horizontal slash width by 25%
	var base_w: float = _player.combat.tuning.slash_horiz_size.x
	GameState.unequip_sigil("sigil_kindling")
	GameState.equip_sigil("sigil_long_spike")
	await _frames(22)
	_play('[{"frames": 1, "input": {"attack": true}}]')
	await _frames(4)
	var rect: RectangleShape2D = (_player.combat.slash_hitbox.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
	assert_almost_eq(rect.size.x, base_w * 1.25, 0.2, "Long Spike widens slash by 25%")

	# 3. Quick Melt finishes the heal 35% faster (~78 frames vs 120 frames)
	GameState.unequip_sigil("sigil_long_spike")
	GameState.equip_sigil("sigil_quick_melt")
	GameState.set_wax(2)
	GameState.set_soul(GameState.soul_max())
	await _frames(22)
	_play('[{"frames": 84, "input": {"heal": true}}]') # 2 s x 0.65 = 78 frames (vs 120)
	await _frames(90)
	assert_eq(GameState.wax, 3, "Quick Melt completes the heal within 84 frames")
	assert_eq(GameState.soul, 66)
