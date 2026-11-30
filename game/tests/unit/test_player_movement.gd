extends GutTest
## Headless movement tests: a real Player on a real StaticBody2D floor, driven by InputScript through InputManager.
## Numbers come from investigate/03-core-mechanics.md §2 (units: px at 640x360, 60 physics ticks/s).

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
const FLOOR_TOP: float = 100.0
## Player origin is the collision-box centre: resting y = FLOOR_TOP - 26 / 2.
const REST_Y: float = 87.0

var _transitions: Array[String] = []
var _player: Player


func before_each() -> void:
	_transitions.clear()
	InputManager.stop_script()


func after_each() -> void:
	InputManager.stop_script()


func _make_floor(left: float, right: float) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(right - left, 40.0)
	shape_node.shape = rect
	shape_node.position = Vector2((left + right) * 0.5, FLOOR_TOP + 20.0)
	body.add_child(shape_node)
	add_child_autofree(body)


func _spawn(pos: Vector2) -> Player:
	var p: Player = PLAYER_SCENE.instantiate() as Player
	p.position = pos
	add_child_autofree(p)
	p.state_changed.connect(_on_state_changed.bind(p))
	return p


func _on_state_changed(previous: StringName, current: StringName, p: Player) -> void:
	_transitions.append("%s>%s@x=%.2f,y=%.2f" % [previous, current, p.position.x, p.position.y])


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().physics_frame


func _play(json: String) -> void:
	var s: InputScript = InputScript.new()
	assert_eq(s.load_from_text(json), OK, "script ok: %s" % s.error_message)
	InputManager.start_script(s)


func _settle() -> Player:
	_make_floor(-400.0, 800.0)
	_player = _spawn(Vector2(0.0, 60.0))
	await _frames(40)
	return _player


## Runs n frames and returns the highest point reached (min y).
func _frames_tracking_min_y(n: int) -> float:
	var min_y: float = _player.position.y
	for _i: int in n:
		await get_tree().physics_frame
		min_y = minf(min_y, _player.position.y)
	return min_y


func _entered(state: String) -> int:
	var count: int = 0
	for t: String in _transitions:
		if t.contains(">" + state + "@"):
			count += 1
	return count


func test_settles_on_floor_and_idles() -> void:
	await _settle()
	assert_eq(_player.state_name, &"idle")
	assert_almost_eq(_player.position.y, REST_Y, 0.6, "rests on the floor")
	assert_eq(_player.velocity, Vector2.ZERO)


func test_run_reaches_run_speed() -> void:
	await _settle()
	_play('[{"frames": 30, "input": {"move_x": 1}}]')
	await _frames(20)
	assert_eq(_player.state_name, &"run")
	assert_almost_eq(_player.velocity.x, _player.tuning.run_speed, 0.01)
	assert_eq(_player.facing, 1)


func test_placeholder_flame_points_the_facing_direction() -> void:
	await _settle()
	_play('[{"frames": 10, "input": {"move_x": -1}}]')
	await _frames(5)
	var flame: Node2D = _player.get_node("Visual/Flame") as Node2D
	assert_eq(_player.facing, -1)
	var left_x: float = flame.position.x
	# Same animation frame, other facing: the wick anchor must mirror exactly (pixel or HD strips).
	_player.facing = 1
	_player._apply_animator_frame()
	assert_almost_eq(flame.position.x, -left_x, 0.001, "flame mirrors with the facing")
	_play('[{"frames": 10, "input": {"move_x": 1}}]')
	await _frames(5)
	assert_eq(_player.facing, 1, "turned right")


func test_stops_and_returns_to_idle_when_input_released() -> void:
	await _settle()
	_play('[{"frames": 20, "input": {"move_x": -1}}]')
	await _frames(40)
	assert_eq(_player.state_name, &"idle")
	assert_eq(_player.velocity.x, 0.0)
	assert_eq(_player.facing, -1, "keeps facing the last direction")


func test_full_jump_height_is_72_px() -> void:
	await _settle()
	_play('[{"frames": 80, "input": {"jump": true}}]')
	var min_y: float = await _frames_tracking_min_y(70)
	var height: float = REST_Y - min_y
	gut.p("measured full jump height = %.2f px (design 72)" % height)
	assert_almost_eq(height, 72.0, 4.0, "jump_height_max (03 §2)")


func test_standing_long_jump_height_and_landing() -> void:
	await _settle()
	_play('[{"frames": 80, "input": {"jump": true}}]')
	await _frames(90)
	assert_eq(_player.state_name, &"idle", "lands and stays idle (holding jump does not re-jump)")
	assert_eq(_entered("jump"), 1, "exactly one jump while the button is held")
	assert_almost_eq(_player.position.y, REST_Y, 0.6)


func test_running_jump_distance_is_about_92_px() -> void:
	await _settle()
	_play('[{"frames": 30, "input": {"move_x": 1}}, {"frames": 80, "input": {"move_x": 1, "jump": true}}]')
	await _frames(120)
	var takeoff_x: float = NAN
	var landing_x: float = NAN
	for t: String in _transitions:
		var x: float = float(t.get_slice("x=", 1).get_slice(",", 0))
		if takeoff_x != takeoff_x and t.contains(">jump@"):
			takeoff_x = x
		elif takeoff_x == takeoff_x and landing_x != landing_x and t.begins_with("fall>"):
			landing_x = x
	assert_false(is_nan(takeoff_x) or is_nan(landing_x), "recorded takeoff and landing: %s" % str(_transitions))
	gut.p("measured running jump distance = %.2f px (design ~92)" % (landing_x - takeoff_x))
	assert_almost_eq(landing_x - takeoff_x, 92.0, 8.0, "running jump distance (03 §2)")


func test_jump_cut_makes_a_short_hop() -> void:
	await _settle()
	_play('[{"frames": 1, "input": {"jump": true}}, {"frames": 60, "input": {}}]')
	var min_y: float = await _frames_tracking_min_y(50)
	var height: float = REST_Y - min_y
	gut.p("measured tap-jump height = %.2f px (design ~20)" % height)
	assert_between(height, 14.0, 26.0, "tap jump is ~20 px (03 §2), got %.1f" % height)


func test_jump_cut_is_much_lower_than_full_jump() -> void:
	await _settle()
	_play('[{"frames": 3, "input": {"jump": true}}, {"frames": 60, "input": {}}]')
	var min_y: float = await _frames_tracking_min_y(50)
	assert_lt(REST_Y - min_y, 45.0, "released early -> well below the 72 px full jump")


func test_gravity_is_reduced_near_the_apex() -> void:
	var p: Player = Player.new()
	p.tuning = load(Player.TUNING_PATH) as PlayerTuning
	assert_almost_eq(p.gravity_for(-300.0), p.tuning.gravity_up(), 1.0, "rising")
	assert_almost_eq(p.gravity_for(300.0), p.tuning.gravity_fall(), 1.5, "falling")
	assert_almost_eq(p.gravity_for(-20.0), p.tuning.gravity_up() * p.tuning.apex_hang_gravity_multiplier, 1.0, "rising near apex")
	assert_almost_eq(p.gravity_for(20.0), p.tuning.gravity_fall() * p.tuning.apex_hang_gravity_multiplier, 1.5, "falling near apex")
	p.free()


func test_fall_speed_is_capped() -> void:
	_make_floor(-400.0, 800.0)
	_player = _spawn(Vector2(0.0, -2000.0))
	await _frames(120)
	assert_almost_eq(_player.velocity.y, _player.tuning.max_fall_speed, 0.01)


func test_coyote_time_allows_a_late_jump() -> void:
	_make_floor(-400.0, 60.0)
	_player = _spawn(Vector2(30.0, 60.0))
	await _frames(40)
	_play('[{"frames": 200, "input": {"move_x": 1}}]')
	var air_frames: int = 0
	for _i: int in 80:
		await get_tree().physics_frame
		if _player.state_name == &"fall":
			air_frames += 1
			if air_frames == 3:
				_play('[{"frames": 30, "input": {"move_x": 1, "jump": true}}]')
	assert_eq(_entered("jump"), 1, "jump pressed 3 frames after leaving the ledge still works")


func test_no_jump_after_coyote_window() -> void:
	_make_floor(-400.0, 60.0)
	_player = _spawn(Vector2(30.0, 60.0))
	await _frames(40)
	_play('[{"frames": 200, "input": {"move_x": 1}}]')
	var air_frames: int = 0
	for _i: int in 40:
		await get_tree().physics_frame
		if _player.state_name == &"fall":
			air_frames += 1
			if air_frames == 12:
				_play('[{"frames": 1, "input": {"move_x": 1, "jump": true}}]')
	assert_eq(_entered("jump"), 0, "12 frames after leaving the ledge is too late")


## Drops from a fixed height; presses jump (1 frame) at `press_frame`. Returns the transitions list.
func _drop_with_press(press_frame: int) -> void:
	_transitions.clear()
	InputManager.stop_script()
	_make_floor(-400.0, 800.0)
	_player = _spawn(Vector2(0.0, 40.0))
	for i: int in 60:
		if i == press_frame:
			_play('[{"frames": 1, "input": {"jump": true}}]')
		await get_tree().physics_frame


func _landing_frame_of_free_drop() -> int:
	_make_floor(-400.0, 800.0)
	var probe: Player = _spawn(Vector2(0.0, 40.0))
	var frame: int = -1
	for i: int in 60:
		await get_tree().physics_frame
		if frame < 0 and probe.state_name == &"idle":
			frame = i
	probe.queue_free()
	return frame


func test_jump_buffer_press_just_before_landing_jumps_on_landing() -> void:
	var landing: int = await _landing_frame_of_free_drop()
	assert_gt(landing, 8, "sanity: the drop takes a few frames")
	_transitions.clear()
	await _drop_with_press(landing - 4)
	assert_eq(_entered("jump"), 1, "pressed 4 frames early (<= 7-frame buffer) -> jumps on landing")


func test_jump_buffer_expires_if_pressed_too_early() -> void:
	var landing: int = await _landing_frame_of_free_drop()
	await _drop_with_press(landing - 14)
	assert_eq(_entered("jump"), 0, "pressed 14 frames early (> buffer) -> no jump")


func test_down_plus_jump_drops_through_one_way_platform_not_solid_floor() -> void:
	var layer: TileMapLayer = TileMapLayer.new()
	layer.tile_set = GrayboxTileSet.load_or_create()
	for x: int in range(-4, 6):
		layer.set_cell(Vector2i(x, 4), 0, Vector2i(GrayboxTileSet.ONE_WAY, 0)) # top at y = 64
		layer.set_cell(Vector2i(x, 10), 0, Vector2i(GrayboxTileSet.SOLID, 0)) # top at y = 160
	add_child_autofree(layer)
	GameState.grant_ability(Ability.DOUBLE_JUMP)
	_player = _spawn(Vector2(0.0, 64.0 - 13.0))
	await _frames(15)
	assert_eq(_player.state_name, &"idle")
	assert_almost_eq(_player.position.y, 64.0 - 13.0, 0.6)

	# Down + Jump on one-way platform -> drops to solid floor below without triggering double jump
	_play('[{"frames": 3, "input": {"move_y": 1, "jump": true}}, {"frames": 45, "input": {}}]')
	await _frames(48)
	assert_eq(_entered("jump"), 0, "drop-through does not trigger jump or double jump")
	assert_almost_eq(_player.position.y, 160.0 - 13.0, 0.6, "dropped through one-way to solid floor below")

	# Down + Jump on solid floor -> performs normal jump instead of dropping
	_transitions.clear()
	_play('[{"frames": 3, "input": {"move_y": 1, "jump": true}}, {"frames": 15, "input": {}}]')
	await _frames(5)
	assert_eq(_entered("jump"), 1, "Down + Jump on solid floor jumps normally")
	GameState.clear_abilities()
