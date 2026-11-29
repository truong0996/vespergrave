extends GutTest
## Unit tests for CmdlineArgs (src/tools/cmdline_args.gd).


func test_parse_key_value() -> void:
	var parsed: Dictionary = CmdlineArgs.parse(PackedStringArray(["--room=r1_05", "--door=L"]))
	assert_eq(parsed["room"], "r1_05")
	assert_eq(parsed["door"], "L")


func test_parse_bare_flag_is_true() -> void:
	var parsed: Dictionary = CmdlineArgs.parse(PackedStringArray(["--god"]))
	assert_eq(parsed["god"], "true")
	assert_true(CmdlineArgs.get_flag(parsed, "god"))


func test_parse_dashes_become_underscores() -> void:
	var parsed: Dictionary = CmdlineArgs.parse(PackedStringArray(["--quit-after=180", "--input-script=res://a.json"]))
	assert_eq(CmdlineArgs.get_int(parsed, "quit_after", -1), 180)
	assert_eq(parsed["input_script"], "res://a.json")


func test_value_may_contain_equals_sign() -> void:
	var parsed: Dictionary = CmdlineArgs.parse(PackedStringArray(["--screenshot=user://a=b.png"]))
	assert_eq(parsed["screenshot"], "user://a=b.png")


func test_non_option_and_empty_args_are_ignored() -> void:
	var parsed: Dictionary = CmdlineArgs.parse(PackedStringArray(["positional", "--", "--=x", ""]))
	assert_true(parsed.is_empty())


func test_flag_false_values() -> void:
	var parsed: Dictionary = CmdlineArgs.parse(PackedStringArray(["--god=false"]))
	assert_false(CmdlineArgs.get_flag(parsed, "god"))
	assert_false(CmdlineArgs.get_flag({}, "god"))


func test_get_int_falls_back_on_missing_or_invalid() -> void:
	var parsed: Dictionary = CmdlineArgs.parse(PackedStringArray(["--quit-after=abc"]))
	assert_eq(CmdlineArgs.get_int(parsed, "quit_after", 7), 7)
	assert_eq(CmdlineArgs.get_int({}, "quit_after", -1), -1)
