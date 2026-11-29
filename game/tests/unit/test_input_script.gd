extends GutTest
## Tests for InputSnapshot.from_held and InputScript (src/input/).


func _script_from(text: String) -> InputScript:
	var s: InputScript = InputScript.new()
	var err: Error = s.load_from_text(text)
	assert_eq(err, OK, "script should load: %s" % s.error_message)
	return s


func test_pressed_edge_only_on_first_held_frame() -> void:
	var s: InputScript = _script_from('[{"frames": 3, "input": {"jump": true}}]')
	var f1: InputSnapshot = s.step()
	var f2: InputSnapshot = s.step()
	var f3: InputSnapshot = s.step()
	assert_true(f1.jump_pressed and f1.jump_held, "frame 1: pressed + held")
	assert_false(f2.jump_pressed, "frame 2: no new press")
	assert_true(f2.jump_held and f3.jump_held, "still held")


func test_release_and_repress_gives_new_edge() -> void:
	var s: InputScript = _script_from('[{"frames": 1, "input": {"jump": true}}, {"frames": 1, "input": {}}, {"frames": 1, "input": {"jump": true}}]')
	assert_true(s.step().jump_pressed)
	var released: InputSnapshot = s.step()
	assert_false(released.jump_held)
	assert_true(s.step().jump_pressed, "second press is a new edge")


func test_axes_and_clamp() -> void:
	var s: InputScript = _script_from('[{"frames": 1, "input": {"move_x": 1, "move_y": -5}}]')
	var f: InputSnapshot = s.step()
	assert_eq(f.move_x, 1.0)
	assert_eq(f.move_y, -1.0, "clamped to -1")


func test_segments_last_for_their_frame_count_then_neutral() -> void:
	var s: InputScript = _script_from('[{"frames": 2, "input": {"move_x": 1}}, {"frames": 1, "input": {"move_x": -1}}]')
	assert_eq(s.total_frames, 3)
	assert_eq(s.step().move_x, 1.0)
	assert_eq(s.step().move_x, 1.0)
	assert_false(s.is_finished())
	assert_eq(s.step().move_x, -1.0)
	assert_true(s.is_finished())
	assert_true(s.step().is_neutral(), "after the script ends input is neutral")


func test_cast_held_and_pressed() -> void:
	var s: InputScript = _script_from('[{"frames": 2, "input": {"cast": true}}]')
	var f1: InputSnapshot = s.step()
	var f2: InputSnapshot = s.step()
	assert_true(f1.cast_pressed and f1.cast_held)
	assert_true(f2.cast_held and not f2.cast_pressed)


func test_invalid_inputs_are_rejected_with_message() -> void:
	var bad: Array[String] = [
		"not json",
		'{"frames": 1}',
		'[{"input": {}}]',
		'[{"frames": 0, "input": {}}]',
		'[{"frames": 1, "input": {"jumpp": true}}]',
		'[{"frames": 1, "input": {"jump": 1}}]',
		'[{"frames": 1, "input": {"move_x": "left"}}]',
	]
	for text: String in bad:
		var s: InputScript = InputScript.new()
		assert_ne(s.load_from_text(text), OK, "should reject: %s" % text)
		assert_false(s.error_message.is_empty(), "has error message: %s" % text)


func test_missing_file() -> void:
	var s: InputScript = InputScript.new()
	assert_eq(s.load_from_file("res://tests/scripts/does_not_exist.json"), ERR_FILE_NOT_FOUND)
