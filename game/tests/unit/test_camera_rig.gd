extends GutTest
## CameraRig (03 §9). Player and rig have their own physics processing switched off;
## tests move the player by hand and call `rig.step()`, so every number is deterministic.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
const RIG_SCRIPT: GDScript = preload("res://src/world/camera_rig.gd")

var _player: Player
var _rig: CameraRig


func before_each() -> void:
	InputManager.stop_script()
	InputManager.snapshot = InputSnapshot.new()
	_player = PLAYER_SCENE.instantiate() as Player
	add_child_autofree(_player)
	_player.set_physics_process(false)
	_player.state_name = &"idle"
	_player.position = Vector2(500.0, 300.0)
	_rig = RIG_SCRIPT.new() as CameraRig
	add_child_autofree(_rig)
	_rig.set_physics_process(false)


func after_each() -> void:
	InputManager.snapshot = InputSnapshot.new()


func _steps(n: int) -> void:
	for _i: int in n:
		_rig.step()


func _hold_y(value: float) -> void:
	InputManager.snapshot = InputSnapshot.from_held({"move_y": value}, {})


func test_tuning_matches_doc() -> void:
	var t: CameraTuning = load("res://data/tuning/camera_tuning.tres") as CameraTuning
	assert_eq(t.follow_lerp, 0.12)
	assert_eq(t.look_ahead, 48.0)
	assert_eq(t.deadzone_height, 32.0)
	assert_eq(t.look_hold_time, 0.5)
	assert_eq(t.look_pan, 64.0)


func test_follow_snaps_to_player_with_look_ahead() -> void:
	_rig.follow(_player, Rect2(-100000, -100000, 200000, 200000))
	assert_eq(_rig.global_position, Vector2(548.0, 300.0), "facing right: +48 px ahead")


func test_look_ahead_flips_with_facing() -> void:
	_rig.follow(_player, Rect2(-100000, -100000, 200000, 200000))
	_player.facing = -1
	_steps(150)
	assert_eq(_rig.global_position, Vector2(452.0, 300.0))


func test_follow_covers_12_percent_of_the_gap_per_frame() -> void:
	_rig.follow(_player, Rect2(-100000, -100000, 200000, 200000))
	_player.position.x += 100.0
	_rig.step()
	assert_almost_eq(_rig.global_position.x, 548.0 + 12.0, 0.51, "0.12 * 100 px, then pixel-snapped")
	_steps(200)
	assert_eq(_rig.global_position.x, 648.0, "converges onto player + look-ahead")


func test_vertical_dead_zone_is_32_px_tall() -> void:
	_rig.follow(_player, Rect2(-100000, -100000, 200000, 200000))
	_player.position.y += 15.0 # inside +-16
	_steps(100)
	assert_eq(_rig.global_position.y, 300.0, "no vertical movement inside the dead zone")
	_player.position.y = 300.0 + 40.0 # leaves it
	_steps(200)
	assert_eq(_rig.global_position.y, 340.0 - 16.0, "follows, keeping the player at the dead-zone edge")


func test_clamped_to_room_bounds() -> void:
	_rig.follow(_player, Rect2(0, 0, 1000, 600))
	_player.position = Vector2(10.0, 10.0)
	_rig.snap_to_target()
	assert_eq(_rig.global_position, Vector2(320.0, 180.0), "view edge = room edge")
	_player.position = Vector2(990.0, 590.0)
	_rig.snap_to_target()
	assert_eq(_rig.global_position, Vector2(680.0, 420.0))
	_steps(50)
	assert_eq(_rig.global_position, Vector2(680.0, 420.0), "stays clamped while following")


func test_room_smaller_than_the_view_is_centred() -> void:
	_rig.follow(_player, Rect2(0, 0, 400, 200))
	assert_eq(_rig.global_position, Vector2(200.0, 100.0))


func test_boss_arena_lock_by_set_bounds() -> void:
	_rig.follow(_player, Rect2(-100000, -100000, 200000, 200000))
	_rig.set_bounds(Rect2(400, 200, 640, 360)) # exactly one screen
	_steps(150)
	assert_eq(_rig.global_position, Vector2(720.0, 380.0), "frame locked on the arena")


func test_look_down_after_half_a_second_standing_still() -> void:
	_rig.follow(_player, Rect2(-100000, -100000, 200000, 200000))
	_hold_y(1.0)
	_steps(29)
	assert_eq(_rig.global_position.y, 300.0, "0.5 s = 30 frames not reached yet")
	_steps(200)
	assert_eq(_rig.global_position.y, 364.0, "pans 64 px down")
	_hold_y(0.0)
	_steps(200)
	assert_eq(_rig.global_position.y, 300.0, "returns when released")


func test_look_up_pans_up() -> void:
	_rig.follow(_player, Rect2(-100000, -100000, 200000, 200000))
	_hold_y(-1.0)
	_steps(250)
	assert_eq(_rig.global_position.y, 236.0)


func test_no_look_pan_while_moving() -> void:
	_rig.follow(_player, Rect2(-100000, -100000, 200000, 200000))
	_player.state_name = &"run"
	_hold_y(1.0)
	_steps(100)
	assert_eq(_rig.global_position.y, 300.0)


func test_pan_resets_when_the_player_starts_moving() -> void:
	_rig.follow(_player, Rect2(-100000, -100000, 200000, 200000))
	_hold_y(1.0)
	_steps(40)
	_player.state_name = &"fall"
	_steps(150)
	assert_eq(_rig.global_position.y, 300.0, "pan cancelled")
	_player.state_name = &"idle"
	_steps(20)
	assert_eq(_rig.global_position.y, 300.0, "needs a fresh 0.5 s hold")


func test_position_is_pixel_snapped() -> void:
	_rig.follow(_player, Rect2(-100000, -100000, 200000, 200000))
	_player.position += Vector2(33.3, 0.0)
	for _i: int in 20:
		_rig.step()
		assert_eq(_rig.global_position, _rig.global_position.round(), "integer position every frame")
