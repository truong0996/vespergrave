extends GutTest
## Headless tests for the movement abilities (03 §2): Flicker, Hot Wax, Ash Wings.
## Real Player + StaticBody2D floor/walls, driven by InputScript. Units: px at 640x360, 60 ticks/s.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
const FLOOR_TOP: float = 100.0
const REST_Y: float = 87.0
const WALL_X: float = 100.0 ## left face of the right wall

var _transitions: Array[String] = []
var _player: Player


func before_each() -> void:
	_transitions.clear()
	GameState.clear_abilities()
	InputManager.stop_script()


func after_each() -> void:
	InputManager.stop_script()
	GameState.clear_abilities()


func _add_box(rect: Rect2) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = rect.size
	shape_node.shape = shape
	shape_node.position = rect.get_center()
	body.add_child(shape_node)
	add_child_autofree(body)


func _spawn(pos: Vector2) -> Player:
	var p: Player = PLAYER_SCENE.instantiate() as Player
	p.position = pos
	add_child_autofree(p)
	p.state_changed.connect(_on_state_changed)
	return p


func _on_state_changed(previous: StringName, current: StringName) -> void:
	_transitions.append("%s>%s" % [previous, current])


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().physics_frame


func _play(json: String) -> void:
	var s: InputScript = InputScript.new()
	assert_eq(s.load_from_text(json), OK, "script ok: %s" % s.error_message)
	InputManager.start_script(s)


func _settle_on_floor(x: float = 0.0) -> Player:
	_add_box(Rect2(-400.0, FLOOR_TOP, 1200.0, 40.0))
	_player = _spawn(Vector2(x, 60.0))
	await _frames(40)
	return _player


## Floor plus two tall walls: right one with its left face at WALL_X, left one with its right face at -WALL_X.
func _build_shaft() -> void:
	_add_box(Rect2(-400.0, FLOOR_TOP, 1200.0, 40.0))
	_add_box(Rect2(WALL_X, -2000.0, 40.0, 2000.0 + FLOOR_TOP))
	_add_box(Rect2(-WALL_X - 40.0, -2000.0, 40.0, 2000.0 + FLOOR_TOP))


func _entered(state: String) -> int:
	var count: int = 0
	for t: String in _transitions:
		if t.ends_with(">" + state):
			count += 1
	return count


# ---------------------------------------------------------------- Flicker (dash)

func test_dash_does_nothing_without_the_ability() -> void:
	await _settle_on_floor()
	_play('[{"frames": 20, "input": {"dash": true, "move_x": 1}}]')
	await _frames(10)
	assert_eq(_entered("flicker"), 0)


func test_ground_dash_covers_about_65_px_and_stays_on_floor() -> void:
	GameState.grant_ability(Ability.DASH)
	await _settle_on_floor()
	var start_x: float = _player.position.x
	_play('[{"frames": 1, "input": {"dash": true, "move_x": 1}}, {"frames": 60, "input": {}}]')
	await _frames(1)
	assert_eq(_player.state_name, &"flicker")
	await _frames(14)
	var dist: float = _player.position.x - start_x
	gut.p("ground dash distance = %.2f px (design ~65)" % dist)
	assert_almost_eq(dist, 65.0, 6.0, "flicker_duration * flicker_speed")
	assert_almost_eq(_player.position.y, REST_Y, 0.6, "stays on the floor")
	assert_ne(_player.state_name, &"flicker", "dash is over after 0.18 s")


func test_dash_direction_defaults_to_facing() -> void:
	GameState.grant_ability(Ability.DASH)
	await _settle_on_floor()
	_play('[{"frames": 10, "input": {"move_x": -1}}, {"frames": 20, "input": {}}]')
	await _frames(40) # now idle, facing left
	var start_x: float = _player.position.x
	_play('[{"frames": 1, "input": {"dash": true}}, {"frames": 30, "input": {}}]')
	await _frames(15)
	assert_lt(_player.position.x, start_x - 50.0, "dashed left")


func test_dash_gravity_is_off_in_the_air() -> void:
	GameState.grant_ability(Ability.DASH)
	await _settle_on_floor()
	_play('[{"frames": 10, "input": {"jump": true}}, {"frames": 4, "input": {}}, {"frames": 1, "input": {"dash": true, "move_x": 1}}, {"frames": 60, "input": {}}]')
	await _frames(14)
	var y_at_dash: float = _player.position.y
	await _frames(1)
	assert_eq(_player.state_name, &"flicker")
	for _i: int in 8:
		await _frames(1)
		assert_almost_eq(_player.position.y, y_at_dash, 0.01, "no vertical drift while dashing")


func test_air_dash_once_per_airborne_period_and_refills_on_landing() -> void:
	GameState.grant_ability(Ability.DASH)
	await _settle_on_floor()
	# Jump high, dash, wait out the cooldown, try a second air dash.
	_play('[{"frames": 20, "input": {"jump": true}}, {"frames": 1, "input": {"dash": true, "move_x": 1}}, {"frames": 25, "input": {"move_x": 1}}, {"frames": 1, "input": {"dash": true, "move_x": 1}}, {"frames": 200, "input": {}}]')
	await _frames(70)
	assert_eq(_entered("flicker"), 1, "second air dash refused")
	await _frames(120) # land
	assert_eq(_player.state_name, &"idle")
	_play('[{"frames": 1, "input": {"dash": true, "move_x": 1}}, {"frames": 30, "input": {}}]')
	await _frames(2)
	assert_eq(_entered("flicker"), 2, "charge is back after landing")


func test_dash_cooldown_blocks_a_second_ground_dash() -> void:
	GameState.grant_ability(Ability.DASH)
	await _settle_on_floor()
	# Presses at frame 0 and 14 (cooldown is 21 frames from the start of the first dash), then at 30.
	_play('[{"frames": 1, "input": {"dash": true, "move_x": 1}}, {"frames": 13, "input": {"move_x": 1}}, {"frames": 1, "input": {"dash": true, "move_x": 1}}, {"frames": 15, "input": {"move_x": 1}}, {"frames": 1, "input": {"dash": true, "move_x": 1}}, {"frames": 20, "input": {}}]')
	await _frames(24)
	assert_eq(_entered("flicker"), 1, "press during cooldown ignored")
	await _frames(10)
	assert_eq(_entered("flicker"), 2, "press after cooldown works")


# ---------------------------------------------------------------- Hot Wax (wall cling / jump)

func _fall_into_right_wall() -> void:
	_build_shaft()
	_player = _spawn(Vector2(WALL_X - 7.0, -200.0)) # touching the wall (half width 6)
	await _frames(3)


func test_without_the_ability_the_player_falls_past_the_wall() -> void:
	await _fall_into_right_wall()
	_play('[{"frames": 100, "input": {"move_x": 1}}]')
	await _frames(25)
	assert_eq(_entered("wall_slide"), 0)
	assert_gt(_player.velocity.y, 150.0, "free fall")


func test_wall_slide_caps_fall_speed_at_70() -> void:
	GameState.grant_ability(Ability.WALL_CLING)
	await _fall_into_right_wall()
	_play('[{"frames": 120, "input": {"move_x": 1}}]')
	var max_vy: float = 0.0
	for _i: int in 40:
		await _frames(1)
		if _player.state_name == &"wall_slide":
			max_vy = maxf(max_vy, _player.velocity.y)
	assert_eq(_player.state_name, &"wall_slide")
	assert_almost_eq(_player.velocity.y, 70.0, 0.5)
	assert_lte(max_vy, 70.5, "never faster than wall_slide_speed")


func test_wall_slide_ends_when_not_holding_towards_the_wall() -> void:
	GameState.grant_ability(Ability.WALL_CLING)
	await _fall_into_right_wall()
	_play('[{"frames": 20, "input": {"move_x": 1}}, {"frames": 60, "input": {}}]')
	await _frames(30)
	assert_eq(_player.state_name, &"fall")


func test_wall_jump_kicks_away_and_locks_horizontal_input() -> void:
	GameState.grant_ability(Ability.WALL_CLING)
	await _fall_into_right_wall()
	_play('[{"frames": 20, "input": {"move_x": 1}}, {"frames": 1, "input": {"move_x": 1, "jump": true}}, {"frames": 45, "input": {"move_x": 1, "jump": true}}]')
	await _frames(20) # sliding
	assert_eq(_player.state_name, &"wall_slide")
	var x_before: float = _player.position.x
	await _frames(1) # jump pressed
	assert_eq(_player.state_name, &"jump")
	assert_almost_eq(_player.velocity.x, -170.0, 0.01, "wall_jump_velocity.x away from the wall")
	assert_lt(_player.velocity.y, -340.0, "wall_jump_velocity.y -360 (minus one frame of gravity)")
	assert_eq(_player.facing, -1)
	await _frames(4) # still inside the 0.10 s (6 frame) lock while holding towards the wall
	assert_almost_eq(_player.velocity.x, -170.0, 0.01, "input ignored during the lock")
	await _frames(15)
	assert_lt(_player.position.x, x_before - 10.0, "moved away from the wall")


func test_touching_a_wall_refills_the_air_dash() -> void:
	GameState.grant_ability(Ability.WALL_CLING)
	GameState.grant_ability(Ability.DASH)
	await _fall_into_right_wall()
	_player.air_dash_used = true
	_play('[{"frames": 10, "input": {"move_x": 1}}, {"frames": 1, "input": {"move_x": 1, "dash": true}}, {"frames": 30, "input": {}}]')
	await _frames(10)
	assert_eq(_player.state_name, &"wall_slide")
	await _frames(1)
	assert_eq(_entered("flicker"), 1, "dash allowed again from the wall")
	assert_eq(_player.facing, -1, "dash goes away from the wall")


# ---------------------------------------------------------------- Ash Wings (double jump / glide)

func test_no_double_jump_without_the_ability() -> void:
	await _settle_on_floor()
	_play('[{"frames": 8, "input": {"jump": true}}, {"frames": 4, "input": {}}, {"frames": 3, "input": {"jump": true}}]')
	await _frames(30)
	assert_eq(_entered("jump"), 1)


func test_double_jump_gives_vy_minus_340_once_per_air_period() -> void:
	GameState.grant_ability(Ability.DOUBLE_JUMP)
	await _settle_on_floor()
	# ground jump (frames 0-7), double jump pressed at frame 18 and held, release, third press at frame 25
	_play('[{"frames": 8, "input": {"jump": true}}, {"frames": 10, "input": {}}, {"frames": 6, "input": {"jump": true}}, {"frames": 1, "input": {}}, {"frames": 1, "input": {"jump": true}}, {"frames": 60, "input": {}}]')
	await _frames(18)
	assert_eq(_entered("jump"), 1)
	await _frames(1)
	assert_eq(_entered("jump"), 2, "second press = double jump")
	assert_almost_eq(_player.velocity.y, -340.0, 25.0, "double_jump_velocity (minus a frame of gravity)")
	await _frames(8) # third press in the same air period
	assert_eq(_entered("jump"), 2, "only one double jump")
	await _frames(150)
	assert_eq(_player.state_name, &"idle")


func test_double_jump_does_not_fire_on_the_same_press_as_the_ground_jump() -> void:
	GameState.grant_ability(Ability.DOUBLE_JUMP)
	await _settle_on_floor()
	_play('[{"frames": 30, "input": {"jump": true}}]')
	await _frames(25)
	assert_eq(_entered("jump"), 1, "holding jump = one jump")


func test_double_jump_refills_after_landing() -> void:
	GameState.grant_ability(Ability.DOUBLE_JUMP)
	await _settle_on_floor()
	_play('[{"frames": 6, "input": {"jump": true}}, {"frames": 6, "input": {}}, {"frames": 1, "input": {"jump": true}}, {"frames": 150, "input": {}}, {"frames": 6, "input": {"jump": true}}, {"frames": 6, "input": {}}, {"frames": 1, "input": {"jump": true}}, {"frames": 30, "input": {}}]')
	await _frames(300)
	assert_eq(_entered("jump"), 4)


func test_double_jump_adds_height() -> void:
	GameState.grant_ability(Ability.DOUBLE_JUMP)
	await _settle_on_floor()
	_play('[{"frames": 6, "input": {"jump": true}}, {"frames": 90, "input": {}}]')
	var plain_min: float = _player.position.y
	for _i: int in 60:
		await _frames(1)
		plain_min = minf(plain_min, _player.position.y)
	await _frames(100)
	_play('[{"frames": 6, "input": {"jump": true}}, {"frames": 10, "input": {}}, {"frames": 1, "input": {"jump": true}}, {"frames": 80, "input": {"jump": true}}]')
	var double_min: float = _player.position.y
	for _i: int in 80:
		await _frames(1)
		double_min = minf(double_min, _player.position.y)
	gut.p("short hop peak %.1f, with double jump %.1f" % [plain_min, double_min])
	assert_lt(double_min, plain_min - 30.0, "double jump goes clearly higher")


func _glide_script(extra_input: String) -> String:
	return '[{"frames": 15, "input": {}}, {"frames": 80, "input": {"jump": true%s}}, {"frames": 60, "input": {}}]' % extra_input


func _spawn_high_over_floor() -> void:
	_add_box(Rect2(-400.0, FLOOR_TOP, 1200.0, 40.0))
	_player = _spawn(Vector2(0.0, -600.0))


func test_glide_limits_fall_speed_to_60() -> void:
	GameState.grant_ability(Ability.GLIDE)
	_spawn_high_over_floor()
	_play(_glide_script(""))
	await _frames(40)
	assert_eq(_player.state_name, &"glide")
	assert_almost_eq(_player.velocity.y, 60.0, 0.5, "glide_fall_speed")
	var y0: float = _player.position.y
	await _frames(30)
	assert_almost_eq(_player.position.y - y0, 60.0 * 0.5, 2.0, "30 frames at 60 px/s = 30 px")


func test_glide_steers_at_120_px_per_second() -> void:
	GameState.grant_ability(Ability.GLIDE)
	_spawn_high_over_floor()
	_play(_glide_script(', "move_x": 1'))
	await _frames(60)
	assert_eq(_player.state_name, &"glide")
	assert_almost_eq(_player.velocity.x, 120.0, 0.01, "glide_horizontal_speed < run_speed")


func test_releasing_jump_ends_the_glide() -> void:
	GameState.grant_ability(Ability.GLIDE)
	_spawn_high_over_floor()
	_play('[{"frames": 15, "input": {}}, {"frames": 20, "input": {"jump": true}}, {"frames": 60, "input": {}}]')
	await _frames(30)
	assert_eq(_player.state_name, &"glide")
	await _frames(15)
	assert_eq(_player.state_name, &"fall")
	assert_gt(_player.velocity.y, 50.0, "gravity takes over again")


func test_without_glide_ability_holding_jump_in_the_air_falls_normally() -> void:
	_spawn_high_over_floor()
	_play(_glide_script(""))
	await _frames(40)
	assert_eq(_entered("glide"), 0)
	assert_gt(_player.velocity.y, 100.0)


func test_ash_wings_double_jump_comes_before_glide() -> void:
	GameState.grant_ability(Ability.DOUBLE_JUMP)
	GameState.grant_ability(Ability.GLIDE)
	_spawn_high_over_floor()
	# first air press -> double jump, release, second air press (held) -> glide
	_play('[{"frames": 15, "input": {}}, {"frames": 1, "input": {"jump": true}}, {"frames": 41, "input": {}}, {"frames": 60, "input": {"jump": true}}]')
	await _frames(20)
	assert_eq(_entered("jump"), 1, "double jump first")
	assert_eq(_entered("glide"), 0)
	await _frames(60)
	assert_eq(_entered("glide"), 1, "then glide")
	assert_eq(_player.state_name, &"glide")
