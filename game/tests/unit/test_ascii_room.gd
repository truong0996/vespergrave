extends GutTest
## AsciiRoom parser + validation (08 §6).

const SAMPLE: String = """# room: t_sample
# region: test
# name: Sample Room
# tags: rain, dark
# doors: L=t_other:R  R=t_third:L
# entities: S1=safe_point E1=gutterling
....................
....................
L..................R
L..................R
...P.....S1...E1....
###==....^^^..mm.###
##wwwwwwwwwwwwwwww##
####################
"""


func _errors_of(text: String) -> String:
	return "\n".join(AsciiRoom.parse(text).errors)


func test_parses_header() -> void:
	var r: AsciiRoom = AsciiRoom.parse(SAMPLE)
	assert_eq(r.errors, PackedStringArray(), "sample is valid")
	assert_eq(r.room_id, "t_sample")
	assert_eq(r.region_id, "test")
	assert_eq(r.room_name, "Sample Room")
	assert_eq(r.tags, PackedStringArray(["rain", "dark"]))
	assert_eq(r.doors["L"], {"room": "t_other", "door": "R"})
	assert_eq(r.doors["R"], {"room": "t_third", "door": "L"})
	assert_eq(r.entities["S1"], "safe_point")
	assert_eq(r.entities["E1"], "gutterling")


func test_parses_grid_and_entity_tokens() -> void:
	var r: AsciiRoom = AsciiRoom.parse(SAMPLE)
	assert_eq(r.width, 20)
	assert_eq(r.height, 8)
	assert_eq(r.cell(3, 4), "P")
	assert_eq(r.cell(9, 4), ".", "entity token cells are blanked")
	assert_eq(r.cell(10, 4), ".")
	assert_eq(r.cell(0, 7), "#")
	assert_eq(r.tokens.size(), 2)
	assert_eq(r.tokens[0], {"token": "S1", "type": "safe_point", "x": 9, "y": 4})
	assert_eq(r.tokens[1], {"token": "E1", "type": "gutterling", "x": 14, "y": 4})


func test_door_cells() -> void:
	var r: AsciiRoom = AsciiRoom.parse(SAMPLE)
	assert_eq(r.door_cells("L"), [Vector2i(0, 2), Vector2i(0, 3)] as Array[Vector2i])
	assert_eq(r.door_cells("R"), [Vector2i(19, 2), Vector2i(19, 3)] as Array[Vector2i])
	assert_true(r.door_cells("U").is_empty())


func test_crlf_and_trailing_blanks_are_ignored() -> void:
	var r: AsciiRoom = AsciiRoom.parse(SAMPLE.replace("\n", "  \r\n"))
	assert_true(r.is_valid(), _errors_of(SAMPLE.replace("\n", "  \r\n")))
	assert_eq(r.width, 20)


func test_hash_grid_rows_are_not_mistaken_for_headers() -> void:
	var r: AsciiRoom = AsciiRoom.parse("# room: a\n# region: b\n###\n#.#\n###\n")
	assert_true(r.is_valid(), "\n".join(r.errors))
	assert_eq(r.height, 3)


func test_empty_text_and_missing_headers() -> void:
	var e: String = _errors_of("")
	assert_string_contains(e, "no grid rows")
	assert_string_contains(e, "missing '# room:'")
	assert_string_contains(e, "missing '# region:'")


func test_unknown_character() -> void:
	assert_string_contains(_errors_of("# room: a\n# region: b\n..X.\n"), "unknown character 'X' at row 0 col 2")


func test_ragged_rows() -> void:
	assert_string_contains(_errors_of("# room: a\n# region: b\n....\n...\n"), "row 1 has 3 columns, expected 4")


func test_unknown_header_key_and_bad_lines() -> void:
	var e: String = _errors_of("# room: a\n# region: b\n# colour: red\n# doors: L-x\n# entities: E1\n....\n")
	assert_string_contains(e, "unknown header key 'colour'")
	assert_string_contains(e, "bad doors entry 'L-x'")
	assert_string_contains(e, "bad entities entry 'E1'")


func test_door_must_be_on_its_edge() -> void:
	var e: String = _errors_of("# room: a\n# region: b\n# doors: L=x:R\n....\n.L..\n....\n")
	assert_string_contains(e, "door 'L' at row 1 col 1 is not on its edge")


func test_door_must_be_one_run() -> void:
	var e: String = _errors_of("# room: a\n# region: b\n# doors: L=x:R\nL...\n....\nL...\n")
	assert_string_contains(e, "door 'L' must be one contiguous run")


func test_door_letter_needs_header_entry_and_vice_versa() -> void:
	assert_string_contains(_errors_of("# room: a\n# region: b\nR...\n"), "door 'R' is in the grid but missing from '# doors:'")
	assert_string_contains(_errors_of("# room: a\n# region: b\n# doors: U=x:D\n....\n"), "declares U but the grid has no 'U'")


func test_undeclared_entity_token() -> void:
	assert_string_contains(_errors_of("# room: a\n# region: b\n.E3..\n"), "entity E3 at row 0 col 1 is not declared")


func test_only_one_player_spawn() -> void:
	assert_string_contains(_errors_of("# room: a\n# region: b\nP..P\n"), "2 player spawns")


func test_entity_chars_are_valid_grid_characters() -> void:
	var r: AsciiRoom = AsciiRoom.parse("# room: a\n# region: b\n.%GCHAo~m=^w.\n")
	assert_true(r.is_valid(), "\n".join(r.errors))
