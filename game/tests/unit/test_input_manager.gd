extends GutTest
## Tests for the InputManager autoload (src/autoload/input_manager.gd).

var _finished_count: int = 0


func after_each() -> void:
	InputManager.stop_script()
	Input.action_release("jump")
	Input.action_release("move_left")


func _count_finished() -> void:
	_finished_count += 1


func test_script_drives_snapshot_and_emits_finished_once() -> void:
	var s: InputScript = InputScript.new()
	assert_eq(s.load_from_text('[{"frames": 2, "input": {"move_x": 1, "jump": true}}]'), OK)
	_finished_count = 0
	InputManager.script_finished.connect(_count_finished)
	InputManager.start_script(s)
	assert_true(InputManager.is_script_active())
	var f1: InputSnapshot = InputManager.advance()
	assert_true(f1.jump_pressed and f1.move_x == 1.0)
	assert_eq(_finished_count, 0, "not finished before the last frame is consumed")
	var f2: InputSnapshot = InputManager.advance()
	assert_true(f2.jump_held and not f2.jump_pressed)
	assert_eq(_finished_count, 1, "finished signal after the last frame")
	assert_false(InputManager.is_script_active())
	assert_true(InputManager.advance().is_neutral())
	assert_eq(_finished_count, 1, "signal emitted only once")
	InputManager.script_finished.disconnect(_count_finished)


func test_real_input_held_state_is_polled() -> void:
	InputManager.stop_script()
	Input.action_press("jump")
	Input.action_press("move_left")
	var s: InputSnapshot = InputManager.advance()
	assert_true(s.jump_held, "jump held from Input")
	assert_eq(s.move_x, -1.0, "move_left maps to move_x = -1")
	Input.action_release("jump")
	Input.action_release("move_left")
	var after: InputSnapshot = InputManager.advance()
	assert_false(after.jump_held)
	assert_eq(after.move_x, 0.0)
