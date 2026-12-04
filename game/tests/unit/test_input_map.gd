extends GutTest
## Keyboard layout (D-096): every ability lives on A S D F / Z X C V, movement is arrows only (no WASD).

func _keys(action: String) -> Array[int]:
	var out: Array[int] = []
	for ev: InputEvent in InputMap.action_get_events(action):
		var k: InputEventKey = ev as InputEventKey
		if k != null:
			out.append(k.physical_keycode)
	return out


func test_abilities_are_on_the_left_hand_cluster() -> void:
	var expected: Dictionary = {
		&"dash": KEY_Z, &"jump": KEY_X, &"attack": KEY_C, &"grapple": KEY_V,
		&"interact": KEY_A, &"heal": KEY_S, &"cast": KEY_D, &"map": KEY_F,
	}
	for action: StringName in expected:
		assert_true(_keys(action).has(expected[action]), "%s bound to its cluster key" % action)


func test_no_ability_key_lies_outside_the_cluster() -> void:
	var allowed: Array[int] = [KEY_A, KEY_S, KEY_D, KEY_F, KEY_Z, KEY_X, KEY_C, KEY_V, KEY_UP, KEY_TAB, KEY_ESCAPE]
	for action: StringName in [&"dash", &"jump", &"attack", &"grapple", &"interact", &"heal", &"cast", &"map"]:
		for code: int in _keys(action):
			assert_true(allowed.has(code), "%s has stray key %s" % [action, OS.get_keycode_string(code as Key)])


func test_movement_is_arrow_keys_only() -> void:
	var arrows: Dictionary = {
		&"move_left": KEY_LEFT, &"move_right": KEY_RIGHT, &"move_up": KEY_UP, &"move_down": KEY_DOWN,
	}
	for action: StringName in arrows:
		assert_eq(_keys(action), [arrows[action]] as Array[int], "%s: arrows only" % action)
