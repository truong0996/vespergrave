extends GutTest
## Unit tests for DebugTools --screenshot & --quit-after argument wiring.


func after_each() -> void:
	DebugTools.apply_args({})


func test_apply_args_sets_screenshot_path_and_enables_physics() -> void:
	DebugTools.apply_args({
		"room": "r1_02",
		"screenshot": "user://test_shot.png",
		"quit_after": "20",
	})
	assert_eq(DebugTools.start_room, "r1_02")
	assert_eq(DebugTools.screenshot_path, "user://test_shot.png")
	assert_eq(DebugTools.quit_after_frames, 20)
	assert_true(DebugTools.is_physics_processing())


func test_apply_args_without_quit_or_screenshot_disables_physics() -> void:
	DebugTools.apply_args({})
	assert_eq(DebugTools.screenshot_path, "")
	assert_eq(DebugTools.quit_after_frames, -1)
	assert_false(DebugTools.is_physics_processing())
